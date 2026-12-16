# sing-box and Clash (mihomo) apps

Checked 2026-12-16.

| App | Systems | Source | Version |
|---|---|---|---|
| sing-box for Android (SFA) | Android 5+ | Google Play and F-Droid `io.nekohasekai.sfa`, GitHub SagerNet/sing-box | Core 1.14.9 (2026-12-11) |
| sing-box for iOS, tvOS (SFI, SFT) | iOS, Apple TV | App Store **sing-box MT**, id 6785326793 | The old "sing-box VT" must be replaced |
| sing-box for macOS (SFM) | macOS | Homebrew cask `sfm` or GitHub. Not in the Mac App Store | |
| sing-box for Desktop | Windows 10+, Linux | GitHub | New |
| Karing | All | https://github.com/KaringX/karing | 1.2.28.3100 (2026-12-13) |
| Clash Verge Rev | Windows, macOS, Linux | https://github.com/clash-verge-rev/clash-verge-rev, GPL-3.0 | 2.6.0 (2026-12-15) |
| FlClash | Android, Windows, macOS, Linux | https://github.com/concord-net/FlClash, GPL-3.0 | 0.9.6 (2026-12-15) |
| Clash Meta for Android | Android | https://github.com/MetaCubeX/ClashMetaForAndroid, GPL-3.0 | 2.11.38 (2026-12-12) |
| Clash Mi | iOS | App Store id 6744321968 | Check the store |
| Stash, Surge, Loon, Quantumult X | iOS | App Store, paid | For users who already own them |

Trust: SagerNet, MetaCubeX and the project repos above are `official`. "Clash for Windows" and the original Clash core are gone: `deprecated`, do not install copies.

## 1. sing-box official apps

- They are engines without help for beginners. The profile is a complete JSON: DNS, TUN, rules, servers. They do **not** accept a list of `vless://` links.
- Import: `sing-box://import-remote-profile?url=ENC#NAME`, or Profiles, New, Remote.
- A remote profile updates every 60 minutes by default.
- The User-Agent contains `sing-box` and the version, so a panel can choose a template by version.
- XHTTP is not part of sing-box's transports. Do not put XHTTP servers in this template.

## 2. Why old profiles break

| Core version | Removed | Message or effect |
|---|---|---|
| 1.12 | `geoip` and `geosite` databases, old TUN address fields | Profile refused |
| 1.13 | `block` and `dns` outbounds, inbound `sniff` fields, WireGuard **outbound** | Profile refused |
| 1.14 | Old DNS server format (`"address": "tls://..."`) | Profile refused |
| 1.16 (announced) | `download_detour`, inline `acme`, DNS `strategy` option | Warnings today |

Fix on the server: update the panel's sing-box template. Modern form: [../direct/routing-and-outbounds.md](../direct/routing-and-outbounds.md#4-sing-box-form). Test with the binary of the same version:

```bash
sing-box version && sing-box check -c profile.json
```

A new template can break customers with a 1.11 app. Ask them to update, or serve both by User-Agent.

## 3. Clash family

- The body must be YAML with `proxies:` or `proxy-providers:`. Clash Verge Rev refuses Base64 link lists.
- mihomo speaks VLESS with REALITY, Hysteria 2, TUIC, WireGuard and AmneziaWG options. The panel must write "Clash Meta" YAML, not the old Clash format. In old Clash format VLESS servers are missing.
- Groups decide the route. Typical fault: the `PROXY` group stands on `DIRECT`, the app says connected and nothing changes.

| Mode | Effect |
|---|---|
| Rule | By rules. Normal |
| Global | Everything through the server chosen in GLOBAL |
| Direct | Nothing through the tunnel |

| App | Detail for support |
|---|---|
| Clash Verge Rev | "System proxy" and "TUN mode" are separate. TUN needs the service installed once, with administrator rights |
| FlClash | On Android "VPN" must be on, on desktop "TUN" |
| Clash Meta for Android | Profile, New, URL. Select the profile, then start |

Import link: `clash://install-config?url=ENC&name=NAME`. If several Clash apps are installed the system opens one of them.

## 4. Karing

- Reads links, Clash YAML and sing-box JSON, so it can save a customer whose panel gives only one format.
- The user picks the User-Agent per profile. A wrong choice gives a wrong format: for a Marzban-type panel `sing-box` or `clash` works.
- HWID can be switched on per profile. Deep link parameter `hwid=true`.
- The repository's licence is not recognised by GitHub. Read it before you bundle or rebrand.

## 5. Troubleshooting

| Symptom | Likely cause | Check | Fix |
|---|---|---|---|
| sing-box: `unknown field`, `legacy ... removed` | Old template | Panel template | Section 2 |
| sing-box: `missing default_domain_resolver` or a DNS loop | Server given as a name without a resolver | `route.default_domain_resolver` | Add a local resolver |
| sing-box: start hangs | Rule sets cannot be downloaded | Log | Host the `.srs` files yourself, keep `cache_file` on |
| Clash: `proxies` missing, YAML error | Panel answered links or HTML | curl with `clash-verge/v2.6.0` | Panel rule |
| Clash: VLESS servers missing | Old Clash format | User-Agent rule | Clash Meta output |
| Connected, IP unchanged | Direct mode or group on DIRECT | Groups page | Choose a server |
| Windows: TUN does not start | Service missing, other VPN adapter | App settings | Install the service, close the other VPN |
| iPhone: stops with a big profile | Memory limit for VPN extensions | Size of rule sets | Smaller rule sets, fewer servers |
| One app works, another not, same link | Different format served | Compare both User-Agents | [subscriptions.md](subscriptions.md#6-why-it-works-in-one-app-and-not-in-another) |
