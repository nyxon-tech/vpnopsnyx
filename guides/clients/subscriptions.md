# Subscription links: formats, headers, deep links, tests, HWID

Read from the source of the apps and panels named below, 2026-12-16. A subscription link is a password: whoever has it has the service. Never paste one into a chat, ticket or online tool.

## 1. How it works

1. The app sends `GET https://sub.example.com/PATH/TOKEN` with its own `User-Agent`, and maybe HWID headers.
2. The panel chooses a format from the User-Agent, or from the path.
3. The body holds the servers. The headers hold name, traffic, expiry, update interval.
4. The app repeats this every few hours, or when the customer taps update.

Consequence: changing a server, address or port in the panel reaches customers only after their next update. Keep the old address alive until most apps have updated.

## 2. Body formats

| Format | Looks like | Used by |
|---|---|---|
| Links, Base64 | One long line, decodes to `vless://...` lines | v2rayNG, v2rayN, Happ, Streisand, V2Box, Shadowrocket, Hiddify |
| Links, plain | `vless://` lines | Same |
| Clash YAML | `proxies:` | Clash Verge Rev, FlClash, Clash Meta for Android, Stash, Karing |
| sing-box JSON | `{"outbounds":[{"type":` | sing-box apps, Karing, Hiddify |
| Xray JSON | `[{"remarks":` or `{"outbounds":[{"protocol":` | v2rayNG, v2rayN, Happ, Streisand (full configs with routing) |
| Outline / SIP008 | `{"servers":` or `ss://` | Outline, Shadowsocks apps |
| HTML page | `<!DOCTYPE html>` | A browser. An app that gets this fails |

### User-Agent by app

| App | User-Agent |
|---|---|
| v2rayNG | `v2rayNG/<version>` |
| v2rayN | `v2rayN/<version>` |
| Happ | `Happ/<version>` plus platform text |
| Hiddify | `HiddifyNext/<version> (<os>) like ClashMeta v2ray sing-box` |
| sing-box Android | `SFA (sing-box <version>; language ..)` |
| Clash Verge Rev | `clash-verge/v<version>` |
| FlClash | `FlClash/v<version> clash-verge Platform/<os>` |
| Clash Meta for Android | `ClashMetaForAndroid/<version>` |
| Throne, Exclave | `Throne/<version>`, `Exclave/<version>` |
| Karing | Chosen by the user from a list |

### What panels answer

| Panel | Rule | Force a format |
|---|---|---|
| Marzban | `clash-verge`, `clash-meta`, `flclash`, `mihomo`: Clash Meta YAML. `clash`, `stash`: Clash. `SFA`, `SFI`, `SFM`, `SFT`, `Karing`, `HiddifyNext`: sing-box. Xray JSON for v2rayN, v2rayNG, Streisand and Happ only when the `USE_CUSTOM_JSON_*` settings are on. Others: Base64 links. `Accept: text/html`: page | `/sing-box`, `/clash-meta`, `/clash`, `/outline`, `/v2ray`, `/v2ray-json` after the token |
| PasarGuard | Ordered, editable regex rules with the same defaults. Extra headers per rule | Edit the rule, see [../panels/pasarguard.md](../panels/pasarguard.md) |
| 3x-ui | Clash and JSON by editable regex, otherwise links. Base64 is a setting | Separate JSON and Clash paths, see [../panels/3x-ui.md](../panels/3x-ui.md) |
| S-UI | Product name in the User-Agent | `?format=json`, `clash`, `happ` |
| Hiddify panel | Own page with a button per app | See [../panels/hiddify.md](../panels/hiddify.md) |
| Remnawave | Rules per app in the panel | See [../panels/remnawave.md](../panels/remnawave.md) |

The sing-box and Clash output comes from a template. An old template gives a valid download that the new app refuses.

## 3. Response headers

```text
HTTP/2 200
content-type: text/plain; charset=utf-8
content-disposition: attachment; filename="user-1"
profile-title: base64:RXhhbXBsZSBWUE4=
subscription-userinfo: upload=0; download=2153701362; total=53687091200; expire=1798675200
profile-update-interval: 6
support-url: https://t.me/example_support
profile-web-page-url: https://example.com
announce: base64:U2VydmljZSB3aW5kb3cgdG9uaWdodA==
```

