<p align="center">
  <a href="https://nyxon.tech/en/work/vpnopsnyx"><img src="./assets/readme/banner-zh.svg" width="100%" alt="VPNOpsNyx：让 AI 智能体运维 VPN 集群的技能。示例会话测试伊朗、俄罗斯和中国的中继到六个出口的连通性，发现一条丢包线路和一个失效分支，并在修改 DNS 前等待批准"></a>
</p>

<h1 align="center">VPNOpsNyx</h1>

<p align="center">
  让 Claude、Codex 和其他 AI 智能体运维 VPN 集群的技能：<br>
  面板、隧道、中继、客户端和服务器。用真实字节检验，只有你同意才会改动。
</p>

<p align="center">
  <a href="https://nyxon.tech/en/work/vpnopsnyx"><b>nyxon.tech 项目主页</b></a> · <a href="#install">安装</a> · <a href="#symptoms">从症状开始</a> · <a href="#covers">涵盖内容</a> · <a href="#countries">中国、俄罗斯、伊朗</a>
</p>

<p align="center">
  <a href="https://github.com/nyxon-tech/vpnopsnyx/actions/workflows/quality.yml"><img src="https://img.shields.io/github/actions/workflow/status/nyxon-tech/vpnopsnyx/quality.yml?branch=main&style=flat-square&color=a8b2ff&labelColor=303345&label=checks" alt="Checks"></a>
  <img src="https://img.shields.io/badge/version-1.0.0-a8b2ff?style=flat-square&labelColor=303345" alt="Version 1.0.0">
  <img src="https://img.shields.io/badge/Claude%20%C2%B7%20Codex%20%C2%B7%20any%20agent-a8b2ff?style=flat-square&labelColor=303345" alt="Claude, Codex and any agent">
  <a href="./LICENSE"><img src="https://img.shields.io/badge/license-MIT-a8b2ff?style=flat-square&labelColor=303345" alt="MIT license"></a>
</p>

<p align="center">
  <a href="README.md">English</a> · <a href="README.fa.md">فارسی</a> · <a href="README.ru.md">Русский</a> · <b>简体中文</b>
</p>

VPN 集群的故障往往不会出现在状态页上。中继返回 `200`，却在 15 KB 之后卡住。隧道能 ping 通，却传不了数据。一个地区背后的三个出口坏了一个，只有三分之一的客户来投诉。

**VPNOpsNyx** 把资深运维人员脑中的经验交给你的 AI 智能体。它用实际送达的字节测量每条路径，找出原因，给出修复方案和回滚办法，然后等你点头。它不是 VPN，不是隧道，也不是面板，而是任何智能体都能读取的 Markdown、JSON 和小脚本。

<a id="install"></a>

## 安装

**Claude Code**

```sh
git clone https://github.com/nyxon-tech/vpnopsnyx ~/.claude/skills/vpnopsnyx
```

**Codex**

```sh
git clone https://github.com/nyxon-tech/vpnopsnyx ~/.codex/skills/vpnopsnyx
```

**其他智能体：** 克隆仓库，让智能体读取 [`SKILL.md`](SKILL.md)。参见 [docs/agent-compatibility.md](docs/agent-compatibility.md)。更新时在同一目录运行 `git pull`。

然后用任何语言直接提问：

```text
检查所有服务器，告诉我客户现在的实际体验
德国从昨晚开始变慢，找出原因
晚高峰香港入口丢包，是线路问题还是服务器问题？
有客户用 Happ 连不上，我该怎么回复？
我们现在是不是被 DDoS 了？
把面板迁到新服务器，不能丢用户
```

<a id="covers"></a>

## 涵盖内容

