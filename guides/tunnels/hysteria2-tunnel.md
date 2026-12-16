# Hysteria2 And TUIC As A Relay-To-Exit Carrier

QUIC tunnels with port forwarding. The relay runs the client and listens for users, the exit runs the server. This file is not about selling
Hysteria2 to end users.

| | Hysteria2 | TUIC v5 |
|---|---|---|
| Source | https://github.com/HyNetworks/hysteria (moved from `apernet/hysteria`), docs https://v2.hysteria.network/ | https://github.com/Itsusinn/tuic. The original `tuic-protocol/tuic` made its last release in 2023 and is unmaintained |
| Trust, licence | `verified`, `official`, MIT | `verified`, `third-party`, GPL-3.0 |
| Checked 2026-12-16 | app/v2.14.1 (2026-12-16) | v2.4.0, last push 2026-12-16 |
| Strength | Brutal rate control on lossy paths, obfuscation, port hopping, fake TCP through mimic | several users in one server, small config |

**Both need UDP flows that survive.** On paths with the per-flow UDP allowance the first 3 packets pass, then nothing, and no option here repairs that except mimic. Run the
50-packet test first: [wireguard.md section 1](wireguard.md#1-test-udp-first). Background: [iran-filtering.md](../../references/iran-filtering.md#2-pattern-details).

## 1. Facts for Hysteria2, from `install_server.sh`

| Item | Value |
|---|---|
| Binary | `/usr/local/bin/hysteria` |
| Config | `/etc/hysteria/config.yaml`, or `/etc/hysteria/NAME.yaml` for the template unit |
| Units | `hysteria-server.service`, `hysteria-server@NAME.service`, user `hysteria`. There is no client unit, see section 4 |
| Port | UDP 443 by default |
| Logs | `journalctl -u hysteria-server` |

## 2. Install

Same version on both hosts, from the release, with its hash:

```bash
cd "$(mktemp -d)"; V=v2.14.1
curl -fsSLO "https://github.com/HyNetworks/hysteria/releases/download/app%2F$V/hysteria-linux-amd64"
curl -fsSLO "https://github.com/HyNetworks/hysteria/releases/download/app%2F$V/hashes.txt"
grep 'hysteria-linux-amd64$' hashes.txt; sha256sum hysteria-linux-amd64      # must be equal
install -m 755 hysteria-linux-amd64 /usr/local/bin/hysteria
```

The official script also creates the user and the units. Read it first, then run it with the file you checked:

```bash
curl -fsSLo install_server.sh https://get.hy2.sh/ && less install_server.sh
bash install_server.sh --local ./hysteria-linux-amd64      # or --version v2.14.1; --remove uninstalls
```

## 3. Exit (server), `/etc/hysteria/config.yaml`

```yaml
listen: :8443
tls:
  cert: /etc/hysteria/cert.pem
  key: /etc/hysteria/key.pem
auth:
  type: password
  password: REPLACE_WITH_LONG_PASSWORD
obfs:
  type: salamander
  salamander:
    password: REPLACE_WITH_SECOND_PASSWORD
ignoreClientBandwidth: false
congestion:
  type: bbr
acl:
  inline:                                  # only the local Xray ports, no open proxy
    - direct(127.0.0.1, tcp/21001)
    - direct(127.0.0.1, udp/51820)
    - reject(all)
```

Self-signed certificate, pinned by the client:

```bash
openssl req -x509 -newkey ec -pkeyopt ec_paramgen_curve:prime256v1 -nodes -days 3650 -subj /CN=tun.example.com \
  -keyout /etc/hysteria/key.pem -out /etc/hysteria/cert.pem
chown hysteria /etc/hysteria/*.pem /etc/hysteria/config.yaml; chmod 600 /etc/hysteria/key.pem /etc/hysteria/config.yaml
openssl x509 -noout -fingerprint -sha256 -in /etc/hysteria/cert.pem
iptables -I INPUT 1 -p udp --dport 8443 ! -s 203.0.113.10 -j DROP       # only the relay
systemctl enable --now hysteria-server
```

## 4. Relay (client), `/etc/hysteria/de.yaml`

```yaml
server: 198.51.100.20:8443
auth: REPLACE_WITH_LONG_PASSWORD
tls:
  sni: tun.example.com
  insecure: true                           # allowed only together with the pin below
  pinSHA256: REPLACE_WITH_FINGERPRINT
obfs:
  type: salamander
  salamander:
    password: REPLACE_WITH_SECOND_PASSWORD
bandwidth:                                 # the measured rate of this path, not the port speed
  up: 80 mbps
  down: 150 mbps
tcpForwarding:
  - listen: 0.0.0.0:21001
    remote: 127.0.0.1:21001
udpForwarding:
  - listen: 0.0.0.0:25001
    remote: 127.0.0.1:51820
    timeout: 60s
```

```ini
[Unit]
Description=Hysteria2 carrier to exit-de
After=network-online.target
Wants=network-online.target

[Service]
ExecStart=/usr/local/bin/hysteria client --config /etc/hysteria/de.yaml
Restart=always
RestartSec=5
LimitNOFILE=1048576

[Install]
WantedBy=multi-user.target
```

| Option | Rule |
|---|---|
| `bandwidth` set on the client | turns on Brutal: a fixed sending rate that ignores loss. Too high makes loss worse for every user of the relay. Leave it out to use BBR |
| `salamander` | scrambles packets, so it no longer looks like HTTP/3. `gecko` is the experimental form that also splits the handshake |
| Port hopping | server `listen: :20000-50000`, client `server: 198.51.100.20:20000-50000` and `transport.udp.hopInterval: 30s`. Helps when one **port** is throttled, not when UDP is |
| `mimic: {enabled: true}` on **both** ends | UDP is rewritten to look like TCP with eBPF. Linux only, needs root and the separate [mimic](https://github.com/hack3ric/mimic) program. Cannot be combined with port hopping. A server with mimic does not answer clients without it. Worth a test when UDP is cut after 3 packets |

UDP socket buffers on both hosts: `sysctl -w net.core.rmem_max=16777216 net.core.wmem_max=16777216`, then write them to `/etc/sysctl.d/`.

## 5. TUIC

Exit, `/etc/tuic/server.toml`:

```toml
server = "[::]:8443"
log_level = "info"

[users]
"REPLACE-WITH-UUID" = "REPLACE_WITH_PASSWORD"

[tls]
certificate = "/etc/tuic/cert.pem"
private_key = "/etc/tuic/key.pem"
alpn = ["h3"]

[security]
drop_loopback = false            # default true would block 127.0.0.1:21001
```

Relay, `/etc/tuic/de.toml`:

```toml
[relay]
server = "tun.example.com:8443"
ip = "198.51.100.20"
uuid = "REPLACE-WITH-UUID"
password = "REPLACE_WITH_PASSWORD"
certificates = ["/etc/tuic/cert.pem"]
congestion_control = "bbr"
udp_relay_mode = "native"
alpn = ["h3"]

[local]
server = "127.0.0.1:1080"

[[local.tcp_forward]]
listen = "0.0.0.0:21001"
remote = "127.0.0.1:21001"

[[local.udp_forward]]
listen = "0.0.0.0:25001"
remote = "127.0.0.1:51820"
timeout = "60s"
```

Files are `tuic-server-x86_64-linux-musl` and `tuic-client-x86_64-linux-musl` on the release page. Run them with `-c FILE` in the unit form above. Keep 0-RTT off: early data can be
replayed. With `drop_loopback = false` a holder of the password can reach every local port of the exit, so firewall or bind local admin ports elsewhere. Your build may also
place TLS keys under other names: run the server once in the foreground and read the error.

## 6. Verify

```bash
journalctl -u hysteria-de -n 20 --no-pager           # "connected to server"
for i in $(seq 20); do curl -sk -m 8 -o /dev/null -w '%{http_code}\n' --resolve www.example.com:21001:203.0.113.10 https://www.example.com:21001/; done | sort | uniq -c
```

Then hold a 5-minute download through it. UDP blocks often start after seconds or minutes, not at the handshake. Check again at peak and after 24 hours.

## 7. Troubleshooting

| Symptom | Likely cause | Check | Fix |
|---|---|---|---|
| Timeout on connect | wrong obfs password looks the same as a dead server; or UDP filtered | `tcpdump -ni any udp port 8443` on the exit | packets arrive: passwords. None: other carrier |
| Connects, dies after seconds | per-flow allowance or port throttle | 50-packet test; port hopping | mimic, or a TCP carrier |
| Forward refused | ACL, or TUIC `drop_loopback` | server log | allow that one port |
| Loss on the whole relay rises | Brutal rate above the path | `bandwidth` | lower it, or remove it |
| One core full | userspace QUIC | `top -H` | kernel tunnel if it passes |
| Server up after install, client refused | certificate pin changed | fingerprint | update `pinSHA256` |

## 8. Upgrade and rollback

Read the changelog, upgrade the server, then the client. Keep `hysteria.prev`. A restart drops all streams of this carrier. Rollback: old binary and config on both ends,
`systemctl restart`, or stop the client unit on the relay and start the previous forwarder on the same ports.
