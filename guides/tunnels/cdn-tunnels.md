# CDN Tunnels Runbook: cloudflared, WebSocket And XHTTP Through A CDN

The relay never talks to the exit's address: it talks to a CDN edge, and the CDN talks to the exit. Useful when the exit's address is blocked or must stay hidden.

| | |
|---|---|
| Sources | https://github.com/cloudflare/cloudflared (Apache-2.0, 2026.12.0 of 2026-12-03); https://developers.cloudflare.com/ (network, tunnel and CDN pages). Checked 2026-12-16 |
| Trust | `verified`, `official` for the program. `high-impact`: the account can be closed, see section 1 |
| Choose it when | the exit's address is on the national blacklist and reverse tunnels also fail, or for panels, subscriptions and management that must survive address blocks |
| Do not choose it when | DNAT, GRE or a reverse tunnel works; for bulk user traffic; for UDP services |

## 1. Limits and the terms risk, read first

| Limit | Detail |
|---|---|
| Terms | Cloudflare's self-serve agreement, section 2.2.1(j), forbids using the service for a VPN or a similar proxy service. Heavy proxy traffic can get the domain or the whole account suspended, without warning |
| Large files | The CDN service terms restrict serving video and other large files outside paid products made for it |
| Ports | Proxied HTTP: 80, 8080, 8880, 2052, 2082, 2086, 2095. HTTPS: 443, 2053, 2083, 2087, 2096, 8443. Others need Spectrum |
| Protocols | HTTP, WebSocket, gRPC (switch it on for the zone, port 443, HTTP/2 to the origin). No raw TCP or UDP |
| Idle | about 100 s without downstream data ends a request. WebSockets are also cut when the edge restarts: send a ping and reconnect |
| Visibility | the CDN ends TLS and can read everything inside. Carry only traffic that has its own end-to-end encryption |
| Edge addresses from Iran | some ranges are slow or blocked, and this changes. Test several from the relay |

So: use a **separate domain and a separate account** from the ones that hold your panels and DNS. Losing that account must not take the fleet's DNS with it. Never make it the only path of a location.

## 2. Which form

| Form | Runs on the exit | Runs on the relay | Good for |
|---|---|---|---|
| A. Proxied name, WebSocket or XHTTP | the carrier's server on 443 with a certificate | the carrier's client | a blocked exit address. The exit needs open port 443, limited to CDN ranges |
| B. cloudflared, HTTP service | `cloudflared`, no open port | the carrier's client (WebSocket or XHTTP) | an exit with no inbound port at all |
| C. cloudflared, TCP service | `cloudflared` | `cloudflared access tcp` | SSH and management. Cloudflare itself advises other products for long-lived connections |

The relay must reach the CDN edge. Test from the relay, read-only:

```bash
for p in 443 2053 2083 2087 2096 8443; do printf '%s ' $p; curl -s -m 6 -o /dev/null -w '%{http_code} %{time_connect} %{time_appconnect}\n' https://tun.example.com:$p/; done
curl -s -m 8 https://tun.example.com/cdn-cgi/trace | grep -E 'colo|loc'
```

## 3. Form A: the carrier behind a proxied name

