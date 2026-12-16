# Routing and outbounds: split traffic, geo files, WARP, blocks, DNS

**Source:** Xray docs (https://xtls.github.io), sing-box docs (https://sing-box.sagernet.org), XTLS/Xray-rules-dat, Chocolate4U/Iran-v2ray-rules and Iran-sing-box-rules, Loyalsoldier/v2ray-rules-dat.
**Trust:** Xray, sing-box and Xray-rules-dat `official`. Iran rule sets and Loyalsoldier `community`.
**Checked:** 2026-12-16 against Xray v26.11.9 and sing-box v1.14.9.

Two places can route, and they do different jobs:

| Where | Decides | Typical rules |
|---|---|---|
| Client app | What enters the tunnel at all | Iranian sites direct, LAN direct |
| Exit server | What leaves the server, and from which address | Block private ranges, torrent, spam ports. Google or OpenAI through WARP |

## 1. Geo files

| File set | Categories to know | Update | Note |
|---|---|---|---|
| Bundled with Xray (from XTLS/Xray-rules-dat: `geoip-lite`, `geosite` standard) | `geoip:ir`, `geoip:private`, `geoip:google`, `geoip:telegram`, `geoip:cloudflare`, `geosite:category-ir`, `geosite:google`, `geosite:openai` | Daily upstream | The lite GeoIP has country sets for cn, ru and ir only |
| Chocolate4U/Iran-v2ray-rules | `geosite:ir`, `geoip:ir`, `geoip:arvancloud`, `geosite:malware`, `geosite:phishing`, `geosite:category-ads-all` | Daily | Also `-lite` and `security` files |
| Loyalsoldier/v2ray-rules-dat | Wide, China-oriented | Daily | Default in Happ and Hysteria 2 |
| runetfreedom/russia-v2ray-rules-dat | Russian sites direct, blocked sites through the proxy | Daily | Names and examples: [russia-entry-relays.md](../tunnels/russia-entry-relays.md) |

Traps:
- `geosite:ir` exists only in the Chocolate4U set. In the v2fly based sets the name is `geosite:category-ir`. A wrong category stops Xray at start: `failed to load code ... from geosite.dat`.
- The official Xray installer changed its data source on 2026-10-18 from Loyalsoldier to XTLS/Xray-rules-dat. A config with `geoip:de` or `geosite:gfw` can fail to start after an upgrade. Run its `update-geodata` action for the full GeoIP, or load the old file as `ext:geosite-loyalsoldier.dat:gfw`.
- Panels keep their own copies. 3x-ui: `/usr/local/x-ui/bin/`. Node containers: inside the container or its volume.

Find and update safely on a server with the official installer layout:

```bash
ls -l /usr/local/share/xray/
cd /usr/local/share/xray && cp -a geoip.dat geoip.dat.bak && cp -a geosite.dat geosite.dat.bak
curl -fL -o geosite-ir.dat https://raw.githubusercontent.com/Chocolate4U/Iran-v2ray-rules/release/geosite.dat
curl -fL -o geoip-ir.dat   https://raw.githubusercontent.com/Chocolate4U/Iran-v2ray-rules/release/geoip.dat
chown xray:xray geosite-ir.dat geoip-ir.dat
xray run -test -config /usr/local/etc/xray/config.json
```

Then refer to them as `ext:geosite-ir.dat:ir` and `ext:geoip-ir.dat:ir`. Separate names mean a core upgrade does not overwrite them. Download from inside Iran can fail: fetch on the exit and copy.

## 2. Exit server baseline (Xray)

```json
{
  "outbounds": [
    { "tag": "direct", "protocol": "freedom" },
    { "tag": "block", "protocol": "blackhole" }
  ],
  "routing": {
    "domainStrategy": "IPIfNonMatch",
    "rules": [
      { "type": "field", "inboundTag": ["api"], "outboundTag": "api" },
      { "type": "field", "ip": ["geoip:private"], "outboundTag": "block" },
      { "type": "field", "protocol": ["bittorrent"], "outboundTag": "block" },
      { "type": "field", "network": "tcp", "port": "25,465,587", "outboundTag": "block" }
    ]
  }
}
```

- Order matters: the first match wins. No match means the **first** outbound in the list, so keep `direct` first.
- Keep the `api` rule only if the panel has that inbound. Deleting it breaks traffic accounting on panels.
- Sniffing must be on in the inbound, or `protocol` and domain rules never match. Use `"routeOnly": true` so the destination is not rewritten.
- **Private ranges.** Recent Xray blocks private and reserved destinations by default for traffic from VLESS, VMess, Trojan, Shadowsocks, Hysteria and WireGuard inbounds. If users must reach an internal service on purpose, add an explicit allow rule in the freedom outbound. The docs call the list `firewall`; the v26.11.9 source reads `finalRules`. Check your version. Keep the routing rule above as well, for older cores.
- **Torrent.** The sniffer only knows unencrypted BitTorrent. It lowers abuse mails, it does not end them. Add per-user limits and block the customer after a report.
- **Spam ports.** Blocking 25 is enough for the provider. 465 and 587 also stop normal mail apps: decide per shop.

## 3. Iranian sites

| Choice | Where | Result |
|---|---|---|
| Direct on the client | App routing | Banks and shops see the customer's Iranian address. Best |
| Block on the exit | Server rule | The exit address never touches Iranian sites. Customers without split routing see errors |
| Allow on the exit | No rule | Many Iranian sites refuse foreign addresses, and local services learn your exit address |

Client rule for Xray-based apps:

```json
{
  "routing": {
    "domainStrategy": "IPIfNonMatch",
    "rules": [
      { "type": "field", "domain": ["geosite:category-ir", "regexp:.+\\.ir$"], "outboundTag": "direct" },
      { "type": "field", "ip": ["geoip:ir", "geoip:private"], "outboundTag": "direct" }
    ]
  }
}
```

Server rule, if you choose to block: the same two matchers with `"outboundTag": "block"`.

Most phone apps have this as a switch or an importable profile: see [../clients/README.md](../clients/README.md). For Happ it can come from the subscription: [../clients/happ.md](../clients/happ.md).

Side effect: a bank app that detects any VPN interface still complains. Use per-app exclusion on Android.

## 4. sing-box form

Rules since 1.11 use actions. Old fields (`block` and `dns` outbounds, inbound `sniff`, `geoip` and `geosite` items) are removed, and old panel-made JSON fails in new apps.

```json
{
  "dns": {
    "servers": [
      { "type": "https", "tag": "remote", "server": "1.1.1.1", "detour": "proxy" },
      { "type": "local", "tag": "local" }
    ],
    "rules": [{ "rule_set": ["geosite-ir"], "action": "route", "server": "local" }],
    "final": "remote"
  },
  "inbounds": [
    { "type": "tun", "tag": "tun-in", "address": ["172.19.0.1/30", "fdfe:dcba:9876::1/126"], "auto_route": true, "strict_route": true }
  ],
  "route": {
    "default_domain_resolver": "local",
    "auto_detect_interface": true,
    "rules": [
      { "action": "sniff" },
      { "protocol": "dns", "action": "hijack-dns" },
      { "ip_is_private": true, "action": "route", "outbound": "direct" },
      { "rule_set": ["geosite-ir", "geoip-ir"], "action": "route", "outbound": "direct" },
      { "protocol": "bittorrent", "action": "reject" }
    ],
    "rule_set": [
      {
        "type": "remote", "tag": "geosite-ir", "format": "binary",
        "url": "https://raw.githubusercontent.com/Chocolate4U/Iran-sing-box-rules/rule-set/geosite-ir.srs"
      },
      {
        "type": "remote", "tag": "geoip-ir", "format": "binary",
        "url": "https://raw.githubusercontent.com/Chocolate4U/Iran-sing-box-rules/rule-set/geoip-ir.srs"
      }
    ],
    "final": "proxy"
  },
  "experimental": { "cache_file": { "enabled": true } }
}
```

Add your own `proxy` and a `{ "type": "direct", "tag": "direct" }` outbound. Check with `sing-box check -c config.json` using the **same version** as the customer's app. Without `cache_file` every start downloads the rule sets, and a filtered GitHub then blocks the start.

## 5. Send chosen sites through WARP

Make the `warp` outbound first: [wireguard-amneziawg.md](wireguard-amneziawg.md#5-warp-as-an-outbound). Then put this rule above the general ones:

```json
{ "type": "field", "domain": ["geosite:openai", "geosite:google", "domain:example.org"], "outboundTag": "warp" }
```

- Use WARP only for sites that reject the datacentre address. Everything through WARP makes it the bottleneck.
- Google as a whole includes YouTube: that is much traffic. Start with `geosite:openai` and the single Google name that shows captchas.
- WARP addresses are shared. A site can reject them too. The stable answer is another exit location.
- Rollback: delete the rule. The outbound alone changes nothing.

Balance or fail over between outbounds with `balancers` and an `observatory`. Set `fallbackTag`, or a full failure stops the traffic.

## 6. DNS and leaks

| Leak | How it looks | Fix |
|---|---|---|
| App sends DNS outside the tunnel | Filtered names resolve to `10.10.34.x` | TUN mode with DNS hijack, or `socks5h` |
| Browser uses its own DoH directly | Split routing ignores the domain | Sniffing on, or turn secure DNS off in the browser |
| IPv6 outside the tunnel | IP test shows the home IPv6 | Route `::/0` into the tunnel, block if the exit has no IPv6 |
| WebRTC | IP test shows the local address | TUN mode, browser setting |

Exit server:

- A slow or dead resolver on the exit looks like "connected, sites do not open". Test there: `getent hosts www.example.org; resolvectl status`. Two resolvers on different networks. See [../../docs/networking-recipes.md](../../docs/networking-recipes.md).
- `"domainStrategy": "UseIPv4"` in the freedom outbound (new cores: `sockopt.domainStrategy`) is the quick fix when the exit has a broken IPv6 route.

Xray DNS for a client with split routing:

```json
{
  "dns": {
    "servers": [
      { "address": "https://1.1.1.1/dns-query", "domains": [] },
      { "address": "localhost", "domains": ["geosite:category-ir"], "skipFallback": true }
    ],
    "queryStrategy": "UseIP"
  }
}
```

## 7. Check the result

```bash
# on a client with a local SOCKS port (v2rayN: 10808)
curl -s --socks5-hostname 127.0.0.1:10808 https://www.cloudflare.com/cdn-cgi/trace | grep -E '^(ip|loc|warp)='
curl -s -o /dev/null -w '%{http_code}\n' --socks5-hostname 127.0.0.1:10808 --max-time 8 http://192.168.1.1/    # must fail
```

Which rule matched: give the rule a `ruleTag` and set the log level to `info`. Return to `warning` after the test: access logs hold customers' browsing.

## 8. Troubleshooting

| Symptom | Likely cause | Fix |
|---|---|---|
| Xray fails to start after a geo or core update | Category missing in the new file | Restore `.bak`, change the name, test with `-test` |
| Domain rules ignored | Sniffing off, or the app sends only IPs | Turn sniffing on, `IPIfNonMatch` |
| Everything goes to WARP or to block | Wrong outbound is first in the list | `direct` first |
| Iranian bank fails with the VPN on | No split routing | Client rule, or per-app exclusion |
| Users reach `127.0.0.1` services of the server | Old core, no private rule | Section 2 |
| Panel shows no traffic after editing routing | `api` rule removed | Put it back on top |
| One site shows the wrong country | Site uses its own GeoIP, or CDN DNS | Other exit, not a routing problem |
| sing-box app: `legacy ... is deprecated` or `unknown field` | Old template | New template from the panel, section 4 |
| OpenAI works in the browser, not in the app | App uses other domains | Add them from the log |
