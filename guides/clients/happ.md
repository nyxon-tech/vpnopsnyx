# Happ

**Source:** https://www.happ.su (docs under `/main`), releases at https://github.com/Happ-proxy/happ-android and https://github.com/Happ-proxy/happ-desktop
**Trust:** `official` site and repos. **Closed source**: the repos hold only releases. No licence published.
**Upstream activity:** Android 4.13.0 (2026-11-27), desktop 4.8.17 (2026-12-04), iOS 6.6.0 (2026-12-14). Checked 2026-12-16.
**One line:** an Xray client with the richest subscription control, popular with sellers.

- **Choose it** when you want name, traffic, expiry, announcement and routing to arrive with the subscription.
- **Do not choose it** for WireGuard, TUIC, Clash YAML or sing-box profiles.

## 1. Facts

| Item | Value |
|---|---|
| Systems | iOS 15+, Android 5+, Windows 10 1809+, macOS 13+ (dmg) or 15+ (App Store), Linux with glibc 2.31+, Android TV, Apple TV (tvOS 15+) |
| Old computers | Desktop 1.0.2, the last build for Windows 7 and 8 |
| Protocols | VLESS, VMess, Trojan, Shadowsocks, SOCKS5, Hysteria 2 |
| Formats | Links (plain or Base64), Xray JSON |
| Subscription timeout | 9 seconds |
| Geo files | Loyalsoldier set by default |
| Stores | Google Play and App Store. Not in the Russian App Store, which has a separate "Happ Lite" |

## 2. Import

| Way | Detail |
|---|---|
| Clipboard | Copy the link, tap +, paste |
| QR | Same link |
| Deep link | `happ://add/https://sub.example.com/PATH/TOKEN` |
| Encrypted link | `happ://crypt5/...`. Hides the link from a casual look |

Encrypted links are made through Happ's own service, so the plain subscription link goes to a third party. They stop casual copying, not a determined user. Revoke the token after a leak, do not rely on the encryption. `crypt4` and older are not recommended by the docs.

## 3. Subscription parameters