1. DNS: `tun.example.com` A 198.51.100.20, proxied. SSL mode Full (strict). Records and helper: [cloudflare.md](../../references/cloudflare.md).
2. Exit: run the server side of [wstunnel.md](wstunnel.md), the `wss` transport of [backpack.md](backpack.md), [gost.md](gost.md), or the Xray XHTTP chain of [xray-reverse.md](xray-reverse.md#3-forward-chain-in-xray).
   Use an origin certificate for the name and a long random path.
3. Exit firewall: accept 443 only from the CDN:

```bash
curl -fsS https://www.cloudflare.com/ips-v4 -o /root/cf4.txt; wc -l /root/cf4.txt          # must be a list of ranges, not an error page
nft add table inet cfonly
nft add set inet cfonly cf4 '{ type ipv4_addr; flags interval; }'
nft add element inet cfonly cf4 "{ $(paste -sd, /root/cf4.txt) }"
nft add chain inet cfonly in '{ type filter hook input priority -5; policy accept; }'
nft add rule inet cfonly in tcp dport 443 ip saddr != @cf4 drop
```

   Impact: any user who connects straight to this exit on 443 is cut. Rollback: `nft delete table inet cfonly`.
   IPv6 is not covered by this set: add the list from `ips-v6`, or do not listen on IPv6.
4. Relay: the client dials `tun.example.com:443`. To use one good edge address, keep the name for TLS and change only the address (`--resolve` in curl, `address` in Xray with `serverName` set, `edge_ip` in BackPack).

Example with wstunnel on the relay, one public port to the exit's local Xray:

```bash
wstunnel client -L 'tcp://0.0.0.0:21001:127.0.0.1:21001' --http-upgrade-path-prefix REPLACE_PATH --websocket-ping-frequency 20s wss://tun.example.com:443
```

XHTTP notes: start with `mode: packet-up`. `stream-up` needs gRPC enabled for the zone. Users' own configs over a CDN, without a relay, are another subject: [../direct/xhttp-ws-grpc-cdn.md](../direct/xhttp-ws-grpc-cdn.md).

## 4. Form B: cloudflared on the exit

Install from the package repository, or the release file for a pinned version:

```bash
V=2026.12.0; cd "$(mktemp -d)"
curl -fsSLO https://github.com/cloudflare/cloudflared/releases/download/$V/cloudflared-linux-amd64.deb
sha256sum cloudflared-linux-amd64.deb                           # compare with the list in the release notes, then install
dpkg -i cloudflared-linux-amd64.deb; cloudflared --version
cloudflared tunnel login                                        # opens a link: the owner approves it. Writes cert.pem, a secret
cloudflared tunnel create exit-de                               # writes /root/.cloudflared/UUID.json, a secret
cloudflared tunnel route dns exit-de tun.example.com            # creates the CNAME
```

`/etc/cloudflared/config.yml`:

```yaml
tunnel: REPLACE-WITH-UUID
credentials-file: /etc/cloudflared/REPLACE-WITH-UUID.json
protocol: auto
edge-ip-version: "4"
metrics: 127.0.0.1:20241
ingress:
  - hostname: tun.example.com
    service: http://127.0.0.1:8080
  - service: http_status:404
```

```bash
cloudflared tunnel --config /etc/cloudflared/config.yml ingress validate
cloudflared --config /etc/cloudflared/config.yml service install
systemctl status cloudflared; journalctl -u cloudflared -n 30 --no-pager     # several "Registered tunnel connection" lines
```

| Fact | Value |
|---|---|
| Outbound | port 7844, UDP for `quic`, TCP for `http2`, to `region1.v2.argotunnel.com` and `region2.v2.argotunnel.com` |
| Protocol | `auto` starts with QUIC and falls back to `http2`. Set `http2` when UDP is bad |
| Local service | the carrier's server in plain WebSocket mode on 127.0.0.1:8080. TLS ends at the CDN |
| Dashboard-managed tunnel | `cloudflared tunnel run --token-file /etc/cloudflared/token`. The token is a full credential: mode 600, not in the unit's command line |
| Redundancy | run the same tunnel on two exits: both connect, and requests go to one of them |

Relay side: the same client command as in form A.

## 5. Form C: SSH through it

Add an ingress line `- hostname: ssh.example.com` with `service: ssh://127.0.0.1:22`, put an Access policy on that name, then on your machine:

```bash
cloudflared access tcp --hostname ssh.example.com --url 127.0.0.1:2222 &
ssh -p 2222 admin@127.0.0.1
```

A good out-of-band path to an exit. Set it up before you need it.

## 6. Troubleshooting

| Symptom | Likely cause | Check | Fix |
|---|---|---|---|
| 521, 522 | exit port closed, or the firewall set is old | from abroad: `curl --resolve tun.example.com:443:198.51.100.20` | refresh the ranges |
| 525, 526 | origin certificate | SSL mode, certificate name | origin certificate, Full (strict) |
| 530 with 1033 | cloudflared has no connection | its log, port 7844 | `protocol: http2`, outbound firewall |
| 403 on gRPC or XHTTP `stream-up` | gRPC is off for the zone | Network page | enable it, or `packet-up` |
| 400 on the upgrade | proxy or path wrong, WebSockets off | carrier log | path prefix, zone setting |
| Dies every ~100 s | idle stream | keepalive | ping each 20 s |
| Works from abroad, not from the relay | edge address or name blocked | another edge address, another name | `--resolve` test, then change |
| Everything gone at once | account or domain suspended | dashboard mail | second carrier. That is why you keep one |

## 7. Rollback

Stop the client on the relay, start the previous forwarder on the port. On the exit: `systemctl disable --now cloudflared; cloudflared service uninstall`, then `cloudflared tunnel delete exit-de` and remove the
DNS record. Delete `cert.pem` from hosts that no longer create tunnels.
