<p align="center">
  <a href="https://nyxon.tech/en/work/vpnopsnyx"><img src="./assets/readme/banner.svg" width="100%" alt="VPNOpsNyx, the operator skill that lets AI agents run your VPN fleet. An example session tests relays in Iran, Russia and China against six exits, finds a lossy link and a dead leg, and waits for approval before a DNS change"></a>
</p>

<h1 align="center">VPNOpsNyx</h1>

<p align="center">
  The operator skill that lets Claude, Codex and other AI agents run a VPN fleet:<br>
  panels, tunnels, relays, client apps and servers, checked with real bytes and changed only with your OK.
</p>

<p align="center">
  <a href="https://nyxon.tech/en/work/vpnopsnyx"><b>Project page on nyxon.tech</b></a> · <a href="#install">Install</a> · <a href="#start-from-the-symptom">Start from a symptom</a> · <a href="#what-it-covers">What it covers</a> · <a href="#country-by-country">Iran, Russia, China</a>
</p>

<p align="center">
  <a href="https://github.com/nyxon-tech/vpnopsnyx/actions/workflows/quality.yml"><img src="https://img.shields.io/github/actions/workflow/status/nyxon-tech/vpnopsnyx/quality.yml?branch=main&style=flat-square&color=a8b2ff&labelColor=303345&label=checks" alt="Checks"></a>
  <img src="https://img.shields.io/badge/version-1.0.0-a8b2ff?style=flat-square&labelColor=303345" alt="Version 1.0.0">
  <img src="https://img.shields.io/badge/Claude%20%C2%B7%20Codex%20%C2%B7%20any%20agent-a8b2ff?style=flat-square&labelColor=303345" alt="Claude, Codex and any agent">
  <a href="./LICENSE"><img src="https://img.shields.io/badge/license-MIT-a8b2ff?style=flat-square&labelColor=303345" alt="MIT license"></a>
</p>

<p align="center">
  <b>English</b> · <a href="README.fa.md">فارسی</a> · <a href="README.ru.md">Русский</a> · <a href="README.zh-CN.md">简体中文</a>
</p>

A VPN fleet breaks in ways a status page never shows. A relay answers `200` and then stalls after 15 KB. A tunnel pings fine and carries nothing. One of three exits behind a location dies and only a third of the customers complain.

**VPNOpsNyx** gives your AI agent the playbook an experienced operator carries in their head. The agent measures every path with delivered bytes, finds the cause, proposes a fix with its rollback, and waits for your yes. It is not a VPN, a tunnel or a panel. It is Markdown, JSON and small scripts that any agent can load.

## Install

**Claude Code**

```sh
git clone https://github.com/nyxon-tech/vpnopsnyx ~/.claude/skills/vpnopsnyx
```

**Codex**

```sh
git clone https://github.com/nyxon-tech/vpnopsnyx ~/.codex/skills/vpnopsnyx
```

**Any other agent:** clone it and point the agent at [`SKILL.md`](SKILL.md). See [docs/agent-compatibility.md](docs/agent-compatibility.md). To update, run `git pull` in the same folder.

Then just ask, in any language:

```text
check every server and tell me what my customers feel
Germany is slow since last night, find out why
it works on Wi-Fi but not on MTS mobile data, what changed?
a customer on Happ cannot connect, what do I tell them?
are we under DDoS right now?
move the panel to a new server without losing users
```

## What it covers

| | |
| --- | --- |
| **[Panels](guides/panels/README.md)** | Install, API, backup, upgrade, troubleshooting and moving users. 3x-ui, x-ui, PasarGuard, Marzban, Marzneshin, Remnawave, Hiddify, S-UI, Rebecca, GoGuard, WGDashboard, wg-easy, MikroTik, Xboard, V2Board, SSPanel, OpenVPN, SoftEther and more. |
| **[Tunnels and relays](guides/tunnels/README.md)** | Configs for both ends and how to choose by measured facts. DNAT, GRE, IPIP, SIT, VXLAN, Backhaul, BackPack, rathole, FRP, GOST, Paqet, WireGuard, wstunnel, Chisel, SSH, DaggerConnect and more. |
| **[Direct methods](guides/direct/README.md)** | Connections without a relay: Reality, XHTTP and WebSocket behind a CDN, Hysteria2, TUIC, Trojan, Shadowsocks, WireGuard, AmneziaWG, OpenVPN, L2TP, IKEv2, SSTP, SSH, Workers, WARP and routing rules. |
| **[Client apps](guides/clients/README.md)** | Which app for which phone, import links, subscription formats and headers, and ready answers for customers. Happ, Hiddify, v2rayNG, v2rayN, Streisand, V2Box, Throne, sing-box, Clash family, WireGuard and more. |
| **[DDoS and security](guides/security/README.md)** | Tell an attack from a busy evening, limit per source without cutting mobile carriers, key-only SSH with an automatic undo, break-ins, leaked secrets and abuse tickets. |
| **[Servers](guides/server/README.md)** | Everyday commands, tools worth installing, backups that really restore, monitoring that reaches you, capacity, quotas, safe upgrades, moving and retiring servers, dedicated KVM hosts and Virtualizor. |

