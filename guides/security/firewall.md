# Firewall Runbook

Rules for relays, exits and panel hosts, in nftables, with a timed undo. Read the live state first; several tools may already own rules
(Docker, iptables-nft, a DNAT unit, UFW).

## 1. Read before writing

```bash
nft list ruleset | grep -v '^#' | less
ss -Hltnup                       # what listens
ufw status verbose 2>/dev/null   # who else manages rules
docker ps --format '{{.Names}} {{.Ports}}' 2>/dev/null
```

| Where traffic goes | Hook that sees it |
|---|---|
| to a process on this host, or a container in host network mode | `input` |
| through a relay (DNAT), or to a published container port | `forward`, after `prerouting` changed the address |
| anything arriving, before DNAT | `prerouting` at a priority below -110 |
| from this host's own proxy core to the internet | `output` |

**Docker ignores UFW.** A port published with `-p 3306:3306` is open to the world even when UFW denies it. Publish on loopback
(`-p 127.0.0.1:3306:3306`), or put a rule in the `DOCKER-USER` chain.

## 2. Change rules without locking yourself out

1. Keep one SSH session open. Have the provider console ready.
2. Save the current rules: `nft list ruleset > /root/nft-before-$(date +%F-%H%M).nft`
3. Put your rules in **your own table**. Never edit a table that another tool writes, and never start a file with `flush ruleset` on a
   host with DNAT or Docker.
4. Check the syntax: `nft -c -f candidate.nft`
5. Arm the undo, then apply:

```bash
systemd-run --unit=fw-undo --on-active=5m /usr/sbin/nft delete table inet host_fw
nft -f candidate.nft
```

6. Open a **new** SSH session and test a real user port. Only then: `systemctl stop fw-undo.timer`
7. Make it load at boot with a small unit, the way `scripts/relay/dnat.sh` does.

A base chain with `policy drop` in your table drops traffic that other tables accept: in nftables every base chain on the hook must accept the packet.

## 3. Exit that serves only relays

Location ports answer relays and nobody else. Direct configs on this host stop working, so confirm there are none.

```nft
table inet host_fw {
  set relays { type ipv4_addr; flags interval; elements = { 198.51.100.10, 198.51.100.11 }; }
  set admin  { type ipv4_addr; flags interval; elements = { 203.0.113.5, 203.0.113.20 }; }
  chain input {
    type filter hook input priority 0; policy drop;
    ct state established,related accept
    iifname "lo" accept
    meta l4proto { icmp, ipv6-icmp } accept
    ip saddr @relays meta l4proto gre accept
    iifname "gre*" accept
    ip saddr @relays tcp dport { 443, 8443 } accept
    tcp dport 22 accept comment "keys only; see hardening.md"
    ip saddr @admin tcp dport { 62050, 62051 } accept comment "panel to node"
    counter comment "dropped"
  }
}
```

- Do not block ICMP. Path MTU discovery needs it, and some tunnels are carried in it.
- Interface names (`gre*`) must match your tunnel links: `ip -br link`.
- When a relay gets a new address it is cut off here too. Add this file to the relay address checklist
  ([node-lifecycle.md](../../references/node-lifecycle.md) §15).
- A relay allowlist can also cut an ICMP-carried tunnel after a reboot: [tunnels.md](../../references/tunnels.md) §15.

## 4. Relay

A relay must accept the location ports from everyone, so the rules protect the relay itself and limit outliers:

- `input` drop policy with SSH, the tunnel peers (GRE, the tunnel's port from exit addresses only) and ICMP allowed.
- DNAT traffic does not pass `input`. Do not add location ports there, and do not set `forward` to drop without allowing DNATed flows:
  `ct status dnat accept`.
- Limits per source: `scripts/node/edge_guard.sh`.

## 5. Panel host

| Port | Who may reach it |
|---|---|
| panel and subscription | relays and the reverse proxy; the world only when the panel must be public |
| node API ports | the panel only |
| database | loopback only |
| SSH | keys only; limit by address when the operator has a fixed one |

## 6. Keep an exit from being the attacker

Customers scan networks, run torrents and catch malware. The provider sees **your** address. Two rules stop most tickets:

```bash
ssh EXIT 'bash -s' < scripts/node/egress_guard.sh                  # show, change nothing
ssh EXIT 'MODE=observe bash -s' < scripts/node/egress_guard.sh     # count for a day
ssh EXIT 'MODE=apply bash -s' < scripts/node/egress_guard.sh
```

It rejects private and reserved destinations through the public card (the usual "netscan" ticket) and direct SMTP. The proxy core should refuse the
same things earlier, where it knows the user. Xray routing:

```json
{
  "routing": {
    "rules": [
      {"type": "field", "ip": ["geoip:private"], "outboundTag": "block"},
      {"type": "field", "port": "25", "outboundTag": "block"},
      {"type": "field", "protocol": ["bittorrent"], "outboundTag": "block"}
    ]
  }
}
```

`bittorrent` needs sniffing enabled on the inbound and misses encrypted torrent traffic. `geoip:private` in the core also keeps users away from the
panel and database on the same host.

## 7. Symptoms after a firewall change

| Symptom | Likely cause | Fix |
|---|---|---|
| SSH open in the old session, new sessions hang | SSH port or address not allowed | wait for the undo timer, or delete your table from the old session |
| Relay answers ping, all locations dead | `forward` policy drop, or the DNAT table was flushed | reload the DNAT unit, allow `ct status dnat` |
| Small pages load, downloads hang | ICMP blocked, so path MTU discovery fails | allow ICMP, clamp MSS |
| Node shows disconnected, users still online | node API port not allowed from the panel | allow the panel's address |
| Works until reboot | rules were applied live, not saved; or another tool loads later and replaces them | own boot unit, ordered after the other tool |
