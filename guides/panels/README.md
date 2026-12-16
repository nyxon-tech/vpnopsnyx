# Panel runbooks

Pick the exact product first, then open **one** runbook. Each file works on its own. Never mix commands between panels with similar names.

1. [Which panel is this server running?](#1-which-panel-is-this-server-running)
2. [Choose a panel](#2-choose-a-panel)
3. [API comparison](#3-api-comparison)
4. [Migration paths](#4-migration-paths)
5. [Rules for every panel](#5-rules-for-every-panel)

Deeper reading: [panels reference](../../references/panels.md), [PasarGuard reference](../../references/pasarguard.md), [API and restore evidence](../../docs/api-restore-validation.md), [install recipes](../../docs/install-recipes.md).

Upstream status in this directory was checked on 2026-12-16.

## 1. Which panel is this server running?

Read only. Prints no secrets. Run as root.

```bash
echo "== containers"
docker ps -a --format '{{.Names}}|{{.Image}}|{{.Status}}' 2>/dev/null
echo "== services"
systemctl list-units --type=service --all --no-legend --plain 2>/dev/null | awk '{print $1,$3,$4}' \
 | grep -iE 'x-ui|s-ui|rebecca|marz|pasar|pg-node|hiddify|hysteria|v2node|V2bX|XrayR|ppanel|horizon|wg-|awg|openvpn|vpnserver|softether|headscale|ibs|sing-box|xray'
echo "== paths"
ls -d /usr/local/x-ui /etc/x-ui /usr/local/s-ui /opt/marzban /opt/marzban-node /opt/Marzban-node \
  /etc/opt/marzneshin /var/lib/marznode /opt/pasarguard /opt/pg-node /opt/rebecca /opt/hiddify-manager \
  /opt/remnawave /opt/remnanode /etc/hysteria /opt/WGDashboard /etc/wireguard /etc/amnezia/amneziawg \
  /opt/Xboard /etc/v2node /etc/V2bX /etc/XrayR /opt/ppanel-server /etc/PPanel-node \
  /etc/openvpn /usr/local/openvpn_as /usr/local/vpnserver /opt/outline /usr/local/IBSng /opt/ibsng 2>/dev/null
echo "== ports"
ss -lntupH 2>/dev/null | awk '{print $1,$5,$7}' | sort -u
echo "== x-ui family"
[ -f /usr/bin/x-ui ] && grep -m3 -oE 'github.com/[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+' /usr/bin/x-ui | sort -u
```

| You see | It is | Runbook |
|---|---|---|
| `/usr/local/x-ui`, and the script names `MHSanaei/3x-ui` | 3x-ui | [3x-ui.md](3x-ui.md) |
| `/usr/local/x-ui`, and the script names something else | alireza0, TX-UI, vaxilu or a fork | [x-ui.md](x-ui.md) |
| `/usr/local/s-ui`, ports 2095 and 2096 | S-UI | [s-ui.md](s-ui.md) |
| port 7001, container `xboard`, `.docker/.data/` next to `compose.yaml` | Xboard | [xboard-v2board.md](xboard-v2board.md) |
| `config/v2board.php`, `php artisan horizon` running | V2Board or a fork | [xboard-v2board.md](xboard-v2board.md) |
| `config/.config.php` and a file `xcat` | SSPanel-UIM | [sspanel-uim.md](sspanel-uim.md) |
| `/etc/v2node`, `/etc/V2bX`, `/etc/XrayR` | **Node** of a V2Board, Xboard or SSPanel panel | [node-backends.md](node-backends.md) |
| `/opt/ppanel-server`, `/etc/PPanel-node` | PPanel, its node | [chinese-ecosystem.md](chinese-ecosystem.md#1-ppanel) |
| `/opt/marzban`, image `gozargah/marzban` | Marzban | [marzban.md](marzban.md) |
| `/etc/opt/marzneshin`, image `dawsh/marzneshin` | Marzneshin | [marzneshin.md](marzneshin.md) |
| only `/var/lib/marznode`, port 53042 | Marzneshin **node** | [marzneshin.md](marzneshin.md) |
| `/opt/pasarguard`, image `pasarguard/panel` | PasarGuard | [pasarguard.md](pasarguard.md) |
| `/opt/pg-node` or another name, image `pasarguard/node` | PasarGuard **node** | [pasarguard.md](pasarguard.md) |
| `/opt/rebecca`, `rebecca.service` or image `rebeccapanel/rebecca` | Rebecca | [rebecca.md](rebecca.md) |
| `/opt/hiddify-manager`, units `hiddify-*` | Hiddify Manager | [hiddify.md](hiddify.md) |
| containers `remnawave`, `remnawave-db` | Remnawave | [remnawave.md](remnawave.md) |
| container `remnanode` | Remnawave **node** | [remnawave.md](remnawave.md) |
| `/etc/hysteria` with `hysteria-webpanel` | Blitz | [blitz.md](blitz.md) |
| port 10086, `wg-dashboard` | WGDashboard | [wgdashboard.md](wgdashboard.md) |
| container `wg-easy` | wg-easy | [wg-easy.md](wg-easy.md) |
| `/etc/amnezia/amneziawg`, or a container named `amnezia-*` | AmneziaWG | [amneziawg.md](amneziawg.md) |
| `/etc/openvpn`, or `/usr/local/openvpn_as` | OpenVPN | [openvpn.md](openvpn.md) |
| `/usr/local/vpnserver`, port 5555 | SoftEther | [softether.md](softether.md) |
| `/opt/outline`, containers `shadowbox` and `watchtower` | Outline | [outline.md](outline.md) |
| `/usr/local/IBSng` or `/opt/ibsng`, UDP 1812 | IBSng | [ibsng.md](ibsng.md) |

Several can be true: an old panel is often left behind. The live one is the one whose process holds the port that customers use. If the host has a node but no panel, the panel is on another server. Port 8000 alone proves nothing, because four panels use it.

## 2. Choose a panel

### Xray, sing-box and Hysteria2 panels

| Panel | Core | Multi-node | Protocols | API login | Best for | Watch out |
|---|---|---|---|---|---|---|
| [3x-ui](3x-ui.md) | Xray | Yes since v3: other 3x-ui panels as nodes | VLESS, VMess, Trojan, SS, WireGuard, AmneziaWG, TUIC, Hysteria2 | Bearer token (v3), cookie (v2) | One or a few servers | v3.1 broke old bots. Upstream: personal use |
| [PasarGuard](pasarguard.md) | Xray on nodes | **Yes** | VLESS, VMess, Trojan, SS, WireGuard, Hysteria2 | API key, or Bearer | Fleets, relays, resellers | Panel restart drops all nodes |
| [Remnawave](remnawave.md) | Xray on nodes | **Yes** | What the Xray profile holds | Bearer token | New fleets with a strong API | No start at first use. HTTPS proxy needed. v3 broke v2 bots |
| [Marzban](marzban.md) | Xray | Yes | VLESS, VMess, Trojan, SS | Bearer | Existing installs | No stable release since 2025-01 |
| [Marzneshin](marzneshin.md) | Xray, Hysteria2, sing-box | Yes | By backend | Bearer | Existing installs | No commits since 2025-10. Default database password is public |
| [Rebecca](rebecca.md) | Xray on nodes | Yes | As Marzban | Bearer, API key | Staying near Marzban's API | Young, no database downgrade |
| [Hiddify](hiddify.md) | Xray and its own core | Parent and child panels | Very many | `Hiddify-API-Key` | One server, many anti-filter options | Takes over the whole server |
| [S-UI](s-ui.md) | sing-box | No | Adds TUIC, AnyTLS, ShadowTLS, Naive | `Token` header | sing-box on one server | Core and panel restart together |
| [x-ui (alireza0)](x-ui.md) | Xray | No | As Xray | Cookie | One server, one admin | Same paths as 3x-ui |
| [GoGuard](goguard.md) | Uses other panels | n/a | n/a | `X-API-Key` | Buyers of such a service | Closed, `unverified` |
| [Blitz](blitz.md) | Hysteria2 | No | Hysteria2 | n/a | Nothing new | `deprecated`, archived |

### Shop panels with separate nodes

Shop, plans, tickets and users in one web application. Mostly used by Chinese-speaking sellers.

| Panel | State | Best for | Watch out |
|---|---|---|---|
| [Xboard](xboard-v2board.md) | Fixes only, last commit 2026-11-02 | A new install of this family | Account takeovers in 2026. Keep it updated |
| [V2Board fork of wyx2685](xboard-v2board.md) | Active | Already on V2Board | No releases, you follow `master` |
| V2Board original | `deprecated` since 2023-06 | Nothing | Security fixes are not merged |
| [SSPanel-UIM](sspanel-uim.md) | Active, 26.3.0 | Existing SSPanel sites | Weak REALITY support. XrayR is gone |
| [PPanel](chinese-ecosystem.md#1-ppanel) | Active, young | A new project with signed releases | Version 2 is from 2026-11 |

The node programs (v2node, Xboard-Node, V2bX, XrayR and what replaced them): [node-backends.md](node-backends.md). Panels, shop bots, router packages and installers of the Russian-speaking community: [russian-ecosystem.md](russian-ecosystem.md). Algo, hwdsl2, PiVPN, Pritunl, Firezone, Defguard, Nebula: [self-hosted-classics.md](self-hosted-classics.md), for personal and team use, not for selling plans.

### Classic VPN and WireGuard

| Panel | Protocols | Quota | Expiry | Best for | Watch out |
|---|---|---|---|---|---|
| [WGDashboard](wgdashboard.md) | WireGuard, AmneziaWG | Yes, as jobs | Yes, as jobs | Many peers on one server | Default login. Installer opens key file rights |
| [wg-easy](wg-easy.md) | WireGuard | No | Yes | Teams, admin access | API not stable |
| [AmneziaWG](amneziawg.md) | AmneziaWG | No | No | Hiding WireGuard | UDP limits remain |
| [OpenVPN](openvpn.md) | OpenVPN | No | By certificate | Old devices, routers | Easy to detect |
| [SoftEther](softether.md) | L2TP, SSTP, OpenVPN | No | Yes | Users with no app | No quota |
| [MikroTik](mikrotik.md) | L2TP, SSTP, PPPoE, WireGuard | Yes, User Manager | Yes | Networks with RouterOS | Backups leave the user database out |
| [IBSng](ibsng.md) | RADIUS for others | Yes | Yes | Existing businesses | Old copies on CentOS 7 |
| [EylanPanel](eylanpanel.md) | OpenVPN, AnyConnect, L2TP, WireGuard | Yes | Yes | Classic protocols with nodes | Closed, paid |
| [Outline](outline.md) | Shadowsocks | 30 rolling days | No | Small groups | Updates itself |
| [Headscale, NetBird](overlay-networks.md) | WireGuard overlay | n/a | n/a | Private admin access | Not for customers |

**Short answer.** One server: 3x-ui. Several locations with relays and resellers: PasarGuard. New fleet with your own bot: Remnawave or PasarGuard. One server that should offer everything: Hiddify. Already on Marzban or Marzneshin: plan a move, without hurry, while it works.

Checked but with no runbook: X-Panel, FranzKafkaYu/x-ui, sing-web/x-ui and xXx-UI (in [x-ui.md](x-ui.md)); [VPanel](https://github.com/vpaneladmin/vpanel-bash) (`third-party`, no licence, last push 2025-10-21, downloads an extra archive from the vendor); [Whale Panel](https://github.com/primeZdev/whale-panel) (MIT, 2026-11-28) and [ov-panel](https://github.com/primeZdev/ov-panel) (MIT, 2026-12-15), both `community`, `unverified`.

## 3. API comparison

Units cause the most expensive bugs. Read the row before you write code.

| Panel | Login | Create user | Expiry | Traffic | Start at first use |
|---|---|---|---|---|---|
| 3x-ui v3.1+ | `Authorization: Bearer` | `POST /panel/api/clients/add` | `expiryTime`, **ms** | `totalGB`, **bytes** | Negative `expiryTime` (ms) |
| 3x-ui v2 to v3.0 | cookie (v3.0 adds Bearer) | `POST /panel/api/inbounds/addClient` | same | same | same |
| alireza0/x-ui | cookie | `POST /xui/API/inbounds/addClient` | **ms** | `totalGB`, **bytes** | Negative `expiryTime` (ms) |
| PasarGuard | `X-Api-Key`, or Bearer | `POST /api/user` with `group_ids` | `expire`, ISO or Unix **s** | `data_limit`, **bytes** | `status: on_hold`, `on_hold_expire_duration` (s) |
| Marzban | Bearer, form login | `POST /api/user` with `proxies`, `inbounds` | `expire`, Unix **s** | `data_limit`, **bytes** | same as PasarGuard |
| Rebecca | Bearer, `rk_` key | `POST /api/user` with `service_id` | `expire`, Unix **s** | `data_limit`, **bytes** | same as PasarGuard |
| Marzneshin | Bearer, `/api/admins/token` | `POST /api/users` with `service_ids` | `expire_date`, ISO | `data_limit`, **bytes** | `expire_strategy: start_on_first_use`, `usage_duration` (s) |
| Remnawave v3 | Bearer token | `POST /api/users` with squads | `expireAt`, ISO, required | `trafficLimitBytes`, **bytes** | **None.** The bot must do it |
| Hiddify | `Hiddify-API-Key` | `POST /api/v2/admin/user/` | `start_date` plus `package_days`, **days** | `usage_limit_GB`, **GB** | `start_date: null` |
| S-UI | `Token` | `POST /app/apiv2/save` | `expiry`, Unix **s** | `volume`, **bytes** | `delayStart`, `resetDays` (days) |
| GoGuard **(verify)** | `X-API-Key` | `POST /api/subscriptions`, a list | `limit_expire`, Unix **s** | `limit_usage`, **bytes** | Negative `limit_expire` (s) |
| EylanPanel | `X-API-KEY` | `POST /api/v1/users` | date, or days | number plus `GB` or `MB` | `flexible_days` |
| WGDashboard | `wg-dashboard-apikey` | `POST /api/addPeers/CONFIG` | job on `date` | job on `total_data`, **GB** | None |
| SoftEther | `X-VPNADMIN-PASSWORD` | `CreateUser` | `ExpireTime_dt`, ISO | none | None |
| Outline | secret URL | `POST /access-keys` | none | `limit.bytes`, 30 days | None |

1 GB here is 1073741824 bytes. Agree on it with the seller: some shops count 1000000000.

Same for all of them:

- **HTTP 200 is not success** in 3x-ui, x-ui, S-UI, WGDashboard, SoftEther and IBSng. Test the field in the body.
- After a timeout on a write, **read the user first**. A blind retry makes double users or double renewals.
- Renew in this order: new expiry, then new quota, then reset usage.
- One token per bot, smallest scope, stored in a file with mode 600.

More in [panels.md, bot robustness](../../references/panels.md#10-bot-side-robustness-timeouts-and-idempotency).

## 4. Migration paths

Before any of these: full backup and provider snapshot, run it on a clone, test one old subscription link, keep the old server for a week.

| From, to | How | Kept | Lost |
|---|---|---|---|
| Marzban to PasarGuard | [In place, official guide](pasarguard.md#8-migrate-from-marzban) | Users, usage, links, hosts | Nodes: install new ones |
| Marzban to Rebecca | [Script in the repo](rebecca.md#6-move-from-marzban) | Users, usage, links | Nodes need their own script |
| Marzban, Marzneshin or 3x-ui to Remnawave | [remnawave/migrate](remnawave.md#8-migrate-in) | Name, quota, expiry, UUID, optional link hash | Used traffic, admins, nodes, hosts, inbounds, on-hold |
| Marzneshin or x-ui to PasarGuard | [PasarGuard/migrations](https://github.com/PasarGuard/migrations) | Users. Old links through its redirect service | Nodes, and settings with no match |
| Old x-ui (vaxilu, alireza0) to 3x-ui | No supported import. Build the inbounds again, then create clients with the **same UUID, port and SNI** | Old configs keep working if every value is equal | Usage history, subscription links |
| 3x-ui to another server | Same version, then database and `/root/cert` ([steps](3x-ui.md#6-backup-restore-test-upgrade-rollback)) | All | The IP, unless links use a name |
| x-ui to Hiddify | Importer in Hiddify's command line **(verify on a clone)** | Users | Inbounds, links |
| Blitz to any | By hand ([steps](blitz.md)) | Nothing automatic | Links |
| PasarGuard, change database engine | [db-migrations](https://github.com/PasarGuard/db-migrations), same version | All | |

Rules that save customers:

1. **Links are the product.** If the name and path stay the same, nobody has to do anything. If not, put a redirect on the old name for at least one full billing period.
2. Give remaining days and remaining traffic, not the original plan.
3. Users who have not connected yet (on hold) are the group most tools get wrong. Export and check them apart.
4. Move one location first and watch it for a day.
5. Rollback is the old server, untouched, plus DNS. Do not delete it on the same day.

## 5. Rules for every panel

- **Before a change** write down: installed version, install method, backup location, rollback command, and which users drop.
- `latest` is not a rollback plan. Pin a tag or a digest.
- Download, read, then run an installer. `curl | bash` runs a stranger's code as root.
- A rollback after an upgrade needs the old version **and** the old database. New versions change the schema.
- An app backup does not replace a provider snapshot. Take both, and store one copy off the server.
- A backup counts only after a restore on an isolated host: login, user count, one expiry, one quota, one real connection. Block its way to your live nodes.
- **A healthy dashboard does not prove traffic.** Test with a real client on the customer's path.
- Panel port, node port and database are never open to the world.
- Keep tokens, admin links and subscription links out of chats, tickets and logs.
