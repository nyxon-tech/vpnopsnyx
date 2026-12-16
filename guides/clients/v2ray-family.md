# V2Ray family: v2rayNG, v2rayN, NekoBox, Throne, Exclave, Streisand, V2Box, Shadowrocket

Checked 2026-12-16 from source (open apps) and App Store data (closed apps).

| App | Status | Use it for |
|---|---|---|
| v2rayNG | Maintained, `official` repo | Default on Android |
| v2rayN | Maintained, `official` repo | Default on Windows, also Linux and macOS |
| Throne | Maintained, `community` | Desktop users who came from NekoRay |
| Exclave | Maintained, `community` | Android 5 and 6, rare protocols |
| NekoBox for Android | **Archived**, last release 2026-02-09, `deprecated` | Move customers away |
| NekoRay | **Archived**, last release 2024-12-12, `deprecated` | Replace with Throne |
| Streisand, V2Box | Maintained, closed source, free | iPhone |
| Shadowrocket | Maintained, closed source, paid | iPhone, experienced users |
| FoXray | Not found in five stores, repos gone, `deprecated` | Do not recommend |
| v2RayTun | Removed from some stores in 2026 | Do not start new customers on it |

Link format shared by all: `vless://UUID@host:port?...#name`. Parameters are explained in [../direct/vless-reality.md](../direct/vless-reality.md#8-client-link).

## 1. v2rayNG (Android)

| Item | Value |
|---|---|
| Source | https://github.com/2dust/v2rayNG, GPL-3.0, 2.3.15 (2026-11-01) |
| Systems | Android 7 or later. Choose `arm64-v8a`, or `universal` if unsure |
| Core | Xray |
| Local port | 10808 (SOCKS and HTTP) |

**Add:** copy the link, +, import from clipboard. For a subscription: menu, Subscriptions, +, paste URL, then "Update subscriptions".

**Tests, and what they prove**

| Test | Proves |
|---|---|
| Test TCP delays (TCPing) | The port of the first hop is open. Says nothing about the tunnel |
| Test real delays | A request went through the tunnel. `-1` means it failed |
| Tap on "Connected" | The current connection reaches the internet |

**Settings that matter**

| Setting | Note |
|---|---|
| Per-app proxy | Check the mode. "Bypass mode" turns the list around |
| Routing | Presets for Iran exist. After a change reconnect |
| Update subscriptions automatically | Off by default (verify). Turn it on, or address changes never arrive |
| Allow insecure HTTP address | Per subscription. Without it plain `http://` links are refused: "Do not use an insecure HTTP subscription URL" |
| Request Headers (JSON format) | Per subscription. A place for `{"x-hwid": "..."}` if the panel needs it |
| User Agent | Per subscription. Empty means `v2rayNG/<version>` |
| Fragment | Only for TLS inbounds |

**Update trap:** the app first fetches the subscription through its own running tunnel, then directly. With a dead tunnel the first try costs up to 15 seconds. If it fails, disconnect and update again.

**Logs:** menu, Logcat, share. It can contain server addresses: ask for it privately.

## 2. v2rayN (Windows, Linux, macOS)

| Item | Value |
|---|---|
| Source | https://github.com/2dust/v2rayN, GPL-3.0, 7.25.6 (2026-10-11) |
| Core | Xray by default, also sing-box and others |
| Local port | 10808 |
| Data | `guiConfigs` folder next to the program (verify on Linux and macOS) |

- Two separate switches: **system proxy** (browsers and well-behaved programs) and **TUN** (everything, needs administrator rights). Games and Telegram Desktop often need TUN or their own proxy setting.
- After an unclean exit Windows can keep the proxy on, and "no internet without the VPN" follows. Fix: start the app and choose "clear system proxy", or Settings, Network, Proxy, off.
- Antivirus programs remove core files. Symptom: "core not found". Download again from GitHub and add an exception for the folder.
- TUN fails with another VPN adapter active. Close the other program.
- Subscription group: own User-Agent and custom request headers.

## 3. NekoBox, NekoRay, Throne

- NekoBox and NekoRay are archived by their author. They still connect to simple servers. They will not learn new REALITY or sing-box changes.
- Throne (https://github.com/throneproj/Throne, GPL-3.0, 1.4.6, 2026-12-02) continues NekoRay on the desktop. It reads `profile-title`, `announce` and support links, can send HWID, and accepts several foreign deep links.
- Android users move to v2rayNG, Exclave or Hiddify. Give them the subscription link again, there is no settings transfer.

## 4. Exclave

https://github.com/ExclaveNetwork/Exclave (GPL-3.0, 0.17.85, 2026-12-15). F-Droid package `com.github.dyhkwong.sagernet`. A successor of SagerNet with many protocols and a legacy build for Android 5. The interface is for experienced users.

## 5. iPhone apps

| App | App Store id | Price | iOS | Note |
|---|---|---|---|---|
| Happ | 6504287215 | Free | 15+ | See [happ.md](happ.md) |
| Streisand | 6450534064 | Free | 15+ | Subscription and links, Xray JSON |
| V2Box | 6446814690 | Free, ads (verify) | (verify) | Simple |
| Hiddify | 6596777532 | Free | 15.5+ | See [hiddify-app.md](hiddify-app.md) |
| Karing | 6472431552 | Free | 15+ | See [singbox-clash.md](singbox-clash.md) |
| Shadowrocket | 932747118 | $2.99 | 13+ | No trial |

Versions on 2026-12-16 (US store): Streisand 1.7.1, V2Box 10.2.1, Shadowrocket 2.2.93.

- **Availability differs per country.** Send the `apps.apple.com` link and ask for the country of the Apple ID. Open by id: `https://apps.apple.com/app/id6450534064`.
- **Only one VPN at a time.** iOS switches the old one off without a message. Check Settings, VPN.
- **Shadowrocket** has a global routing switch: "Config" follows rules, "Proxy" sends everything. Wrong rules look like a dead server. Set it to Proxy for a test.
- **XHTTP and new REALITY options** arrive in closed apps later. Keep a RAW + Vision inbound for iPhones until you have tested the app.
- A shared "company" Apple ID sold in shops can lock the phone. Tell customers to use it in the App Store only, never in iCloud.

## 6. Deep links

See the table in [subscriptions.md](subscriptions.md#4-deep-links).

## 7. Troubleshooting

| Symptom | Likely cause | Fix |
|---|---|---|
| v2rayNG: real delay `-1`, TCP delay fine | Tunnel fails behind the open port | Server side: [playbook](support-playbook.md#2-ping--1) |
| v2rayNG: all servers `-1` on mobile data only | Carrier filter | Other transport for this carrier |
| "Import subscription failed" | HTML or empty answer, or filtered domain | [subscriptions.md](subscriptions.md#5-test-a-subscription-like-an-app-without-showing-the-link) |
| Servers disappear after an update | Panel answered an empty list | User expired, or HWID rule |
| "Failed to start service" | Bad config field or old core | Update the app, import again |
| REALITY worked until the server was upgraded | Old core, missing X25519MLKEM768 | Update the app, `fp=chrome` |
| Telegram Desktop or games ignore v2rayN | System proxy mode | TUN mode |
| No internet after closing v2rayN | System proxy left on | Clear system proxy |
| Two copies of every server | Subscription imported twice | Delete one group |
