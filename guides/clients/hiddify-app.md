# Hiddify app

**Source:** https://github.com/hiddify/hiddify-app
**Trust:** `verified`, `official`. **Licence:** GPL-3.0 (read the licence file before you rebrand it).
**Upstream activity:** stable 5.9.15 (2026-11-19), changelog entry for 6.0.0 dated 2026-12-06, last push 2026-12-16 (checked 2026-12-16).
**One line:** one app for phone and desktop on a sing-box based core, with Persian interface and Iran routing built in.

- **Choose it** for customers who want one button, the same app everywhere, and automatic choice of the best server.
- **Do not choose it** when the panel requires HWID and the customer has 5.x.
- Its core is an extended sing-box fork. The project history lists XHTTP as supported, which official sing-box lacks. Test your own XHTTP inbound before you rely on it.
- It is a client. The server panel with the same name is another project: [../panels/hiddify.md](../panels/hiddify.md).

## 1. Facts

| Item | Value |
|---|---|
| Systems | Android, iOS 15.5+, Windows, macOS, Linux |
| Stores | Google Play `app.hiddify.com`, App Store "Hiddify Proxy & VPN" (id 6596777532). Files on GitHub releases |
| User-Agent | `HiddifyNext/<version> (<os>) like ClashMeta v2ray sing-box`. Editable in new versions |
| Formats | Links, Clash YAML, sing-box JSON |
| Local port | 12334 (mixed HTTP and SOCKS) |
| Modes on desktop | Proxy service only, Set system proxy, VPN |

"HiddifyNG" for Android is the old app. Move those customers.

## 2. Import

| Way | Detail |
|---|---|
| Clipboard | Add profile, clipboard |
| Deep link | `hiddify://install-config?url=ENC#NAME` |
| Path form | `hiddify://import/https://sub.example.com/PATH/TOKEN#NAME` |
| Foreign schemes | Also opens `v2rayng://`, `clash://`, `sing-box://` and similar links that carry `url=` |
| File, QR | Supported |

The profile shows traffic, expiry, support and site links from the response headers, or from `#key: value` lines in the body. See [subscriptions.md](subscriptions.md#3-response-headers).

## 3. Settings that matter in support

| Setting | Set to | Why |
|---|---|---|
| Region | Iran (ir) | Iranian sites go direct |
| Service mode (desktop) | VPN | "Set system proxy" covers only programs that respect it. VPN needs administrator rights |
| Fragment | Off, then on as a test | Helps only with TLS and SNI filtering |
| Battery optimisation (Android) | Turned off for the app | Stops night disconnects |
| Per-app proxy (Android) | Exclude bank apps | Banks refuse VPNs |
| WARP, Psiphon chain | Off | Extra hop, hides the real fault during a test |
| Send device ID (HWID) | On, only in 6.x | Needed by panels with a device limit |

New versions can send a different device ID to each provider. After a switch of that setting your panel sees a new device.

## 4. Which server is in use

With a whole subscription the app tests all servers and picks the fastest. Two consequences:
- A dead server in the list is normal and harmless.
- "Slow" tickets need the server name. Ask for a screenshot of the proxies page, or let the customer choose one server by hand.

## 5. Server side checks

- Marzban, PasarGuard and similar panels answer `HiddifyNext` with sing-box JSON by default. An old template fails: the app core follows new sing-box rules, see [singbox-clash.md](singbox-clash.md#2-why-old-profiles-break).
- Quick way out: answer this User-Agent with Base64 links instead of JSON. Impact: custom routing in the template is lost, the app's own Region rule still works. Rollback: restore the rule.
- 3x-ui with `limitHwid`: version 5.x gets 404 or a dummy server.

## 6. Troubleshooting

| Symptom | Likely cause | Check | Fix |
|---|---|---|---|
| Profile added, no servers | Wrong format or unsupported protocol | curl as `HiddifyNext/...` | Panel rule |
| "Connection failed" at once | Another VPN active, or no permission | Phone settings, VPN | Remove the other VPN, allow again |
| Stays on "Searching for freedom..." | No server answers the test | One server by hand, other network | Server or filtering, see the [playbook](support-playbook.md) |
| Works, Iranian sites do not | Region not set | Settings, routing | Region Iran |
| Desktop: browser works, games do not | System proxy mode | Service mode | VPN mode, run as administrator |
| Desktop: VPN mode fails | Not elevated, or antivirus | Log page | Run as administrator, allow the file |
| Update of the profile fails | Domain filtered | Same link in v2rayNG | Second subscription domain |
| iPhone drops in background | Memory limit of the system for VPN extensions | Number of servers | Smaller list, newest version |
| Servers fine in v2rayNG, all red here | An XHTTP or REALITY option the core does not know | Protocol of the servers | Other app, or add a RAW REALITY inbound |

Logs: the Logs page exports a report. The "Diagnostics report" leaves out servers and passwords, the "Full report" does not. Ask for the first one only.
