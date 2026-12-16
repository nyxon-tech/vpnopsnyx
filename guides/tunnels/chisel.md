# Chisel Runbook

TCP and UDP forwarding through SSH inside one WebSocket connection. Looks like HTTP, so it passes HTTP proxies and CDNs.

| | |
|---|---|
| Source | https://github.com/jpillora/chisel |
| Trust | `verified`, `third-party`. Licence MIT |
| Upstream activity | last push 2026-12-05, v1.12.0 (2026-08-29), checked 2026-12-16. 1.13.0 was a pre-release on that day |
| Choose it when | only HTTP or TLS passes, for management ports and small user counts |
| Do not choose it when | many users: everything shares one TCP connection. Use a mux tunnel with a pool ([backhaul.md](backhaul.md), [backpack.md](backpack.md)) or [wstunnel.md](wstunnel.md) |

## 1. Install on both hosts

```bash
cd "$(mktemp -d)"; V=1.12.0; A=amd64
curl -fsSLO https://github.com/jpillora/chisel/releases/download/v$V/chisel_${V}_linux_$A.gz
curl -fsSLO https://github.com/jpillora/chisel/releases/download/v$V/chisel_${V}_checksums.txt
sha256sum --ignore-missing -c chisel_${V}_checksums.txt && gunzip chisel_*_linux_$A.gz && install -m 755 chisel_${V}_linux_$A /usr/local/bin/chisel
useradd -r -s /usr/sbin/nologin chisel; mkdir -p /etc/chisel; chgrp chisel /etc/chisel; chmod 750 /etc/chisel
```

## 2. Config for both ends (reverse: the exit dials)

Relay:

```bash
chisel server --keygen /etc/chisel/server.key        # fixed key, so the fingerprint survives restarts
cat > /etc/chisel/users.json <<'JSON'
{ "exit-de:REPLACE_WITH_PASSWORD": ["^R:0\\.0\\.0\\.0:21001$"] }
JSON
chown root:chisel /etc/chisel/*; chmod 640 /etc/chisel/*
```

The patterns are regular expressions without anchors: write `^` and `$` yourself. An empty string allows everything. A login without a colon stops the program.

`/etc/systemd/system/chisel-server.service` on the relay:

```ini
[Unit]
Description=chisel server
After=network-online.target
Wants=network-online.target

[Service]
User=chisel
ExecStart=/usr/local/bin/chisel server --host 0.0.0.0 --port 8443 --reverse --keyfile /etc/chisel/server.key --authfile /etc/chisel/users.json --backend http://127.0.0.1:8080
Restart=always
RestartSec=5
LimitNOFILE=1048576

[Install]
WantedBy=multi-user.target
```

`--backend` shows a normal site to anyone who opens the port. Add `--tls-key` and `--tls-cert` for `https://`. Without TLS the SSH layer still encrypts, but the HTTP upgrade
is visible.

Exit, `/etc/chisel/client.env`, mode 600: `AUTH=exit-de:REPLACE_WITH_PASSWORD`. Then `/etc/systemd/system/chisel-relay-a.service`:

```ini
[Unit]
Description=chisel client to relay-a
After=network-online.target
Wants=network-online.target

[Service]
User=chisel
EnvironmentFile=/etc/chisel/client.env
ExecStart=/usr/local/bin/chisel client --fingerprint REPLACE_WITH_FINGERPRINT --keepalive 25s --max-retry-interval 30s http://203.0.113.10:8443 R:0.0.0.0:21001:127.0.0.1:21001
Restart=always
RestartSec=5

[Install]
WantedBy=multi-user.target
```

The fingerprint is in the server's first log lines: `journalctl -u chisel-server | grep -i fingerprint`. The client's default `--max-retry-interval` is 5 minutes: after an
outage that looks like a dead tunnel, so lower it.

Forward form, where the relay dials: run the server on the exit without `--reverse`, allow `"^127\\.0\\.0\\.1:21001$"`, and on the relay
`chisel client ... https://198.51.100.20:8443 0.0.0.0:21001:127.0.0.1:21001`. For UDP add `/udp`: `R:0.0.0.0:25001:127.0.0.1:51820/udp`.

Through a CDN: use `https://tun.example.com`, or `--sni` and `--hostname` to set the names apart. Read [cdn-tunnels.md](cdn-tunnels.md) first.

## 3. Verify

```bash
journalctl -u chisel-relay-a -n 20 --no-pager            # "Connected (Latency ...)"
ss -Hltnp | grep chisel                                  # relay: 8443 and 21001
for i in $(seq 20); do curl -sk -m 8 -o /dev/null -w '%{http_code}\n' --resolve www.example.com:21001:203.0.113.10 https://www.example.com:21001/; done | sort | uniq -c
```

## 4. Troubleshooting

| Symptom | Likely cause | Check | Fix |
|---|---|---|---|
| `access denied` or no remote | pattern does not match | server log | pattern form is `R:<interface>:<port>` for reverse |
| Fingerprint mismatch after a restart | no `--keyfile` | unit | section 2 |
| SOCKS stopped after an upgrade | SOCKS is now checked by the authfile | release notes | add `"^socks$"` |
| Comes back minutes after an outage | retry backoff | client log | `--max-retry-interval 30s` |
| Slow for everyone when one download runs | one TCP connection | `ss -tn` | several clients on several ports, or another tool |
| Cannot open ports below 1024 | runs as user `chisel` | log | `AmbientCapabilities=CAP_NET_BIND_SERVICE` |

## 5. Daily commands, upgrade, rollback

`users.json` reloads by itself and does not cut open tunnels. `systemctl restart chisel-server` drops every client for some seconds. Upgrade the server first, then clients; keep
`/usr/local/bin/chisel.prev`. Rollback: restore it, restart both units, start the previous path if the 20 requests fail.