Also inside: [Cloudflare and DNS](references/cloudflare.md), [gaming and smart DNS](references/gaming-and-dns.md), [connecting sales bots to panels](references/bot-panel-integration.md), and [113 real incidents](references/incidents.md) with how each one was found.

## Country by country

Filtering differs by country, carrier and month. Each country has its own dated page, and the agent opens the right one.

|  | What gets blocked, how to tell | Relays and entry servers | Panels and tools used there | Ready support replies |
| --- | --- | --- | --- | --- |
| **Iran** | [Filtering in Iran](references/iran-filtering.md) | [Tunnel chooser](guides/tunnels/README.md) | [Panels](guides/panels/README.md) | [Persian](guides/clients/support-playbook.md) |
| **Russia** | [TSPU, whitelists, the 16 KB freeze](references/russia-filtering.md) | [Russian entry servers](guides/tunnels/russia-entry-relays.md) | [Russian-speaking ecosystem](guides/panels/russian-ecosystem.md) | [Russian](guides/clients/support-playbook-ru.md) |
| **China** | [GFW, carrier routes, CN2 and IEPL](references/china-filtering.md) | [Mainland and Hong Kong entries](guides/tunnels/china-relays.md) | [Xboard and V2Board](guides/panels/xboard-v2board.md), [SSPanel](guides/panels/sspanel-uim.md), [more](guides/panels/chinese-ecosystem.md) | [Chinese](guides/clients/support-playbook-zh.md) |
| **Everywhere else** | [Turkey, Pakistan, the Gulf, India, hotel and office networks](references/filtering-worldwide.md) | [Tunnel chooser](guides/tunnels/README.md) | [Self-hosted classics](guides/panels/self-hosted-classics.md) | [English](guides/clients/support-playbook.md) |

## Start from the symptom

| You say | The agent starts here |
| --- | --- |
| "a location is slow or dead" | [Wedged tunnels, dead legs, weighted splits](references/tunnels.md) |
| "everything through one relay is dead" | [Quota, then the international path, then the tunnel](references/capacity.md) |
| "a customer cannot connect" | [Support playbook](guides/clients/support-playbook.md) |
| "the subscription does not update" | [Subscriptions](guides/clients/subscriptions.md) |
| "the bot cannot create or renew users" | [Bot and panel integration](references/bot-panel-integration.md) |
| "are we under attack?" | [DDoS runbook](guides/security/ddos.md) |
| "we were hacked" or an abuse ticket | [Incident response](guides/security/incident-response.md) |
| "I have to move or rebuild a server" | [Node lifecycle](references/node-lifecycle.md) |

## How it works

<p align="center">
  <img src="./assets/readme/how-it-works.svg" width="100%" alt="Users reach an in-country relay through a DNS name, the relay forwards to a foreign exit over a tunnel, and a panel manages the exit. VPNOpsNyx measures each layer and changes nothing without the operator's approval">
</p>

- **Measure bytes, not status codes.** Every path is judged by how much data arrives, from probes in another datacenter. A relay that tests itself proves nothing.
- **One test is not a verdict.** A location split over three exits passes two tests out of three with a dead leg. The scripts repeat each test and print the ratio.
- **Two probes before any DNS change,** and at least two working relays behind every location.
- **Test on a spare port, then switch.** The old path stays up for rollback.
- **Read-only until you approve.** The agent never prints or stores credentials, and records how to undo every change.

## Scripts

Small, readable helpers in [`scripts/`](scripts/README.md). Every one says in its header what it changes and how to undo it.

| Script | What it answers |
| --- | --- |
| [`relay/data_matrix.sh`](scripts/relay/data_matrix.sh) | Does every relay deliver data to every location? |
| [`relay/split_legs.sh`](scripts/relay/split_legs.sh) | Which exit behind a split location is dead? |
| [`node/ddos_triage.sh`](scripts/node/ddos_triage.sh) | Is this an attack, and from where? |
| [`node/edge_guard.sh`](scripts/node/edge_guard.sh) | Limits per source: count first, enforce with an automatic undo, then keep. |
| [`node/security_audit.sh`](scripts/node/security_audit.sh) | What on this server is open, old or readable by everyone? |
| [`node/ssh_harden.sh`](scripts/node/ssh_harden.sh) | Key-only SSH that undoes itself if you lock yourself out. |

<details>
<summary><b>What is in the repository</b></summary>