| Header | Meaning | Notes |
|---|---|---|
| `subscription-userinfo` | Bytes used, total, Unix expiry | `total=0` and `expire=0` mean unlimited. Seconds, not milliseconds |
| `profile-title` | Name in the app | Plain ASCII, or `base64:` for Persian. Happ shows 25 characters |
| `profile-update-interval` | Hours | Whole hours. Too short wastes panel capacity |
| `support-url` | Support button | A `t.me` link does not open in Iran without the VPN. Offer a second channel |
| `profile-web-page-url` | Site button | |
| `announce` | Message in the app | Happ: 200 characters |
| `content-disposition` | Fallback name | |
| `routing` | Happ routing link | See [happ.md](happ.md) |

| App | Userinfo | Title | Interval | Support link |
|---|---|---|---|---|
| Happ | Yes | Yes | Yes | Yes |
| Hiddify | Yes | Yes | Yes | Yes |
| v2rayNG | Yes | Yes | Set by the user | Yes |
| Clash Verge Rev | Yes | From `content-disposition` | Yes | Site link only |
| FlClash | Yes | From `content-disposition` | Set by the user | No |
| Clash Meta for Android | Yes | No | Yes | No |
| Throne | (verify) | Yes | (verify) | Yes |
| Exclave | Yes | (verify) | Set by the user | (verify) |

Happ and Hiddify also read the same values inside the body, as lines that start with `#`, for example `#profile-title: Example`. Use that when a CDN or web server strips headers.

## 4. Deep links

`ENC` is the URL-encoded subscription link. `RAW` is the link as it is.

| App | Link | Confirmed from |
|---|---|---|
| Happ | `happ://add/RAW` | Happ docs |
| Hiddify | `hiddify://install-config?url=ENC#NAME` or `hiddify://import/RAW#NAME` | App source |
| v2rayNG | `v2rayng://install-sub?url=ENC#NAME` (also `install-config`) | App source |
| Streisand | `streisand://import/RAW` | Panel sub pages |
| V2Box | `v2box://install-sub?url=ENC&name=NAME` | Panel sub pages |
| Shadowrocket | `shadowrocket://add/sub://BASE64(link)` or `shadowrocket://add/RAW` | Panel sub pages, (verify) on the device |
| v2RayTun | `v2raytun://import/RAW` | Panel sub pages |
| Clash family | `clash://install-config?url=ENC&name=NAME` | App source |
| Stash | `stash://install-config?url=ENC` | Panel sub pages |
| sing-box | `sing-box://import-remote-profile?url=ENC#NAME` | sing-box docs |
| Karing | `karing://install-config?url=ENC&name=NAME` | App source |
| Throne | `throne://addsub/...` | App source |
| Exclave | `exclave://subscription?url=ENC` | App source |

```bash
python3 -c 'import sys,urllib.parse;print(urllib.parse.quote(sys.stdin.read().strip(),safe=""))' < /root/sub-link.txt
```

Telegram does not make custom schemes clickable. Put them behind an `https` page that redirects, or use a button on your site. Several apps claim `clash://`: the system opens one of them.

## 5. Test a subscription like an app, without showing the link

Put the link into a file with mode 0600. The commands print status, headers and counts, never the link or the keys.

```bash
umask 077; printf 'Paste link, then Enter: '; read -rs L; echo; printf 'url = "%s"\n' "$L" > /root/.sub.curl; unset L

check() {  # $1 = label, $2 = user agent
  curl -sS -K /root/.sub.curl -A "$2" -H 'Accept: */*' --max-time 20 -D /root/.sub.h -o /root/.sub.b \
    -w "$1 code=%{http_code} bytes=%{size_download} time=%{time_total} type=%{content_type}\n"
}
check v2rayng 'v2rayNG/2.3.15'
check happ    'Happ/4.13.0'
check hiddify 'HiddifyNext/5.9.15 (android) like ClashMeta v2ray sing-box'
check clash   'clash-verge/v2.6.0'
check singbox 'SFA (sing-box 1.14.9; language en)'
```

