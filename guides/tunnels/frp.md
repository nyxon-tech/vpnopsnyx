# FRP Runbook

Mature reverse proxy. `frps` on the relay, `frpc` on the exit. Actively released, well documented, with TLS, pools, load balancing and health checks.

| | |
|---|---|
| Source | https://github.com/fatedier/frp |
| Trust | `verified`, `official`. Licence Apache-2.0 |
| Upstream activity | last push 2026-12-15, latest release v0.72.1 (2026-12-11), checked 2026-12-16 |
| Choose it when | you want a maintained reverse tunnel, or a failover group of several exits behind one relay port |
| Do not choose it when | inbound from abroad carries no data on the relay. Plain frp handshakes are well known to filters: keep TLS on |

## 1. Facts

| Item | Value |
|---|---|
| Binaries | `/usr/local/bin/frps`, `/usr/local/bin/frpc` |
| Config | `/etc/frp/frps.toml`, `/etc/frp/frpc.toml` (TOML; the old INI format is deprecated) |
| Default ports | 7000 control, 7500 dashboard, 7400 client admin |
| Units | `frps.service`, `frpc.service` or `frpc@NAME.service` (you write them) |
| Logs | `journalctl -u frps`, or `log.to` |

## 2. Install the same release on both hosts

```bash
cd "$(mktemp -d)"; V=0.72.1; A=amd64
curl -fsSLO https://github.com/fatedier/frp/releases/download/v$V/frp_${V}_linux_$A.tar.gz
curl -fsSLO https://github.com/fatedier/frp/releases/download/v$V/frp_sha256_checksums.txt
sha256sum --ignore-missing -c frp_sha256_checksums.txt && tar xzf frp_${V}_linux_$A.tar.gz
install -m 755 frp_${V}_linux_$A/frps /usr/local/bin/      # relay
install -m 755 frp_${V}_linux_$A/frpc /usr/local/bin/      # exit
mkdir -p /etc/frp && chmod 700 /etc/frp
umask 077; openssl rand -hex 32 > /etc/frp/token           # one host, then copy through scp; same file on both
```

## 3. Config for both ends

Relay, `/etc/frp/frps.toml`:

```toml
bindAddr = "0.0.0.0"
bindPort = 7000
auth.method = "token"
auth.tokenSource.type = "file"
auth.tokenSource.file.path = "/etc/frp/token"
transport.tls.force = true
transport.tcpMux = true            # must be equal on both ends
transport.maxPoolCount = 50
allowPorts = [ { start = 21001, end = 21020 }, { single = 25001 } ]
log.to = "console"
log.level = "info"
# dashboard only on loopback, reach it with ssh -L
webServer.addr = "127.0.0.1"
webServer.port = 7500
webServer.user = "admin"
webServer.password = "REPLACE"
```

Exit, `/etc/frp/frpc.toml`:

```toml
serverAddr = "203.0.113.10"
serverPort = 7000
loginFailExit = false              # default true: frpc would stop if the relay is down at boot
auth.method = "token"
auth.tokenSource.type = "file"
auth.tokenSource.file.path = "/etc/frp/token"
transport.protocol = "tcp"         # tcp, kcp, quic, websocket, wss
transport.poolCount = 8
transport.tcpMux = true
log.to = "console"
webServer.addr = "127.0.0.1"       # needed for frpc reload and frpc status
webServer.port = 7400

[[proxies]]
name = "de-21001"
type = "tcp"
localIP = "127.0.0.1"
localPort = 21001
remotePort = 21001
# several exits on one relay port: same group and key on each exit
loadBalancer.group = "de"
loadBalancer.groupKey = "REPLACE"
healthCheck.type = "tcp"

[[proxies]]
name = "wg-25001"
type = "udp"
localIP = "127.0.0.1"
localPort = 51820
remotePort = 25001
```

A range needs the template form, upstream's `parseNumberRangePair`:

```toml
{{- range $_, $v := parseNumberRangePair "21001-21010" "21001-21010" }}
[[proxies]]
name = "tcp-{{ $v.First }}"
type = "tcp"
localPort = {{ $v.First }}
remotePort = {{ $v.Second }}
{{- end }}
```

Unit on the relay. The exit uses `frpc -c /etc/frp/frpc.toml`:

```ini
[Unit]
Description=frp server
After=network-online.target
Wants=network-online.target

[Service]
Type=simple
ExecStart=/usr/local/bin/frps -c /etc/frp/frps.toml
Restart=always
RestartSec=5
LimitNOFILE=1048576

[Install]
WantedBy=multi-user.target
```

```bash
chmod 600 /etc/frp/*; frps verify -c /etc/frp/frps.toml && systemctl enable --now frps     # relay
frpc verify -c /etc/frp/frpc.toml && systemctl enable --now frpc                           # exit
```

TLS to the server is on by default since v0.50, but the client does not check the certificate until you set
`transport.tls.trustedCaFile` and `transport.tls.serverName`. The token still authenticates the client.

## 4. Verify

```bash
frpc status -c /etc/frp/frpc.toml                      # exit: each proxy "running"
ss -Hltnup | grep frps                                 # relay
for i in $(seq 20); do curl -sk -m 8 -o /dev/null -w '%{http_code}\n' --resolve www.example.com:21001:203.0.113.10 https://www.example.com:21001/; done | sort | uniq -c
```

Run the loop from a third in-country server, for every proxy. Repeat after one restart and after 24 hours.

## 5. Daily commands

| Task | Command | Impact |
|---|---|---|
| Add or change a proxy | edit, `frpc verify`, then `frpc reload -c /etc/frp/frpc.toml` | changed proxies only. Global client keys are **not** reloaded |
| Restart the relay side | `systemctl restart frps` | every exit on this relay drops for some seconds. Rollback: previous file, restart |
| Limit a proxy | `transport.bandwidthLimit = "10MB"` (megabytes) | that proxy |
| Pass the client address | `transport.proxyProtocolVersion = "v2"` in the proxy; the target must accept it | the target breaks if it does not expect the header |

## 6. Troubleshooting

| Symptom | Likely cause | Check | Fix |
|---|---|---|---|
| `port not allowed` | `allowPorts` | `frps.toml` | add the port, restart frps |
| Login fails at once | token, or `tcpMux` differs | both logs | make them equal |
| TCP connects, login times out | handshake filtered, or data from abroad dropped | try `transport.protocol = "wss"` or `"quic"`, then a plain `nc` transfer | change transport. If no TCP data passes, change method |
| frpc is dead after a relay reboot | `loginFailExit = true` | `systemctl status frpc` | set false, `Restart=always` |
| `proxy already exists` | two clients use one proxy name | frps log | unique names, or a load balancer group |
| One slow exit hurts half the users | the group picks at random | per-proxy traffic in the dashboard | remove it from the group |

## 7. Upgrade and rollback

Read the release notes, upgrade the relay, then one exit. Keep `frps.prev` and `frpc.prev`. Rollback: stop the new services, restore binaries,
configs, units and firewall rules, `systemctl daemon-reload`, start the old pair, and check the original proxies with a real request.

Keep tokens, OIDC secrets and dashboard passwords out of Git and logs.
