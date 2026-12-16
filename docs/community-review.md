# Community Repository Review

Review date: 2026-09-27. This review used the complete public GitHub repository
listing for the eight requested profiles plus each available README. The complete
111-repository snapshot, including forks, archived projects, and unrelated work, is
in `registries/community-repositories.json`. This document highlights what changes
VPNOps decisions; it is not an endorsement or a security audit.

## AsanFillter

- `MarzPort`: Marzban-oriented port/network helper; inspect its shell workflow before use.
- `ov-panel`: fork of the OpenVPN client management panel; prefer the upstream `primeZdev/ov-panel` for provenance.
- `Playit-Launcher`: Linux launcher/manager for Playit.gg tunneling; third-party service dependency.
- `Remnawave-AutoSetup`: automated Remnawave panel/node deployment; high-impact remote installer.
- `WarpOnWarp`: archived; retain for detection/migration, not new deployment.
- `WatchGuard`: server/domain renewal tracking panel and Telegram bot; operational support tool, not a VPN panel.

## azavaxhuman

- `4x-ui`: forked Xray panel; distinguish it from official/upstream 3x-ui releases.
- `AutoSQL`: database helper with unclear scope; `unverified` until a task requires it.
- `Backuper`: forked backup automation; inspect retention, remote destinations, and secrets handling.
- `Bulk-Address-Changer`: bulk inbound address editor; back up panel data before use.
- `conflux`: many-to-one combination tool; third-party and task-specific.
- `DDS-Xray-Inbound-Generator`: browser-based Xray inbound generator; validate generated JSON against the installed core.
- `DDS-Xray-Routing-Editor`: Xray routing JSON editor; use schema validation before deployment.
- `gozargah.github.io`: forked project site; reference only.
- `IPTABLE-Tunnel-multi-port`: iptables forwarding/tunnel helper; high-impact firewall changes.
- `IPv6-TunnelBroker`: TunnelBroker IPv6 setup helper; verify delegated prefix, routes, and MTU.
- `Marzban-Reality-Generator`: Reality configuration generator with no README in the snapshot; `unverified`.
- `MarzbanInboundGenerator`: Marzban inbound generator; validate output and private-key handling.
- `Nodex`: unofficial 3x-ui node synchronization; do not treat as official 3x-ui.
- `ocserv-users-management`: forked ocserv/OpenConnect server management panel.
- `PhpLiteAdmin-On-Marzban`, `SQLiteWeb_Marzban`, `SQLiteWeb_XUI`: direct database administration helpers; expose only on trusted interfaces and back up first.
- `Quick_Warp_on_Warp`: WARP-on-WARP generator/scanner; Cloudflare account and ToS considerations apply.
- `VESSL`: forked certificate helper; Certbot remains the preferred documented baseline.
- `WUI`: archived WordPress/X-UI integration; detection/migration only.
- `Xray-docs-next`: forked Xray documentation; prefer current upstream docs.
- `Xray_ReverseTunnel`: reverse-tunnel builder; validate topology, authentication, and routing before use.

## ircfspace

- `cf-ip-ranges`, `cf2dns`, `gscanner`, and archived `scanner`: Cloudflare range/clean-IP discovery tools; scan results are observations, not durable endpoints.
- `DnsRefiner`: normalizes DNS subscription sources.
- `encodify`: reversible text/config encoding; not encryption and not a secret store.
- `endpoint`, `testUrl`: suggested WARP/MASQUE endpoints and test URLs; network-dependent.
- `fragment`: client/config helper for fragmented connections; validate client compatibility.
- `gconfig`: G-Core configuration updater; third-party service integration.
- `githubMirror`: mirrors GitHub releases to Telegram; supply-chain helper, not an authoritative release source.
- `iran-based`: curated Iran-origin connectivity methods; informational/community data.
- `location`, `tconfig`, archived `tvc`, `updater`: public config/list tooling; never treat third-party configs as trusted credentials.
- `masque-plus`: Cloudflare MASQUE/usque SOCKS launcher.
- `portal`: no README in the snapshot; `unverified`.
- `proxyReset`: Windows proxy reset utility; client troubleshooting tool.
- `shirokhorshid-cleanip`: no README in the snapshot; endpoint data only.
- `teleFeed`, `teleMirror`: Telegram content tools; adjacent, not infrastructure control.
- `tester`: V2Ray configuration tester; test results depend on location and time.
- archived `warpkey`: WARP key collector; do not use collected credentials.
- `warpplus`, `warpsub`: WARP client/subscription tooling; third-party and network-dependent.
- `XrayRefiner`, archived `XraySubRefiner`: normalize/merge Xray subscription sources; preserve source trust labels.

