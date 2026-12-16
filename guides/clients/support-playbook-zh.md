# Support playbook for customers in mainland China

The cases of [support-playbook.md](support-playbook.md) for customers on Chinese carriers, with ready replies in Simplified Chinese and a one-line English meaning for the agent. Checked 2026-12-16.

Filtering facts: [china-filtering.md](../../references/china-filtering.md). App versions and downloads: [README.md](README.md). Clash and sing-box profiles: [singbox-clash.md](singbox-clash.md).

## Contents
- First two minutes
- Split the problem in one step
- 1 to 10: cases
- 11. General outage
- 12. Common replies
- 13. Home routers
- 14. Rule and DNS leaks, for the agent
- Rules for replies

## First two minutes

Panel first, without asking the customer: active or expired, traffic left, device limit, last online, last subscription update and by which app, node state.

| You see | It means |
|---|---|
| Expired, or no traffic left | section 12 |
| Last subscription update weeks ago | old nodes. Case 6 first |
| Online now, with traffic | the tunnel works. Problem is one app, DNS or rules: case 4, 9 |
| Many customers of **one carrier** at the same hour | an incident, not a ticket. Section 11 |
| Never online | import or app problem. Case 6, 10 |

Opening reply, four questions in one message:

> 您好，已收到。为了尽快定位，请回复这四点：
> 1. 用的是什么网络？（电信 / 联通 / 移动 / 广电，家里宽带还是手机流量）
> 2. 所在省份？
> 3. 用的是什么软件和版本？（手机、电脑还是路由器）
> 4. 是全部打不开，还是只有某个网站或应用打不开？

Meaning: asks for carrier and line type, province, app and version, everything or one site.

Do not ask for the full address, real name or an ID. The province is enough.

## Split the problem in one step

> 请先切换一下网络：连着 Wi-Fi 的话改用手机流量，或者反过来，再试一次，然后告诉我结果。

Meaning: switch between Wi-Fi and mobile data, report back.

| Result | Where to look |
|---|---|
| Works on the other network | that carrier, that router, or a P2P block on the home line: case 3 |
| Fails on both, only one node | node or address: let the customer use another group, test the node |
| Fails on both, all nodes | app, clock, subscription: cases 1, 6, 7 |
| Works on the phone, not behind the router | section 13 |

## 1. "Connects, but no internet"

Customer words: 连上了但是上不了网 / 有延迟但打不开网页.

| Likely cause | Check | Fix |
|---|---|---|
| Address blocked for TCP, ping still fine | test the node from a mainland line | other node, incident if several customers |
| System proxy off, or another VPN app holds the tunnel | screenshot of the main page | turn on system proxy or TUN, close the other app |
| Mode is Direct | mode switch | Rule |
| DNS of a browser (private DNS, secure DNS) | works in another browser | turn it off for the test |
| Client core too old for the server | log: handshake errors | update the app |
| Clock | case 7 | |

> 请按顺序试这两步：
> 1. 在软件里把模式改成「规则」，然后换一个其他线路的节点。
> 2. 把其他代理、加速器、杀毒软件的网络防护都先关掉，再重新连接。
> 还不行的话，请发一张软件主界面的截图（请先遮住订阅链接）。

Meaning: set mode to Rule and try another node, close other proxy or security apps, send a screenshot with the link hidden.

## 2. "All nodes show timeout"

Customer words: 全部超时 / 测速全红 / 延迟 -1.

The number in the app is a small web request through the node, not the speed. All red at once is almost never "all servers dead".

| Likely cause | Check | Fix |
|---|---|---|
| Node name does not resolve at the customer | answer of `223.5.5.5` for the node name | IP address or new domain in the subscription |
| Test address blocked or down | customer opens a page in spite of red marks | another test URL in the profile |
| Subscription old | last update in the panel | case 6 |
| Every foreign TCP of this line is dead | direct foreign site that is not blocked also fails | P2P block or carrier, case 3 |
| Only UDP nodes red | TCP nodes green | carrier limits UDP, use TCP nodes |

