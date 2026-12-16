# Xray And sing-box Chains Between Relay And Exit

Use the proxy core itself as the carrier: no extra binary, real TLS or REALITY on the wire, one config format. Two directions:

| | Forward chain | VLESS reverse |
|---|---|---|
| Who dials | relay dials exit | exit dials relay |
| Survives an exit blacklist | no | yes |
| Survives data loss on flows from abroad | yes | no |
| Cores | Xray, sing-box | Xray only. sing-box has no native reverse: use another carrier under it |

| | |
|---|---|
| Sources | https://github.com/XTLS/Xray-core (MPL-2.0, v26.11.9 of 2026-11-09), docs https://xtls.github.io/en/; https://github.com/SagerNet/sing-box (v1.14.9 of 2026-12-11). Checked 2026-12-16 |
| Trust | `verified`, `official` |
| Choose it when | the path needs TLS that looks real, or XHTTP over a CDN, and you already run the core |
| Do not choose it when | DNAT or GRE passes: they cost almost no CPU. A chain encrypts the user's traffic a second time |

## 1. Version traps

| Xray version | Change |
|---|---|
| v25.10.15 and later | VLESS reverse exists (`reverse` inside a VLESS user and a VLESS outbound) |
| v26.5.9 and later | the old top-level `reverse` block with `bridges` and `portals` is **refused**: the config does not load. v26.4.13 still took it |
| v26.5.9 and later | `freedom` has a default safety policy. Traffic from a VLESS reverse is **blocked to every target**; traffic from VLESS, VMess, Trojan, Shadowsocks, Hysteria and WireGuard inbounds is blocked to private addresses, loopback included. Allow your port with `finalRules` |
| after v26.11.9 | the docs call that field `firewall`. v26.11.9 knows only `finalRules`, and the development branch accepts both |
| all | `tunnel` is the new name of `dokodemo-door`. Both load |

Panels ship older cores and write the old field names. Pin the core, and run this carrier as its own process with its own file, not inside the panel's config.

## 2. Keys

```bash
xray x25519; xray uuid; openssl rand -hex 8       # REALITY pair, user id, short id
xray vlessenc                                     # optional: VLESS Encryption pair, when you do not use TLS or REALITY
```

VLESS without TLS, REALITY or VLESS Encryption is plaintext: never cross the border with it.

## 3. Forward chain in Xray

Exit, `/usr/local/etc/xray/carrier.json`. A VLESS inbound that may reach one local port only:

```json
{
  "log": { "loglevel": "warning" },
  "inbounds": [{
    "listen": "0.0.0.0", "port": 8443, "protocol": "vless",
    "settings": { "decryption": "none", "clients": [{ "id": "REPLACE_UUID", "flow": "xtls-rprx-vision" }] },
    "streamSettings": {
      "network": "raw", "security": "reality",
      "realitySettings": { "target": "www.example.com:443", "serverNames": ["www.example.com"], "privateKey": "REPLACE_PRIVATE", "shortIds": ["REPLACE_SHORT"] }
    }
  }],
  "outbounds": [{
    "protocol": "freedom",
    "settings": { "finalRules": [
      { "action": "allow", "network": "tcp", "ip": ["127.0.0.1"], "port": "21001" },
      { "action": "block" }
    ] }
  }]
}
```

Relay. One `tunnel` inbound per public port:

```json
{
  "log": { "loglevel": "warning" },
  "inbounds": [{
    "listen": "0.0.0.0", "port": 21001, "protocol": "dokodemo-door", "tag": "de-in",
    "settings": { "address": "127.0.0.1", "port": 21001, "network": "tcp" }
  }],
  "outbounds": [{
    "tag": "to-de", "protocol": "vless",
    "settings": { "vnext": [{ "address": "198.51.100.20", "port": 8443, "users": [{ "id": "REPLACE_UUID", "encryption": "none", "flow": "xtls-rprx-vision" }] }] },
    "streamSettings": {
      "network": "raw", "security": "reality",
      "realitySettings": { "serverName": "www.example.com", "publicKey": "REPLACE_PUBLIC", "shortId": "REPLACE_SHORT", "fingerprint": "chrome" }
    }
  }]
}
```

`127.0.0.1` in the relay's inbound means the exit's loopback: the exit resolves it.

**XHTTP** in place of raw TCP, for a CDN or nginx in front. Replace `streamSettings` on both ends and drop `flow`:

```json
{ "network": "xhttp", "security": "tls", "tlsSettings": { "serverName": "tun.example.com" }, "xhttpSettings": { "path": "/REPLACE_PATH", "mode": "auto" } }
```

`mode: "packet-up"` passes almost every proxy. `auto` on the client means `stream-up` with TLS over HTTP/2 and `stream-one` with REALITY. Through Cloudflare, `stream-up` needs gRPC enabled for the zone; behind nginx use `grpc_pass`.
On the exit the TLS side also needs `certificates`. Limits of CDNs: [cdn-tunnels.md](cdn-tunnels.md).

## 4. VLESS reverse: the exit dials

Relay (upstream calls it the public server):

```json
{
  "inbounds": [
    {
      "listen": "0.0.0.0", "port": 8443, "protocol": "vless", "tag": "bridge-in",
      "settings": { "decryption": "none", "clients": [{ "id": "REPLACE_UUID", "flow": "xtls-rprx-vision", "reverse": { "tag": "r-out" } }] },
      "streamSettings": {
        "network": "raw", "security": "reality",
        "realitySettings": { "target": "www.example.com:443", "serverNames": ["www.example.com"], "privateKey": "REPLACE_PRIVATE", "shortIds": ["REPLACE_SHORT"] }
      }
    },
    { "listen": "0.0.0.0", "port": 21001, "protocol": "dokodemo-door", "tag": "de-in", "settings": { "address": "127.0.0.1", "port": 21001, "network": "tcp" } }
  ],
  "routing": { "rules": [{ "inboundTag": ["de-in"], "outboundTag": "r-out" }] },
  "outbounds": [{ "protocol": "blackhole", "tag": "drop" }]
}
```

