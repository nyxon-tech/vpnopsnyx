# Client apps: support index

What customers run on their phones and computers, and what an agent needs to support them.
Repo and store data checked 2026-12-16 (GitHub API, Apple lookup API for the US store). Google Play pages could not be opened from the test network, so a Play entry means "linked by the project itself". Anything else is **(verify)**.

| File | Use it for |
|---|---|
| [support-playbook.md](support-playbook.md) | Customer sentence to cause, with ready replies in Persian and English |
| [support-playbook-ru.md](support-playbook-ru.md) | The same for customers in Russia, replies in Russian |
| [support-playbook-zh.md](support-playbook-zh.md) | The same for customers in China, replies in Chinese |
| [subscriptions.md](subscriptions.md) | How subscription links work, headers, formats, deep links, testing with curl, HWID |
| [happ.md](happ.md) | Happ |
| [hiddify-app.md](hiddify-app.md) | Hiddify app |
| [v2ray-family.md](v2ray-family.md) | v2rayNG, v2rayN, NekoBox, Throne, Exclave, Streisand, V2Box, Shadowrocket |
| [singbox-clash.md](singbox-clash.md) | sing-box official apps, Karing, Clash Verge Rev, FlClash, Clash Meta for Android |
| [wireguard-openvpn-apps.md](wireguard-openvpn-apps.md) | WireGuard, AmneziaWG, Amnezia VPN, WG Tunnel, OpenVPN, Outline, SSH injector apps |

## What to recommend

| Customer | First app | Second app |
|---|---|---|
| Android, normal user | v2rayNG or Happ | Hiddify |
| iPhone | Happ (if the store of their country has it) | Streisand, V2Box, Hiddify, Karing |
| Windows | v2rayN | Happ, Hiddify, Throne |
| macOS | Happ, Hiddify | v2rayN, Streisand |
| Linux | v2rayN, Throne | Hiddify |
| Android TV, Apple TV | Happ | sing-box |
| WireGuard file | WireGuard official, WG Tunnel | AmneziaWG if the file has `Jc` or `S1` |
| Subscription returns Clash YAML only | Clash Verge Rev, FlClash | Karing |

Support two apps per system, not ten. Put both in your welcome message.

## Matrix: proxy apps

"Sub formats": L = list of links (plain or Base64), C = Clash YAML, S = sing-box JSON, X = Xray JSON.