## primeZdev

- `Emergency-key`: emergency V2Ray subscription mechanism; review token exposure and cache behavior.
- `ov-doc`: official documentation for this maintainer's OV stack.
- `ov-node`: backend manager for `ov-panel`.
- `ov-panel`: OpenVPN client management panel.
- `whale-panel`: role-based dashboard for multiple X-UI panels; verify supported X-UI variants and API permissions.
- `TheWritter`: no README in the snapshot and no established VPNOps role; `out-of-scope`.

## ppouria

- `3xuiMirror`: 3x-ui mirror helper; verify release hashes against upstream.
- `Backuper`: forked backup automation.
- `Generate-Traffic`: traffic-generation tool; use only in controlled tests, never against third parties.
- `geo-templates`: Xray geo update template; validate source and update paths.
- `kabootar`: community proxy-related project; inspect code and deployment docs before use.
- archived `marzban-backup`: legacy Marzban backup importer; migration-only.
- `marzhelp`: Marzban database management bot; database backup and least privilege are mandatory.
- `Nabzram`: forked desktop client for Marzban connections.
- `Ourenus`, `rebecca-template`: subscription templates; sanitize injected values and generated links.
- `ping-tunnel`: community tunnel installer; high-impact networking tool.
- `Throne`: forked sing-box GUI client.
- `persian-encoder`: encoding utility, not encryption.
- Remaining repositories are Telegram libraries/apps, Jitsi, Hackintosh/driver projects, Steam tooling, or generic libraries and are retained as `out-of-scope` in the full registry.

## rezazoom

- `Abuse-Defender`: forked IP-blocking script; firewall and false-positive risk.
- `Marzban`: fork of the Marzban panel; prefer upstream for releases and documentation.
- `marzban-sub`: forked Marzban subscription component.
- `mirzabot`, `mirzaplus`: forked VPN sales bots for Marzban; payment, credential, and customer-data review required.
- `qoqnoos-template`: subscription page template for Marzban/Marzneshin.
- `sub-forward`: Marzban subscription forwarder; carefully protect origin subscription URLs.
- `SimplePhpDownloader`: generic downloader, adjacent only.
- Other repositories are bots, WordPress projects, date/data packages, or unrelated utilities and remain `out-of-scope` in the full registry.

## MHSanaei

- `3x-ui`: authoritative repository for the Sanaei 3x-ui project and installer.
- `HLS-Proxy-Worker`: Cloudflare Worker HLS proxy; separate from VPN panel operations.
- `mtg-multi`: forked multi-account MTProto proxy.
- `MHSanaei` and `sponsors`: profile/sponsorship metadata, retained as `out-of-scope`.

## erfjabplus

The public profile was reachable, but GitHub returned zero public repositories on
the review date. Do not infer private or deleted projects.

## Worldwide, Russian-speaking and Chinese-speaking projects

Reviewed on 2026-12-16 through the GitHub API: existence, archive state, last push, README. Grouping says who mainly uses the work, not where a maintainer comes from. A listing is not a security review. Dates and details: [`registries/community.json`](../registries/community.json). Tools and their runbooks: [`registries/regional.json`](../registries/regional.json).

### Worldwide