| | |
| --- | --- |
| **[面板](guides/panels/README.md)** | 安装、API、备份、升级、排障和用户迁移。Xboard、V2Board、SSPanel、PPanel、3x-ui、x-ui、S-UI、Remnawave、Marzban、PasarGuard、Hiddify、WGDashboard、wg-easy、MikroTik、OpenVPN、SoftEther 等。 |
| **[隧道与中继](guides/tunnels/README.md)** | 两端的配置，以及按实测结果选择。DNAT、GRE、IPIP、SIT、VXLAN、Backhaul、BackPack、rathole、FRP、GOST、Paqet、WireGuard、wstunnel、Chisel、SSH、DaggerConnect 等。 |
| **[直连方式](guides/direct/README.md)** | 不经中继的连接：Reality、CDN 后的 XHTTP 与 WebSocket、Hysteria2、TUIC、Trojan、Shadowsocks、WireGuard、AmneziaWG、OpenVPN、L2TP、IKEv2、SSTP、SSH、Workers、WARP 和路由规则。 |
| **[客户端](guides/clients/README.md)** | 什么手机用什么应用、导入链接、订阅格式与响应头，以及可直接发给客户的答复。Happ、Hiddify、v2rayNG、v2rayN、Streisand、V2Box、Throne、sing-box、Clash 系列、WireGuard 等。 |
| **[DDoS 与安全](guides/security/README.md)** | 区分攻击和晚高峰，按来源限速而不误伤移动运营商，带自动撤销的纯密钥 SSH，以及入侵、密钥泄露和滥用投诉的处理。 |
| **[服务器](guides/server/README.md)** | 日常命令、值得安装的工具、真正能恢复的备份、能送达的监控告警、容量、流量配额、安全升级、服务器迁移与下线、独立 KVM 宿主机与 Virtualizor。 |

还包括：[Cloudflare 与 DNS](references/cloudflare.md)、[游戏与智能 DNS](references/gaming-and-dns.md)、[销售机器人与面板对接](references/bot-panel-integration.md)，以及 [113 起真实故障](references/incidents.md)和各自的排查过程。

<a id="countries"></a>

## 按国家查看

不同国家、运营商和月份的封锁情况各不相同，因此每个国家都有单独的、标明日期的页面，智能体会打开对应的那一页。

|  | 封锁了什么，如何判断 | 中继与入口服务器 | 当地常用面板与工具 | 现成的客服回复 |
| --- | --- | --- | --- | --- |
| **中国** | [GFW、运营商线路、CN2 与 IEPL](references/china-filtering.md) | [大陆与香港入口](guides/tunnels/china-relays.md) | [Xboard 与 V2Board](guides/panels/xboard-v2board.md), [SSPanel](guides/panels/sspanel-uim.md), [更多](guides/panels/chinese-ecosystem.md) | [中文](guides/clients/support-playbook-zh.md) |
| **俄罗斯** | [TSPU、白名单、16 KB 后中断](references/russia-filtering.md) | [俄罗斯入口服务器](guides/tunnels/russia-entry-relays.md) | [俄语生态](guides/panels/russian-ecosystem.md) | [俄语](guides/clients/support-playbook-ru.md) |
| **伊朗** | [伊朗的网络过滤](references/iran-filtering.md) | [选择隧道](guides/tunnels/README.md) | [面板](guides/panels/README.md) | [波斯语](guides/clients/support-playbook.md) |
| **其他国家** | [土耳其、巴基斯坦、海湾国家、印度等](references/filtering-worldwide.md) | [选择隧道](guides/tunnels/README.md) | [经典自建项目](guides/panels/self-hosted-classics.md) | [英语](guides/clients/support-playbook.md) |

<a id="symptoms"></a>

## 从症状开始

| 你说 | 智能体从这里开始 |
| --- | --- |
| “某个地区很慢或断了” | [卡死的隧道、失效的分支、按权重分流](references/tunnels.md) |
| “经过某个中继的全断了” | [先查配额，再查国际链路，最后查隧道](references/capacity.md) |
| “客户连不上” | [客服手册](guides/clients/support-playbook.md) |
| “订阅无法更新” | [订阅](guides/clients/subscriptions.md) |
| “机器人无法创建或续期用户” | [机器人与面板对接](references/bot-panel-integration.md) |
| “我们被攻击了吗？” | [DDoS 手册](guides/security/ddos.md) |
| “我们被入侵了”或收到滥用投诉 | [事件响应](guides/security/incident-response.md) |
| “要迁移或重装服务器” | [节点生命周期](references/node-lifecycle.md) |

