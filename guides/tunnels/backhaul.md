# Backhaul Runbook

Reverse tunnel. The exit dials the relay, so the relay needs no route to the exit and the exit address is not a destination
from inside Iran.

| | |
|---|---|
| Source | https://github.com/Musixal/Backhaul |
| Trust | `verified`, `third-party`. Licence AGPL-3.0 |
| Upstream activity | last push 2025-09-04, latest release v0.7.2 (2025-09-04). Quiet for 15 months when checked on 2026-12-16: treat as unmaintained, and plan a successor |
| Community manager | https://github.com/Azumi67/Backhaul_script, MIT, last push 2024-12-01. `third-party`, `community`, `high-impact`. Inspect **both** bootstrap stages before use |
| Choose it when | the exit is blacklisted as a destination, or the relay cannot dial out, and TCP from abroad into the relay carries data |
| Do not choose it when | the relay's datacenter drops data on flows opened from abroad (signature: connected, 0 bytes). Use [dnat.md](dnat.md) or [gre.md](gre.md) |

Field lessons with numbers are in [references/tunnels.md](../../references/tunnels.md) sections 1 to 5 and 20. Read section 3 before any restart.

## 1. Facts

| Item | Value in this repo's layout |
|---|---|
| Binary | `/usr/local/bin/backhaul` |
| Config | `/etc/backhaul/NAME.toml`, mode 600 (holds the token) |
| Unit | `backhaul-NAME.service` here. Manager scripts use their own names: `systemctl list-units --all \| grep -i backhaul` |
| Ports | one control port per tunnel on the relay (`bind_addr`), plus the user ports in `ports` |
| Logs | `journalctl -u backhaul-NAME` |
| Server | runs on the **relay** |
| Client | runs on the **exit** |

## 2. Record before any change

```bash
# both ends, read-only
systemctl cat backhaul-NAME; ss -Hltnp | grep backhaul; nft list tables; ip r
sed -E 's/(token *= *)".*"/\1"***"/' /etc/backhaul/NAME.toml
sha256sum /usr/local/bin/backhaul; backhaul -v
```

Keep source and destination addresses, transport, bind port, forwarded ports, unit, firewall rules, MTU and the last known-good
config of **both** hosts. Have an out-of-band console open.

## 3. Install on both hosts

```bash
V=v0.7.2; A=amd64                     # arm64 exists too
mkdir -p /root/bh && cd /root/bh
curl -fsSLO https://github.com/Musixal/Backhaul/releases/download/$V/backhaul_linux_$A.tar.gz
curl -fsSLO https://github.com/Musixal/Backhaul/releases/download/$V/checksums.txt
sha256sum --ignore-missing -c checksums.txt && tar xzf backhaul_linux_$A.tar.gz
[ -f /usr/local/bin/backhaul ] && cp -a /usr/local/bin/backhaul /usr/local/bin/backhaul.prev
install -m 755 backhaul /usr/local/bin/backhaul
mkdir -p /etc/backhaul && chmod 700 /etc/backhaul
```

If the relay cannot reach GitHub, download on the exit or your workstation, check the hash, then `scp`. The checksum file comes from the
same release, so it proves integrity, not who built it.

## 4. Config for both ends

Make the token once and move it through a pipe. Never print it.

```bash
openssl rand -hex 32      # store in your secret store, then write into both files
```

Relay, `/etc/backhaul/de.toml`:

```toml
[server]
bind_addr = "0.0.0.0:7101"
transport = "wsmux"
token = "REPLACE_WITH_TOKEN"
keepalive_period = 75
heartbeat = 40
nodelay = true
channel_size = 2048
mux_con = 8
mux_version = 1
mux_framesize = 32768
mux_recievebuffer = 1048576     # upstream spells it this way; default 4 MiB caused OOM kills
mux_streambuffer = 65536
sniffer = false
web_port = 0
log_level = "info"
ports = ["21001=127.0.0.1:21001"]
```

Exit, `/etc/backhaul/relay-a.toml`:

```toml
[client]
remote_addr = "203.0.113.10:7101"
transport = "wsmux"
token = "REPLACE_WITH_TOKEN"
connection_pool = 8
aggressive_pool = false
keepalive_period = 75
dial_timeout = 10
retry_interval = 3
nodelay = true
mux_version = 1
mux_framesize = 32768
mux_recievebuffer = 1048576
mux_streambuffer = 65536
sniffer = false
web_port = 0
log_level = "info"
```

Unit on both ends, `/etc/systemd/system/backhaul-NAME.service`:

```ini
[Unit]
Description=Backhaul NAME
After=network-online.target
Wants=network-online.target

[Service]
Type=simple
ExecStart=/usr/local/bin/backhaul -c /etc/backhaul/NAME.toml
Restart=always
RestartSec=3
LimitNOFILE=1048576

[Install]
WantedBy=multi-user.target
```

```bash
chmod 600 /etc/backhaul/*.toml; systemctl daemon-reload
systemctl enable --now backhaul-de          # relay first
systemctl enable --now backhaul-relay-a     # then the exit
```