| Path | What it holds |
| --- | --- |
| [`SKILL.md`](SKILL.md) | Agent entrypoint: safety rules, symptom table, routing. |
| [`guides/`](guides/) | Runbooks: [panels](guides/panels/README.md), [tunnels](guides/tunnels/README.md), [direct methods](guides/direct/README.md), [client apps](guides/clients/README.md), [security](guides/security/README.md), [servers](guides/server/README.md). |
| [`references/`](references/README.md) | Architecture, incidents, capacity, filtering, Cloudflare, node lifecycle, PasarGuard internals, bots, gaming and DNS. |
| [`scripts/`](scripts/README.md) | Field-tested helpers, read-only ones first. |
| [`registries/`](registries/) | JSON inventories of panels, cores, tunnels, clients and tools. |
| [`docs/`](docs/) | Install and networking recipes, source log, monthly field observations, maintenance. |
| [`templates/fleet-inventory.example.md`](templates/fleet-inventory.example.md) | Private inventory template. Never commit a filled-in copy. |

</details>

<details>
<summary><b>Questions</b></summary>

**Will the agent change my servers on its own?** No. It stays read-only until you approve a specific change, and every change comes with its rollback.

**Does the repository contain IPs, keys or subscription links?** No. CI rejects any commit with a public server address, a private key or a token. Keep your own inventory private.

**Are the install commands safe to run?** Commands checked against upstream sources carry the date of the check. Third-party installers are labelled, and the agent reads them before use.

**Was everything tested on live servers?** No. Notes marked `operator-observed` come from real fleets, `(verify)` marks what could not be confirmed, and the formal [lab matrix](docs/lab-and-benchmark-program.md) has not been run yet.

**Which agents does it work with?** Claude Code and Codex out of the box, and any agent that can read Markdown and run shell commands.

</details>

## Community

VPNOpsNyx stands on the public work of people who keep VPN, proxy, routing and anti-censorship tools open, in Iran, Russia, China and everywhere else.