## 工作原理

<p align="center">
  <img src="./assets/readme/how-it-works.svg" width="100%" alt="用户通过 DNS 名称到达境内中继，中继经隧道转发到境外出口，出口由面板管理。VPNOpsNyx 测量每一层，未经运维人员批准不做任何改动">
</p>

- **测量字节，而不是状态码。** 从另一数据中心的探针出发，以实际送达的数据量判断路径。中继自己测自己说明不了问题。
- **一次测试不是结论。** 分到三个出口的地区即使坏了一个分支，三次测试也能过两次。脚本会重复测试并给出成功率。
- **修改 DNS 前先用两个探针确认，** 每个地区背后至少保留两个可用中继。
- **先在备用端口测试，再切换。** 旧路径保留用于回滚。
- **未经批准只读。** 智能体不会打印或保存凭据，并记录每项改动的撤销方法。

## 脚本

[`scripts/`](scripts/README.md) 中的小工具简短易读。每个文件开头都写明它会改什么、如何撤销。

| 脚本 | 回答什么问题 |
| --- | --- |
| [`relay/data_matrix.sh`](scripts/relay/data_matrix.sh) | 每个中继都能把数据送到每个地区吗？ |
| [`relay/split_legs.sh`](scripts/relay/split_legs.sh) | 分流地区背后哪个出口坏了？ |
| [`node/ddos_triage.sh`](scripts/node/ddos_triage.sh) | 这是攻击吗？来自哪里？ |
| [`node/edge_guard.sh`](scripts/node/edge_guard.sh) | 按来源限速：先只计数，再启用并自动撤销，最后永久保留。 |
| [`node/security_audit.sh`](scripts/node/security_audit.sh) | 这台服务器上有什么是开放的、过时的或人人可读的？ |
| [`node/ssh_harden.sh`](scripts/node/ssh_harden.sh) | 纯密钥 SSH，万一把自己锁在外面会自动撤销。 |

<details>
<summary><b>仓库内容</b></summary>

| 路径 | 内容 |
| --- | --- |
| [`SKILL.md`](SKILL.md) | 智能体入口：安全规则、症状表、路由。 |
| [`guides/`](guides/) | 手册：[面板](guides/panels/README.md)、[隧道](guides/tunnels/README.md)、[直连方式](guides/direct/README.md)、[客户端](guides/clients/README.md)、[安全](guides/security/README.md)、[服务器](guides/server/README.md)。 |
| [`references/`](references/README.md) | 架构、故障、容量、过滤、Cloudflare、节点生命周期、PasarGuard 内部机制、机器人、游戏与 DNS。 |
| [`scripts/`](scripts/README.md) | 经过实战的小工具，只读的排在前面。 |
| [`registries/`](registries/) | 面板、核心、隧道、客户端和工具的 JSON 清单。 |
| [`docs/`](docs/) | 安装与网络方案、来源日志、每月现场记录、维护。 |
| [`templates/fleet-inventory.example.md`](templates/fleet-inventory.example.md) | 私有服务器清单模板。切勿提交填写后的文件。 |

</details>

<details>
<summary><b>常见问题</b></summary>

**智能体会自行改动我的服务器吗？** 不会。在你批准某项具体改动之前它只读取信息，而且每项改动都有回滚办法。

**仓库里有 IP、密钥或订阅链接吗？** 没有。CI 会拒绝任何含有公网服务器地址、私钥或令牌的提交。请把自己的清单保存在私有位置。

**安装命令安全吗？** 与上游来源核对过的命令标有核对日期。第三方安装脚本会注明，智能体会先阅读再使用。

**所有内容都在真实服务器上测试过吗？** 没有。标注 `operator-observed` 的来自真实集群，`(verify)` 表示未能确认，正式的[实验矩阵](docs/lab-and-benchmark-program.md)尚未运行。