> 延迟只是参考，显示超时不一定代表不能用。请先「更新订阅」，然后随便选一个节点，直接打开网页试试。如果还是不行，请告诉我您的运营商和省份。

Meaning: delay is only a hint. Update the subscription, pick any node, open a page. If it fails send carrier and province.

## 3. "Works on mobile data, not on home broadband" (or the other way round)

| Likely cause | Check | Fix |
|---|---|---|
| P2P (BT, PCDN box, download tool) on the home line: new foreign connections are dropped | any NAS, 迅雷, qBittorrent, "router that earns money"? | stop it, reconnect PPPoE. [Background](../../references/china-filtering.md#210-limits-on-the-customer-side) |
| Entry is bad for this carrier | trace or test from the same carrier | node of the other entry, fix the DNS line |
| Filter of the province | same node works in another province | other domain or UDP node |
| Carrier modem with a "safe internet" service | another device direct on the modem | customer asks the carrier to switch off the service |
| IPv6 on one network only | node answers on IPv6 only | IPv4 node |

> 看来是家里这条宽带的问题。请先关掉家里正在跑的下载工具（迅雷、BT、NAS 下载、PCDN 之类），再把光猫或拨号的路由器断电一分钟后重新开机，然后再试。

Meaning: the home line is the problem. Stop P2P and download tools, power the modem or router off for a minute, try again.

For the carrier service:

> 部分宽带会默认开通「绿色上网」「反诈防护」一类的服务，可能误拦正常连接。您可以打运营商客服（电信 10000、联通 10010、移动 10086、广电 10099）确认是否开通，并要求关闭。

Meaning: some lines have a content filter service by default. Ask the carrier hotline to switch it off..

## 4. "Works in one app only"

| Likely cause | Check | Fix |
|---|---|---|
| System proxy mode: games, terminal, store apps ignore it | browser works, app not | TUN mode |
| App detects a data centre address | same site with another node | other exit, no promise |
| Rule sends the app direct | connection list in the client | update the rules, or mode Global for one test |
| Account region, not network | same account on another network | account matter |
| Banking and payment apps of the mainland refuse a proxy | works when off | split by app, or set direct |

> 请先把模式切到「全局」，再打开这个应用试一次，只测试一下就好。
> 如果全局可以、规则不行，说明是分流规则的问题，我这边来调整。测完请改回「规则」。

Meaning: test once in Global mode. If that works, the rules are at fault and we fix them. Then back to Rule.

For computers:

> 电脑上有些软件不走系统代理。请在设置里打开「TUN 模式」（虚拟网卡模式），按提示安装服务并授权，然后重启这个软件。

Meaning: switch on TUN mode, allow the service, restart the program.

## 5. "Slow at night"

Customer words: 晚上特别卡 / 晚高峰 4K 转圈.

20:00 to 23:30 is the peak. Ordinary backbones lose packets then. Check the entry, the landing and the route ([section 7](../../references/china-filtering.md#7-carrier-routes-and-return-paths)) before you blame the customer's line. Ask for a speed test **without** proxy to a domestic site too.

| Finding | Fix |
|---|---|
| One entry full | move users, add an entry |
| One carrier only | other route for this carrier |
| UDP node slow, TCP fine | carrier limits UDP on that line. Recommend the TCP group |
| TCP slow, UDP fine | loss on the route. Hysteria2 node |
| Only one video site | exit address is limited by the site. Other exit |
| Everything slow also without proxy | home Wi-Fi or line |

> 晚上八点到十一点半是国际线路的高峰期，普通线路会变慢。您可以：
> 1. 切换到名称里带「{premium_tag}」的节点；
> 2. 或者切换到「自动选择」，让软件挑当前最快的线路。
> 麻烦您在变慢的时候，把节点名称和时间发给我，我们会检查这条线路。

Meaning: peak hours. Use the premium route or the auto group, send node name and time while it is slow.

Never promise a speed, and never say "it will be fine tomorrow".

## 6. "The subscription will not update"

| Likely cause | Check | Fix |
|---|---|---|
| Subscription domain blocked | open the name from a mainland line. TLS reset or wrong address | second domain, see below |
| App fetches the link through a dead node | setting "update through proxy" | update with the proxy off, or on when a node works |
| Wrong format for this app | request the link with the User-Agent of the app: [subscriptions.md](subscriptions.md#5-test-a-subscription-like-an-app-without-showing-the-link) | native format |
| Link changed (reset after a leak) | panel | send the new link in private |
| Profile with an error | message with a line number | fix the template for all |
| Link pasted with blanks or cut by WeChat | length | QR code or import button |

> 请这样更新订阅：
> 1. 先把代理关掉，在软件里点「更新订阅」；
> 2. 如果失败，再连上一个还能用的节点，重新点一次；
> 3. 还是失败的话，请在这里回复「订阅失败」，我私下发给您新的地址。
> 请不要把订阅链接发到群里，也不要贴到在线转换网站。

Meaning: update with proxy off, then with a working node, then ask for a new address in private. Never post the link in a group or on a converter site.

The safe order when the domain is blocked: new domain with the same paths, announce it in private messages, keep the old one alive for those it still works for. Do not redirect from the blocked one, nobody can reach it.

## 7. "The clock is wrong"

VMess and Shadowsocks 2022 refuse a client whose clock is off (about 90 and 30 seconds), and certificates fail when the date is wrong. Typical: old Windows PC with an empty battery, dual boot with Linux, router after a power cut.

> 请打开手机或电脑的「日期和时间」设置，开启「自动设置时间」，时区选「北京时间（UTC+8）」，然后重新连接。

Meaning: automatic time, zone Beijing, reconnect.

Router: system time in LuCI under 系统 → 系统, button to sync with the browser.

## 8. "iPhone disconnects in the background"

> 请检查三处：
> 1. 「设置 → 通用 → VPN 与设备管理」里只保留一个正在使用的配置；
> 2. 关闭「低电量模式」，并允许软件使用「后台 App 刷新」；
> 3. 在软件里打开「按需连接」或「始终开启」（如果有这个选项）。
> 如果是在切换 Wi-Fi 和流量时断开，请告诉我软件名称和版本。

Meaning: one VPN profile only, low power mode off, background refresh on, on-demand on. Tell us app and version if it drops at network changes.

Large rule lists also end iOS tunnels: the network extension has a small memory limit. Give iPhone users a short profile.

## 9. "Some apps work, others do not"

Typical: Telegram works, Google does not. Or ChatGPT says "not available in your region".

| Pattern | Likely cause | Fix |
|---|---|---|
| Telegram yes, web sites no | Telegram uses addresses, web needs DNS | DNS part of the profile, section 14 |
| Google yes, AI service no | exit address or country not accepted | exit in another country. Say that it can change any day |
| Foreign sites yes, domestic apps slow or asking for a captcha | domestic traffic goes through the node | rule mode, update rules |
| Streaming "not available" | exit address | streaming node, no promise |
| Everything yes, a company site no | split DNS of the company | direct rule for that domain |

> 这个网站对地区有限制，和线路通不通无关。请切换到「{country}」的节点，关闭这个应用或网页后重新打开再试。

Meaning: the site is limited by region, use a node of that country, reopen it.

> 国内的应用不需要走代理。请把模式改回「规则」，再点一次「更新订阅」，淘宝、微信、银行类应用就会恢复直连。

Meaning: domestic apps need no proxy. Rule mode plus update makes them direct again.

## 10. More short cases

| Customer says | Cause and step | Reply |
|---|---|---|
| 苹果商店搜不到软件 (the app is not in the App Store) | Apple ID region. On 2026-12-16 a lookup showed Shadowrocket, Stash, Surge, Loon, Quantumult X, Egern, Karing, Streisand, V2Box, Hiddify, Happ, Clash Mi and the sing-box app in the US and Hong Kong stores and **none of them** in the mainland store | A below |
| 软件提示更新不了 (app cannot be updated) | bought with another Apple ID | sign in with the account it was bought with, in the App Store only |
| 安卓安装被拦截 (Android blocks the APK) | "pure mode" or scan of the phone maker | B below |
| Windows 提示病毒 (virus warning) | the core is flagged as a proxy tool, or the file is from a wrong site | only the official release page. Never tell a customer to switch off the virus scanner for good |
| 一关软件就断网 (no internet after closing the app) | system proxy left on | C below |
| 手机发热耗电 (phone hot) | automatic tests every minute, huge rule list | interval 300 s or more, shorter profile |
| 热点共享不能用 (hotspot does not share) | phones do not share the tunnel | app option "allow LAN", with the proxy set by hand on the other device |
| 提示设备数超限 (too many devices) | old devices, or a relay that hides addresses | reset devices in the panel, see [relays](../tunnels/china-relays.md#9-troubleshooting) |
| 公司网络不能用 (company network) | company firewall | mobile data. Do not help to break company rules |
| 游戏延迟高 (game ping) | UDP path and distance | nearest node with UDP, TUN mode |

A. Apple ID. Do not sell or lend shared Apple IDs: somebody else can lock the phone of the customer through it.

> 这类软件在中国大陆区的 App Store 没有上架，需要用其他地区（例如美区、港区）的 Apple ID 下载。请注意：
> 1. 只在「App Store」里登录该账号，不要在「设置」里登录 iCloud；
> 2. 不要使用网上共享的账号，手机可能会被别人远程锁定；
> 3. 下载完成后可以换回自己的账号。

Meaning: not in the mainland store, use an Apple ID of another region, sign in only inside the App Store, never with a shared account in iCloud settings.

B. Android.

> 这是手机系统对非应用商店安装包的正常提示。请只从我们帮助页给出的官方地址下载。如果系统开启了「纯净模式」或「增强防护」，请在安装时按提示允许本次安装，装完再开启。

Meaning: normal warning for an app from outside the store. Only the official address, allow this one install, switch the protection on again.

C. System proxy left over.

> 软件异常退出后，系统代理没有自动关闭。请重新打开软件，再从软件里点「退出」；或者在 Windows「设置 → 网络和 Internet → 代理」里，关掉「使用代理服务器」。

Meaning: reopen the app and quit it properly, or switch off the proxy in Windows settings.

### Which client to recommend

| Device | First choice | Note |
|---|---|---|
| Windows, macOS, Linux | Clash Verge Rev 2.6.0 | versions up to 2.5.4 have a local privilege escalation (GHSA-99qg-xv7m-jf4v, 2026-09-15): ask for an update |
| Android | FlClash or Clash Meta for Android | official repository `concord-net/FlClash` |
| iPhone, iPad | Shadowrocket or Stash | paid, foreign store |
| iPhone, experts | Surge, Loon, Quantumult X | each has its own format. Check that your protocol is supported: QX and Loon lag behind on new ones (verify per version) |
| Router | OpenClash, Nikki, PassWall, HomeProxy | section 13 |

"Clash for Windows", "ClashX Pro" and "Clash for Android" of the old author are gone. Downloads under those names come from strangers and are not safe. Move these customers:

> 您用的 Clash 版本已经停止维护，不支持新协议，也有安全风险。请换成帮助页里的新版软件，导入同一个订阅就可以，不需要重新购买。

Meaning: this Clash is abandoned and unsafe. Install the app of the help page, import the same subscription, nothing to buy.

## 11. General outage

Three tickets with the same carrier or the same node in 15 minutes: stop answering one by one, open an incident, test from mainland lines ([procedure](../../references/china-filtering.md#4-diagnostic-procedure-vantage-points-inside-the-mainland)).

First notice, within 15 minutes:

> 【线路通知】目前部分{carrier}用户连接{region}节点不稳定，我们正在处理。请先「更新订阅」，并切换到「{backup_group}」。有进展会在这里更新，暂时不需要重复提交工单。

Meaning: some users of a carrier have trouble with a region. Update, switch to the backup group, news follows here, no new tickets needed.

When TCP is dead and UDP lives (the October 2026 pattern):

> 【临时办法】请切换到名称带「{udp_tag}」的节点。如果没有看到，请先更新订阅。部分网络开启 IPv6 后也可以恢复。

Meaning: use the UDP nodes, update if they are missing. IPv6 may help too.

National event, nothing to repair on our side:

> 目前多个地区的国际网络都有异常，影响范围不只是我们的服务。请不要反复重装软件或删除配置。恢复后会第一时间通知，受影响的时长会按{policy}处理。

Meaning: wide problem, do not reinstall, we tell you when it is back, compensation by policy.

Solved:

> 【已恢复】{region}节点已经恢复。请更新一次订阅；如果仍有问题，请回复您的运营商、省份和节点名称。

Meaning: fixed. Update once. If not fixed send carrier, province, node.

Keep notices neutral: no technical names, no comments about authorities or politics, no guesses about the cause. A public channel is read by everybody. Send a second contact path (mail) before an outage, because the customer may lose the messenger together with the service.

## 12. Common replies

Account ended:

> 您的套餐已于{date}到期。续费后请在软件里点一次「更新订阅」就可以继续使用，不需要重新导入。

Meaning: plan ended, renew, update once.

No traffic left:

> 本月流量已用完，将在{reset_date}重置。您也可以购买流量包，立即恢复使用。

Meaning: quota used, resets on a date, or buy more.

New link after a leak:

> 您的订阅链接可能已经泄露，我们已经为您重置。旧链接已失效，请删除软件里的旧配置，再从用户中心复制新的链接导入。

Meaning: link was reset after a leak, delete the old profile, import the new one.

Converter websites:

> 请不要把订阅链接粘贴到在线转换网站，对方可以看到您的全部节点信息。需要其他格式的话，请告诉我软件名称，我们直接提供。

Meaning: do not use converter sites, tell us the app and we give the format.

Is it legal or safe:

> 请您遵守所在地的法律法规，合理使用。我们不记录您的访问内容，其他法律问题无法代为解答。

Meaning: follow local law. We do not record content. No legal advice. Send the second sentence only if it is true for your servers.

Refund:

> 已收到您的退款申请，订单号{order_id}。我们会在{days}个工作日内核对并回复您。

Meaning: refund request received, answer in N working days.

Solved:

> 好的，很高兴恢复正常了。之后如果遇到问题，先「更新订阅」再换个节点，大多数情况都能解决。

Meaning: glad it works. Next time update first, then change the node.

## 13. Home routers

Menu names were read from the translation files of the projects on 2026-12-16.

| Plugin | State | Where to look | Update of the subscription |
|---|---|---|---|
| [OpenClash](https://github.com/vernesong/OpenClash) | v0.48.002 (2026-10-12), MIT | 服务 → OpenClash → 运行状态, 运行日志, 调试日志 | 配置订阅 → 更新配置 |
| [PassWall](https://github.com/Openwrt-Passwall/openwrt-passwall) | 26.12.13-1 (2026-12-13), GPL-3.0. The old `xiaorouji` addresses are gone | 基本设置, 节点列表, URL 测试 | 节点订阅 → 手动订阅 |
| [HomeProxy](https://github.com/immortalwrt/homeproxy) | last push 2026-11-11, GPL-2.0 | 服务状态, 客户端设置 | 节点设置 → 从订阅更新节点 |
| [Nikki](https://github.com/nikkinikki-org/OpenWrt-nikki) | v1.27.0 (2026-12-12), GPL-3.0 | status and log page | profile page |

First step for all:

> 请先用手机流量（不经过路由器）测试同一个节点：
> - 手机可以用，说明节点正常，问题在路由器；
> - 手机也不行，请告诉我运营商和省份。

Meaning: test the same node on mobile data. If it works, the router is the problem.

Then:

> 请在路由器插件里依次操作：
> 1. 更新订阅，并重启插件；
> 2. 确认路由器的系统时间是正确的；
> 3. 确认只开启了一个代理插件（不要同时开 OpenClash 和 PassWall）；
> 4. 把「运行日志」最后二十行发给我，请先删掉里面的订阅链接。

Meaning: update and restart, check the clock, only one proxy plugin, last 20 log lines without the link.

| Symptom at home | Likely cause | Fix |
|---|---|---|
| No internet at all after the plugin crashed | DNS of dnsmasq still points to the dead core | stop the plugin, restart dnsmasq, or reboot |
| TV box and consoles work, phones do not | phone uses private DNS or IPv6 of the modem | private DNS off, one source of IPv6 |
| Foreign sites fail only on IPv6 devices | IPv6 bypasses the router plugin | handle IPv6 in the plugin or switch it off in the LAN for a test |
| Slow at 300 Mbit/s and more | router CPU | kernel mode, lighter protocol, or client on the device |
| Core download fails | GitHub blocked from home | upload the core file by hand from a trusted download |
| Domestic sites slow | China list old, DNS through the tunnel | update lists, section 14 |
| Domestic app shows a foreign address | domain missing in the rules | add a direct rule |

Do not log in to the customer's router. Remote help tools show you the whole home network, and you are responsible for what breaks.

## 14. Rule and DNS leaks, for the agent

In China DNS decides three things: the node name must resolve at home, domestic names must get domestic addresses, and foreign names must never be asked at a domestic resolver in plain text.

mihomo, the parts that matter. Put this in the template of the panel, not in single profiles:

```yaml
dns:
  enable: true
  ipv6: false
  enhanced-mode: fake-ip
  fake-ip-range: 198.18.0.1/16
  respect-rules: true
  default-nameserver: [223.5.5.5, 119.29.29.29]
  proxy-server-nameserver: ["https://dns.alidns.com/dns-query", "https://doh.pub/dns-query"]
  direct-nameserver: ["https://dns.alidns.com/dns-query"]
  nameserver: ["https://1.1.1.1/dns-query", "https://8.8.8.8/dns-query"]
  nameserver-policy:
    "geosite:cn,private": ["https://dns.alidns.com/dns-query", "https://doh.pub/dns-query"]
rules:
  - GEOSITE,private,DIRECT
  - GEOSITE,cn,DIRECT
  - GEOIP,private,DIRECT,no-resolve
  - GEOIP,CN,DIRECT
  - MATCH,PROXY
```

`PROXY` must be the name of your main group. `proxy-server-nameserver` resolves the nodes at home: without it and with `respect-rules`, the client needs a node to find the node.

| Mistake | What the customer sees |
|---|---|
| No `proxy-server-nameserver` | all nodes time out after a restart |
| Node domain in fake-ip of an outer router | address 198.18.x.x in the log, loops when router and phone both run a client |
| Foreign resolver asked directly | random wrong addresses, some sites never open |
| `GEOIP,CN` without DNS for foreign names through the tunnel | leak test shows the home carrier |
| Browser with its own DoH or QUIC | rules by name do not match. Use the sniffer of the core |

Leak test: a site such as `browserleaks.com/dns` in Rule mode. Resolvers of Alibaba or Tencent for **foreign** test names are the leak. For ordinary use a leak is a quality problem. For a customer at risk it is more, so fix it in the template for all.

Two clients in one chain (router and phone) is the most common self-made fault:

> 您的路由器和手机同时开了代理，会互相影响。请二选一：在家用路由器时，关掉手机上的软件；出门再打开。

Meaning: router and phone both run a proxy. Use one: at home the router, outside the phone.

## Rules for replies

1. One or two steps per message, numbered, with the Chinese menu names. Wait for the result.
2. No protocol names, no server addresses, no "GFW" in writing. Say 线路, 节点, 网络波动.
3. No promises about speed, streaming or "never blocked".
4. Never ask for the subscription link in a group. If a customer posts it, delete it and reset it.
5. Screenshots: ask to cover link, mail address and order number.
6. Use 您, stay calm, no jokes about the situation. Do not answer political messages.
7. Three same tickets are an incident: section 11.
8. `{placeholder}` must be filled before sending.
9. Do not keep chat exports longer than needed. They hold names, provinces and times.