Allow the control port on the relay only from the exit's address:
`iptables -I INPUT 1 -p tcp --dport 7101 ! -s 198.51.100.20 -j DROP`. Rollback: the same line with `-D INPUT` and no number.

### Port syntax

| Entry | Meaning |
|---|---|
| `"443"` | relay 443 to exit local 443 |
| `"4000=5000"` | relay 4000 to exit local 5000 |
| `"443=127.0.0.1:5201"` | explicit target as seen by the exit |
| `"127.0.0.2:443=5201"` | listen on one relay address only |
| `"443-600"`, `"443-600:5201"`, `"443-600=1.1.1.1:5201"` | ranges |

### Transport choice

| Transport | Use | Extra keys |
|---|---|---|
| `tcp` | WireGuard and other UDP with `accept_udp = true` on the server | `accept_udp` |
| `tcpmux` | many users, plain TCP path | `mux_*` |
| `ws`, `wsmux` | same, looks like HTTP. `wsmux` is the fleet default for Xray TCP | |
| `wss`, `wssmux` | TLS outside | `tls_cert`, `tls_key` on the server; `edge_ip` on the client for a CDN, see [cdn-tunnels.md](cdn-tunnels.md) |
| `udp` | only where UDP flows survive | |

Only the `wss*` transports encrypt the carrier. Put already encrypted protocols inside the others.

## 5. Verify

`active` means nothing here. A healthy tunnel passes all three checks:

```bash
# exit: established control and pool connections
ss -Htn state established dst 203.0.113.10:7101 | wc -l
# relay: listener plus the channel message since the last start
ss -Hltn '( sport = :21001 )'
journalctl -u backhaul-de --since -5min | grep -i 'control channel'
# third in-country server: 20 real requests through the relay port
for i in $(seq 20); do curl -sk -m 8 -o /dev/null -w '%{http_code}\n' --resolve www.example.com:21001:203.0.113.10 https://www.example.com:21001/; done | sort | uniq -c
```

`000` is a failure. Use the server name of the inbound. [data_matrix.sh](../../scripts/relay/data_matrix.sh) does the same for many relays and
locations. Repeat after one controlled restart and again after 24 hours.

## 6. Daily commands

| Task | Command | Impact |
|---|---|---|
| Logs | `journalctl -u backhaul-de -n 100 --no-pager` | none |
| Restart one tunnel | relay: `systemctl restart backhaul-de`, then **at once** exit: `systemctl restart backhaul-relay-a` | users of this tunnel reconnect. Rollback: start the previous config the same way |
| Add a port | edit `ports` on the relay; upstream hot-reloads the file, but check the listener and restart the pair if it is missing | restart drops this tunnel |
| Memory | `ps -o rss,etime,args -C backhaul` | none |
| Retire a client | `systemctl disable --now backhaul-relay-a` | a client that is stopped but still enabled steals the control channel after a reboot |

Move a client to another exit with the same token: [references/tunnels.md section 4](../../references/tunnels.md#4-moving-a-tunnel-client-to-another-server-same-token).

## 7. Troubleshooting

| Symptom | Likely cause | Check | Fix |
|---|---|---|---|
| Server restarted, forward port never reopens | client stuck on the old session | exit log has no new attempts | restart the client |
| Connections established, 0 bytes both ways | relay's datacenter drops data on flows from abroad | from abroad: TCP to the relay connects, TLS gives `000` | switch mode: DNAT or GRE |
| Location works and fails in turn after another server rebooted | second client with the same token | `ss -tn sport = :7101` shows two peers | stop **and** disable the old client |
| Client killed, RSS of 1 to 2 GB | 4 MiB receive buffer | `journalctl -k \| grep -i oom` | `mux_recievebuffer = 1048576` on both ends |
| Relay log: `new control channel requested`, then `use of closed network connection` | server wedged after a network blip | [section 20](../../references/tunnels.md#20-a-tunnel-server-that-wedges-after-a-network-blip) | restart the client, then the server unit |
| Port in `ports`, traffic still goes elsewhere | older DNAT rule wins over the listener | `nft list ruleset \| grep 21001` | remove the rule for that port |
| Certificate renewal fails after a cleanup | forward for port 80 was removed | ACME log | add `"80"` back |
| One slow flow in a speed test | per-flow throttle of about 1.2 to 1.5 Mbit/s on foreign-initiated flows | test with 8 parallel flows | nothing; the pool spreads it |

## 8. Upgrade and rollback

There is no newer upstream release to move to. For a change of build, keep both ends on the same version.

```bash
# rollback, on both ends
systemctl stop backhaul-NAME
install -m 755 /usr/local/bin/backhaul.prev /usr/local/bin/backhaul
cp -a /etc/backhaul/NAME.toml.bak /etc/backhaul/NAME.toml
systemctl daemon-reload; systemctl start backhaul-NAME     # relay first, then exit
```

Restore the recorded firewall rules, then re-run the 20 requests on the original path.

Successors that keep the same topology: [backpack.md](backpack.md) (similar keys), [rathole.md](rathole.md), [frp.md](frp.md).
