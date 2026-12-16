<p align="center">
  <a href="https://nyxon.tech/en/work/vpnopsnyx"><img src="./assets/readme/banner-en.jpg" width="100%" alt="VPNOpsNyx banner: lit tunnels cross dark water from a few relay towers to a row of far exit towers"></a>
</p>

<h1 align="center">VPNOpsNyx</h1>

<p align="center">
  The operator skill that lets Claude, Codex and other AI agents run a VPN fleet:<br>
  panels, tunnels, relays, client apps and servers, checked with real bytes and changed only with your OK.
</p>

<p align="center">
  <a href="https://nyxon.tech/en/work/vpnopsnyx"><b>Project page on nyxon.tech</b></a> · <a href="#install">Install</a> · <a href="#start-from-the-symptom">Start from a symptom</a> · <a href="#what-it-covers">What it covers</a>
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

<p align="center">
  <img src="./assets/readme/hero.png" width="100%" alt="An agent session: a relay-by-exit matrix measured in delivered bytes, the health of two panels, and a DNS change waiting for the operator's approval">
</p>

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
a customer on Happ cannot connect, what do I tell them?
are we under DDoS right now?
move the panel to a new server without losing users
```

## What it covers

<table>
  <tr>
    <td width="50%" valign="top">
      <a href="guides/panels/README.md"><img src="./assets/readme/card-panels.jpg" width="100%" alt="Illustration: a control desk with five lit tubes leading to five towers"></a>
      <h3><a href="guides/panels/README.md">Panels</a></h3>
      Install, API, backup, upgrade, troubleshooting and moving users. 3x-ui, x-ui, PasarGuard, Marzban, Marzneshin, Remnawave, Hiddify, S-UI, Rebecca, GoGuard, WGDashboard, wg-easy, MikroTik, IBSng, OpenVPN, SoftEther and more.
    </td>
    <td width="50%" valign="top">
      <a href="guides/tunnels/README.md"><img src="./assets/readme/card-tunnels.jpg" width="100%" alt="Illustration: four different kinds of lit tubes crossing a gap between two cliffs"></a>
      <h3><a href="guides/tunnels/README.md">Tunnels and relays</a></h3>
      Configs for both ends and how to choose by measured facts. DNAT, GRE, IPIP, SIT, VXLAN, Backhaul, BackPack, rathole, FRP, GOST, Paqet, WireGuard, wstunnel, Chisel, SSH, DaggerConnect and more.
    </td>
  </tr>
  <tr>
    <td width="50%" valign="top">
      <a href="guides/direct/README.md"><img src="./assets/readme/card-direct.jpg" width="100%" alt="Illustration: one lit line running straight from a small house to a tall tower"></a>
      <h3><a href="guides/direct/README.md">Direct methods</a></h3>
      Connections without a relay: Reality, XHTTP and WebSocket behind a CDN, Hysteria2, TUIC, Trojan, Shadowsocks, WireGuard, AmneziaWG, OpenVPN, L2TP, IKEv2, SSTP, SSH, Workers, WARP and routing rules.
    </td>
    <td width="50%" valign="top">
      <a href="guides/clients/README.md"><img src="./assets/readme/card-clients.jpg" width="100%" alt="Illustration: a phone, a tablet and a laptop joined to one lit tube"></a>
      <h3><a href="guides/clients/README.md">Client apps</a></h3>
      Which app for which phone, import links, subscription formats and headers, and ready answers for customers. Happ, Hiddify, v2rayNG, v2rayN, Streisand, V2Box, Throne, sing-box, Clash family, WireGuard and more.
    </td>
  </tr>
  <tr>
    <td width="50%" valign="top">
      <a href="guides/security/README.md"><img src="./assets/readme/card-security.jpg" width="100%" alt="Illustration: dark pellets bounce off a glass dome over a quiet group of towers"></a>
      <h3><a href="guides/security/README.md">DDoS and security</a></h3>
      Tell an attack from a busy evening, limit per source without cutting mobile carriers, key-only SSH with an automatic undo, break-ins, leaked secrets and abuse tickets.
    </td>
    <td width="50%" valign="top">
      <a href="guides/server/README.md"><img src="./assets/readme/card-servers.jpg" width="100%" alt="Illustration: a tower opened like a doll's house, with tidy shelves of small servers"></a>
      <h3><a href="guides/server/README.md">Servers</a></h3>
      Everyday commands, tools worth installing, backups that really restore, monitoring that reaches you, capacity, quotas, safe upgrades, moving and retiring servers.
    </td>
  </tr>
</table>

Also inside: [filtering in Iran](references/iran-filtering.md), [Cloudflare and DNS](references/cloudflare.md), [gaming and smart DNS](references/gaming-and-dns.md), [connecting sales bots to panels](references/bot-panel-integration.md), and [113 real incidents](references/incidents.md) with how each one was found.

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

VPNOpsNyx stands on the public work of maintainers who keep VPN, proxy, routing and anti-censorship tools open. Their repositories informed the community registry and source review:

erfjabplus · [AsanFillter](https://github.com/AsanFillter) · [rezazoom](https://github.com/rezazoom) · [azavaxhuman](https://github.com/azavaxhuman) · [ircfspace](https://github.com/ircfspace) · [primeZdev](https://github.com/primeZdev) · [ppouria](https://github.com/ppouria) · [MHSanaei](https://github.com/MHSanaei)

And the panels, tunnels and tools referenced throughout:

[Azumi67](https://github.com/Azumi67) · [PasarGuard](https://github.com/PasarGuard) · [vpaneladmin](https://github.com/vpaneladmin) · [Gozargah](https://github.com/Gozargah) · [marzneshin](https://github.com/marzneshin) · [hiddify](https://github.com/hiddify) · [remnawave](https://github.com/remnawave) · [alireza0](https://github.com/alireza0) · [Musixal](https://github.com/Musixal) · [behzadea12](https://github.com/behzadea12) · [opiran-club](https://github.com/opiran-club) · [itsFLoKi](https://github.com/itsFLoKi) · [AminMGMT](https://github.com/AminMGMT)

Inclusion is recognition and source attribution, not a security endorsement. See [docs/community-review.md](docs/community-review.md) for repository-level notes.

## Contribute

New panels, tunnels, client apps, verified install steps, safer rollbacks, source corrections and translations are welcome. Open a pull request to `nyxon-tech/vpnopsnyx` with links to authoritative sources. Read [CONTRIBUTING.md](CONTRIBUTING.md) first, and never include credentials, subscription URLs, production IPs or user data.

MIT licensed. Unofficial and not affiliated with any panel, tunnel or VPN project it documents. The banner and the six section pictures are AI-generated illustrations, not photographs of real servers.

<p align="center">
  <a href="https://nyxon.tech/en/work/vpnopsnyx"><img src="./assets/readme/made-by-nyxon.svg" width="250" alt="Made by Nyxon"></a>
</p>