The `target` must be reachable from the relay, so on an Iranian relay pick a site inside the country. Keep an explicit first outbound: with an empty list the reverse tunnel becomes the default route.

Exit:

```json
{
  "routing": { "rules": [{ "inboundTag": ["r-in"], "outboundTag": "to-local" }] },
  "outbounds": [
    { "protocol": "blackhole", "tag": "drop" },
    {
      "protocol": "freedom", "tag": "to-local",
      "settings": { "finalRules": [{ "action": "allow", "network": "tcp", "ip": ["127.0.0.1"], "port": "21001" }] }
    },
    {
      "protocol": "vless", "tag": "to-relay",
      "settings": { "address": "203.0.113.10", "port": 8443, "id": "REPLACE_UUID", "encryption": "none", "flow": "xtls-rprx-vision", "reverse": { "tag": "r-in" } },
      "streamSettings": {
        "network": "raw", "security": "reality",
        "realitySettings": { "serverName": "www.example.com", "publicKey": "REPLACE_PUBLIC", "shortId": "REPLACE_SHORT", "fingerprint": "chrome" }
      }
    }
  ]
}
```

The two `reverse.tag` names are local and need not match. Use the short outbound form (`address`, `port`, `id`): `reverse` is refused inside `vnext`. Several exits may dial with the same user; each request then goes to a
random one, so a half-dead exit fails a share of the users. Do not add Mux on top: reverse has its own.

## 5. sing-box, forward chain

Relay:

```json
{
  "log": { "level": "warn" },
  "inbounds": [{ "type": "direct", "tag": "de-in", "listen": "0.0.0.0", "listen_port": 21001, "network": "tcp", "override_address": "127.0.0.1", "override_port": 21001 }],
  "outbounds": [{
    "type": "vless", "tag": "to-de", "server": "198.51.100.20", "server_port": 8443, "uuid": "REPLACE_UUID", "flow": "xtls-rprx-vision",
    "tls": { "enabled": true, "server_name": "www.example.com", "utls": { "enabled": true, "fingerprint": "chrome" }, "reality": { "enabled": true, "public_key": "REPLACE_PUBLIC", "short_id": "REPLACE_SHORT" } }
  }],
  "route": { "final": "to-de" }
}
```

Exit: a `vless` inbound with the matching `reality` block, and a route that permits only the one local port:

```json
{
  "inbounds": [{
    "type": "vless", "tag": "in", "listen": "::", "listen_port": 8443, "users": [{ "uuid": "REPLACE_UUID", "flow": "xtls-rprx-vision" }],
    "tls": { "enabled": true, "server_name": "www.example.com", "reality": { "enabled": true, "handshake": { "server": "www.example.com", "server_port": 443 }, "private_key": "REPLACE_PRIVATE", "short_id": ["REPLACE_SHORT"] } }
  }],
  "outbounds": [{ "type": "direct", "tag": "direct" }],
  "route": { "rules": [{ "ip_cidr": ["127.0.0.1/32"], "port": [21001], "action": "route", "outbound": "direct" }, { "action": "reject" }] }
}
```

sing-box has no XHTTP transport in v1.14.9: for that use Xray on both ends. Its transports are HTTP, WebSocket, QUIC, gRPC and HTTPUpgrade.

## 6. Run, verify

```bash
xray run -test -c /usr/local/etc/xray/carrier.json        # must say: Configuration OK
sing-box check -c /etc/sing-box/carrier.json
chmod 600 /usr/local/etc/xray/carrier.json                # readable by the service user only
```

```ini
[Unit]
Description=Xray carrier
After=network-online.target
Wants=network-online.target

[Service]
ExecStart=/usr/local/bin/xray run -c /usr/local/etc/xray/carrier.json
Restart=always
RestartSec=3
LimitNOFILE=1048576

[Install]
WantedBy=multi-user.target
```

Then 20 requests from a third in-country server:
`for i in $(seq 20); do curl -sk -m 8 -o /dev/null -w '%{http_code}\n' --resolve www.example.com:21001:203.0.113.10 https://www.example.com:21001/; done | sort | uniq -c`.

## 7. Troubleshooting

| Symptom | Likely cause | Check | Fix |
|---|---|---|---|
| `legacy reverse` removed, core does not start after an update | old `bridges` and `portals` | `xray version` | section 4, or pin the old core until you can change both ends |
| Carrier connects, every request closes after 30 to 90 s without data | default safety policy of `freedom` | exit log at `info` shows the block | `finalRules` allow for that port |
| `VLESS users: please use simplified outbound's config style` | `reverse` under `vnext` | config | short form |
| REALITY invalid connection | clock, short id, key pair or server name | `timedatectl`; both configs | correct them |
| Users reach the relay itself instead of the exit | `address` resolved on the relay because the rule did not match | relay access log | routing rule, tags |
| High CPU on the relay | second encryption | `top` | DNAT or GRE, or `flow: xtls-rprx-vision` on raw TCP |
| UDP services fail | `network: "tcp"` | inbound | `"tcp,udp"`, and allow UDP in `finalRules` |

## 8. Rollback

Stop the carrier unit on the relay first, start the previous forwarder on the same ports, then stop the exit side. Open connections drop. Keep the working config files with the version of the core in the file name.
