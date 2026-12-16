# Tools that Russian-speaking Operators Use

Panels, node agents, installers, subscription pages, shop bots, router packages and local DPI tools from the Russian-speaking community that have no runbook of their own in this repository.

| | |
|---|---|
| Checked | 2026-12-16 with the GitHub API: licence, last push, archived flag, README, and parts of the install scripts. Nothing was installed |
| Trust labels | `verified` (upstream confirmed), `official` (the project itself), `third-party` or `community` (outside the project it extends), `deprecated` (archived or unmaintained) |
| Limit | stars and activity are not a security review. Every installer here runs as root |
| Related | [Remnawave](remnawave.md), [3x-ui](3x-ui.md), [AmneziaWG](amneziawg.md), [Blitz](blitz.md), [filtering in Russia](../../references/russia-filtering.md), [entry relays](../tunnels/russia-entry-relays.md), [who makes what](../../docs/community-review.md) |

## Contents
1. Rules before any install
2. Remnawave ecosystem
3. AmneziaWG panels and installers
4. 3x-ui forks and multi-protocol panels
5. Hysteria panels
6. Shop bots
7. Monitoring and abuse tools
8. Routers: OpenWrt, Keenetic, MikroTik
9. Local DPI tools
10. Routing lists and checkers
11. What to avoid

## 1. Rules before any install

Most READMEs show `bash <(curl ...)`. That runs whatever the branch holds at that second. Do this instead:

```bash
R=eGamesAPI/remnawave-reverse-proxy; F=install_remnawave.sh; REF=v3.8.0      # a release tag or a commit hash
mkdir -p /root/review && cd /root/review
curl -fsSLo "$F" "https://raw.githubusercontent.com/$R/$REF/$F"
sha256sum "$F"; wc -l "$F"; bash -n "$F"
grep -nE 'curl|wget|http|eval|base64|chattr|authorized_keys|useradd|ufw|iptables|rm -rf|unattended|crontab|systemctl (disable|mask)' "$F" | less
```

Then read the hits. Answer these before you run it:

| Question | Why |
|---|---|
| Does it download a second script, and from which ref? | a pinned outer script with a floating inner one is not pinned |
| Does it update itself without asking? | DigneZzZ scripts say they do, on `update` and on opening the menu |
| What does it remove? | bivlked's installer offers to remove `unattended-upgrades`, snapd and more. Enter can mean yes, `--yes` counts as consent, `--keep-packages` keeps them |
| Does it touch SSH, the firewall or sysctl? | a provider console must be at hand |
| Does it send data out? | the alternative podkop script sends router model, package list and memory size |
| Is the server empty? | all of them expect a fresh machine. Never on a server with customers |

Impact of a wrong choice: loss of the server. Rollback: the provider snapshot that you take **before** the run.

Licence traps for a paid service:

| Project | Licence | Meaning |
|---|---|---|
| remnawave-bedolaga-telegram-bot | MIT plus **Commons Clause** | the text forbids to "sell" a product whose value comes from the software. Whether your VPN shop falls under it is a question for the author or a lawyer |
| Solo_bot | **CC BY-NC 4.0** | non-commercial only |
| lucx-ui | split: the 3x-ui part is GPL-3.0, its own AmneziaWG and LucX parts are **PolyForm Noncommercial** | no paid use without the author's permission. GitHub shows only GPL-3.0 |
| "none" in a table | no licence file | all rights stay with the author. Use as reading material |

## 2. Remnawave ecosystem

The panel itself, its node and API: [remnawave.md](remnawave.md). Current versions: panel 3.4.11 and node 3.4.6, both 2026-11-14. Add-ons break at major versions: check that the add-on names 3.x.

