# wstunnel Runbook

TCP, UDP, Unix sockets and SOCKS5 over WebSocket or HTTP/2, with TLS. Each user stream gets its own WebSocket, so there is no single connection to block.

| | |
|---|---|
| Source | https://github.com/erebe/wstunnel |
| Trust | `verified`, `third-party`. Licence BSD-3-Clause |
| Upstream activity | last push 2026-12-09, v11.1.0 (2026-10-19), checked 2026-12-16 |
| Choose it when | only TLS on 443 passes, or WireGuard or SSH must look like HTTPS |
| Do not choose it when | a plain forward passes. Each user connection costs a TLS handshake unless you keep a pool |

## 1. Install on both hosts

```bash
cd "$(mktemp -d)"; V=11.1.0; A=amd64
curl -fsSLO https://github.com/erebe/wstunnel/releases/download/v$V/wstunnel_${V}_linux_$A.tar.gz
curl -fsSLO https://github.com/erebe/wstunnel/releases/download/v$V/checksums.txt
sha256sum --ignore-missing -c checksums.txt && tar xzf wstunnel_*.tar.gz && install -m 755 wstunnel /usr/local/bin/wstunnel
useradd -r -s /usr/sbin/nologin wstunnel; mkdir -p /etc/wstunnel; chgrp wstunnel /etc/wstunnel; chmod 750 /etc/wstunnel
```

Keep the same major version on both ends.

## 2. Forward: the relay dials the exit

Exit, `/etc/systemd/system/wstunnel-server.service`:

```ini
[Unit]
Description=wstunnel server
After=network-online.target
Wants=network-online.target

[Service]
User=wstunnel
AmbientCapabilities=CAP_NET_BIND_SERVICE
ExecStart=/usr/local/bin/wstunnel server --restrict-config /etc/wstunnel/allow.yaml \
  --tls-certificate /etc/wstunnel/cert.pem --tls-private-key /etc/wstunnel/key.pem wss://0.0.0.0:443
Restart=always
RestartSec=5
LimitNOFILE=1048576

[Install]
WantedBy=multi-user.target
```

`/etc/wstunnel/allow.yaml`. The path prefix is the password. Anything not listed is refused:

```yaml
restrictions:
  - name: "relay-a"
    match:
      - !PathPrefix "^REPLACE_WITH_LONG_RANDOM_PATH$"
    allow:
      - !Tunnel
        protocol: [Tcp, Udp]
        port: [21001, 51820]
        host: ^(localhost|127\.0\.0\.1)$
        cidr: ["127.0.0.1/32"]
```

Relay, `/etc/systemd/system/wstunnel-de.service`, with `WSTUNNEL_HTTP_UPGRADE_PATH_PREFIX=...` in `/etc/wstunnel/de.env` (mode 600; a
secret on the command line would be visible in `ps`):

```ini
[Unit]
Description=wstunnel client to exit-de
After=network-online.target
Wants=network-online.target

[Service]
User=wstunnel
AmbientCapabilities=CAP_NET_BIND_SERVICE
EnvironmentFile=/etc/wstunnel/de.env
ExecStart=/usr/local/bin/wstunnel client -c 8 --tls-verify-certificate \
  -L tcp://0.0.0.0:21001:127.0.0.1:21001 \
  -L udp://127.0.0.1:51820:127.0.0.1:51820?timeout_sec=0 \
  wss://tun.example.com:443
Restart=always
RestartSec=5
LimitNOFILE=1048576

[Install]
WantedBy=multi-user.target
```

| Flag | Meaning |
|---|---|
| `-c 8` | keep 8 idle connections ready, so a new user does not wait for a handshake |
| `--tls-verify-certificate` | **off by default**. Without it anyone in the middle can read the path secret |
| `--tls-sni-override NAME` | send another server name |
| `?timeout_sec=0` | never expire the UDP mapping; needed for WireGuard |
| `--websocket-ping-frequency` | 30 s by default, keeps middleboxes open |

Without your own certificate the server uses one that is embedded in the public binary: every copy has the same one. Always set your own.

## 3. Reverse: the exit dials the relay

Run the server on the relay, with this rule, and the client on the exit:

```yaml
restrictions:
  - name: "exit-de"
    match:
      - !PathPrefix "^REPLACE_WITH_LONG_RANDOM_PATH$"
    allow:
      - !ReverseTunnel
        protocol: [Tcp]
        port: [21001]
```

```bash
wstunnel client --tls-verify-certificate -P REPLACE_WITH_LONG_RANDOM_PATH -R 'tcp://0.0.0.0:21001:127.0.0.1:21001' wss://tun.example.com:443
```

`allow.yaml` reloads by itself.

## 4. WireGuard inside

Relay: `Endpoint = 127.0.0.1:51820`, `MTU = 1280`, plus the `udp://` line above. Exit: wg listens on 51820. Keep a route for the exit's real address outside the WireGuard link, or
the tunnel eats itself. See [wireguard.md](wireguard.md).

## 5. Verify

```bash
journalctl -u wstunnel-de -n 30 --no-pager; ss -Hltnup | grep wstunnel
for i in $(seq 20); do curl -sk -m 8 -o /dev/null -w '%{http_code}\n' --resolve www.example.com:21001:203.0.113.10 https://www.example.com:21001/; done | sort | uniq -c
curl -sk -o /dev/null -w '%{http_code}\n' https://tun.example.com/        # wrong path must not open a tunnel
```

## 6. Troubleshooting

| Symptom | Likely cause | Check | Fix |
|---|---|---|---|
| Client logs a 4xx on upgrade | wrong path, or a proxy does not pass `Upgrade` | server log | same secret; nginx needs `proxy_http_version 1.1` and the `Upgrade` and `Connection` headers |
| Rejected by restrictions | port, host or protocol not in the list | server log | section 2 |
| WireGuard handshake repeats every few minutes | UDP idle timeout | client line | `?timeout_sec=0` |
| HTTP/2 mode fails behind nginx or a CDN | not supported there | use of `https://` | `wss://` |
| Reverse port disappears after idle time | server closes idle reverse listeners (`--remote-to-local-server-idle-timeout`, 3 minutes) | server log | raise it |
| High latency for new connections | no pool | `-c` | 8 or more |

## 7. Upgrade and rollback

Upgrade the server, then each client. Keep `wstunnel.prev`. `systemctl restart wstunnel-server` drops all streams; clients come back by themselves. Rollback: old binary and old unit files on
both ends, then the 20 requests on the previous path.