| App | Platforms | Core | Sub formats | Deep link | TUN / VPN mode | Source | State (last push or store date) |
|---|---|---|---|---|---|---|---|
| Happ | iOS, Android, Windows, macOS, Linux, TVs | Xray | L, X | `happ://` | Yes | Closed. Releases at Happ-proxy/happ-android, happ-desktop | Android 4.13.0 (2026-11-27), desktop 4.8.17 (2026-12-04), iOS 6.6.0 (2026-12-14) |
| Hiddify | Android, iOS, Windows, macOS, Linux | sing-box fork | L, C, S | `hiddify://` | Yes | [hiddify/hiddify-app](https://github.com/hiddify/hiddify-app) | Stable 5.9.15 (2026-11-19), push 2026-12-16 |
| v2rayNG | Android 7+ | Xray | L, X | `v2rayng://` | Yes | [2dust/v2rayNG](https://github.com/2dust/v2rayNG), GPL-3.0 | 2.3.15 (2026-11-01), push 2026-12-16 |
| v2rayN | Windows, Linux, macOS | Xray, sing-box, others | L, X | None confirmed | Yes | [2dust/v2rayN](https://github.com/2dust/v2rayN), GPL-3.0 | 7.25.6 (2026-10-11), push 2026-12-16 |
| NekoBox for Android | Android | sing-box | L, C | `sn://` (verify) | Yes | [MatsuriDayo/NekoBoxForAndroid](https://github.com/MatsuriDayo/NekoBoxForAndroid) | **Archived**, last 1.4.2 (2026-02-09) |
| NekoRay | Windows, Linux | sing-box, Xray | L | None | Yes | MatsuriDayo/nekoray | **Archived**, last 4.0.1 (2024-12-12) |
| Throne | Windows, Linux, macOS | sing-box, Xray | L, C, S (verify) | `throne://` | Yes | [throneproj/Throne](https://github.com/throneproj/Throne), GPL-3.0 | 1.4.6 (2026-12-02). Successor of NekoRay |
| Exclave | Android 5+ | Xray/v2ray based, plugins | L, C (verify) | `exclave://` | Yes | [ExclaveNetwork/Exclave](https://github.com/ExclaveNetwork/Exclave), GPL-3.0 | 0.17.85 (2026-12-15) |
| Streisand | iOS 15+, macOS | Xray (verify) | L, X | `streisand://` | Yes | Closed | 1.7.1 (2026-11-11) |
| V2Box | iOS, macOS, Android (verify) | Xray (verify) | L | `v2box://` | Yes | Closed | 10.2.1 (2026-11-30) |
| Shadowrocket | iOS 13+ | Own | L, C | `shadowrocket://` | Yes | Closed, paid ($2.99) | 2.2.93 (2026-10-29) |
| FoXray | iOS | Xray | L | | Yes | Repo gone | **Not in the stores checked (US, RU, TR, DE, AE).** See the warning below |
| Karing | Android, iOS 15+, Windows, macOS, Linux | sing-box | L, C, S | `karing://`, `clash://`, `sing-box://` | Yes | [KaringX/karing](https://github.com/KaringX/karing), licence file: read it | 1.2.28.3100 (2026-12-13) |
| sing-box official | Android, iOS, tvOS, macOS, Windows 10+, Linux | sing-box | S | `sing-box://` | Yes | [SagerNet/sing-box](https://github.com/SagerNet/sing-box), GPL-3.0 | Core 1.14.9 (2026-12-11) |
| Clash Verge Rev | Windows, macOS, Linux | mihomo | C | `clash://`, `clash-verge://` | Yes | [clash-verge-rev/clash-verge-rev](https://github.com/clash-verge-rev/clash-verge-rev), GPL-3.0 | 2.6.0 (2026-12-15) |
| FlClash | Android, Windows, macOS, Linux | mihomo | C | `clash://`, `clashmeta://`, `flclash://` | Yes | [concord-net/FlClash](https://github.com/concord-net/FlClash), GPL-3.0 | 0.9.6 (2026-12-15) |
| Clash Meta for Android | Android | mihomo | C | `clash://`, `clashmeta://` | Yes | [MetaCubeX/ClashMetaForAndroid](https://github.com/MetaCubeX/ClashMetaForAndroid), GPL-3.0 | 2.11.38 (2026-12-12) |

mihomo itself is at v1.19.35 (2026-12-12).

## Matrix: VPN-protocol apps

| App | Platforms | Protocol | Import | State |
|---|---|---|---|---|
| WireGuard official | All | WireGuard | `.conf`, QR | Android push 2026-06-29, Windows 2026-09-26, iOS 1.0.16 last updated 2023-02-16 |
| WG Tunnel | Android, desktop | WireGuard, AmneziaWG | `.conf`, zip, QR, `wg://` | Android 5.14.0 (2026-12-16), desktop 2.8.2 (2026-12-15) |
| AmneziaWG | Android, iOS 15+, Windows, macOS | WireGuard, AmneziaWG | `.conf`, QR | Android 3.1 (2026-08), iOS 3.1.4 |
| Amnezia VPN | Android, iOS 16+, desktop | AmneziaWG, OpenVPN, Xray, others | `vpn://` key, file | 5.1.1.10 (2026-11-19) |
| OpenVPN Connect | All | OpenVPN | `.ovpn` | iOS 3.7.4 (2026-11-02) |
| OpenVPN for Android | Android | OpenVPN | `.ovpn` | 0.7.69 (2026-10-25) |
| Outline | All | Shadowsocks | `ss://`, `ssconf://` | iOS 1.23.0 (2026-11-19) |
| strongSwan | Android | IKEv2 | `.sswan` | Maintained by the strongSwan project |
| NPV Tunnel | Android, iOS | SSH, V2Ray kinds | App's own locked file | iOS 57.2 (2026-10-02) |
| HTTP Injector | Android, iOS | SSH, others | App's own locked file | iOS 3.0.6 (2026-01-02) |

## Store availability

- **Iran:** there is no Iranian App Store region. Customers use a foreign Apple ID. Google Play pages of VPN apps often do not open without a VPN: send the APK from the project's own GitHub release, never a channel copy.
- **Russia:** Apple removed v2RayTun, Streisand, V2Box and Happ from the Russian store in March 2026, and INCY in October 2026 (press reports). Installed copies keep working but get no updates. On 2026-12-16 the Apple lookup showed Happ, Streisand, V2Box, Hiddify, AmneziaVPN and INCY missing there; Karing, Clash Mi, Shadowrocket and AmneziaWG were present. Happ publishes a separate "Happ Lite" for that store.
- An app can disappear from one country only. Ask which country the Apple ID belongs to.

## Warnings

- **Copycat apps.** A store app named "Foxray VPN: Fast & Secure" comes from an unrelated seller. "v2ray", "Hiddify" and "Happ" copies exist too. Check the developer name against the project's own site.
- **Config decoders and converters on the web** receive the customer's key. Never send a link there.
- **Archived apps** (NekoBox for Android, NekoRay) still start, but their cores age. New REALITY servers already refuse some old clients: see [../direct/vless-reality.md](../direct/vless-reality.md#10-troubleshooting).
- **Old sing-box JSON** breaks in new apps: see [singbox-clash.md](singbox-clash.md).
