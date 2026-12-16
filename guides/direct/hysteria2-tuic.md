# Hysteria 2 and TUIC (QUIC)

**Source:** https://github.com/HyNetworks/hysteria (formerly apernet/hysteria), docs at https://v2.hysteria.network, and https://github.com/Itsusinn/tuic
**Trust:** Hysteria `official`. Itsusinn/tuic `community`, describes itself as the successor of the official TUIC. tuic-protocol/tuic is **unmaintained** (server 1.0.0 from 2023-06-08, last push 2025-05-15).
**Licence:** Hysteria MIT, Itsusinn/tuic GPL-3.0.
**Upstream activity:** Hysteria app/v2.14.1 (2026-12-16), Itsusinn/tuic v2.4.0 (2026-12-16), sing-box v1.14.9 (2026-12-11). Checked 2026-12-16.
**One line:** proxies over QUIC. They keep speed on lossy lines, and die where UDP is limited.

- **Choose it** when UDP passes for long flows and the path loses packets.
- **Do not choose it** as the only method for a customer in Iran. QUIC and long UDP flows are a common target. Always ship a TCP method next to it.
- Test first with section 1. Ten seconds of testing saves a day.

## 1. Does UDP survive on this path?

A single echo proves nothing. Some networks pass the first packets of a flow and drop the rest. Send at least 20 packets in **one** flow.

```bash
# server abroad
tcpdump -ni any 'udp port 40000' -c 40 &
nc -u -l -p 40000 > /dev/null

# host inside the country, one flow, 30 packets
for i in $(seq 1 30); do echo "pkt $i"; sleep 0.3; done | nc -u -w 2 203.0.113.10 40000
```

Count the arrivals: 30 of 30 is good, 2 to 5 means a per-flow limit. Details: [../../references/iran-filtering.md](../../references/iran-filtering.md). Stop tcpdump when done.

## 2. Hysteria 2 facts

| Item | Value |
|---|---|
| Binary | `/usr/local/bin/hysteria` |
| Config | `/etc/hysteria/config.yaml` |
| Service | `hysteria-server.service` |
| Port | UDP 443 by default |
| Logs | `journalctl -u hysteria-server -n 100 --no-pager` |
| Also implemented in | sing-box, mihomo, Xray (`protocol: hysteria`, version 2) |

## 3. Hysteria 2 server

Install from a release, not from a pipe. Read the script first if you use it:

```bash
curl -fsSL -o hy2-install.sh https://get.hy2.sh/
less hy2-install.sh
bash hy2-install.sh --version v2.14.1
```

`/etc/hysteria/config.yaml`:

```yaml
listen: :443

tls:
  cert: /etc/hysteria/fullchain.pem
  key: /etc/hysteria/key.pem

auth:
  type: userpass
  userpass:
    user-1: REPLACE_PASSWORD

masquerade:
  type: proxy
  proxy:
    url: https://www.example.org/
    rewriteHost: true

acl:
  rules:
    - outbound: reject
      match: cidr("127.0.0.0/8") || cidr("10.0.0.0/8") || cidr("172.16.0.0/12") || cidr("192.168.0.0/16") || cidr("169.254.0.0/16") || cidr("fc00::/7")
    - outbound: reject
      match: (proto == "udp" && dst.port == 443) || (proto == "tcp" && dst.port == 25)
    - outbound: direct
```

- `acme` with `domains` and `email` replaces the `tls` block when ports 80 or 443 are reachable for validation.
- Without `masquerade`, an HTTP/3 probe gets a 404.
- The UDP 443 rule stops QUIC inside QUIC. Browsers fall back to TCP. Remove it if customers need HTTP/3.
- `acl.rules` exists since 2.14.0. Older servers use the legacy list, for example `acl: { inline: ["reject(all, udp/443)"] }`. Use one form, not both.
- Test a rule without connecting: `hysteria acl test -c /etc/hysteria/config.yaml --proto udp 203.0.113.5:443`.
- The service user must be able to read the certificate.

Kernel buffers, upstream's recommendation:

```bash
cat > /etc/sysctl.d/99-hysteria.conf <<'CONF'
net.core.rmem_max=16777216
net.core.wmem_max=16777216
CONF
sysctl --system | grep -E 'rmem_max|wmem_max'
systemctl restart hysteria-server && ss -lnup | grep ':443 '
```

Impact: a restart drops current users. Clients reconnect by themselves. Rollback: restore the previous YAML and restart.

### Bandwidth and congestion

| Setting | Effect |
|---|---|
| Client sets `bandwidth` | Uses Brutal at that fixed rate. Too high a number causes loss and bad neighbours on a shared link |
| Client sets nothing | Uses BBR (or Reno) |
| Server `bandwidth.up` / `down` | A cap per client. Only affects Brutal |
| Server `ignoreClientBandwidth: true` | Forces BBR for everyone. Good default for a shop |

Never tell a customer to type a huge number. It must be below the real line speed.

## 4. Port hopping

One UDP flow that lives long is easy to limit. Hopping changes the server port every few seconds.

On recent Linux versions the server does it itself:

```yaml
listen: :20000-50000
```

Hysteria then adds firewall redirects to the first port. It needs root or `CAP_NET_ADMIN`, and nftables or iptables. Manual form:

```bash
iptables -t nat -A PREROUTING -i eth0 -p udp --dport 20000:50000 -j REDIRECT --to-ports 443
```