| Profile | Repositories | What it is used for |
|---|---|---|
| [XTLS](https://github.com/XTLS) | [Xray-core](https://github.com/XTLS/Xray-core), [REALITY](https://github.com/XTLS/REALITY) | Area: protocol core. |
| [SagerNet](https://github.com/SagerNet) | [sing-box](https://github.com/SagerNet/sing-box) | Area: protocol core. |
| [v2fly](https://github.com/v2fly) | [v2ray-core](https://github.com/v2fly/v2ray-core) | Area: protocol core. |
| [MetaCubeX](https://github.com/MetaCubeX) | [mihomo](https://github.com/MetaCubeX/mihomo) | Area: protocol core. |
| [HyNetworks](https://github.com/HyNetworks) | [hysteria](https://github.com/HyNetworks/hysteria) | Area: protocol core. |
| [shadowsocks](https://github.com/shadowsocks) | [shadowsocks-rust](https://github.com/shadowsocks/shadowsocks-rust), [shadowsocks-android](https://github.com/shadowsocks/shadowsocks-android) | Area: protocol core. |
| [klzgrad](https://github.com/klzgrad) | [naiveproxy](https://github.com/klzgrad/naiveproxy) | Area: protocol core. |
| [WireGuard](https://github.com/WireGuard) | [wireguard-go](https://github.com/WireGuard/wireguard-go), [wireguard-tools](https://github.com/WireGuard/wireguard-tools) | Area: protocol core. |
| [amnezia-vpn](https://github.com/amnezia-vpn) | [amnezia-client](https://github.com/amnezia-vpn/amnezia-client), [amneziawg-go](https://github.com/amnezia-vpn/amneziawg-go) | Area: protocol core, client. |
| [OpenVPN](https://github.com/OpenVPN) | [openvpn](https://github.com/OpenVPN/openvpn), [easy-rsa](https://github.com/OpenVPN/easy-rsa) | Area: protocol core. |
| [strongswan](https://github.com/strongswan) | [strongswan](https://github.com/strongswan/strongswan) | Area: protocol core. |
| [libreswan](https://github.com/libreswan) | [libreswan](https://github.com/libreswan/libreswan) | Area: protocol core. |
| [OutlineFoundation](https://github.com/OutlineFoundation) | [outline-server](https://github.com/OutlineFoundation/outline-server), [outline-sdk](https://github.com/OutlineFoundation/outline-sdk) | Area: self-hosting, client. |
| [hwdsl2](https://github.com/hwdsl2) | [setup-ipsec-vpn](https://github.com/hwdsl2/setup-ipsec-vpn), [wireguard-install](https://github.com/hwdsl2/wireguard-install) | Area: self-hosting. |
| [Nyr](https://github.com/Nyr) | [openvpn-install](https://github.com/Nyr/openvpn-install), [wireguard-install](https://github.com/Nyr/wireguard-install) | Area: self-hosting. |
| [angristan](https://github.com/angristan) | [wireguard-install](https://github.com/angristan/wireguard-install), [openvpn-install](https://github.com/angristan/openvpn-install) | Area: self-hosting. |
| [pivpn](https://github.com/pivpn) | [pivpn](https://github.com/pivpn/pivpn) | Area: self-hosting. |
| [trailofbits](https://github.com/trailofbits) | [algo](https://github.com/trailofbits/algo) | Area: self-hosting. |
| [wg-easy](https://github.com/wg-easy) | [wg-easy](https://github.com/wg-easy/wg-easy) | Area: self-hosting. |
| [WGDashboard](https://github.com/WGDashboard) | [WGDashboard](https://github.com/WGDashboard/WGDashboard) | Area: self-hosting. |
| [juanfont](https://github.com/juanfont) | [headscale](https://github.com/juanfont/headscale) | Area: self-hosting, overlay. |
| [netbirdio](https://github.com/netbirdio) | [netbird](https://github.com/netbirdio/netbird) | Area: self-hosting, overlay. |
| [slackhq](https://github.com/slackhq) | [nebula](https://github.com/slackhq/nebula) | Area: overlay. |
| [net4people](https://github.com/net4people) | [bbs](https://github.com/net4people/bbs) | Area: research. |
| [ooni](https://github.com/ooni) | [probe](https://github.com/ooni/probe), [probe-cli](https://github.com/ooni/probe-cli), [spec](https://github.com/ooni/spec) | Area: measurement. |
| [citizenlab](https://github.com/citizenlab) | [test-lists](https://github.com/citizenlab/test-lists) | Area: measurement. |
| [gfw-report](https://github.com/gfw-report) | [usenixsecurity23-artifact](https://github.com/gfw-report/usenixsecurity23-artifact) | Area: research. |
| [censoredplanet](https://github.com/censoredplanet) | [censoredplanet](https://github.com/censoredplanet/censoredplanet) | Area: measurement, research. |
| [RIPE-NCC](https://github.com/RIPE-NCC) | [ripe-atlas-tools](https://github.com/RIPE-NCC/ripe-atlas-tools) | Area: measurement. |
| [refraction-networking](https://github.com/refraction-networking) | [utls](https://github.com/refraction-networking/utls), [uquic](https://github.com/refraction-networking/uquic) | Area: pluggable transport, research. |
| [water-transports](https://github.com/water-transports) | [water-go](https://github.com/water-transports/water-go) | Area: pluggable transport, research. |
| [Psiphon-Labs](https://github.com/Psiphon-Labs) | [psiphon-tunnel-core](https://github.com/Psiphon-Labs/psiphon-tunnel-core) | Area: pluggable transport. |
| [Psiphon-Inc](https://github.com/Psiphon-Inc) | [conduit](https://github.com/Psiphon-Inc/conduit) | Area: pluggable transport. |
| [tladesignz](https://github.com/tladesignz) | [IPtProxy](https://github.com/tladesignz/IPtProxy) | Area: pluggable transport. |
| [erebe](https://github.com/erebe) | [wstunnel](https://github.com/erebe/wstunnel) | Area: pluggable transport. |
| [cbeuw](https://github.com/cbeuw) | [Cloak](https://github.com/cbeuw/Cloak) | Area: pluggable transport. |
| [mullvad](https://github.com/mullvad) | [mullvadvpn-app](https://github.com/mullvad/mullvadvpn-app), [udp-over-tcp](https://github.com/mullvad/udp-over-tcp) | Area: client, pluggable transport. |
| [passteque](https://github.com/passteque) | [gluetun](https://github.com/passteque/gluetun) | Area: client. |
| [2dust](https://github.com/2dust) | [v2rayN](https://github.com/2dust/v2rayN), [v2rayNG](https://github.com/2dust/v2rayNG) | Area: client. |
| [wgtunnel](https://github.com/wgtunnel) | [android](https://github.com/wgtunnel/android) | Area: client. |

### Russian-speaking operators

| Profile | Repositories | What it is used for |
|---|---|---|
| [bol-van](https://github.com/bol-van) | [zapret](https://github.com/bol-van/zapret), [zapret2](https://github.com/bol-van/zapret2), [zapret-win-bundle](https://github.com/bol-van/zapret-win-bundle) | Standalone DPI desync tools for Linux, OpenWrt and Windows. New generation of zapret with Lua strategies. |
| [Flowseal](https://github.com/Flowseal) | [zapret-discord-youtube](https://github.com/Flowseal/zapret-discord-youtube), [tg-ws-proxy](https://github.com/Flowseal/tg-ws-proxy) | The author warns of fake copies outside the GitHub page. |
| [ValdikSS](https://github.com/ValdikSS) | [GoodbyeDPI](https://github.com/ValdikSS/GoodbyeDPI), [blockcheck](https://github.com/ValdikSS/blockcheck) | Windows DPI circumvention utility. Blocking type checker for Russian ISPs. |
| [hufrea](https://github.com/hufrea) | [byedpi](https://github.com/hufrea/byedpi) | Local SOCKS proxy with DPI desync, used inside several Android apps. |
| [romanvht](https://github.com/romanvht) | [ByeByeDPI](https://github.com/romanvht/ByeByeDPI) | Android app around byedpi, no root. |
| [nfqws](https://github.com/nfqws) | [nfqws2-keenetic](https://github.com/nfqws/nfqws2-keenetic), [nfqws-keenetic](https://github.com/nfqws/nfqws-keenetic) | nfqws2 packages for Keenetic and other routers. Previous generation of the same packages. |
| [runetfreedom](https://github.com/runetfreedom) | [russia-v2ray-rules-dat](https://github.com/runetfreedom/russia-v2ray-rules-dat), [russia-blocked-geosite](https://github.com/runetfreedom/russia-blocked-geosite), [russia-blocked-geoip](https://github.com/runetfreedom/russia-blocked-geoip) | geoip.dat and geosite.dat for Russia, rebuilt every 6 hours. Generator and releases of the domain lists. |
| [1andrevich](https://github.com/1andrevich) | [Re-filter-lists](https://github.com/1andrevich/Re-filter-lists) | Filtered list of blocked domains and addresses, source for several geo files. |
| [hydraponique](https://github.com/hydraponique) | [roscomvpn-routing](https://github.com/hydraponique/roscomvpn-routing), [roscomvpn-geosite](https://github.com/hydraponique/roscomvpn-geosite), [roscomvpn-geoip](https://github.com/hydraponique/roscomvpn-geoip) | Routing profiles for Happ, INCY and mihomo. Small geosite for Russian split routing. |
| [hxehex](https://github.com/hxehex) | [russia-mobile-internet-whitelist](https://github.com/hxehex/russia-mobile-internet-whitelist) | Universal list, not per operator. |
| [C24Be](https://github.com/C24Be) | [AS_Network_List](https://github.com/C24Be/AS_Network_List) | Daily lists of networks of Russian state bodies in firewall formats. |
| [itdoginfo](https://github.com/itdoginfo) | [podkop](https://github.com/itdoginfo/podkop), [allow-domains](https://github.com/itdoginfo/allow-domains) | OpenWrt split routing on sing-box. Domain lists in router and client formats. |
| [podkop-net](https://github.com/podkop-net) | [podkop-engine](https://github.com/podkop-net/podkop-engine), [podkop-experimental](https://github.com/podkop-net/podkop-experimental) | sing-box patched for podkop, adds XHTTP. Test branch of podkop features. |
| [Slava-Shchipunov](https://github.com/Slava-Shchipunov) | [awg-openwrt](https://github.com/Slava-Shchipunov/awg-openwrt) | AmneziaWG packages for OpenWrt releases. |
| [jameszeroX](https://github.com/jameszeroX) | [XKeen](https://github.com/jameszeroX/XKeen) | Maintained fork of XKeen for Keenetic routers, Xray and mihomo. |
| [zxc-rv](https://github.com/zxc-rv) | [XKeen-UI](https://github.com/zxc-rv/XKeen-UI) | Web page for XKeen. |
| [hoaxisr](https://github.com/hoaxisr) | [awg-manager](https://github.com/hoaxisr/awg-manager) | AmneziaWG manager with a web page for Keenetic. |
| [Ground-Zerro](https://github.com/Ground-Zerro) | [HydraRoute](https://github.com/Ground-Zerro/HydraRoute), [DomainMapper](https://github.com/Ground-Zerro/DomainMapper) | Routing by domain and CIDR on Keenetic. Resolver that turns service names into route lists. |
| [timbrs](https://github.com/timbrs) | [amneziawg-mikrotik-c](https://github.com/timbrs/amneziawg-mikrotik-c) | AmneziaWG container for RouterOS. |
| [hyperion-cs](https://github.com/hyperion-cs) | [dpi-checkers](https://github.com/hyperion-cs/dpi-checkers) | Browser and command line checks for the 16-20 KB freeze and whitelists. |
| [Runnin4ik](https://github.com/Runnin4ik) | [dpi-detector](https://github.com/Runnin4ik/dpi-detector) | Command line detector of DNS, TLS and TCP blocking. |
| [MarkSinD](https://github.com/MarkSinD) | [freeze-check](https://github.com/MarkSinD/freeze-check) | Bash and curl test of hosting networks with published raw data. |
| [LowderPlay](https://github.com/LowderPlay) | [cheburcheck](https://github.com/LowderPlay/cheburcheck) | Results are strong signals, not proof. Frozen hosts can pass. |
| [xtclovver](https://github.com/xtclovver) | [RKNHardering](https://github.com/xtclovver/RKNHardering) | Android app that shows which VPN signs other apps can detect. |
| [remnawave](https://github.com/remnawave) | [panel](https://github.com/remnawave/panel), [node](https://github.com/remnawave/node), [subscription-page](https://github.com/remnawave/subscription-page), [migrate](https://github.com/remnawave/migrate) | Proxy management panel on Xray. Node agent of the panel. |
| [eGamesAPI](https://github.com/eGamesAPI) | [remnawave-reverse-proxy](https://github.com/eGamesAPI/remnawave-reverse-proxy) | Installer and management menu for Remnawave with NGINX or Caddy. |
| [DigneZzZ](https://github.com/DigneZzZ) | [remnawave-scripts](https://github.com/DigneZzZ/remnawave-scripts) | CLI scripts for Remnawave panel, node, cover site and backups. |
| [distillium](https://github.com/distillium) | [remnawave-backup-restore](https://github.com/distillium/remnawave-backup-restore), [warp-native](https://github.com/distillium/warp-native) | Backup and restore for Remnawave and known shop bots. WARP as a WireGuard interface with a kill switch. |
| [legiz-ru](https://github.com/legiz-ru) | [Orion](https://github.com/legiz-ru/Orion), [mihomo-rule-sets](https://github.com/legiz-ru/mihomo-rule-sets), [sb-rule-sets](https://github.com/legiz-ru/sb-rule-sets) | Subscription page template for Remnawave. mihomo rule sets for Russia. |
| [remnashop](https://github.com/remnashop) | [remnashop](https://github.com/remnashop/remnashop) | Shop bot, dashboard and cabinet for Remnawave. |
| [BEDOLAGA-DEV](https://github.com/BEDOLAGA-DEV) | [remnawave-bedolaga-telegram-bot](https://github.com/BEDOLAGA-DEV/remnawave-bedolaga-telegram-bot), [bedolaga-cabinet](https://github.com/BEDOLAGA-DEV/bedolaga-cabinet) | Bot licence is MIT with the Commons Clause: read it before paid use. |
| [kutovoys](https://github.com/kutovoys) | [xray-checker](https://github.com/kutovoys/xray-checker), [xray-torrent-blocker](https://github.com/kutovoys/xray-torrent-blocker), [ru_gov_zapret](https://github.com/kutovoys/ru_gov_zapret) | Prometheus exporter and status page that tests servers through Xray. Log based torrent blocker for Xray nodes. |
| [bivlked](https://github.com/bivlked) | [amneziawg-installer](https://github.com/bivlked/amneziawg-installer) | Signed installer and manager for AmneziaWG servers, with a cascade guide. |
| [r-slashslash](https://github.com/r-slashslash) | [AWG-Router](https://github.com/r-slashslash/AWG-Router) | Web panel for AmneziaWG cascades. |

### Chinese-speaking operators

| Profile | Repositories | What it is used for |
|---|---|---|
| [anytls](https://github.com/anytls) | [anytls-go](https://github.com/anytls/anytls-go), [sing-anytls](https://github.com/anytls/sing-anytls) | AnyTLS reference code. No licence file in anytls-go at review. |
| [ihciah](https://github.com/ihciah) | [shadow-tls](https://github.com/ihciah/shadow-tls) | ShadowTLS reference code. Last push 2025-04-25. |
| [enfein](https://github.com/enfein) | [mieru](https://github.com/enfein/mieru) | Mieru protocol, server and clients. |
| [juicity](https://github.com/juicity) | [juicity](https://github.com/juicity/juicity) | QUIC based proxy protocol. |
| [Itsusinn](https://github.com/Itsusinn) | [tuic](https://github.com/Itsusinn/tuic) | Maintained TUIC implementation. |
| [daeuniverse](https://github.com/daeuniverse) | [dae](https://github.com/daeuniverse/dae), [daed](https://github.com/daeuniverse/daed) | eBPF transparent proxy for Linux. The daed dashboard repository is archived. |
| [cedar2025](https://github.com/cedar2025) | [Xboard](https://github.com/cedar2025/Xboard), [Xboard-Node](https://github.com/cedar2025/Xboard-Node) | Xboard panel and its node program. |
| [wyx2685](https://github.com/wyx2685) | [v2board](https://github.com/wyx2685/v2board), [v2node](https://github.com/wyx2685/v2node), [V2bX](https://github.com/wyx2685/V2bX) | Maintained V2Board fork and v2node. V2bX is archived. |
| [Anankke](https://github.com/Anankke) | [SSPanel-UIM](https://github.com/Anankke/SSPanel-UIM), [sspanel-docs](https://github.com/Anankke/sspanel-docs) | SSPanel-UIM panel and documentation. |
| [perfect-panel](https://github.com/perfect-panel) | [backend](https://github.com/perfect-panel/backend), [frontend](https://github.com/perfect-panel/frontend), [ppanel-node](https://github.com/perfect-panel/ppanel-node) | PPanel project. |
| [ProxyPanel](https://github.com/ProxyPanel) | [ProxyPanel](https://github.com/ProxyPanel/ProxyPanel) | Laravel based proxy service panel. |
| [clash-verge-rev](https://github.com/clash-verge-rev) | [clash-verge-rev](https://github.com/clash-verge-rev/clash-verge-rev) | Desktop mihomo client. Use 2.6.0 or later. |
| [concord-net](https://github.com/concord-net) | [FlClash](https://github.com/concord-net/FlClash) | FlClash client for Android and desktop. |
| [GUI-for-Cores](https://github.com/GUI-for-Cores) | [GUI.for.Clash](https://github.com/GUI-for-Cores/GUI.for.Clash), [GUI.for.SingBox](https://github.com/GUI-for-Cores/GUI.for.SingBox) | Desktop front ends for mihomo and sing-box. |
| [vernesong](https://github.com/vernesong) | [OpenClash](https://github.com/vernesong/OpenClash) | mihomo on OpenWrt. |
| [Openwrt-Passwall](https://github.com/Openwrt-Passwall) | [openwrt-passwall](https://github.com/Openwrt-Passwall/openwrt-passwall), [openwrt-passwall2](https://github.com/Openwrt-Passwall/openwrt-passwall2) | PassWall for OpenWrt. Current home of the project. |
| [immortalwrt](https://github.com/immortalwrt) | [homeproxy](https://github.com/immortalwrt/homeproxy) | OpenWrt distribution and the sing-box based HomeProxy. |
| [nikkinikki-org](https://github.com/nikkinikki-org) | [OpenWrt-nikki](https://github.com/nikkinikki-org/OpenWrt-nikki), [OpenWrt-momo](https://github.com/nikkinikki-org/OpenWrt-momo) | mihomo and sing-box packages for OpenWrt. |
| [juewuy](https://github.com/juewuy) | [ShellCrash](https://github.com/juewuy/ShellCrash) | Shell manager for proxy cores on routers. |
| [sub-store-org](https://github.com/sub-store-org) | [Sub-Store](https://github.com/sub-store-org/Sub-Store), [Sub-Store-Front-End](https://github.com/sub-store-org/Sub-Store-Front-End) | Subscription manager. |
| [Loyalsoldier](https://github.com/Loyalsoldier) | [v2ray-rules-dat](https://github.com/Loyalsoldier/v2ray-rules-dat), [clash-rules](https://github.com/Loyalsoldier/clash-rules), [geoip](https://github.com/Loyalsoldier/geoip) | Routing rule data with daily builds. |
| [ACL4SSR](https://github.com/ACL4SSR) | [ACL4SSR](https://github.com/ACL4SSR/ACL4SSR) | Rule sets used by many converter templates. |
| [gaoyifan](https://github.com/gaoyifan) | [china-operator-ip](https://github.com/gaoyifan/china-operator-ip) | Address lists by Chinese carrier, useful for DNS views. |
| [felixonmars](https://github.com/felixonmars) | [dnsmasq-china-list](https://github.com/felixonmars/dnsmasq-china-list) | Domain list for resolution at domestic servers. |
| [SukkaW](https://github.com/SukkaW) | [Surge](https://github.com/SukkaW/Surge) | Rule sets for Surge, mihomo and sing-box. |
| [pymumu](https://github.com/pymumu) | [smartdns](https://github.com/pymumu/smartdns) | Local DNS server with speed tests. |
| [fscarmen](https://github.com/fscarmen) | [sing-box](https://github.com/fscarmen/sing-box), [ArgoX](https://github.com/fscarmen/ArgoX) | One-key scripts. Read before use: downloads skip certificate checks. |
| [mack-a](https://github.com/mack-a) | [v2ray-agent](https://github.com/mack-a/v2ray-agent) | Eight-in-one install script. |
| [233boy](https://github.com/233boy) | [sing-box](https://github.com/233boy/sing-box), [Xray](https://github.com/233boy/Xray) | One-key scripts. Read before use: downloads skip certificate checks. |
| [nxtrace](https://github.com/nxtrace) | [NTrace-core](https://github.com/nxtrace/NTrace-core) | NextTrace route tracing tool with network names. |
| [go-gost](https://github.com/go-gost) | [gost](https://github.com/go-gost/gost) | Tunnel and forwarding tool, version 3. |
| [zhboner](https://github.com/zhboner) | [realm](https://github.com/zhboner/realm) | Small TCP and UDP relay. |