**支持哪些智能体？** Claude Code 和 Codex 开箱即用，其他能读取 Markdown 并运行 shell 命令的智能体也可以。

</details>

## 社区

VPNOpsNyx 建立在许多维护者的公开工作之上。他们来自中文、俄语、波斯语和全球社区，让 VPN、代理、路由和反审查工具保持开放。

**中文运维者常用:** [anytls](https://github.com/anytls) · [ihciah](https://github.com/ihciah) · [enfein](https://github.com/enfein) · [juicity](https://github.com/juicity) · [Itsusinn](https://github.com/Itsusinn) · [daeuniverse](https://github.com/daeuniverse) · [cedar2025](https://github.com/cedar2025) · [wyx2685](https://github.com/wyx2685) · [Anankke](https://github.com/Anankke) · [perfect-panel](https://github.com/perfect-panel) · [ProxyPanel](https://github.com/ProxyPanel) · [clash-verge-rev](https://github.com/clash-verge-rev) · [concord-net](https://github.com/concord-net) · [GUI-for-Cores](https://github.com/GUI-for-Cores) · [vernesong](https://github.com/vernesong) · [Openwrt-Passwall](https://github.com/Openwrt-Passwall) · [immortalwrt](https://github.com/immortalwrt) · [nikkinikki-org](https://github.com/nikkinikki-org) · [juewuy](https://github.com/juewuy) · [sub-store-org](https://github.com/sub-store-org) · [Loyalsoldier](https://github.com/Loyalsoldier) · [ACL4SSR](https://github.com/ACL4SSR) · [gaoyifan](https://github.com/gaoyifan) · [felixonmars](https://github.com/felixonmars) · [SukkaW](https://github.com/SukkaW) · [pymumu](https://github.com/pymumu) · [fscarmen](https://github.com/fscarmen) · [mack-a](https://github.com/mack-a) · [233boy](https://github.com/233boy) · [nxtrace](https://github.com/nxtrace) · [go-gost](https://github.com/go-gost) · [zhboner](https://github.com/zhboner)

**全球项目与研究:** [XTLS](https://github.com/XTLS) · [SagerNet](https://github.com/SagerNet) · [v2fly](https://github.com/v2fly) · [MetaCubeX](https://github.com/MetaCubeX) · [HyNetworks](https://github.com/HyNetworks) · [shadowsocks](https://github.com/shadowsocks) · [klzgrad](https://github.com/klzgrad) · [WireGuard](https://github.com/WireGuard) · [amnezia-vpn](https://github.com/amnezia-vpn) · [OpenVPN](https://github.com/OpenVPN) · [strongswan](https://github.com/strongswan) · [libreswan](https://github.com/libreswan) · [OutlineFoundation](https://github.com/OutlineFoundation) · [hwdsl2](https://github.com/hwdsl2) · [Nyr](https://github.com/Nyr) · [angristan](https://github.com/angristan) · [pivpn](https://github.com/pivpn) · [trailofbits](https://github.com/trailofbits) · [wg-easy](https://github.com/wg-easy) · [WGDashboard](https://github.com/WGDashboard) · [juanfont](https://github.com/juanfont) · [netbirdio](https://github.com/netbirdio) · [slackhq](https://github.com/slackhq) · [net4people](https://github.com/net4people) · [ooni](https://github.com/ooni) · [citizenlab](https://github.com/citizenlab) · [gfw-report](https://github.com/gfw-report) · [censoredplanet](https://github.com/censoredplanet) · [RIPE-NCC](https://github.com/RIPE-NCC) · [refraction-networking](https://github.com/refraction-networking) · [water-transports](https://github.com/water-transports) · [Psiphon-Labs](https://github.com/Psiphon-Labs) · [Psiphon-Inc](https://github.com/Psiphon-Inc) · [tladesignz](https://github.com/tladesignz) · [erebe](https://github.com/erebe) · [cbeuw](https://github.com/cbeuw) · [mullvad](https://github.com/mullvad) · [passteque](https://github.com/passteque) · [2dust](https://github.com/2dust) · [wgtunnel](https://github.com/wgtunnel)

**波斯语运维者常用:** erfjabplus · [AsanFillter](https://github.com/AsanFillter) · [rezazoom](https://github.com/rezazoom) · [azavaxhuman](https://github.com/azavaxhuman) · [ircfspace](https://github.com/ircfspace) · [primeZdev](https://github.com/primeZdev) · [ppouria](https://github.com/ppouria) · [MHSanaei](https://github.com/MHSanaei) · [Azumi67](https://github.com/Azumi67) · [PasarGuard](https://github.com/PasarGuard) · [vpaneladmin](https://github.com/vpaneladmin) · [Gozargah](https://github.com/Gozargah) · [marzneshin](https://github.com/marzneshin) · [hiddify](https://github.com/hiddify) · [alireza0](https://github.com/alireza0) · [Musixal](https://github.com/Musixal) · [behzadea12](https://github.com/behzadea12) · [opiran-club](https://github.com/opiran-club) · [itsFLoKi](https://github.com/itsFLoKi) · [AminMGMT](https://github.com/AminMGMT)

**俄语运维者常用:** [bol-van](https://github.com/bol-van) · [Flowseal](https://github.com/Flowseal) · [ValdikSS](https://github.com/ValdikSS) · [hufrea](https://github.com/hufrea) · [romanvht](https://github.com/romanvht) · [nfqws](https://github.com/nfqws) · [runetfreedom](https://github.com/runetfreedom) · [1andrevich](https://github.com/1andrevich) · [hydraponique](https://github.com/hydraponique) · [hxehex](https://github.com/hxehex) · [C24Be](https://github.com/C24Be) · [itdoginfo](https://github.com/itdoginfo) · [podkop-net](https://github.com/podkop-net) · [Slava-Shchipunov](https://github.com/Slava-Shchipunov) · [jameszeroX](https://github.com/jameszeroX) · [zxc-rv](https://github.com/zxc-rv) · [hoaxisr](https://github.com/hoaxisr) · [Ground-Zerro](https://github.com/Ground-Zerro) · [timbrs](https://github.com/timbrs) · [hyperion-cs](https://github.com/hyperion-cs) · [Runnin4ik](https://github.com/Runnin4ik) · [MarkSinD](https://github.com/MarkSinD) · [LowderPlay](https://github.com/LowderPlay) · [xtclovver](https://github.com/xtclovver) · [remnawave](https://github.com/remnawave) · [eGamesAPI](https://github.com/eGamesAPI) · [DigneZzZ](https://github.com/DigneZzZ) · [distillium](https://github.com/distillium) · [legiz-ru](https://github.com/legiz-ru) · [remnashop](https://github.com/remnashop) · [BEDOLAGA-DEV](https://github.com/BEDOLAGA-DEV) · [kutovoys](https://github.com/kutovoys) · [bivlked](https://github.com/bivlked) · [r-slashslash](https://github.com/r-slashslash)

列入名单表示致谢和标注来源，不是安全背书，也不说明任何人的国籍。完整清单见 [registries/community.json](registries/community.json)，说明见 [docs/community-review.md](docs/community-review.md)。

## 参与贡献

欢迎贡献新的面板、隧道和客户端、经过验证的安装步骤、更安全的回滚方法、来源更正和翻译。请附上权威来源链接，向 `nyxon-tech/vpnopsnyx` 提交 pull request。提交前请阅读 [CONTRIBUTING.md](CONTRIBUTING.md)，切勿包含凭据、订阅链接、真实 IP 或用户数据。

MIT 许可证。非官方项目，与其记录的任何面板、隧道或 VPN 项目均无关联。横幅展示的是示例会话，不是真实集群。

<p align="center">
  <a href="https://nyxon.tech/en/work/vpnopsnyx"><img src="./assets/readme/made-by-nyxon.svg" width="250" alt="Made by Nyxon"></a>
</p>