Send them as HTTP headers, or as body lines that start with `#`. General meaning: [subscriptions.md](subscriptions.md#3-response-headers).

### Work for everyone

| Parameter | Value | Note |
|---|---|---|
| `profile-title` | Text or `base64:` | 25 characters |
| `subscription-userinfo` | `upload=; download=; total=; expire=` | One line |
| `profile-update-interval` | Hours | If a run is missed, it updates at next start |
| `support-url`, `profile-web-page-url` | URL | Telegram links get a Telegram icon |
| `announce` | Text or `base64:` | 200 characters |
| `routing` | `happ://routing/...` link | Section 4 |
| `routing-enable` | `0` turns routing off | |
| `custom-tunnel-config` | JSON | Desktop only |

### Need a Provider ID

These work only when the domain is registered at happ-proxy.com and the response carries `providerid`:

| Group | Examples |
|---|---|
| Move customers | `new-url`, `new-domain`, `fallback-url` |
| Messages | `sub-info-text`, `sub-info-color`, `sub-info-button-text`, `sub-info-button-link`, `sub-expire`, `notification-subs-expire` |
| Lock settings | `hide-settings`, `subscription-always-hwid-enable` |
| Connection | `fragmentation-*`, `noises-*`, `mux-*`, `ping-type`, `per-app-proxy-*`, `exclude-routes`, `change-user-agent` |

Once a day the app then asks `check.happ-proxy.com`, sending the provider ID, a hash of your domain, the device's HWID and the system version. You depend on that service. Decide it with the owner, do not switch it on silently.

Set `fallback-url` before you need it: when the main subscription domain is blocked, it is the only way to reach installed apps.

### Panels

| Panel | Where |
|---|---|
| 3x-ui | Subscription settings have fields for title, support URL, announcement, routing and several Happ extras |
| PasarGuard | Subscription settings plus response headers per client rule |
| Marzban | Title, support URL and interval in `.env`; Xray JSON for Happ with `USE_CUSTOM_JSON_FOR_HAPP` |
| S-UI | `?format=happ` or by User-Agent |
| Remnawave | Response rules and headers in the panel |

## 4. Routing profile by link

| Link | Action |
|---|---|
| `happ://routing/add/{base64}` | Adds the profile. The first one becomes active after the geo files are downloaded |
| `happ://routing/onadd/{base64}` | Adds and activates it, even if another is active |
| `happ://routing/off` | Turns routing off |

A profile with the same name is overwritten. Example for Iran: domestic direct, the rest through the proxy.

```json
{
  "Name": "Iran-direct",
  "GlobalProxy": "true",
  "RemoteDNSType": "DoH",
  "RemoteDNSDomain": "https://cloudflare-dns.com/dns-query",
  "RemoteDNSIP": "1.1.1.1",
  "DomesticDNSType": "DoU",
  "DomesticDNSDomain": "",
  "DomesticDNSIP": "8.8.8.8",
  "Geoipurl": "https://github.com/Chocolate4U/Iran-v2ray-rules/releases/latest/download/geoip.dat",
  "Geositeurl": "https://github.com/Chocolate4U/Iran-v2ray-rules/releases/latest/download/geosite.dat",
  "DirectSites": ["geosite:ir"],
  "DirectIp": ["geoip:ir", "10.0.0.0/8", "172.16.0.0/12", "192.168.0.0/16"],
  "BlockSites": ["geosite:category-ads-all"],
  "FakeDNS": "false",
  "DomainStrategy": "IPIfNonMatch"
}
```

```bash
python3 -m json.tool iran-direct.json >/dev/null && printf 'happ://routing/onadd/%s\n' "$(base64 < iran-direct.json | tr -d '\n')"
```

- The official builder is https://routing.happ.su. Build there if a field changed.
- Geo files are downloaded on the customer's phone, from GitHub, with a limit of 3 minutes. From Iran that can fail: host the two files on your own domain.
- Geo files refresh at most once a week, even if the profile comes with every update.
- Changes apply after a reconnect.
- **Xray JSON subscriptions:** Happ passes the JSON to the core as it is. The app's own routing is not applied; only one bundled profile is allowed, and the user cannot edit it. Put the rules inside the JSON.

## 5. Device limit

- Happ sends HWID by default. The user can turn it off in settings, unless a provider forces it.
- Panel behaviour and messages: [subscriptions.md](subscriptions.md#7-device-limits-hwid).
- "Limited links" (an `installid` at happ-proxy.com) and "HWID links" are Happ's own, separate system. The first counts installs on their server, the second is checked only in the app.

## 6. Ping numbers

| Type | Measures |
|---|---|
| Via proxy GET (default), HEAD | The full path through the tunnel. The only one that proves the service works |
| TCP | Only the first hop. Good number with a dead tunnel is possible |
| ICMP | Only the address, and it needs the VPN off |

Ask for "via proxy" before you believe a good or a bad ping.

## 7. Troubleshooting

| Symptom | Likely cause | Fix |
|---|---|---|
| Subscription does not load, timeout | Slow or filtered domain, 9 s limit | Test with curl from Iran, second domain |
| URL not valid | Link cut, or space at the end | Send again as a code block or QR |
| Unknown content type | HTML page instead of the list | Panel rule for `Happ`, CDN challenge off |
| Servers named "Device limit reached" or similar | HWID rule | Reset devices in the panel |
| "The subscription administrator has restricted access" | Happ limited link is full | New limited link |
| Wrong data for import routing profile | Broken Base64 or JSON | Check with `json.tool`, no line breaks |
| Red mark on the routing profile | Geo download failed | Reachable URLs, update again while connected |
| Ping good, nothing opens | TCP ping to a relay or CDN | Use via proxy, test the exit |
| Iranian sites do not open | Routing off, or no Iran rule | Section 4, then reconnect |
| Worked until the app update, REALITY fails | Old `fp` value or old server values | `fp=chrome`, see [../direct/vless-reality.md](../direct/vless-reality.md) |
| Customer cannot find the app | Russian Apple ID or a copy app | Other region, or check the developer (Flyfrog LLC in the US store) |
