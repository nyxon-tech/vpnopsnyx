# DDoS And Overload Runbook

Decide first **whether it is an attack at all**, then **where the traffic has to be stopped**. A host can only filter what
its port and CPU can still receive. Everything bigger has to be stopped by the provider, or avoided by moving the address.

## Contents
1. The first five minutes
2. It looks like an attack but it is not
3. Which kind of attack
4. What to do for each kind
5. Why per-IP limits hurt VPN fleets
6. Turning on limits safely
7. When the port itself is full
8. Design that makes attacks boring
9. Kernel settings
10. Ticket to the provider
11. What not to do
12. Numbers that looked like an attack and were not

## 1. The first five minutes

Read-only. Run on the suspected host and on one healthy sibling for comparison:

```bash
ssh HOST 'bash -s' < scripts/node/ddos_triage.sh
ssh HOST 'LABEL=relay-a bash -s' < scripts/node/health.sh
```

Cannot log in over SSH? Use the provider's console, and look at the provider's traffic graph: it shows what arrived even
when the host was too busy to count it. Then answer four questions:

1. **Is the port full?** Compare received Mbit with the port speed and the plan.
2. **Is it packets or bytes?** Many packets with an average below about 150 bytes is a flood. Average 800 to 1,400 bytes is
   normal user download traffic.
3. **One source, a few, or thousands?** And is the top source one of your own relays?
4. **Which port?** A location port, the panel, SSH, DNS, or ports nothing listens on?

## 2. It looks like an attack but it is not

Check these before calling it a DDoS. They are far more common in a relay fleet.

| What you see | Real cause | Check |
|---|---|---|
| All locations through one relay die, host is idle | traffic quota reached, or the relay lost its international path | [capacity.md](../../references/capacity.md) §12, [iran-filtering.md](../../references/iran-filtering.md) |
| One address holds thousands of connections to an exit | that address is your relay, which masquerades its users | compare with the relay list |
| One mobile address opens hundreds of connections | carrier NAT: many customers behind one address | reverse lookup, carrier range |
| New connections fail, old ones work, CPU is low | conntrack table full | `dmesg \| grep conntrack`, [capacity.md](../../references/capacity.md) §7 |
| High softirq on one core only | single-queue network card, not a flood | `scripts/node/host_tune.sh` (audit) |
| Hundreds of half-open connections on a busy relay | normal: phones on bad networks never finish the handshake (`operator-observed`: around 400 at 190 new connections per second) | compare with last week |
| Monitoring says an exit is unreachable from every relay | its public address is filtered while the tunnel to it still carries users | test the advertised relay ports: [incidents.md](../../references/incidents.md) |
| Traffic graph jumps after a DNS change | users moved, as intended | the change log |

## 3. Which kind of attack

| Kind | Signature in `ddos_triage.sh` | Where it can be stopped |
|---|---|---|
| Volumetric (UDP reflection: DNS, NTP, memcached, CLDAP) | received Mbit near the port limit, `udp to_closed_port` high, large packets from source ports 53, 123, 389, 11211 | provider only |
| Packet flood | very high pps, tiny packets, softirq at 100% | provider; the host only when it still has CPU left |
| SYN flood | `syn-recv` in the thousands, `syncookies` above 0, `listen_drops` rising, sources look random | host (syncookies, synproxy), then provider |
| Connection exhaustion | a few sources with thousands of established or half-open connections | host: `edge_guard.sh` |
| Application: panel login or subscription URL hammered | normal bandwidth, panel CPU or database busy, one path in the access log | reverse proxy limits, blocklist |
| DNS amplification through **your** open resolver | outgoing traffic high, UDP 53 answers larger than questions | close or rate-limit the resolver |
| Outgoing: a user of yours attacks others | outgoing pps high, provider abuse mail | [incident-response.md](incident-response.md), `egress_guard.sh` |

## 4. What to do for each kind

**SYN flood.** Check `sysctl net.ipv4.tcp_syncookies` is 1. Raise the queue (section 9). For a single service port, nftables can answer
handshakes on behalf of the service (`synproxy`); it needs loose conntrack off and exact MSS values, so test it on a spare port first:

