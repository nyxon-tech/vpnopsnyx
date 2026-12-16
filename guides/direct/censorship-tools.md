# Censorship tools: fragment, ECH, fronting, dnstt, Psiphon, Snowflake, MTProto

Small tools that help when a normal method is blocked. Status checked 2026-12-16.

| Tool | Solves | Does not solve | State |
|---|---|---|---|
| TLS fragment | Block by SNI with a simple filter | IP block, filters that reassemble TCP | Works on some carriers |
| ECH | Visible SNI behind a CDN | Filter that blocks ECH or the CDN range | Needs DNS over HTTPS and a supporting app |
| Domain fronting | Visible SNI | Closed by most CDNs | Do not plan on it |
| dnstt | Only DNS works | Speed | Emergency, text only |
| Psiphon, Conduit | No server of your own | You cannot sell or tune it | Maintained |
| Tor with Snowflake | Same, with anonymity | Speed | Maintained |
| MTProto proxy | Telegram only | Everything else | Maintained |
| zapret, GoodbyeDPI, byedpi | Local DPI tricks without a server | IP blocks | Needs tuning per carrier |

## 1. Fragment

The client cuts the TLS Client Hello into pieces so a filter that reads only one packet misses the SNI.

Xray v26.11.9 form (`streamSettings.finalmask`):

```json
{
  "streamSettings": {
    "finalmask": {
      "tcp": [
        {
          "type": "fragment",
          "settings": { "packets": "tlshello", "lengths": ["100-200"], "delays": ["10-20"] }
        }
      ]
    }
  }
}
```

Older cores and most apps still use a `freedom` outbound that the proxy dials through:

```json
{
  "outbounds": [
    {
      "tag": "proxy",
      "protocol": "vless",
      "streamSettings": { "sockopt": { "dialerProxy": "fragment" } }
    },
    {
      "tag": "fragment",
      "protocol": "freedom",
      "settings": { "fragment": { "packets": "tlshello", "length": "100-200", "interval": "10-20" } }
    }
  ]
}
```

sing-box 1.12 and later: `"tls": { "fragment": true }` or `"record_fragment": true` in the outbound TLS block. Upstream says to try `record_fragment` first, because `fragment` is slow.

- Common start values: length 100-200, interval 10-20. Smaller pieces add delay and rarely help.
- It is a client setting. Nothing changes on the server.
- It does not help REALITY with a healthy SNI, and it can make the flow unusual.
- A public report from June 2026 describes a filter that reassembles TCP and ignores fragments. If fragment has no effect, stop tuning and change the domain.

## 2. ECH (Encrypted Client Hello)

The real SNI is encrypted. The wire shows only the public name of the CDN.

- Cloudflare turns ECH on by default for Free zones. Other plans can switch it.
- The client needs the ECH key from the domain's HTTPS DNS record, fetched over DoH, or pasted into the config.
- Check whether your domain publishes it:

  ```bash
  curl -s -H 'accept: application/dns-json' 'https://cloudflare-dns.com/dns-query?name=cdn.example.com&type=HTTPS'
  ```

  Look for `ech=` in the answer. Some resolvers return raw hex.
- Xray client: `tlsSettings.echConfigList`. Your own server: `xray tls ech --serverName public.example.com` gives the server key (`echServerKeys`) and the client config. In links the parameter is `ech`.
- A filter can drop every handshake that carries the CDN's public ECH name. ECH then fails as a group. Test on the customer's carrier before you promise anything.

## 3. Domain fronting

SNI shows an allowed site while the HTTP host names your service on the same CDN.

| Provider | State |
|---|---|
| Google, Amazon CloudFront | Blocked since 2018 |
| Cloudflare | Not possible across customers |
| Azure Front Door | Blocked for new resources from November 2022, for existing ones from January 2024 |
| Fastly | Announced a block for new use from February 2024 |
| Others | A 2023 measurement found many CDNs still allowing it. Contract risk, and it can vanish any day |

Do not build a product on it. The "SNI spoofing" tools on GitHub that send a fake Client Hello rely on filter bugs; treat them as `unverified`.

## 4. dnstt: tunnel over DNS

**Source:** https://www.bamsoftware.com/software/dnstt/ (mirror: net2share/dnstt, last push 2026-01-24). Public domain, `official`.

Records (the names can be anything, keep the second one short):

| Type | Name | Value |
|---|---|---|
| A | `tns.example.com` | `203.0.113.10` |
| NS | `t.example.com` | `tns.example.com` |

Server. Build with Go from the source archive, then:

```bash
./dnstt-server -gen-key -privkey-file server.key -pubkey-file server.pub
./dnstt-server -udp :5300 -privkey-file server.key t.example.com 127.0.0.1:8000
iptables -I INPUT -p udp --dport 5300 -j ACCEPT
iptables -t nat -I PREROUTING -i eth0 -p udp --dport 53 -j REDIRECT --to-ports 5300
```

Impact of the last line: any DNS server on this host stops answering outside requests. Rollback: the same command with `-D` instead of `-I`.

Client:

```bash
./dnstt-client -doh https://doh.example/dns-query -pubkey-file server.pub t.example.com 127.0.0.1:7000
curl --proxy socks5h://127.0.0.1:7000/ https://www.gstatic.com/generate_204
```

