# WireGuard, AmneziaWG, OpenVPN, Outline and SSH apps

Checked 2026-12-16. Server side: [../direct/wireguard-amneziawg.md](../direct/wireguard-amneziawg.md), [../direct/openvpn-l2tp-ikev2-sstp.md](../direct/openvpn-l2tp-ikev2-sstp.md), [../direct/ssh-socks.md](../direct/ssh-socks.md).

## 1. WireGuard apps

| App | Systems | AmneziaWG files | State | Source |
|---|---|---|---|---|
| WireGuard | Android, iOS, macOS, Windows, Linux | No | Maintained slowly. iOS 1.0.16 is from 2023-02-16 | https://www.wireguard.com/install/ |
| WG Tunnel | Android, desktop | Yes | Very active: 5.14.0 (2026-12-16) | https://github.com/wgtunnel/android, MIT |
| AmneziaWG | Android, iOS 15+, Windows, macOS | Yes, only this and WireGuard | Active | https://github.com/amnezia-vpn |
| Amnezia VPN | Android, iOS 16+, Windows, macOS, Linux | Yes, plus other protocols | Active: 5.1.1.10 (2026-11-19) | https://github.com/amnezia-vpn/amnezia-client, GPL-3.0 |

App Store ids: WireGuard 1441195209, AmneziaWG 6478942365, AmneziaVPN 1600529900, DefaultVPN (a second app of the Amnezia project, verify) 6744725017.

### Which app for which file

Open the file in an editor, without sharing it:

```bash
grep -ciE '^(Jc|Jmin|S1|H1|I1|HeaderProtectionKey) *=' user-1.conf
```

`0`: plain WireGuard, any app. More than 0: an AmneziaWG app. The official WireGuard app stops with an error such as "Invalid key" on `Jc` (wording varies).

| File contains | Minimum |
|---|---|
| `Jc Jmin Jmax S1 S2 H1..H4` | Any AmneziaWG app |
| `I1..I5` | App with 1.5 support |
| `S3 S4`, ranges in `H1..H4` | 2.0 support |
| `HeaderProtectionKey`, `RandomTrailers` | 3.x support |

### Customer rules

- One file per device. The same file on two devices makes both drop in turns.
- Files do not update themselves. A new server address needs a new file, unless `Endpoint` is a hostname. WireGuard resolves that name when the tunnel starts: turn it off and on after a DNS change.
- WireGuard shows "active" even when the server is dead. Look at "latest handshake": missing or older than three minutes means no connection.

## 2. OpenVPN apps

| App | Systems | State |
|---|---|---|
| OpenVPN Connect | Android, iOS, Windows, macOS | iOS 3.7.4 (2026-11-02). Uses OpenVPN 3 |
| OpenVPN for Android | Android | 0.7.69 (2026-10-25), Google Play and F-Droid `de.blinkt.openvpn`. More options and better logs |
| OpenVPN GUI | Windows | Part of the community installer, OpenVPN 2.7.10 |
| Tunnelblick | macOS | (verify) |
| Passepartout | iOS, macOS | 3.12.11, also WireGuard |

- Import the `.ovpn` file through the system's share menu. Telegram on iOS: save to Files first.
- The file should carry certificates inline. Separate `.crt` and `.key` files confuse customers.
- OpenVPN Connect refuses some old options (weak ciphers, compression). OpenVPN for Android is more tolerant.

| Log line | Meaning |
|---|---|
| `TLS key negotiation failed to occur within 60 seconds` | Port closed or filtered |
| `AUTH_FAILED` | User, password or certificate revoked |
| `VERIFY ERROR ... certificate has expired` | Server or CA expired, or phone clock wrong |
| `Cannot resolve host address` | DNS, or the domain is filtered |

## 3. IKEv2 and AnyConnect apps

| Need | App |
|---|---|
| IKEv2 on Android | strongSwan VPN Client, `.sswan` file |
| IKEv2 on iOS, macOS, Windows | Built in, `.mobileconfig` or manual |
| ocserv | Cisco Secure Client, OpenConnect |

In Cisco Secure Client turn "Block Untrusted Servers" off only for a self-signed test server. With camouflage the address includes `/?secret`.

## 4. Outline

Outline (OutlineFoundation/outline-apps, Apache-2.0, iOS 1.23.0 from 2026-11-19) speaks Shadowsocks. Keys look like `ss://...` or `ssconf://...` (a dynamic key read from a web address). Shadowsocks directly from Iran is short-lived: see [why](../direct/trojan-vmess-shadowsocks.md#why-plain-shadowsocks-dies). Outline has no routing rules.

## 5. NPV Tunnel, HTTP Injector and similar

| App | iOS version | Config |
|---|---|---|
| Npv Tunnel (id 1629465476) | 57.2 (2026-10-02) | Locked file made in the app, V2Ray links, SSH |
| HTTP Injector (id 1659992827) | 3.0.6 (2026-01-02) | Locked `.ehi` file |

- Closed source. Configs come as locked files, so you cannot read a customer's settings: ask who made the file.
- For SSH accounts give: host, port, user, password, udpgw port. SNI and payload only if your own server uses TLS or WebSocket.
- "Free internet" payloads are tricks on carrier billing. Do not support them.
- Anyone on Telegram can spread a locked file with a hostile server inside. Deliver files only from your own bot.

## 6. Troubleshooting

| Symptom | Likely cause | Fix |
|---|---|---|
| WireGuard on, no site opens | No handshake | Server side, then AmneziaWG or a TCP method |
| Handshake fine, sites half load | MTU | MTU 1280 in the file |
| File refused | AmneziaWG keys in a WireGuard app, or a newer format | Table in section 1 |
| Works until the phone sleeps | Battery saver | Exclude the app, keepalive 25 |
| Works on Wi-Fi, not on mobile | Carrier limits UDP | TCP method |
| OpenVPN connects, Telegram only | DNS not pushed | `dhcp-option DNS` in the server config |
| Two phones, one works at a time | Same file | Second file |
| iOS: VPN switch jumps back to off | Server unreachable, or another VPN profile | Delete old profiles, test on another network |