| Project | What | Licence | Last push, release | Trust |
|---|---|---|---|---|
| [remnawave/subscription-page](https://github.com/remnawave/subscription-page) | official customer page | AGPL-3.0 | 2026-11-16 | `verified`, `official` |
| [remnawave/migrate](https://github.com/remnawave/migrate) | import from Marzban, Marzneshin, 3x-ui | AGPL-3.0 | 2026-04-13, older than v3 | `verified`, `official` |
| [eGamesAPI/remnawave-reverse-proxy](https://github.com/eGamesAPI/remnawave-reverse-proxy) | installer and menu: panel, node, page, NGINX or Caddy, cover site, backups | MIT | 2026-10-16, v3.8.0 | `verified`, `third-party` |
| [DigneZzZ/remnawave-scripts](https://github.com/DigneZzZ/remnawave-scripts) | CLI for panel, node, cover site, WARP and Tor, NetBird, backups | MIT | 2026-12-10 | `verified`, `third-party` |
| [Capybara-z/RemnaSetup](https://github.com/Capybara-z/RemnaSetup) | installer with a menu | MIT | 2026-08-09 | `community` |
| [xxphantom/remnawave-installer](https://github.com/xxphantom/remnawave-installer) | installer | none | 2026-09-05 | `community` |
| [distillium/remnawave-backup-restore](https://github.com/distillium/remnawave-backup-restore) | backup of panel and known shop bots to Telegram or S3, `age` encryption | MIT | 2026-11-26, 4.5.2 | `verified`, `third-party` |
| [distillium/warp-native](https://github.com/distillium/warp-native) | WARP as a WireGuard interface `warp` on a node, with a kill switch unit | MIT | 2026-10-04, 3.0 | `verified`, `third-party` |
| [legiz-ru/Orion](https://github.com/legiz-ru/Orion) | subscription page template | MIT | 2026-10-14, 2.1 | `third-party` |
| [maposia/remnawave-telegram-sub-mini-app](https://github.com/maposia/remnawave-telegram-sub-mini-app) | subscription page as a Telegram mini app | none | 2026-08-01 | `third-party` |
| [Case211/remnawave-admin](https://github.com/Case211/remnawave-admin) | second admin web panel and bot, needs panel 3.0 | AGPL-3.0 with a plugin exception | 2026-12-14, 5.2.1 | `third-party` |
| [hteppl/remnawave-cloudflare-nodes](https://github.com/hteppl/remnawave-cloudflare-nodes) | moves Cloudflare DNS records when a node is sick | GPL-3.0 | 2026-09-11 | `community` |

More add-ons: [the project's own list](https://docs.rw/awesome-remnawave).

**Choose** the official compose install for a production panel and eGames or DigneZzZ when a person without Docker experience must run it alone. Use one of them, not both: each writes its own compose file and proxy.

Install reading notes:

| Script | Paths and commands | Note |
|---|---|---|
| eGames | `/usr/local/remnawave_reverse/`, command `remnawave_reverse` (short `rr`), `/opt/remnawave`, `/opt/remnanode`, `/opt/subscription` | needs three names: panel, page, cover site. The README calls it an educational example. Its uninstall removes containers with volumes: take a dump first |
| DigneZzZ | commands `remnawave`, `remnanode`, `selfsteal`; `/opt/remnawave`, `/opt/remnanode`, `/opt/caddy-remnawave` | `update` makes a snapshot. Admin password is written to `admin-credentials.txt`: move it to the password store and delete the file |
| distillium backup | command `rw-backup` | turn encryption on before the first upload to Telegram. Keep the private `age` key off the server |
| warp-native | `wg-quick@warp`, `warp-native-killswitch.service` | by using WARP the operator accepts Cloudflare's terms |

Version trap, from the DigneZzZ README: nodes 3.3.0 to 3.3.2 refuse a panel older than 3.3.0. Node 3.4.0 made that check optional (`SNI_VERIFICATION`, off by default).

## 3. AmneziaWG panels and installers

Protocol and parameters: [wireguard-amneziawg.md](../direct/wireguard-amneziawg.md#4-amneziawg-parameters). All of these can serve version 3.1. Old apps and many routers only know 1.x or 2.0, so ask about devices first.

| Project | What | Licence | Last push, release | Trust |
|---|---|---|---|---|
| [bivlked/amneziawg-installer](https://github.com/bivlked/amneziawg-installer) | host install with a kernel module, no Docker, no web. Second address for exit, expiry dates | MIT | 2026-12-08, v6.8.0, signed with minisign | `verified`, `third-party` |
| [r-slashslash/AWG-Router](https://github.com/r-slashslash/AWG-Router) | web panel for a cascade: lists, several exits, failover, limits | MIT | 2026-12-16, v1.26.0 | `verified`, `third-party` |
| [PRVTPRO/Amnezia-Web-Panel](https://github.com/PRVTPRO/Amnezia-Web-Panel) | manages servers made by the Amnezia app over SSH; AmneziaWG, Xray, Telemt, exit nodes with failover | GPL-3.0 | 2026-12-15, v1.8.22 | `verified`, `third-party` |
| [mycelium-mesh/amneziawg-ui](https://github.com/mycelium-mesh/amneziawg-ui) | small container with a web page, 3.1 always on | Apache-2.0 | 2026-12-10 | `third-party` |
| [AlexisHW/amneziawg-web-ui](https://github.com/AlexisHW/amneziawg-web-ui) | web page in Docker | none | 2026-12-09 | `community` |
| [w0rng/amnezia-wg-easy](https://github.com/w0rng/amnezia-wg-easy) | old wg-easy fork | custom | **2024-09-22, unmaintained** | `deprecated` |
| [spcfox/amnezia-wg-easy](https://github.com/spcfox/amnezia-wg-easy) | fork of the above | custom | archived, 2025-11-24 | `deprecated` |

**Choose**

| Need | Take |
|---|---|
| One server, shell user | bivlked |
| Russian entry, Russian sites direct, several exits, web page | AWG-Router |
| Servers already built with the Amnezia app | PRVTPRO, or the app itself |
| Small container for 20 people | mycelium-mesh |

Install reading notes:

- **bivlked.** The release asset is `install_amneziawg.sh`. Check the minisign signature as the README shows. Two reboots. Files in `/root/awg/`, management with `/root/awg/manage_amneziawg.sh`: `add NAME`, `add NAME --expires=7d`, `list`, `check`, `backup`, `exit-ip 198.51.100.21`, `block-ru on`. Use `--protocol=2.0` for old routers and `--keep-packages` to keep automatic security updates. `CASCADE.md` in the repo describes the Russian entry.
- **AWG-Router.** `/opt/awg-router`, command `awg-router info | update | password | logs | uninstall`. State with private keys is in `/opt/awg-router/data/state.json`. Port 80 must stay reachable for certificates. Choose "SSH tunnel only" for the panel if you can. Roll back with `AWGR_SRC_URL=https://github.com/r-slashslash/AWG-Router/releases/download/vX.Y.Z/awg-router.tar.gz awg-router update`.
- **PRVTPRO.** The panel keeps SSH access to every server: it is the most sensitive host you have. There is no default account: the **first visitor** of `/login` creates the administrator, so start it bound to localhost and claim it at once. The bundled compose listens on all interfaces, port 5000, plain HTTP: set `PANEL_BIND_ALL_INTERFACES` and the port mapping, and put TLS in front. Exit node listens on `55520/udp`.
- **mycelium-mesh.** The sample compose ships the password `changeme`. Replace it before the first start: the variable holds base64 of the SHA-256 value. Panel port 54845 is plain HTTP.

## 4. 3x-ui forks and multi-protocol panels

The original [3x-ui](3x-ui.md) now lists AmneziaWG, Hysteria and MTProto itself. Check there first. A fork means another person's releases and another database schema.

| Project | What | Licence | Last push, release | Trust |
|---|---|---|---|---|
| [AlexeyLCP/lucx-ui](https://github.com/AlexeyLCP/lucx-ui) | 3x-ui fork with AmneziaWG, several sidecar transports, Russian routing lists | see licence traps | 2026-12-13, v3.12.0-lucx.412 | `third-party` |
| [coinman-dev/3ax-ui](https://github.com/coinman-dev/3ax-ui) | 3x-ui fork with AmneziaWG | GPL-3.0 | 2026-12-13 | `community` |
| [Shepard86rus/3x-ui-dual-domain](https://github.com/Shepard86rus/3x-ui-dual-domain) | installer for lucx-ui with nginx SNI routing and health check | GPL-3.0 | 2026-12-15 | `community` |
| [Mistgate/mistgate](https://github.com/Mistgate/mistgate) | Hysteria 2, VLESS, AmneziaWG for small groups; real client-side checks every 5 minutes | AGPL-3.0 | 2026-12-16, v0.2.2, **beta** | `community` |
| [getmeridian/meridian](https://github.com/getmeridian/meridian) | one command deploy over SSH, family scale | MIT | 2026-12-16 | `community` |

Moving from 3x-ui to a fork is one-way in practice. Keep a copy of `/etc/x-ui/x-ui.db` from before, and test the restore on a spare server: [3x-ui backup](3x-ui.md#6-backup-restore-test-upgrade-rollback).

## 5. Hysteria panels

| Project | State |
|---|---|
| [ReturnFI/Blitz](https://github.com/ReturnFI/Blitz) | archived, last push 2026-11-24. Runbook for moving away: [blitz.md](blitz.md). We found no successor that the author names |
| [ClickDevTech/CELERITY-panel](https://github.com/ClickDevTech/CELERITY-panel) | Hysteria 2 and Xray panel with node setup over SSH, cascade links (beta), API. MIT, 2026-12-12. `third-party` |
| [HyNetworks/hysteria](https://github.com/HyNetworks/hysteria) | the core. MIT, 2026-12-16. The old address `apernet/hysteria` redirects. `official` |
| 3x-ui, S-UI, Hiddify, PasarGuard | carry Hysteria 2 next to TCP methods. Better for Russia, where UDP fails on some operators |

A Hysteria-only panel is a poor base for customers in Russia: on T2 mobile it was reported dead for months. Always sell it next to a TCP method.

CELERITY notes: compose with MongoDB and Redis, `.env` needs `PANEL_DOMAIN`, `ACME_EMAIL`, `ENCRYPTION_KEY`, `SESSION_SECRET`, `MONGO_PASSWORD`. Losing `ENCRYPTION_KEY` probably makes stored node credentials unreadable **(verify)**: back it up with the database. Its files come from the `main` branch, so pin a commit.

## 6. Shop bots

| Project | Works with | Licence | Last push, release | Trust |
|---|---|---|---|---|
| [remnashop/remnashop](https://github.com/remnashop/remnashop) | Remnawave: web dashboard, bot, customer cabinet | MIT | 2026-12-16, v1.2.1 | `verified`, `third-party` |
| [Jolymmiels/remnawave-telegram-shop](https://github.com/Jolymmiels/remnawave-telegram-shop) | Remnawave | AGPL-3.0 | 2026-12-02, 5.3.0 | `verified`, `third-party` |
| [BEDOLAGA-DEV/remnawave-bedolaga-telegram-bot](https://github.com/BEDOLAGA-DEV/remnawave-bedolaga-telegram-bot), cabinet in `bedolaga-cabinet` | Remnawave 3.x, more than 20 payment providers | MIT plus Commons Clause | 2026-11-13, v5.3.0 | `verified`, `third-party` |
| [3252a8/remnawave-minishop](https://github.com/3252a8/remnawave-minishop) | Remnawave, plugins, web app | MIT | 2026-12-16 | `community` |
| [Vladless/Solo_bot](https://github.com/Vladless/Solo_bot) | 3x-ui and Remnawave | CC BY-NC 4.0 | 2026-12-16 | `community` |
| [QueenDekim/XRay-bot](https://github.com/QueenDekim/XRay-bot) | 3x-ui, simple | MIT | 2026-07-13 | `community` |
| [snoups/3xui-shop](https://github.com/snoups/3xui-shop) | 3x-ui | MIT | archived, 2025-11-02 | `deprecated` |
| [kavore/remnawave-tg-shop](https://github.com/kavore/remnawave-tg-shop) | Remnawave | MIT | archived, 2026-05-03 | `deprecated` |

How to choose:

1. The panel decides first. For Remnawave all maintained options are good enough in features. For 3x-ui no maintained free bot with a clear licence stands out.
2. Check that the bot supports your exact panel major version and a payment provider that will really accept your business.
3. Run it in test mode with one plan and one refund before customers see it.

Operate safely:

- Bot on a host without customer traffic. Bot token, panel API token and payment secrets in `.env` with mode 0600, never in a chat.
- Give it a panel token with the smallest scope that works.
- Payment webhooks need public HTTPS. Verify signatures: a fake "paid" call is the classic theft.
- Telegram itself is limited in Russia. The bot host must reach `api.telegram.org`, and customers need a second channel (web cabinet, mail).
- Back up the bot database with the panel database at the same time. Restoring only one gives customers who paid and have no account.
- Legal side: public advertising of a circumvention service is fined in Russia. Referral and broadcast features of these bots create such texts. Owner's decision: [law section](../../references/russia-filtering.md#12-law-facts-an-operator-must-know).

General design of the link between a bot and a panel: [bot-panel-integration.md](../../references/bot-panel-integration.md).

## 7. Monitoring and abuse tools

| Project | What | Licence | Last push, release | Note |
|---|---|---|---|---|
| [kutovoys/xray-checker](https://github.com/kutovoys/xray-checker) | tests every server of a subscription through a real Xray core, Prometheus metrics, status page, port 2112 | AGPL-3.0 | 2026-09-10, v1.3.1 | run it **inside Russia** too. The default check (`ip`) is too small to see the 16 KB freeze: set `PROXY_CHECK_METHOD=download`, `PROXY_DOWNLOAD_URL` to your own random file, `PROXY_DOWNLOAD_MIN_SIZE=102400` |
| [quyxishi/whitebox](https://github.com/quyxishi/whitebox) | Prometheus exporter, also WireGuard and AmneziaWG | MIT | 2026-10-14 | |
| [kutovoys/xray-torrent-blocker](https://github.com/kutovoys/xray-torrent-blocker) | reads the Xray log and blocks torrent users for a time, `/opt/tblocker/config.yaml`, unit `tblocker` | MIT | 2026-01-24, v1.1.0 | needs the access log. Remnawave 3.x has its own node plugin for this |
| [syvlech/remnawave-limiter](https://github.com/syvlech/remnawave-limiter) | finds shared accounts by parallel addresses | GPL-3.0 | 2026-12-07 | mobile users change address often: warn before you block |
| [C24Be/AS_Network_List](https://github.com/C24Be/AS_Network_List) | daily lists of state networks and VK networks for nftables, ipset, nginx | BSD-2-Clause | 2026-12-16 | blocking scanners is reasonable, but no measurement shows that it prevents a ban. Blocking VK outbound breaks VK for customers |

## 8. Routers: OpenWrt, Keenetic, MikroTik

A router with split routing is the cleanest setup for a family in Russia: phones show no VPN, banks go direct, TV works.

| Project | Platform | What | Licence | Last push, release |
|---|---|---|---|---|
| [itdoginfo/podkop](https://github.com/itdoginfo/podkop) | OpenWrt 24.10 and newer, 25 MB free flash | sing-box, chosen lists go into the tunnel, the rest direct. **Beta** by its own words | GPL-2.0 | 2026-10-24, 0.7.24 |
| [podkop-net/podkop-engine](https://github.com/podkop-net/podkop-engine) | same | patched sing-box with XHTTP for podkop | GPL-3.0 | 2026-12-16, r33 |
| [zerolabnet/SSClash](https://github.com/zerolabnet/SSClash) | OpenWrt | mihomo with a LuCI page | GPL-2.0 | 2026-08-02 |
| [Slava-Shchipunov/awg-openwrt](https://github.com/Slava-Shchipunov/awg-openwrt) | OpenWrt 23.05 and newer | AmneziaWG packages per release | none | 2026-12-16, v25.12.6 |
| [jameszeroX/XKeen](https://github.com/jameszeroX/XKeen) | Keenetic, Netcraze, with Entware | Xray or mihomo for a device policy | BSD-3-Clause | 2026-12-15, 2.1 |
| [Skrill0/XKeen](https://github.com/Skrill0/XKeen) | same | the original | none | **2024-02-25, unmaintained** |
| [zxc-rv/XKeen-UI](https://github.com/zxc-rv/XKeen-UI) | same | web page for XKeen | MIT | 2026-12-16 |
| [hoaxisr/awg-manager](https://github.com/hoaxisr/awg-manager) | Keenetic with Entware | AmneziaWG tunnels, routes by name | MIT | 2026-12-16, v2.22.0 |
| [Ground-Zerro/HydraRoute](https://github.com/Ground-Zerro/HydraRoute) | Keenetic | routes by name into an existing tunnel. Only the Neo version is alive | MIT | 2026-11-25 |
| [timbrs/amneziawg-mikrotik-c](https://github.com/timbrs/amneziawg-mikrotik-c) | RouterOS with containers | AmneziaWG client up to 3.1 | MIT | 2026-12-06 |
| [Medium1992/mihomo-proxy-ros](https://github.com/Medium1992/mihomo-proxy-ros) | RouterOS with containers | mihomo and local tools | GPL-3.0 | 2026-12-16 |

**What an operator must know about them**

- podkop downloads lists daily and rewrites the dnsmasq and sing-box configuration of the router. Config: `/etc/config/podkop`. Default list `russia_inside`, default DNS is a Yandex address: change it if the owner does not want that. A browser cache clean is needed after each update.
- Plain sing-box has no XHTTP. Give such routers a REALITY with Vision inbound, or ask them to use the patched engine.
- 94 MB geosite files do not fit on routers. See [sizes](../tunnels/russia-entry-relays.md#4-geo-data-for-russia).
- The awg-manager installer uses plain HTTP from the author's server for old firmware. Prefer the GitHub form over HTTPS.
- One router counts as one device. Set the device limit of that customer with this in mind.
- Support only what your team has on a desk. For the rest, send the project's own documentation.

Client apps: [guides/clients](../clients/README.md). OpenWrt reading from the shell: `logread -e podkop`, `uci show podkop`.

## 9. Local DPI tools

They change how the first packets look, on the customer's own device. No server is involved.

| Project | System | Licence | Last push, release | State |
|---|---|---|---|---|
| [bol-van/zapret](https://github.com/bol-van/zapret) | Linux, OpenWrt, Windows | MIT | 2026-12-06, v72.13 of 2026-07-21 | alive |
| [bol-van/zapret2](https://github.com/bol-van/zapret2) | same | MIT | 2026-12-16, v1.0.9 | the author's new line |
| [Flowseal/zapret-discord-youtube](https://github.com/Flowseal/zapret-discord-youtube) | Windows, ready strategies | MIT | 2026-12-12, 2.0.0 | alive. The author warns of fake copies in search results |
| [remittor/zapret-openwrt](https://github.com/remittor/zapret-openwrt) | OpenWrt packages | MIT | 2026-08-06 | alive |
| [nfqws/nfqws2-keenetic](https://github.com/nfqws/nfqws2-keenetic) | Keenetic | MIT | 2026-12-15, v1.5.4 | replaces `nfqws-keenetic` |
| [hufrea/byedpi](https://github.com/hufrea/byedpi) | Linux, Windows, SOCKS | MIT | 2026-12-04, v0.17.3 | alive |
| [romanvht/ByeByeDPI](https://github.com/romanvht/ByeByeDPI) | Android, no root | GPL-3.0 | 2026-12-10, v1.8.3 | alive |
| [dovecoteescapee/ByeDPIAndroid](https://github.com/dovecoteescapee/ByeDPIAndroid) | Android | GPL-3.0 | 2024-09-05 | unmaintained |
| [ValdikSS/GoodbyeDPI](https://github.com/ValdikSS/GoodbyeDPI) | Windows | Apache-2.0 | 2026-01-19, release 0.2.2 of 2022 | old release |
| [xvzc/spoofdpi](https://github.com/xvzc/spoofdpi) | macOS, Linux | Apache-2.0 | 2026-12-13, v1.8.2 | alive |
| [Waujito/youtubeUnblock](https://github.com/Waujito/youtubeUnblock) | Linux, OpenWrt | GPL-3.0 | 2026-08-30 | alive |
| [Flowseal/tg-ws-proxy](https://github.com/Flowseal/tg-ws-proxy) | Windows, macOS, Linux | MIT | 2026-12-13, v1.12.0 | Telegram only, over WebSocket |

**What they solve:** a site slowed down or blocked **by name** while its address is reachable. Typical: YouTube and Discord on a home line.

**Why they do not replace a VPN:**

| Limit | Result |
|---|---|
| The address is blocked | nothing to repair |
| The site refuses Russian visitors | the visitor still has a Russian address |
| The mobile whitelist is on | nothing passes |
| No encryption is added | the provider sees every destination |
| The strategy depends on the operator and the week | constant support work |

**They conflict with a VPN app.** WinDivert or an NFQUEUE rule can break REALITY, WireGuard and games. ByeByeDPI uses the single VPN slot of Android, so no VPN can run beside it. First question to a customer with strange faults: "Do you run zapret, GoodbyeDPI or ByeByeDPI?" Switch it off for the test. Antivirus programs flag WinDivert as a risk tool: that alone is not an infection, but copies from anywhere except the project page are.

An experienced operator can use zapret on an entry server to change the first packets toward the exit. It is one more thing that breaks at night. Try another transport first.

## 10. Routing lists and checkers

Geo files with sizes: [russia-entry-relays.md, section 4](../tunnels/russia-entry-relays.md#4-geo-data-for-russia). Checkers and their limits: [russia-filtering.md, section 7](../../references/russia-filtering.md#7-diagnostic-procedure).

| Project | Use | Licence | Last push |
|---|---|---|---|
| [hydraponique/roscomvpn-routing](https://github.com/hydraponique/roscomvpn-routing) | ready routing profiles for Happ, INCY, mihomo | none | 2026-12-16 |
| [lib4u/amnezia-tunneling-ru](https://github.com/lib4u/amnezia-tunneling-ru) | Russian names for split tunnelling in Amnezia | none | 2026-12-16 |
| [kyoresuas/ru-direct](https://github.com/kyoresuas/ru-direct) | Russian services direct, for several clients | MIT | 2026-12-16 |
| [UnRKN/ru-blocklist](https://github.com/UnRKN/ru-blocklist) | sites and apps that refuse VPN users | MIT | 2026-12-05 |
| [kutovoys/ru_gov_zapret](https://github.com/kutovoys/ru_gov_zapret) | `zapret.dat`: **blocks** prohibited sites on a node | MIT | 2026-12-16 |
| [xtclovver/RKNHardering](https://github.com/xtclovver/RKNHardering) | Android app that shows what a Russian app can see of a VPN | AGPL-3.0 | 2026-07-26 |
| [cherepavel/VPN-Detector](https://github.com/cherepavel/VPN-Detector) | same idea, smaller | MIT | 2026-08-19 |

A routing profile by link changes the customer's app from outside. Host your own reviewed copy instead of a live link to somebody's branch.

## 11. What to avoid

- "Free keys for Russia" collections and public configs. The owner of such a server reads the metadata of your customers.
- Repositories with a VPN name, no licence, a fresh account and a download link outside GitHub releases. Several turned up in our searches for popular names. Compare owner, age and history before you click.
- Tools that tunnel through video calls, cloud functions or cloud storage of third parties. They break terms, get accounts closed and are short-lived. The best known research repositories on this ([olcrtc](https://github.com/openlibrecommunity/olcrtc), [twl](https://github.com/openlibrecommunity/twl)) are archived.
- Any bot or panel that asks for the root password of your servers in a hosted service.