**Worldwide projects and research:** [XTLS](https://github.com/XTLS) · [SagerNet](https://github.com/SagerNet) · [v2fly](https://github.com/v2fly) · [MetaCubeX](https://github.com/MetaCubeX) · [HyNetworks](https://github.com/HyNetworks) · [shadowsocks](https://github.com/shadowsocks) · [klzgrad](https://github.com/klzgrad) · [WireGuard](https://github.com/WireGuard) · [amnezia-vpn](https://github.com/amnezia-vpn) · [OpenVPN](https://github.com/OpenVPN) · [strongswan](https://github.com/strongswan) · [libreswan](https://github.com/libreswan) · [OutlineFoundation](https://github.com/OutlineFoundation) · [hwdsl2](https://github.com/hwdsl2) · [Nyr](https://github.com/Nyr) · [angristan](https://github.com/angristan) · [pivpn](https://github.com/pivpn) · [trailofbits](https://github.com/trailofbits) · [wg-easy](https://github.com/wg-easy) · [WGDashboard](https://github.com/WGDashboard) · [juanfont](https://github.com/juanfont) · [netbirdio](https://github.com/netbirdio) · [slackhq](https://github.com/slackhq) · [net4people](https://github.com/net4people) · [ooni](https://github.com/ooni) · [citizenlab](https://github.com/citizenlab) · [gfw-report](https://github.com/gfw-report) · [censoredplanet](https://github.com/censoredplanet) · [RIPE-NCC](https://github.com/RIPE-NCC) · [refraction-networking](https://github.com/refraction-networking) · [water-transports](https://github.com/water-transports) · [Psiphon-Labs](https://github.com/Psiphon-Labs) · [Psiphon-Inc](https://github.com/Psiphon-Inc) · [tladesignz](https://github.com/tladesignz) · [erebe](https://github.com/erebe) · [cbeuw](https://github.com/cbeuw) · [mullvad](https://github.com/mullvad) · [passteque](https://github.com/passteque) · [2dust](https://github.com/2dust) · [wgtunnel](https://github.com/wgtunnel)

**Widely used by Persian-speaking operators:** erfjabplus · [AsanFillter](https://github.com/AsanFillter) · [rezazoom](https://github.com/rezazoom) · [azavaxhuman](https://github.com/azavaxhuman) · [ircfspace](https://github.com/ircfspace) · [primeZdev](https://github.com/primeZdev) · [ppouria](https://github.com/ppouria) · [MHSanaei](https://github.com/MHSanaei) · [Azumi67](https://github.com/Azumi67) · [PasarGuard](https://github.com/PasarGuard) · [vpaneladmin](https://github.com/vpaneladmin) · [Gozargah](https://github.com/Gozargah) · [marzneshin](https://github.com/marzneshin) · [hiddify](https://github.com/hiddify) · [alireza0](https://github.com/alireza0) · [Musixal](https://github.com/Musixal) · [behzadea12](https://github.com/behzadea12) · [opiran-club](https://github.com/opiran-club) · [itsFLoKi](https://github.com/itsFLoKi) · [AminMGMT](https://github.com/AminMGMT)

**Widely used by Russian-speaking operators:** [bol-van](https://github.com/bol-van) · [Flowseal](https://github.com/Flowseal) · [ValdikSS](https://github.com/ValdikSS) · [hufrea](https://github.com/hufrea) · [romanvht](https://github.com/romanvht) · [nfqws](https://github.com/nfqws) · [runetfreedom](https://github.com/runetfreedom) · [1andrevich](https://github.com/1andrevich) · [hydraponique](https://github.com/hydraponique) · [hxehex](https://github.com/hxehex) · [C24Be](https://github.com/C24Be) · [itdoginfo](https://github.com/itdoginfo) · [podkop-net](https://github.com/podkop-net) · [Slava-Shchipunov](https://github.com/Slava-Shchipunov) · [jameszeroX](https://github.com/jameszeroX) · [zxc-rv](https://github.com/zxc-rv) · [hoaxisr](https://github.com/hoaxisr) · [Ground-Zerro](https://github.com/Ground-Zerro) · [timbrs](https://github.com/timbrs) · [hyperion-cs](https://github.com/hyperion-cs) · [Runnin4ik](https://github.com/Runnin4ik) · [MarkSinD](https://github.com/MarkSinD) · [LowderPlay](https://github.com/LowderPlay) · [xtclovver](https://github.com/xtclovver) · [remnawave](https://github.com/remnawave) · [eGamesAPI](https://github.com/eGamesAPI) · [DigneZzZ](https://github.com/DigneZzZ) · [distillium](https://github.com/distillium) · [legiz-ru](https://github.com/legiz-ru) · [remnashop](https://github.com/remnashop) · [BEDOLAGA-DEV](https://github.com/BEDOLAGA-DEV) · [kutovoys](https://github.com/kutovoys) · [bivlked](https://github.com/bivlked) · [r-slashslash](https://github.com/r-slashslash)

**Widely used by Chinese-speaking operators:** [anytls](https://github.com/anytls) · [ihciah](https://github.com/ihciah) · [enfein](https://github.com/enfein) · [juicity](https://github.com/juicity) · [Itsusinn](https://github.com/Itsusinn) · [daeuniverse](https://github.com/daeuniverse) · [cedar2025](https://github.com/cedar2025) · [wyx2685](https://github.com/wyx2685) · [Anankke](https://github.com/Anankke) · [perfect-panel](https://github.com/perfect-panel) · [ProxyPanel](https://github.com/ProxyPanel) · [clash-verge-rev](https://github.com/clash-verge-rev) · [concord-net](https://github.com/concord-net) · [GUI-for-Cores](https://github.com/GUI-for-Cores) · [vernesong](https://github.com/vernesong) · [Openwrt-Passwall](https://github.com/Openwrt-Passwall) · [immortalwrt](https://github.com/immortalwrt) · [nikkinikki-org](https://github.com/nikkinikki-org) · [juewuy](https://github.com/juewuy) · [sub-store-org](https://github.com/sub-store-org) · [Loyalsoldier](https://github.com/Loyalsoldier) · [ACL4SSR](https://github.com/ACL4SSR) · [gaoyifan](https://github.com/gaoyifan) · [felixonmars](https://github.com/felixonmars) · [SukkaW](https://github.com/SukkaW) · [pymumu](https://github.com/pymumu) · [fscarmen](https://github.com/fscarmen) · [mack-a](https://github.com/mack-a) · [233boy](https://github.com/233boy) · [nxtrace](https://github.com/nxtrace) · [go-gost](https://github.com/go-gost) · [zhboner](https://github.com/zhboner)

Being listed means thanks and source attribution. It is not a security endorsement and says nothing about anyone's nationality. The full list with repositories is in [registries/community.json](registries/community.json), with notes in [docs/community-review.md](docs/community-review.md).

## Contribute

New panels, tunnels, client apps, verified install steps, safer rollbacks, source corrections and translations are welcome. Open a pull request to `nyxon-tech/vpnopsnyx` with links to authoritative sources. Read [CONTRIBUTING.md](CONTRIBUTING.md) first, and never include credentials, subscription URLs, production IPs or user data.

MIT licensed. Unofficial and not affiliated with any panel, tunnel or VPN project it documents. The banner shows an example session, not a live fleet.

<p align="center">
  <a href="https://nyxon.tech/en/work/vpnopsnyx"><img src="./assets/readme/made-by-nyxon.svg" width="250" alt="Made by Nyxon"></a>
</p>