```bash
man nft    # search for "SYNPROXY STATEMENT": the example there is the one to adapt
```

**Connections from few sources.** `edge_guard.sh` (section 6). For one clear attacker, the blocklist script is enough.

**UDP flood on a port you do not use.** Dropping it on the host saves CPU, not bandwidth. Ask the provider to filter the port upstream.
If the fleet offers Hysteria2, TUIC or WireGuard on that host, tell the provider which UDP ports are real before they filter "all UDP".

**Panel or subscription URL.** Limit at the reverse proxy, per address, and keep the limit high enough for a relay's address.
Example for nginx:

```nginx
# http block
limit_req_zone $binary_remote_addr zone=login:10m rate=10r/m;
# server block
location = /api/admin/token {
    limit_req zone=login burst=10 nodelay;
    limit_req_status 429;
    proxy_pass http://127.0.0.1:8000;
}
```

`$binary_remote_addr` is the relay's address when the panel is reached through a relay. Exempt relays and the bot server with a `geo` +
`map` pair, or the bot's renewals fail together with the attacker's requests.

**Open resolver.** Never leave port 53 open to everyone. Restrict by customer address, rate-limit, and answer small:
[gaming-and-dns.md](../../references/gaming-and-dns.md).

## 5. Why per-IP limits hurt VPN fleets

Generic anti-DDoS scripts say "20 connections per IP". On a VPN fleet that is an outage:

- **On an exit, every relay is one IP** with thousands of users behind it. Relays must be in the allowlist before any limit exists.
- **On a relay, a mobile carrier gateway is one IP** with many customers behind it.
- One customer on one phone holds 50 to 200 connections, because every app connection is one proxy connection unless mux is on.
- The sources change their address, so a block by address also hits the next customer who receives it.

So limits are for outliers only. Start at hundreds of new connections per second and thousands of simultaneous ones per source.

## 6. Turning on limits safely

```bash
# 1. show the rules, check the syntax, change nothing
ssh HOST 'PORTS="443 8443" ALLOW="198.51.100.10 198.51.100.11" bash -s' < scripts/node/edge_guard.sh
# 2. count what WOULD be dropped, at peak hour
ssh HOST 'MODE=observe PORTS="443 8443" ALLOW="198.51.100.10" bash -s' < scripts/node/edge_guard.sh
ssh HOST 'MODE=status bash -s' < scripts/node/edge_guard.sh
# 3. drop for ten minutes; it removes itself
ssh HOST 'MODE=enforce PORTS="443 8443" ALLOW="198.51.100.10" bash -s' < scripts/node/edge_guard.sh
# 4. keep it, only after real users were checked
ssh HOST 'MODE=persist PORTS="443 8443" ALLOW="198.51.100.10" bash -s' < scripts/node/edge_guard.sh
# undo at any time
ssh HOST 'MODE=remove bash -s' < scripts/node/edge_guard.sh
```

Between steps 2 and 3 the counters must be near zero in a normal peak hour. If they are not, raise `NEW_RATE` and `MAX_CONN`.
After step 3 check real bytes with `scripts/node/realuse.sh`, not only the counters.

The table sits in `prerouting` at priority -140: after connection tracking, before the relay DNAT of `scripts/relay/dnat.sh` (-110).
It therefore sees the port the user dialled on relays as well, where an `input` rule would never match.

For a **known list** of bad networks use a set with intervals instead of one rule per address. Ten thousand single rules cost CPU on every
packet; one set of ten thousand entries does not.

## 7. When the port itself is full

Filtering on the host no longer helps. In this order:

1. **Keep users alive elsewhere.** Take the attacked relay out of the location records, so that the other relays carry it. Check first that they
   have the headroom, and that two in-country probes reach them ([cloudflare.md](../../references/cloudflare.md) §4).
   Records with a 60 second TTL make this a one-minute move. Never leave a name empty.
2. **Open a ticket** with the text in section 10. Ask what their protection does: some providers null-route the address for hours, which
   looks like a dead server.
3. **Change the address** when the attack follows the address, not the name. Follow the relay or exit address checklist
   ([node-lifecycle.md](../../references/node-lifecycle.md) §15). Do not publish the new address in the old DNS name until the attack
   stops, or it moves with you.
