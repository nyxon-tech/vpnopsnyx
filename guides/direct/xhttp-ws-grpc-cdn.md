# XHTTP, WebSocket, gRPC and HTTPUpgrade behind a CDN

**Source:** https://github.com/XTLS/Xray-core, XHTTP guide in XTLS/Xray-core discussion 4113, docs at https://xtls.github.io
**Trust:** `official`. **Licence:** MPL-2.0.
**Upstream activity:** Xray-core v26.11.9 (2026-11-09). Cloudflare docs read 2026-12-16.
**One line:** the customer talks to the CDN, the CDN talks to your server, so the server IP is not exposed.

- **Choose it** when the server IP is blocked, or as the second method next to REALITY.
- **Do not choose it** for REALITY, WireGuard, Hysteria 2 or plain TCP: a normal CDN proxy only carries HTTP.
- **Terms risk:** Cloudflare's self-serve terms, section 2.2.1(j), forbid using the services to provide a VPN or similar proxy service. A zone or account can be closed. Never put your panel, shop and tunnel domains in the same account.
- DNS for relays is a different topic: [../../references/cloudflare.md](../../references/cloudflare.md).

## 1. Which transport

| Transport | HTTP version | CDN needs | Upstream status | Use |
|---|---|---|---|---|
| XHTTP | H2, or H3 client side | Normal proxying. gRPC toggle for `stream-up` | Recommended | First choice with new apps |
| WebSocket | HTTP/1.1 | WebSockets on | Works, deprecation warning | Old apps, sing-box and Clash apps |
| gRPC | H2 | gRPC on, port 443, SSL mode Full or stricter | Works, deprecation warning | Existing customers |
| HTTPUpgrade | HTTP/1.1 | WebSockets on | Works, deprecation warning | Lighter than WebSocket, fewer apps |
| HTTP/2 (`h2`) and QUIC transports | | | **Removed** from Xray | Move to XHTTP |

The warnings do not stop the core. They point out that `ALPN http/1.1` is a visible trait.

## 2. Facts for Cloudflare

| Item | Value |
|---|---|
| Proxied HTTPS ports | 443, 2053, 2083, 2087, 2096, 8443 |
| Proxied HTTP ports | 80, 8080, 8880, 2052, 2082, 2086, 2095 |
| gRPC | Only on 443. Disabled means the edge answers 403. Dashboard: Network, gRPC |
| WebSockets | All plans. Dashboard: Network, WebSockets. Idle connections are closed, and edge deploys cut them |
| Idle download limit | About 100 s without data. XHTTP `stream-up` sends padding every 20 to 80 s to survive |
| Address ranges | `https://www.cloudflare.com/ips-v4`, `https://www.cloudflare.com/ips-v6` |
| ECH | On by default for Free zones, see [censorship-tools.md](censorship-tools.md) |

### SSL mode

| Mode | Edge to origin | Use |
|---|---|---|
| Flexible | Plain HTTP to port 80 | No. Causes redirect loops and leaves the second half unencrypted |
| Full | TLS, certificate not checked | Temporary |
| Full (strict) | TLS, valid or Origin CA certificate | Yes |

## 3. Server: XHTTP with TLS on the origin

```json
{
  "inbounds": [
    {
      "tag": "xhttp-cdn",
      "listen": "0.0.0.0",
      "port": 443,
      "protocol": "vless",
      "settings": {
        "clients": [{ "id": "REPLACE_UUID", "email": "user-1" }],
        "decryption": "none"
      },
      "streamSettings": {
        "network": "xhttp",
        "security": "tls",
        "tlsSettings": {
          "alpn": ["h2", "http/1.1"],
          "certificates": [
            { "certificateFile": "/etc/xray-cert/fullchain.pem", "keyFile": "/etc/xray-cert/key.pem" }
          ]
        },
        "xhttpSettings": { "path": "/REPLACE_RANDOM_PATH", "mode": "auto" }
      }
    }
  ],
  "outbounds": [{ "tag": "direct", "protocol": "freedom" }]
}
```