- Open the whole range in the host and provider firewall.
- The range must not overlap other UDP services on the host (WireGuard, TUIC, relays). Check `ss -lnup`.
- Client: `server: example.com:20000-50000`, hop interval 30 s by default, minimum 5 s.
- Through an in-country relay the relay must forward the whole range.

## 5. Obfuscation

```yaml
obfs:
  type: salamander
  salamander:
    password: REPLACE_OBFS_PASSWORD
```

| | Plain | salamander |
|---|---|---|
| On the wire | Valid QUIC / HTTP/3 | Random bytes |
| Answers a probe as a web server | Yes | No, masquerade is useless |
| Use when | QUIC passes | QUIC is blocked but unknown UDP passes |

Both sides need the same value. A mismatch looks like a dead server, not like a password error. `gecko` is a second, experimental type.

## 6. Hysteria 2 client

```text
hysteria2://user-1:PASSWORD@vpn.example.com:443/?sni=vpn.example.com#hy2
hysteria2://user-1:PASSWORD@vpn.example.com:20000-50000/?sni=vpn.example.com&obfs=salamander&obfs-password=OBFS_PASSWORD#hy2-hop
```

- `hy2://` is the same scheme. Bandwidth is not part of the link.
- Self-signed certificate: use `pinSHA256`, not `insecure=1`.
- sing-box based apps have no separate user name: the password field must be `user:password`.
- Some apps ignore the port range and use only the first port (verify in the app).

## 7. TUIC v5

| Item | Value |
|---|---|
| Server | `tuic-server` from Itsusinn/tuic, or a sing-box inbound. sing-box is easier to keep updated |
| Auth | UUID plus password |
| Certificate | Needed |
| Congestion | `cubic` (default), `new_reno`, `bbr`. Use `bbr` on lossy paths |
| Xray | No TUIC support |

sing-box server:

```json
{
  "inbounds": [
    {
      "type": "tuic",
      "tag": "tuic-in",
      "listen": "::",
      "listen_port": 8443,
      "users": [{ "name": "user-1", "uuid": "REPLACE_UUID", "password": "REPLACE_PASSWORD" }],
      "congestion_control": "bbr",
      "zero_rtt_handshake": false,
      "tls": {
        "enabled": true,
        "server_name": "vpn.example.com",
        "alpn": ["h3"],
        "certificate_path": "/etc/sing-box/fullchain.pem",
        "key_path": "/etc/sing-box/key.pem"
      }
    }
  ],
  "outbounds": [{ "type": "direct", "tag": "direct" }]
}
```

```bash
sing-box check -c /etc/sing-box/config.json && systemctl restart sing-box
```

Keep `zero_rtt_handshake` off: 0-RTT can be replayed.

```text
tuic://UUID:PASSWORD@vpn.example.com:8443?congestion_control=bbr&alpn=h3&sni=vpn.example.com&udp_relay_mode=native#tuic
```

There is no formal link standard for TUIC. If an app rejects the link, deliver a sing-box or Clash profile.

## 8. Choose between them

| | Hysteria 2 | TUIC v5 |
|---|---|---|
| Port hopping | Built in | No |
| Obfuscation | salamander | No |
| Fixed-rate mode for bad lines | Brutal | No |
| App support | Wide: Happ, Hiddify, sing-box, Clash family, new Xray apps | Smaller: sing-box and Clash family |
| Recommendation | Default | Only when a customer app needs it |

## 9. Troubleshooting

| Symptom | Likely cause | Check | Fix |
|---|---|---|---|
| `timeout: no recent network activity` | Port closed, wrong port, obfs mismatch, UDP filtered | `tcpdump -ni any udp port 443` while the client connects | No packets: firewall or filtering. Packets but no answer: obfs |
| `authentication error, HTTP status code: 404` | Wrong user or password | Server log | Correct the link. On sing-box use `user:password` |
| `CRYPTO_ERROR 0x12a` with x509 | Certificate not trusted or wrong name | `sni` and certificate | Real certificate or pin |
| `bind: permission denied` | Port below 1024 without capability | Unit file | `setcap cap_net_bind_service=+ep /usr/local/bin/hysteria` |
| Connects, dies after some seconds | Per-flow UDP limit | Section 1 | Port hopping, else TCP |
| Very high loss, other users suffer | Brutal rate above the line speed | Client bandwidth | `ignoreClientBandwidth: true` |
| Works on Wi-Fi, not on mobile | Carrier drops UDP | Section 1 on mobile data | REALITY for that customer |
| Speed stuck at about 100 Mbit/s or CPU full | User-space QUIC on a small server | `top` while testing | Larger server, or a TCP method |
| Works until the provider blocks the host | Provider reads high UDP as an attack | Provider mail | Lower caps, ask the provider |
| Hopping works on one host, not another | nftables/iptables missing in a container | Service log | Run on a real VM, or single port |

## 10. Use from a filtered country

> Collected in Iran. The relay pattern is the same elsewhere; what gets blocked is not: [Russia](../../references/russia-filtering.md), [China](../../references/china-filtering.md).

- Through a relay: forward raw UDP. Any relay path has the same per-flow limit, so test relay to exit with section 1 as well.
- Keep one TCP method in the same subscription.
- In a national shutdown, public data shows QUIC is dropped first.