4. **Find out how they knew.** An exit address leaks through a direct config, a certificate log, an old DNS record, or a customer.

A Cloudflare orange cloud protects **only** HTTP and WebSocket/gRPC/XHTTP traffic on its supported ports. It does not protect a Reality, raw TCP, UDP or
WireGuard port, and proxied names can be slow in the country ([pasarguard.md](../../references/pasarguard.md) §20).

## 8. Design that makes attacks boring

- Two or more relays per location, in different datacenters, each able to carry the location alone for an hour.
- Exits accept the location ports only from relay addresses: [firewall.md](firewall.md) has the exact rules. Where direct configs are
  also sold, put them on a different address or a different server.
- The panel, the database and the subscription service do not share a server with a busy exit.
- One spare relay address, already configured, not in DNS and not told to anyone.
- Hosting with protection that is on by default and does not null-route at the first spike. Ask before buying; write the answer down.
- Graphs of pps, connections and conntrack for the last 30 days. Without a normal to compare with, every peak looks like an attack.

## 9. Kernel settings

Set only what you measured as short. `scripts/node/host_tune.sh` handles BBR, conntrack size and receive steering.

| Setting | Value | Why |
|---|---|---|
| `net.ipv4.tcp_syncookies` | 1 | keeps accepting when the SYN queue is full (default on most systems) |
| `net.ipv4.tcp_max_syn_backlog` | 8192 | longer SYN queue |
| `net.core.somaxconn` | 8192 | longer accept queue; the application must ask for it too |
| `net.ipv4.tcp_synack_retries` | 3 | half-open connections leave sooner (default 5) |
| `net.core.netdev_max_backlog` | 16384 | packets waiting for softirq |
| `net.netfilter.nf_conntrack_max` | by RAM | [capacity.md](../../references/capacity.md) §13 |
| `net.ipv4.conf.all.rp_filter` | 2, not 1 | strict mode drops valid packets on hosts with GRE or policy routing |

```bash
printf '%s\n' 'net.ipv4.tcp_syncookies=1' 'net.ipv4.tcp_max_syn_backlog=8192' 'net.core.somaxconn=8192' \
  'net.ipv4.tcp_synack_retries=3' 'net.core.netdev_max_backlog=16384' > /etc/sysctl.d/96-syn.conf
sysctl -p /etc/sysctl.d/96-syn.conf     # no connection drops. Undo: delete the file, then sysctl --system
```

## 10. Ticket to the provider

```text
Subject: Inbound flood to 203.0.113.10, please filter upstream

Server: <your server id>   Address: 203.0.113.10
Start: 2026-01-01 18:05 UTC, still running
Seen on the host: 910 Mbit and 1.1 million packets per second inbound, average packet 90 bytes, UDP to random ports
Normal for this hour: 250 Mbit, 35,000 packets per second
Ports we really use: TCP 443, TCP 8443, UDP 443. Everything else inbound can be dropped.
Please: filter upstream and tell us whether the address will be null-routed, and for how long.
```

## 11. What not to do

- Do not run a "DDoS deflate" style script with default limits on a relay or exit. See section 5.
- Do not flush the firewall "to be safe". It also removes DNAT, and every user on the relay drops.
- Do not reboot. It ends every session, and on some hosts brings tunnels back in a worse state.
- Do not hit back, and do not scan the sources. Most are victims, and it breaks your provider's terms.
- Do not pay an extortion mail. Save it, with headers, for the provider.

## 12. Numbers that looked like an attack and were not

`operator-observed`, one fleet each. Take your own baseline on a quiet day.

- 1,200 half-open connections on a busy relay and 3,500 on an exit were normal traffic. A filter on new connections
  without a baseline cuts real users.
- Hiding an origin behind a proxy fails while any DNS-only record (ssh, mail, callback) still shows its address. After
  proxying every name, change the address too.
- "All ports refuse, ping answers, the SSH key is rejected" was not a flood. A duplicate address or a filter at the
  provider is the likely cause: look from the provider console before touching the firewall.