- Usually `path` is the only XHTTP field you need. Do not set `host` on the server, and never put `host` inside `headers`.
- The `xray` user must be able to read the certificate and key.
- Test and restart as in [vless-reality.md](vless-reality.md#7-apply-and-check). Impact and rollback are the same.

### Behind Nginx on the same host

Xray listens on `127.0.0.1:10001` without TLS. Nginx holds the certificate and also serves a normal site.

```nginx
server {
    listen 443 ssl;
    http2 on;
    server_name cdn.example.com;
    ssl_certificate     /etc/letsencrypt/live/cdn.example.com/fullchain.pem;
    ssl_certificate_key /etc/letsencrypt/live/cdn.example.com/privkey.pem;

    location /REPLACE_RANDOM_PATH {
        grpc_pass grpc://127.0.0.1:10001;
        grpc_set_header Host $host;
        grpc_read_timeout 1h;
        grpc_send_timeout 1h;
        client_max_body_size 0;
        client_body_timeout 1h;
    }

    location / { root /var/www/html; }
}
```

Upstream asks for `grpc_pass` for XHTTP. With `proxy_pass` the stream modes are buffered and stall.

For WebSocket or HTTPUpgrade use this location instead:

```nginx
location /REPLACE_WS_PATH {
    proxy_pass http://127.0.0.1:10002;
    proxy_http_version 1.1;
    proxy_set_header Upgrade $http_upgrade;
    proxy_set_header Connection "upgrade";
    proxy_set_header Host $host;
    proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
    proxy_read_timeout 1h;
}
```

Apply with `nginx -t && systemctl reload nginx`. A reload keeps current connections.

## 4. Server: WebSocket and gRPC fragments

```json
{ "network": "ws", "security": "none", "wsSettings": { "path": "/REPLACE_WS_PATH", "heartbeatPeriod": 30 } }
```

```json
{ "network": "grpc", "security": "none", "grpcSettings": { "serviceName": "REPLACE_SERVICE" } }
```

- gRPC path on the wire is `/<serviceName>/Tun`, or `/TunMulti` in multi mode. Use that in an Nginx location.
- gRPC clients behind Cloudflare: upstream suggests `initial_windows_size` of 65536 or more to avoid unexpected closes.

## 5. XHTTP modes

| Mode | Upload | Use |
|---|---|---|
| `auto` | Client picks: TLS with H2 uses `stream-up`, REALITY uses `stream-one`, otherwise `packet-up` | Default |
| `packet-up` | Many small POST requests | Any CDN, most compatible |
| `stream-up` | One long request that looks like gRPC | Cloudflare with gRPC on |
| `stream-one` | Upload and download in one request | REALITY, or a proxy you control |

If XHTTP fails through a CDN: first turn gRPC on (Cloudflare), then force `mode=packet-up` on the client.

Split upload and download (`downloadSettings`) lets upload use one address and download another. Both must reach the same Xray inbound. Keep it for cases you have measured.

## 6. Cloudflare setup order

1. Issue the origin certificate first (Cloudflare Origin CA, or Let's Encrypt with DNS validation).
2. Create `cdn.example.com` as a **DNS-only** A record and test the method without the CDN.
3. Turn the record to **Proxied**. SSL mode: Full (strict). Network: WebSockets on, gRPC on.
4. Exclude the path from every challenge, Bot Fight Mode, cache rule and redirect rule. A challenge page breaks the tunnel.
5. Test again through the CDN.
6. Lock the origin: only Cloudflare ranges may reach its 443.

Origin lock (nftables). Keep SSH open in another rule and keep a second session open:

```bash
curl -fsS https://www.cloudflare.com/ips-v4 -o /root/cf4.txt && wc -l /root/cf4.txt
nft add table inet cdnlock
nft add set inet cdnlock cf4 '{ type ipv4_addr; flags interval; }'
nft add element inet cdnlock cf4 "{ $(paste -sd, /root/cf4.txt) }"
nft add chain inet cdnlock in '{ type filter hook input priority -10; policy accept; }'
nft add rule inet cdnlock in tcp dport 443 ip saddr != @cf4 counter drop
```

Impact: every direct method on port 443 of this server stops, including REALITY. Rollback: `nft delete table inet cdnlock`. Rules are not saved over a reboot until you persist them. The rule covers IPv4 only; close 443 on IPv6 or add `ips-v6`.

An origin that was ever public under the same name stays in DNS history. Move to a new IP when you hide it.

## 7. Client links

```text
vless://UUID@cdn.example.com:443?type=xhttp&encryption=none&security=tls&sni=cdn.example.com&host=cdn.example.com&path=%2FRANDOM_PATH&mode=auto&fp=chrome&alpn=h2#cdn-xhttp
vless://UUID@cdn.example.com:443?type=ws&encryption=none&security=tls&sni=cdn.example.com&host=cdn.example.com&path=%2FWS_PATH&fp=chrome#cdn-ws
vless://UUID@cdn.example.com:443?type=grpc&encryption=none&security=tls&sni=cdn.example.com&serviceName=SERVICE&mode=gun&fp=chrome#cdn-grpc
```

- The share-link standard has no "allow insecure" parameter, and Xray removed the option. A self-signed certificate needs `pcs` (pinned SHA-256), from `xray tls hash --cert fullchain.pem`.
- `alpn=h3` alone makes XHTTP use QUIC to the CDN. Only if UDP 443 passes.

## 8. Clean IP selection

Only the address changes. `sni` and `host` keep your domain.

```text
address = 198.51.100.20 (a CDN edge IP that works on this carrier)
sni     = cdn.example.com
host    = cdn.example.com
```

Quick test of one edge address, from the customer's network:

```bash
curl -s -o /dev/null --max-time 10 --resolve cdn.example.com:443:198.51.100.20 \
  -w 'code=%{http_code} connect=%{time_connect} tls=%{time_appconnect}\n' https://cdn.example.com/
```

Scanners: [XIU2/CloudflareSpeedTest](https://github.com/XIU2/CloudflareSpeedTest) (GPL-3.0, v2.3.5, 2026-04-29, `third-party`) and [MortezaBashsiz/CFScanner](https://github.com/MortezaBashsiz/CFScanner) (last push 2026-08-11, `third-party`). Older ones such as vfarid/cf-ip-scanner have had no push since 2024: unmaintained.

Rules:
- Run the scan **with the VPN off and on the customer's carrier**. A result from your server or another carrier is worthless.
- A clean IP is temporary. Give the customer two or three, or publish a hostname whose A record you can change.
- A clean IP does not help when the **domain** is blocked. If every edge IP resets with your SNI and works with another site's SNI, change the domain.
- Proxied names can resolve in Iran to addresses that are slow: see [cloudflare.md](../../references/cloudflare.md#7-dead-relays-lockouts-delegated-names-and-proxied-names).

## 9. Other CDNs

| Check before you buy | Why |
|---|---|
| WebSocket or streaming allowed | Many plans buffer or cut long requests |
| Request body size and timeout | XHTTP `packet-up` posts up to about 1 MB at a time |
| gRPC or H2 to origin | Without it use `packet-up` |
| Price per GB | A VPN is mostly download |
| Terms | Most forbid proxies |

In-country CDNs see the customer's traffic pattern and answer to local law. Treat them as a relay, not as protection.

## 10. Troubleshooting

| Symptom | Likely cause | Check | Fix |
|---|---|---|---|
| 403 on gRPC | gRPC toggle off, or a WAF rule | Dashboard, Network and Security events | Turn on, add a skip rule for the path |
| 520, 521, 522 | Origin down, wrong port, firewall | `curl --resolve` straight to the origin | Open 443 for the CDN ranges |
| 525 or 526 | Origin TLS fails or certificate invalid | `openssl s_client -connect ORIGIN:443 -servername cdn.example.com` | New certificate, Full (strict) |
| Redirect loop | SSL mode Flexible | Dashboard | Full (strict) |
| 404 from Nginx or Xray | Path mismatch, trailing slash | Compare link path and config | Same exact path |
| 400 on XHTTP | Padding or method changed by a proxy in between, or an old client | Xray log at `info` shows HTTP version and mode | `packet-up`, update the app |
| Works, stops after about 100 s idle | CDN idle cut | Time it | WebSocket heartbeat, XHTTP default padding |
| Upload fails, download works | Proxy buffers the body | Nginx config | `grpc_pass`, `client_max_body_size 0` |
| Works direct, not through the CDN | Challenge or bot protection | Open the path in a browser | Skip rule |
| Connection reset for this domain only, on every edge IP | SNI blocked | Same IP with another SNI | New domain |
| Slow only in the evening on one carrier | Carrier to CDN congestion | Two edge IPs, two carriers | Other edge range, or REALITY |
| `The feature "allowInsecure" has been removed` | Old config on a new core | Config | Valid certificate, or `pinnedPeerCertSha256` |
| Speed test shows less than Vision | One multiplexed connection | `xmux.maxConcurrency` | Normal. Set `maxConcurrency` to 1 only for a test |

## 11. Verify

```bash
curl -sI --max-time 10 https://cdn.example.com/ | head -8        # expect the CDN's server header
curl -s -o /dev/null -w '%{http_code}\n' https://cdn.example.com/REPLACE_RANDOM_PATH
xray tls ping cdn.example.com
```

A path probe normally returns 400 or 404 from Xray. That is fine: it proves edge to origin. Then pass a 20 MB download through a real client on the customer's carrier.
