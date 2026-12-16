# Direct methods: connect to a server abroad without an in-country relay

Use this folder when the customer device talks straight to the foreign server, or to a CDN in front of it.
When the traffic enters through an in-country relay, start at [../tunnels/README.md](../tunnels/README.md) instead.

Facts here were checked against upstream repos and docs on 2026-12-16. Anything marked **(verify)** was not confirmed upstream.
What works changes by country, week, carrier and city: see the pages for [Iran](../../references/iran-filtering.md), [Russia](../../references/russia-filtering.md) and [China](../../references/china-filtering.md). Treat every "works" below as a hypothesis and test it from the customer's own network.

## Runbooks

| File | Covers |
|---|---|
| [vless-reality.md](vless-reality.md) | VLESS + REALITY over TCP (Vision) and XHTTP, choosing a target, keys, errors |
| [xhttp-ws-grpc-cdn.md](xhttp-ws-grpc-cdn.md) | WebSocket, gRPC, HTTPUpgrade, XHTTP behind Cloudflare or another CDN, clean IPs, SSL modes |
| [trojan-vmess-shadowsocks.md](trojan-vmess-shadowsocks.md) | Trojan, VMess, Shadowsocks AEAD and SS-2022 |
| [hysteria2-tuic.md](hysteria2-tuic.md) | QUIC protocols: Hysteria 2, TUIC, port hopping, obfuscation |
| [wireguard-amneziawg.md](wireguard-amneziawg.md) | WireGuard, AmneziaWG parameters, WARP as an outbound |
| [openvpn-l2tp-ikev2-sstp.md](openvpn-l2tp-ikev2-sstp.md) | OpenVPN, L2TP/IPsec, IKEv2, SSTP, AnyConnect/ocserv |
| [ssh-socks.md](ssh-socks.md) | SSH and Dropbear user tunnels, SOCKS, udpgw |
| [serverless.md](serverless.md) | Cloudflare Workers and Pages panels, limits, terms risk |
| [censorship-tools.md](censorship-tools.md) | Fragment, ECH, domain fronting, dnstt, Psiphon, Snowflake, MTProto proxy |
| [routing-and-outbounds.md](routing-and-outbounds.md) | Split domestic traffic, geo files, WARP outbound, torrent and private-range blocks, DNS leaks |

## Decision table

The table is the general order. Country changes it:

| Customers in | Change |
|---|---|
| Iran | TCP first. UDP flows often die after a few packets. [Details](../../references/iran-filtering.md) |
| Russia | Own domain as the REALITY target, `firefox` fingerprint first. Test with a 1 MB download, not a 204 check. [Details](../../references/russia-filtering.md#8-what-to-choose-today) |
| China | One TCP and one UDP method on two networks. In October 2026 TCP to whole ranges died while UDP and IPv6 lived. Quality depends on the return route. [Details](../../references/china-filtering.md#5-choose-today) |
| Elsewhere | [Worldwide page](../../references/filtering-worldwide.md) |

| Situation | Start with | Second choice |
|---|---|---|
| Clean foreign IP, general customers | VLESS + REALITY + Vision on TCP 443 | VLESS + REALITY + XHTTP on another server |
| The server IP is blocked, you own a domain | XHTTP behind a CDN | WebSocket behind the CDN |
| The server IP is blocked, no domain | New IP, then REALITY | Serverless panel on its free subdomain, personal use only |
| Very lossy path, UDP passes | Hysteria 2 with port hopping | TUIC v5 |
| UDP dies after a few packets | Any TCP method above | Do not use WireGuard, Hysteria 2 or TUIC here |
| Whole-device VPN, UDP passes | AmneziaWG | WireGuard |
| Customer cannot install an app | IKEv2, if it survives on that carrier | L2TP only on systems that still ship it |
| Company laptop, corporate client | ocserv (AnyConnect compatible) on TCP 443 | OpenVPN on TCP 443 |
| Only Telegram is needed | MTProto proxy with FakeTLS | Any full method above |
| Only DNS still passes | dnstt | Psiphon |
| Emergency access for the operator | SSH SOCKS (`ssh -D`) | Second server with REALITY |
| Google, OpenAI or a bank rejects the server IP | WARP or another outbound on the server | Another exit location |

Keep two methods of different kinds in every subscription, for example REALITY on one IP and XHTTP behind a CDN on another. One block then removes one of them, not both.

## Comparison

"Typical death" describes field patterns, see [../../references/iran-filtering.md](../../references/iran-filtering.md). It is not a promise.

| Method | Transport | Usual port | TLS look | Carries UDP | Needs domain | CDN | Speed | Typical death in Iran |
|---|---|---|---|---|---|---|---|---|
| VLESS REALITY Vision | TCP | 443 | Real site's TLS 1.3 | Yes, inside TCP | No | No | High | IP blocked, or reset right after the handshake |
| VLESS REALITY XHTTP | TCP (H2) | 443 | Real site's TLS 1.3 | Yes, inside TCP | No | No | Good | Same as above |
| VLESS XHTTP TLS | TCP H2, or H3 | 443 | Your domain | Yes, inside | Yes | Yes | Good | Domain (SNI) blocked, CDN range slow |
| VLESS/VMess/Trojan WS TLS | TCP (H1) | 443 | Your domain | Yes, inside | Yes | Yes | Medium | Domain (SNI) blocked |
| gRPC TLS | TCP (H2) | 443 | Your domain | Yes, inside | Yes | Yes | Good | Domain blocked, CDN toggle off |
| Trojan TLS | TCP | 443 | Your domain | Yes, inside | Yes | With WS/gRPC | High | Domain or IP blocked |
| Shadowsocks | TCP and UDP | any | None, random bytes | Yes | No | No | High | Random-looking first packet, port then IP |
| Hysteria 2 | UDP (QUIC) | 443 or a range | QUIC, or noise with obfs | Native | Yes, or pinned cert | No | Highest on loss | UDP flow dropped after first packets |
| TUIC v5 | UDP (QUIC) | any | QUIC | Native | Yes, or pinned cert | No | High | Same as Hysteria 2 |
| WireGuard | UDP | 51820 | None | Native | No | No | High | Handshake recognised, flow dropped |
| AmneziaWG | UDP | any | None, shaped noise | Native | No | No | High | General UDP limits |
| OpenVPN | UDP or TCP | 1194, 443 | OpenVPN's own framing | Native | No | No | Medium | Protocol recognised |
| L2TP/IPsec, IKEv2 | UDP 500/4500 | fixed | None | Native | IKEv2: name or IP in the cert | No | Medium | Fixed ports blocked |
| SSTP, ocserv | TCP 443 | 443 | TLS | Yes | Recommended | No | Medium | IP or domain blocked |
| SSH | TCP | any | None, SSH banner | No, needs udpgw | No | No | Medium | Banner recognised, throttled, IP blocked |
| Serverless | TCP 443 | 443 | CDN's TLS | No, DNS only | Recommended | Is the CDN | Medium | Subdomain blocked, quota, account action |
| dnstt | DNS | 53, 443, 853 | DoH or DoT to a resolver | No | Yes | No | Very low | Resolver blocked |

## Public reports worth knowing (Iran)

All are limited evidence. Use them to form a test, not a conclusion.

- A FOCI 2026 paper on the June 2025 shutdown measured QUIC Initial packets being dropped for all 9,000 tested domains, still in place afterwards, while TLS censorship returned to its earlier level. Source: `corpus.lantern.io/papers/2026-anon-insights-into-iranian/`. It did not test VPN protocols.
- A single-user report (net4people/bbs issue 628, June 2026) describes resets right after a REALITY handshake, WireGuard dying within seconds, and CDN WebSocket domains blocked within about a day. One user, no controlled test.
- During the shutdowns of January 2026 and from 28 February 2026, only whitelisted destinations worked for many users. No direct method survives a full cut-off. Do not change servers because of one: check [../../references/iran-filtering.md](../../references/iran-filtering.md) first.

## "My IP got blocked" flow

Do not buy a new IP before step 4. Most "blocked IP" tickets are a dead service, an expired certificate or one carrier.

1. **Is the service alive?** On the server:

   ```bash
   ss -lntup | grep -E ':443\b'
   systemctl --failed
   journalctl -u xray -n 50 --no-pager    # or x-ui, sing-box, hysteria-server
   ```

2. **Is it reachable from outside the filtered country?** From any other foreign host:

   ```bash
   nc -vz -w 5 203.0.113.10 443
   curl -sv --max-time 10 -o /dev/null --resolve www.example.org:443:203.0.113.10 https://www.example.org/ 2>&1 | grep -E 'Connected|SSL|HTTP/'
   ```

   If this fails, it is not filtering. Fix the server, its firewall or the provider.

3. **Is it reachable from inside the country, on two carriers?** Use a relay you own, a customer on mobile data and one on fixed line. Watch arrivals at the same time:

   ```bash
   tcpdump -ni any 'tcp port 443 and host 198.51.100.7' -c 20
   ```

   | What you see | Meaning | Next |
   |---|---|---|
   | No SYN arrives | Address or port dropped on the way | Step 4 |
   | SYN arrives, no data after the handshake | Reply direction or DPI | Change SNI or transport, same IP |
   | Works on one carrier only | Carrier block | Give that carrier another method |
   | Short requests work, long ones stall | Throttling or MTU | [iran-filtering.md](../../references/iran-filtering.md) patterns |
   | UDP starts, then stops | Per-flow UDP limit | Move to TCP |

4. **Is it the port or the address?** Open a second temporary port and test it from inside. If the second port works, move the port. If SSH and ping are also dead from inside only, the address is blocked.
5. **Replace in this order**, cheapest first: other port, other SNI, CDN in front (domain methods only), second IP on the same server, new server.
6. **Keep the old address for at least a few days.** Some destination blocks expire by themselves. Re-test before you cancel it.
7. **Switch customers by DNS or subscription**, never by asking them to edit a config. Impact of a subscription change: clients use the old address until their next update. Rollback: restore the previous host entry.
8. **Find out why it died**: shared config links in public channels, one IP with hundreds of users, an unrelated SNI, a panel open on the same IP. Fix that first or the new IP dies the same way.

## Rules for every direct server

- Close the panel port to the world. A panel on the same IP is an easy fingerprint. See [../security/README.md](../security/README.md).
- Pass the [file test](../../references/iran-filtering.md) (a real download through the tunnel), not only ping or a 204 check.
- Synchronise the clock: `timedatectl` must show `System clock synchronized: yes`. VMess, SS-2022 and REALITY with `maxTimeDiff` reject wrong clocks.
- One server per customer group. A block then costs one group.
