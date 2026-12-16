# Trojan, VMess and Shadowsocks

**Source:** https://github.com/XTLS/Xray-core, https://github.com/shadowsocks/shadowsocks-rust, https://sing-box.sagernet.org
**Trust:** `official`. **Licence:** Xray MPL-2.0, shadowsocks-rust MIT, sing-box GPL-3.0.
**Upstream activity:** Xray v26.11.9 (2026-11-09), shadowsocks-rust v1.25.0 (2026-08-26), sing-box v1.14.9 (2026-12-11). Checked 2026-12-16.
**One line:** the older protocols. Keep them for app compatibility, start new work on VLESS.

Xray prints a deprecation warning for all three because they have no forward secrecy of their own or no flow. They still work.

| Protocol | Use it when | Do not use it when |
|---|---|---|
| Trojan over TLS | You own a domain and some apps lack VLESS | The domain is blocked |
| VMess over WebSocket + TLS | Very old apps behind a CDN | New deployments |
| SS-2022 | Server to server, or a path with no DPI such as relay to exit | Straight from Iran to abroad |
| Shadowsocks AEAD | A device supports nothing else | Anything crossing the border |

## 1. Trojan

Trojan is TLS with a password inside. Wrong passwords go to a fallback web server, so a probe sees a normal site. It needs a real certificate.

```json
{
  "inbounds": [
    {
      "tag": "trojan-tls",
      "port": 443,
      "protocol": "trojan",
      "settings": {
        "clients": [{ "password": "REPLACE_PASSWORD", "email": "user-1" }],
        "fallbacks": [{ "dest": "127.0.0.1:8080" }]
      },
      "streamSettings": {
        "network": "tcp",
        "security": "tls",
        "tlsSettings": {
          "alpn": ["http/1.1"],
          "certificates": [
            { "certificateFile": "/etc/xray-cert/fullchain.pem", "keyFile": "/etc/xray-cert/key.pem" }
          ]
        }
      }
    }
  ]
}
```

- Serve a plain HTTP site on `127.0.0.1:8080`. Without it, probes get a closed connection.
- The ALPN list must match what the fallback speaks. Add `h2` only when the fallback accepts cleartext HTTP/2.
- Trojan with `flow` (old XTLS) is removed from Xray.
- Password: `openssl rand -hex 16`. Avoid `@ : / ? #`, they break links that are not encoded.

```text
trojan://PASSWORD@vpn.example.com:443?security=tls&sni=vpn.example.com&type=tcp&fp=chrome&alpn=http%2F1.1#trojan
trojan://PASSWORD@cdn.example.com:443?security=tls&sni=cdn.example.com&type=ws&host=cdn.example.com&path=%2FWS_PATH#trojan-ws
```

Verify the fallback, then the client:

```bash
curl -sI https://vpn.example.com/ | head -3
openssl s_client -connect vpn.example.com:443 -servername vpn.example.com </dev/null 2>/dev/null | openssl x509 -noout -dates -subject
```

## 2. VMess

- Needs a correct clock on both sides. The docs allow 120 seconds against real UTC. More than that fails with an authentication error that looks like a wrong UUID.
- `alterId` must be 0. Old links with 64 use removed legacy authentication.
- Server block: `"protocol": "vmess"`, `"settings": { "clients": [{ "id": "REPLACE_UUID" }] }`, with WebSocket or XHTTP as in [xhttp-ws-grpc-cdn.md](xhttp-ws-grpc-cdn.md).

The common link is Base64 of a JSON object:

```bash
printf '%s' '{"v":"2","ps":"vmess-ws","add":"cdn.example.com","port":"443","id":"REPLACE_UUID","aid":"0","scy":"auto","net":"ws","type":"none","host":"cdn.example.com","path":"/WS_PATH","tls":"tls","sni":"cdn.example.com","fp":"chrome"}' | base64 | tr -d '\n' | sed 's#^#vmess://#'
```