- dnstt only carries bytes. Port 8000 on the server must be a SOCKS or SSH service bound to localhost.
- Modes: `-doh`, `-dot`, and `-udp`. Plain UDP gives no cover and is for tests or for networks where only the local resolver answers.
- Keys are public-key based. The client needs `server.pub` only.
- Expect speeds for messages, not video. Some resolvers limit or block long names.
- Xray has a similar transport (`xdns` in finalmask, with mKCP). It is new: test before use.

## 5. Psiphon and Conduit

- Psiphon (Psiphon-Labs/psiphon-tunnel-core, GPL-3.0, v2.0.44, 2026-12-03): an app with its own server network. Nothing for you to host.
- Conduit (Psiphon-Inc/conduit): volunteers abroad share bandwidth as relays for Psiphon users. It carried much of Iran's traffic during the 2026 shutdowns, according to press reports.
- Useful as an answer for a customer who is fully offline: "install Psiphon until we restore your service".
- Download only from the stores or psiphon.ca. Fake APKs are common.

## 6. Tor and Snowflake

- Tor Browser, or Orbot on phones, with the Snowflake bridge. Traffic passes volunteers over WebRTC, which is UDP.
- Reports from early 2026 say it works in Iran in part, with many sessions that fail within seconds.
- Slow. Good for news and messaging. Many sites block Tor exits.
- A server abroad can help by running a Snowflake proxy. Do not run it on a VPN exit that customers use.

## 7. MTProto proxy for Telegram

| Implementation | Language | State | Note |
|---|---|---|---|
| [9seconds/mtg](https://github.com/9seconds/mtg) | Go, MIT | v2.3.0 (2026-11-03) | FakeTLS only, one secret, no sponsor channel |
| [telemt/telemt](https://github.com/telemt/telemt) | Rust | 3.5.17 (2026-11-08) | All modes, several users |
| [alexbers/mtprotoproxy](https://github.com/alexbers/mtprotoproxy) | Python, MIT | v1.1.2 (2026-03-16) | Simple, small loads |
| [TelegramMessenger/MTProxy](https://github.com/TelegramMessenger/MTProxy) | C, `official` | push 2026-11-26 | Sponsor channel, needs daily config refresh |

mtg with Docker:

```bash
docker pull nineseconds/mtg:2
docker run --rm nineseconds/mtg:2 generate-secret --hex www.example.org    # starts with ee
```

`/etc/mtg/config.toml` (mode 0600):

```toml
secret = "REPLACE_SECRET"
bind-to = "0.0.0.0:3128"
concurrency = 8192
prefer-ip = "prefer-ipv4"
tolerate-time-skewness = "5s"
```

```bash
docker run -d --name mtg --restart unless-stopped -v /etc/mtg/config.toml:/config.toml:ro -p 443:3128 nineseconds/mtg:2
docker exec mtg /mtg doctor /config.toml
docker exec mtg /mtg access /config.toml       # prints the tg:// links. Do not paste them in public
docker logs --tail 50 mtg
```

- Pick a fronting host that is related to your server's network. A famous name on an unrelated IP is easy to spot. `mtg doctor` checks whether the name resolves to your server.
- Link: `tg://proxy?server=proxy.example.com&port=443&secret=SECRET`. The same with `https://t.me/proxy?...` is blocked in Iran together with t.me.
- Only Telegram chats and media pass. Voice calls do not go through an MTProto proxy.
- Public, advertised proxies die quickly. Small groups last longer.
- "Connecting..." forever: secret cut in copy, clock wrong by more than the tolerance, port blocked, or the IP is blocked. Check `docker logs` while one client tries.

## 8. Local DPI tools (no server)

| Tool | System | State |
|---|---|---|
| [bol-van/zapret](https://github.com/bol-van/zapret) | Linux, OpenWrt, Windows | v72.13 (2026-07-21) |
| [ValdikSS/GoodbyeDPI](https://github.com/ValdikSS/GoodbyeDPI) | Windows | Release 0.2.2 from 2022, push 2026-01-19 |
| [hufrea/byedpi](https://github.com/hufrea/byedpi) | Linux, Windows, used inside Android apps | v0.17.3 |
| dovecoteescapee/ByeDPIAndroid | Android | Last push 2024-09-05: unmaintained |
| romanvht/ByeByeDPI | Android | Active fork, last push 2026-12-10 |
| bol-van/zapret, zapret2 | Linux, OpenWrt, Windows | Active, last push 2026-12-06 and 2026-12-16. Details: [russian-ecosystem.md](../panels/russian-ecosystem.md) |

They open sites that are blocked by name, and need settings per carrier. They cannot reach blocked addresses and they encrypt nothing. Do not offer them as a VPN.

## 9. Which one now?

1. Site blocked by name, its IP is reachable: fragment, then ECH.
2. Your domain is blocked, the CDN is not: new domain.
3. Your IP is blocked: CDN or new IP. See [README.md](README.md#my-ip-got-blocked-flow).
4. Only Telegram matters: MTProto proxy.
5. Nothing but DNS answers: dnstt, if it was prepared **before** the shutdown.
6. Not even DNS to foreign names: no tool helps. Wait, and tell customers so.