After one `check`, look at the saved result:

```bash
grep -iE '^(profile-|subscription-|announce|support|x-hwid|content-disp)' /root/.sub.h
head -c 40 /root/.sub.b | tr -d '\n' | cut -c1-12; echo                  # only the beginning
(base64 -d < /root/.sub.b 2>/dev/null || cat /root/.sub.b) | grep -aoE '^[a-z0-9]+://' | sort | uniq -c
rm -f /root/.sub.curl /root/.sub.h /root/.sub.b                           # when finished
```

Read it like this:

| Result | Meaning |
|---|---|
| 200, some KB, links counted | Good |
| 200 and 0 bytes | User disabled, expired, no hosts, or a HWID rule (Remnawave) |
| 200 with `text/html` | The panel took you for a browser, or a login or challenge page |
| 403 | HWID limit (PasarGuard), WAF, or CDN challenge |
| 404 | Wrong path, deleted user, revoked token, or a HWID rule (3x-ui) |
| 5xx, timeout | Panel or template error, network path |
| Works from abroad, hangs in Iran after about 5 KB | Filtering on plain HTTP or on the domain. See [panels.md](../../references/panels.md#9-traps-that-break-customers) |

Repeat the same test from inside the country. Most "subscription will not update" tickets are about that path.

## 6. Why it works in one app and not in another

| Reason | Example | Fix |
|---|---|---|
| Wrong format for the app | Clash Verge Rev gets Base64 links | Correct User-Agent rule or a forced path |
| App lacks the protocol | Happ and WireGuard, official sing-box apps and XHTTP | Another app or another inbound |
| Core too old | REALITY with new server, sing-box 1.13+ JSON | Update the app |
| Plain `http://` link | v2rayNG refuses it unless "allow insecure" is set for that subscription | Use HTTPS |
| HWID rule | App sends no HWID | Section 7 |
| `allowInsecure` in the config | New Xray cores refuse the option | Real certificate |
| App fetches through its own dead tunnel | v2rayNG tries its local proxy first, then direct | Disconnect, update, connect |
| Short timeout | Happ gives up after 9 s | Make the panel faster |
| Link cut in a chat | Missing last characters | Send as a code block or QR |
| Cached answer | CDN caches the sub path | `Cache-Control: no-store`, bypass rule |

## 7. Device limits (HWID)

Supporting apps send:

```text
x-hwid: <device id>
x-device-os: Android
x-ver-os: 15
x-device-model: <model>
```

| App | Sends HWID |
|---|---|
| Happ | Yes by default. The user can turn it off |
| Hiddify | From 6.0.0 according to its changelog (2026-12-06). The stable 5.9.15 does not |
| Throne | Optional |
| Karing | Switch per profile |
| v2rayN | Only as a custom request header set by hand |
| v2rayNG | Only as a custom request header set by hand |

| Panel | When the limit is hit or the header is missing |
|---|---|
| 3x-ui | 404 with `x-hwid-not-supported`, `x-hwid-max-devices-reached` or similar. With "reject with config" on: 200 and a dummy server whose name explains it |
| PasarGuard | 403 with "HWID header required" (only when forced) or "Device limit reached" |
| Remnawave | 200 with an empty body, or with dummy servers such as "Limit of devices reached" |

Rules:
- HWID limits the **download** of the subscription. A copied `vless://` link still works. Combine it with an IP or connection limit.
- Turning HWID on for existing customers cuts the updates of every app without support. Announce it, or allow unknown apps. Impact: their servers stay but never refresh. Rollback: turn it off.
- A reinstall or a new phone takes a new slot. Support must be able to reset devices: PasarGuard has `/api/user/{user_id}/hwids` and `/hwids/reset`.

## 8. Operator checklist

- Subscription domain separate from the panel domain, with HTTPS and a second domain ready.
- Both domains tested from two carriers inside the country.
- Template versions match the newest and the oldest supported app.
- Update interval between 4 and 24 hours.
- After a leak: revoke the token. It changes the link and, depending on the panel, the keys. The customer must import the new link: send it first.