To read a customer's link, decode it locally. Never paste it in a web decoder: it holds the user's key.

## 3. Shadowsocks

### Why plain Shadowsocks dies

The first packet has no header, no TLS and looks fully random. Filters that block "unknown, high-entropy first packet" catch it without breaking the cipher. Active probing and replay were solved in SS-2022, but the look on the wire was not. So:

- Iran to abroad, direct: expect blocks of the port, then the IP.
- Relay to exit or between two foreign servers: good. It is fast and simple.
- If it must cross the border, wrap it in TLS or use another protocol.

### SS-2022 server (Xray)

```json
{
  "inbounds": [
    {
      "tag": "ss2022",
      "port": 8388,
      "protocol": "shadowsocks",
      "settings": {
        "network": "tcp,udp",
        "method": "2022-blake3-aes-128-gcm",
        "password": "REPLACE_SERVER_KEY",
        "clients": [{ "password": "REPLACE_USER_KEY", "email": "user-1" }]
      }
    }
  ]
}
```

| Method | Key command |
|---|---|
| `2022-blake3-aes-128-gcm` | `openssl rand -base64 16` |
| `2022-blake3-aes-256-gcm` | `openssl rand -base64 32` |
| `2022-blake3-chacha20-poly1305` | `openssl rand -base64 32` |

- Multi-user client password is `SERVER_KEY:USER_KEY`.
- `network` defaults to `tcp` only. Without `tcp,udp` calls and games fail.
- SS-2022 checks time. Keep both clocks correct.

### shadowsocks-rust

Install a release archive from GitHub or the distribution package. Config for `ssserver`:

```json
{
  "server": "0.0.0.0",
  "server_port": 8388,
  "method": "2022-blake3-aes-128-gcm",
  "password": "REPLACE_SERVER_KEY",
  "mode": "tcp_and_udp"
}
```

```bash
ssservice genkey -m 2022-blake3-aes-128-gcm
ssserver -c /etc/shadowsocks-rust/config.json
```

Link (SIP002). AEAD user info may be Base64url, SS-2022 user info must be percent-encoded and not Base64:

```text
ss://BASE64URL(method:password)@203.0.113.10:8388#ss
ss://2022-blake3-aes-128-gcm:PERCENT_ENCODED_KEY@203.0.113.10:8388#ss2022
```

## 4. Troubleshooting

| Symptom | Likely cause | Check | Fix |
|---|---|---|---|
| Trojan: TLS error in the app | Certificate expired or wrong name | `openssl s_client` above | Renew, then restart the core |
| Trojan: connects, browser shows your fallback site | Wrong password | Compare link and panel | Export the link again |
| VMess: works for some customers only | Phone clock wrong | Ask for automatic time | Turn on automatic date and time |
| SS-2022: does not start, key length error | Wrong key size for the method | Table above | New key |
| SS-2022: one user works, others not | Missing `SERVER_KEY:` part | Client password | Use both keys |
| SS: TCP works, calls and games do not | UDP off on the server or firewall | `ss -lnup`, firewall | `tcp,udp`, open UDP |
| SS: dead from Iran after hours, alive abroad | Port or IP blocked | [README flow](README.md#my-ip-got-blocked-flow) | Move to REALITY |
| App rejects the `ss://` link | SS-2022 key with `+` `/` `=` not encoded | Look at the link | Percent-encode |
| Old config fails: `allowInsecure` removed | New Xray core | Config | Real certificate |

## 5. Use from a filtered country

> Collected in Iran. The relay pattern is the same elsewhere; what gets blocked is not: [Russia](../../references/russia-filtering.md), [China](../../references/china-filtering.md).

- Trojan and VMess over TLS live as long as the domain and IP live. Put them behind a CDN only with WebSocket, gRPC or XHTTP.
- Shadowsocks belongs on the inner leg. See [../../references/architecture.md](../../references/architecture.md).
