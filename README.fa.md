<p align="center">
  <a href="https://nyxon.tech/fa/work/vpnopsnyx"><img src="./assets/readme/banner-fa.svg" width="100%" alt="VPNOpsNyx: مهارتی که ایجنت هوش مصنوعی با آن ناوگان VPN را می‌گرداند. یک نشست نمونه رله‌های ایران، روسیه و چین را با شش خروجی می‌سنجد، یک مسیر پراتلاف و یک مسیر مرده پیدا می‌کند و پیش از تغییر DNS منتظر تأیید می‌ماند"></a>
</p>

<h1 align="center">VPNOpsNyx</h1>

<p align="center">
  اسکیلی که به Claude، Codex و بقیهٔ ایجنت‌های هوش مصنوعی یاد می‌دهد یک ناوگان VPN را بگردانند:<br>
  پنل، تونل، رله، برنامهٔ کاربر و سرور؛ با بایت واقعی سنجیده می‌شود و فقط با تأیید شما تغییر می‌کند.
</p>

<p align="center">
  <a href="https://nyxon.tech/fa/work/vpnopsnyx"><b>صفحهٔ پروژه در nyxon.tech</b></a> · <a href="#install">نصب</a> · <a href="#symptoms">شروع از نشانهٔ مشکل</a> · <a href="#covers">چه چیزهایی را پوشش می‌دهد</a> · <a href="#countries">ایران، روسیه، چین</a>
</p>

<p align="center">
  <a href="https://github.com/nyxon-tech/vpnopsnyx/actions/workflows/quality.yml"><img src="https://img.shields.io/github/actions/workflow/status/nyxon-tech/vpnopsnyx/quality.yml?branch=main&style=flat-square&color=a8b2ff&labelColor=303345&label=checks" alt="Checks"></a>
  <img src="https://img.shields.io/badge/version-1.0.0-a8b2ff?style=flat-square&labelColor=303345" alt="Version 1.0.0">
  <img src="https://img.shields.io/badge/Claude%20%C2%B7%20Codex%20%C2%B7%20any%20agent-a8b2ff?style=flat-square&labelColor=303345" alt="Claude, Codex and any agent">
  <a href="./LICENSE"><img src="https://img.shields.io/badge/license-MIT-a8b2ff?style=flat-square&labelColor=303345" alt="MIT license"></a>
</p>

<p align="center">
  <a href="README.md">English</a> · <b>فارسی</b> · <a href="README.ru.md">Русский</a> · <a href="README.zh-CN.md">简体中文</a>
</p>

یک ناوگان VPN طوری خراب می‌شود که هیچ صفحهٔ وضعیتی نشانش نمی‌دهد. رله `200` جواب می‌دهد و بعد از ۱۵ کیلوبایت می‌ایستد. تونل پینگ می‌دهد و هیچ دیتایی رد نمی‌کند. از سه خروجی یک لوکیشن یکی از کار می‌افتد و فقط یک‌سوم مشتری‌ها شکایت می‌کنند.

**VPNOpsNyx** همان تجربه‌ای را که یک اپراتور باسابقه در ذهن دارد به ایجنت شما می‌دهد. ایجنت هر مسیر را با بایت تحویل‌شده می‌سنجد، علت را پیدا می‌کند، راه‌حل را همراه راه برگشتش پیشنهاد می‌دهد و منتظر «بله»ی شما می‌ماند. این پروژه نه VPN است، نه تونل و نه پنل. مجموعه‌ای از Markdown، JSON و اسکریپت‌های کوچک است که هر ایجنتی می‌تواند بخواند.

<a id="install"></a>

## نصب

**Claude Code**

```sh
git clone https://github.com/nyxon-tech/vpnopsnyx ~/.claude/skills/vpnopsnyx
```

**Codex**

```sh
git clone https://github.com/nyxon-tech/vpnopsnyx ~/.codex/skills/vpnopsnyx
```

**هر ایجنت دیگر:** مخزن را clone کنید و ایجنت را به [`SKILL.md`](SKILL.md) ارجاع دهید. [docs/agent-compatibility.md](docs/agent-compatibility.md) را ببینید. برای به‌روزرسانی، در همان پوشه `git pull` بزنید.

بعد کافی است به هر زبانی بخواهید:

```text
همهٔ سرورها را بررسی کن و بگو مشتری‌هایم چه حس می‌کنند
آلمان از دیشب کند شده، علتش را پیدا کن
روی وای‌فای وصل می‌شود ولی روی همراه اول نه، چرا؟
یک مشتری با Happ وصل نمی‌شود، چه جوابی بدهم؟
الان زیر حملهٔ دیداس هستیم؟
پنل را به سرور تازه ببر بدون این که کاربری از دست برود
```

<a id="covers"></a>

## چه چیزهایی را پوشش می‌دهد

| | |
| --- | --- |
| **[پنل‌ها](guides/panels/README.md)** | نصب، API، بکاپ، به‌روزرسانی، رفع مشکل و انتقال کاربر. 3x-ui، x-ui، PasarGuard، Marzban، Marzneshin، Remnawave، Hiddify، S-UI، Rebecca، GoGuard، WGDashboard، wg-easy، MikroTik، Xboard، V2Board، SSPanel، OpenVPN، SoftEther و بیشتر. |
| **[تونل‌ها و رله‌ها](guides/tunnels/README.md)** | کانفیگ هر دو سر و انتخاب بر پایهٔ اندازه‌گیری. DNAT، GRE، IPIP، SIT، VXLAN، Backhaul، BackPack، rathole، FRP، GOST، Paqet، WireGuard، wstunnel، Chisel، SSH، DaggerConnect و بیشتر. |
| **[روش‌های مستقیم](guides/direct/README.md)** | اتصال بدون رله: Reality، XHTTP و WebSocket پشت CDN، Hysteria2، TUIC، Trojan، Shadowsocks، WireGuard، AmneziaWG، OpenVPN، L2TP، IKEv2، SSTP، SSH، Workers، WARP و قانون‌های مسیریابی. |
| **[برنامه‌های کاربر](guides/clients/README.md)** | کدام برنامه برای کدام گوشی، لینک‌های ورود خودکار، قالب و هدر ساب، و جواب آماده برای مشتری. Happ، Hiddify، v2rayNG، v2rayN، Streisand، V2Box، Throne، sing-box، خانوادهٔ Clash، WireGuard و بیشتر. |
| **[دیداس و امنیت](guides/security/README.md)** | تشخیص حمله از شلوغی شب، محدودیت برای هر مبدأ بدون قطع کردن اپراتورهای موبایل، SSH فقط با کلید و با برگشت خودکار، نفوذ، لو رفتن رمز و تیکت abuse. |
| **[سرورها](guides/server/README.md)** | دستورهای روزمره، ابزارهایی که ارزش نصب دارند، بکاپی که واقعاً برمی‌گردد، پایشی که به دست شما می‌رسد، ظرفیت، سهمیه، به‌روزرسانی امن، جابه‌جایی و کنار گذاشتن سرور، سرور اختصاصی KVM و Virtualizor. |

این‌ها هم داخلش هست: [Cloudflare و DNS](references/cloudflare.md)، [گیمینگ و DNS هوشمند](references/gaming-and-dns.md)، [وصل کردن ربات فروش به پنل](references/bot-panel-integration.md)، و [۱۱۳ حادثهٔ واقعی](references/incidents.md) با توضیح این که هر کدام چطور پیدا شد.

<a id="countries"></a>

## کشور به کشور

فیلترینگ در هر کشور، اپراتور و ماه فرق دارد. برای همین هر کشور صفحهٔ جدا و تاریخ‌دار خودش را دارد و ایجنت را به همان می‌فرستد.

|  | چه چیزی بسته است و از کجا بفهمیم | رله و سرور ورودی | پنل و ابزار رایج آنجا | جواب آمادهٔ پشتیبانی |
| --- | --- | --- | --- | --- |
| **ایران** | [فیلترینگ در ایران](references/iran-filtering.md) | [انتخاب تونل](guides/tunnels/README.md) | [پنل‌ها](guides/panels/README.md) | [فارسی](guides/clients/support-playbook.md) |
| **روسیه** | [TSPU، لیست سفید، قطع بعد از ۱۶ کیلوبایت](references/russia-filtering.md) | [سرور ورودی روسیه](guides/tunnels/russia-entry-relays.md) | [ابزارهای روسی‌زبان](guides/panels/russian-ecosystem.md) | [روسی](guides/clients/support-playbook-ru.md) |
| **چین** | [GFW، مسیر اپراتورها، CN2 و IEPL](references/china-filtering.md) | [ورودی چین و هنگ‌کنگ](guides/tunnels/china-relays.md) | [Xboard و V2Board](guides/panels/xboard-v2board.md), [SSPanel](guides/panels/sspanel-uim.md), [بیشتر](guides/panels/chinese-ecosystem.md) | [چینی](guides/clients/support-playbook-zh.md) |
| **جاهای دیگر** | [ترکیه، پاکستان، خلیج فارس، هند و بیشتر](references/filtering-worldwide.md) | [انتخاب تونل](guides/tunnels/README.md) | [پروژه‌های کلاسیک خودمیزبان](guides/panels/self-hosted-classics.md) | [فارسی و انگلیسی](guides/clients/support-playbook.md) |

<a id="symptoms"></a>

## شروع از نشانهٔ مشکل

| شما می‌گویید | ایجنت از این‌جا شروع می‌کند |
| --- | --- |
| «یک لوکیشن کند یا قطع است» | [تونل گیرکرده، مسیر مرده، تقسیم وزنی](references/tunnels.md) |
| «هر چه از یک رله می‌گذرد قطع است» | [اول سهمیه، بعد مسیر بین‌الملل، بعد تونل](references/capacity.md) |
| «یک مشتری وصل نمی‌شود» | [راهنمای پشتیبانی](guides/clients/support-playbook.md) |
| «ساب به‌روز نمی‌شود» | [ساب‌ها](guides/clients/subscriptions.md) |
| «ربات نمی‌تواند کاربر بسازد یا تمدید کند» | [اتصال ربات و پنل](references/bot-panel-integration.md) |
| «زیر حمله‌ایم؟» | [راهنمای دیداس](guides/security/ddos.md) |
| «هک شدیم» یا تیکت abuse | [رسیدگی به حادثه](guides/security/incident-response.md) |
| «باید سروری را جابه‌جا کنم یا از نو بسازم» | [چرخهٔ عمر نود](references/node-lifecycle.md) |

## چطور کار می‌کند

<p align="center">
  <img src="./assets/readme/how-it-works.svg" width="100%" alt="کاربران با یک نام DNS به رلهٔ داخل کشور می‌رسند، رله از راه تونل به خروجی خارج می‌فرستد و یک پنل خروجی را مدیریت می‌کند. VPNOpsNyx هر لایه را می‌سنجد و بدون تأیید اپراتور چیزی را تغییر نمی‌دهد">
</p>

- **بایت را بسنج، نه کد وضعیت را.** معیار هر مسیر مقدار دیتایی است که می‌رسد، از پروب‌هایی در دیتاسنتر دیگر. رله‌ای که خودش را تست کند چیزی را ثابت نمی‌کند.
- **یک تست حکم نیست.** لوکیشنی که روی سه خروجی تقسیم شده، با یک خروجی مرده هم از هر سه تست دو تا را قبول می‌شود. اسکریپت‌ها هر تست را تکرار می‌کنند و نسبت را نشان می‌دهند.
- **پیش از هر تغییر DNS، دو پروب،** و پشت هر لوکیشن دست‌کم دو رلهٔ سالم.
- **اول روی پورت آزمایشی، بعد جابه‌جایی.** مسیر قدیمی برای برگشت سر جایش می‌ماند.
- **تا تأیید شما، فقط خواندن.** ایجنت هیچ رمزی را چاپ یا ذخیره نمی‌کند و راه برگشت هر تغییر را ثبت می‌کند.

## اسکریپت‌ها

ابزارهای کوچک و خوانا در [`scripts/`](scripts/README.md). بالای هر کدام نوشته چه چیزی را تغییر می‌دهد و چطور برمی‌گردد.

| اسکریپت | به چه سؤالی جواب می‌دهد |
| --- | --- |
| [`relay/data_matrix.sh`](scripts/relay/data_matrix.sh) | آیا هر رله به هر لوکیشن دیتا می‌رساند؟ |
| [`relay/split_legs.sh`](scripts/relay/split_legs.sh) | کدام خروجیِ پشت یک لوکیشن تقسیم‌شده مرده است؟ |
| [`node/ddos_triage.sh`](scripts/node/ddos_triage.sh) | این حمله است؟ از کجا؟ |
| [`node/edge_guard.sh`](scripts/node/edge_guard.sh) | محدودیت برای هر مبدأ: اول فقط شمردن، بعد اجرا با برگشت خودکار، بعد دائمی کردن. |
| [`node/security_audit.sh`](scripts/node/security_audit.sh) | چه چیزی روی این سرور باز، قدیمی یا برای همه خواندنی است؟ |
| [`node/ssh_harden.sh`](scripts/node/ssh_harden.sh) | SSH فقط با کلید، که اگر خودتان را بیرون بیندازید خودش برمی‌گردد. |

<details>
<summary><b>داخل مخزن چیست</b></summary>

| مسیر | محتوا |
| --- | --- |
| [`SKILL.md`](SKILL.md) | نقطهٔ ورود ایجنت: قواعد ایمنی، جدول نشانه‌ها، مسیریابی. |
| [`guides/`](guides/) | راهنماها: [پنل‌ها](guides/panels/README.md)، [تونل‌ها](guides/tunnels/README.md)، [روش‌های مستقیم](guides/direct/README.md)، [برنامه‌های کاربر](guides/clients/README.md)، [امنیت](guides/security/README.md)، [سرورها](guides/server/README.md). |
| [`references/`](references/README.md) | معماری، حادثه‌ها، ظرفیت، فیلترینگ، Cloudflare، چرخهٔ عمر نود، درون PasarGuard، ربات‌ها، گیمینگ و DNS. |
| [`scripts/`](scripts/README.md) | ابزارهای آزموده در میدان؛ اول آن‌هایی که فقط می‌خوانند. |
| [`registries/`](registries/) | فهرست JSON پنل‌ها، هسته‌ها، تونل‌ها، برنامه‌ها و ابزارها. |
| [`docs/`](docs/) | روش نصب و شبکه، دفتر منابع، مشاهدات ماهانهٔ میدانی، نگهداری. |
| [`templates/fleet-inventory.example.md`](templates/fleet-inventory.example.md) | قالب فهرست خصوصی سرورها. نسخهٔ پرشده را هرگز commit نکنید. |

</details>

<details>
<summary><b>سؤال‌ها</b></summary>

**ایجنت خودسر سرورهایم را تغییر می‌دهد؟** نه. تا وقتی یک تغییر مشخص را تأیید نکنید فقط می‌خواند، و هر تغییر راه برگشت دارد.

**داخل مخزن IP، کلید یا لینک ساب هست؟** نه. CI هر commit را که آدرس عمومی سرور، کلید خصوصی یا توکن داشته باشد رد می‌کند. فهرست سرورهایتان را خصوصی نگه دارید.

**اجرای دستورهای نصب امن است؟** دستورهایی که با منبع اصلی تطبیق داده شده‌اند تاریخ بررسی دارند. نصب‌کننده‌های متفرقه برچسب دارند و ایجنت پیش از اجرا آن‌ها را می‌خواند.

**همه چیز روی سرور واقعی تست شده؟** نه. یادداشت‌های `operator-observed` از ناوگان‌های واقعی آمده‌اند، `(verify)` یعنی نتوانستیم تأییدش کنیم، و [جدول رسمی آزمایشگاه](docs/lab-and-benchmark-program.md) هنوز اجرا نشده است.

**با کدام ایجنت‌ها کار می‌کند؟** Claude Code و Codex بدون تنظیم اضافه، و هر ایجنتی که Markdown بخواند و دستور شل اجرا کند.

</details>

## کامیونیتی

VPNOpsNyx روی کار عمومی کسانی بنا شده که ابزارهای VPN، پراکسی، مسیریابی و ضدسانسور را باز نگه می‌دارند، در ایران، روسیه، چین و همه جای دنیا.

**پرکاربرد میان اپراتورهای فارسی‌زبان:** erfjabplus · [AsanFillter](https://github.com/AsanFillter) · [rezazoom](https://github.com/rezazoom) · [azavaxhuman](https://github.com/azavaxhuman) · [ircfspace](https://github.com/ircfspace) · [primeZdev](https://github.com/primeZdev) · [ppouria](https://github.com/ppouria) · [MHSanaei](https://github.com/MHSanaei) · [Azumi67](https://github.com/Azumi67) · [PasarGuard](https://github.com/PasarGuard) · [vpaneladmin](https://github.com/vpaneladmin) · [Gozargah](https://github.com/Gozargah) · [marzneshin](https://github.com/marzneshin) · [hiddify](https://github.com/hiddify) · [alireza0](https://github.com/alireza0) · [Musixal](https://github.com/Musixal) · [behzadea12](https://github.com/behzadea12) · [opiran-club](https://github.com/opiran-club) · [itsFLoKi](https://github.com/itsFLoKi) · [AminMGMT](https://github.com/AminMGMT)

**پروژه‌ها و پژوهش جهانی:** [XTLS](https://github.com/XTLS) · [SagerNet](https://github.com/SagerNet) · [v2fly](https://github.com/v2fly) · [MetaCubeX](https://github.com/MetaCubeX) · [HyNetworks](https://github.com/HyNetworks) · [shadowsocks](https://github.com/shadowsocks) · [klzgrad](https://github.com/klzgrad) · [WireGuard](https://github.com/WireGuard) · [amnezia-vpn](https://github.com/amnezia-vpn) · [OpenVPN](https://github.com/OpenVPN) · [strongswan](https://github.com/strongswan) · [libreswan](https://github.com/libreswan) · [OutlineFoundation](https://github.com/OutlineFoundation) · [hwdsl2](https://github.com/hwdsl2) · [Nyr](https://github.com/Nyr) · [angristan](https://github.com/angristan) · [pivpn](https://github.com/pivpn) · [trailofbits](https://github.com/trailofbits) · [wg-easy](https://github.com/wg-easy) · [WGDashboard](https://github.com/WGDashboard) · [juanfont](https://github.com/juanfont) · [netbirdio](https://github.com/netbirdio) · [slackhq](https://github.com/slackhq) · [net4people](https://github.com/net4people) · [ooni](https://github.com/ooni) · [citizenlab](https://github.com/citizenlab) · [gfw-report](https://github.com/gfw-report) · [censoredplanet](https://github.com/censoredplanet) · [RIPE-NCC](https://github.com/RIPE-NCC) · [refraction-networking](https://github.com/refraction-networking) · [water-transports](https://github.com/water-transports) · [Psiphon-Labs](https://github.com/Psiphon-Labs) · [Psiphon-Inc](https://github.com/Psiphon-Inc) · [tladesignz](https://github.com/tladesignz) · [erebe](https://github.com/erebe) · [cbeuw](https://github.com/cbeuw) · [mullvad](https://github.com/mullvad) · [passteque](https://github.com/passteque) · [2dust](https://github.com/2dust) · [wgtunnel](https://github.com/wgtunnel)

**پرکاربرد میان اپراتورهای روسی‌زبان:** [bol-van](https://github.com/bol-van) · [Flowseal](https://github.com/Flowseal) · [ValdikSS](https://github.com/ValdikSS) · [hufrea](https://github.com/hufrea) · [romanvht](https://github.com/romanvht) · [nfqws](https://github.com/nfqws) · [runetfreedom](https://github.com/runetfreedom) · [1andrevich](https://github.com/1andrevich) · [hydraponique](https://github.com/hydraponique) · [hxehex](https://github.com/hxehex) · [C24Be](https://github.com/C24Be) · [itdoginfo](https://github.com/itdoginfo) · [podkop-net](https://github.com/podkop-net) · [Slava-Shchipunov](https://github.com/Slava-Shchipunov) · [jameszeroX](https://github.com/jameszeroX) · [zxc-rv](https://github.com/zxc-rv) · [hoaxisr](https://github.com/hoaxisr) · [Ground-Zerro](https://github.com/Ground-Zerro) · [timbrs](https://github.com/timbrs) · [hyperion-cs](https://github.com/hyperion-cs) · [Runnin4ik](https://github.com/Runnin4ik) · [MarkSinD](https://github.com/MarkSinD) · [LowderPlay](https://github.com/LowderPlay) · [xtclovver](https://github.com/xtclovver) · [remnawave](https://github.com/remnawave) · [eGamesAPI](https://github.com/eGamesAPI) · [DigneZzZ](https://github.com/DigneZzZ) · [distillium](https://github.com/distillium) · [legiz-ru](https://github.com/legiz-ru) · [remnashop](https://github.com/remnashop) · [BEDOLAGA-DEV](https://github.com/BEDOLAGA-DEV) · [kutovoys](https://github.com/kutovoys) · [bivlked](https://github.com/bivlked) · [r-slashslash](https://github.com/r-slashslash)

**پرکاربرد میان اپراتورهای چینی‌زبان:** [anytls](https://github.com/anytls) · [ihciah](https://github.com/ihciah) · [enfein](https://github.com/enfein) · [juicity](https://github.com/juicity) · [Itsusinn](https://github.com/Itsusinn) · [daeuniverse](https://github.com/daeuniverse) · [cedar2025](https://github.com/cedar2025) · [wyx2685](https://github.com/wyx2685) · [Anankke](https://github.com/Anankke) · [perfect-panel](https://github.com/perfect-panel) · [ProxyPanel](https://github.com/ProxyPanel) · [clash-verge-rev](https://github.com/clash-verge-rev) · [concord-net](https://github.com/concord-net) · [GUI-for-Cores](https://github.com/GUI-for-Cores) · [vernesong](https://github.com/vernesong) · [Openwrt-Passwall](https://github.com/Openwrt-Passwall) · [immortalwrt](https://github.com/immortalwrt) · [nikkinikki-org](https://github.com/nikkinikki-org) · [juewuy](https://github.com/juewuy) · [sub-store-org](https://github.com/sub-store-org) · [Loyalsoldier](https://github.com/Loyalsoldier) · [ACL4SSR](https://github.com/ACL4SSR) · [gaoyifan](https://github.com/gaoyifan) · [felixonmars](https://github.com/felixonmars) · [SukkaW](https://github.com/SukkaW) · [pymumu](https://github.com/pymumu) · [fscarmen](https://github.com/fscarmen) · [mack-a](https://github.com/mack-a) · [233boy](https://github.com/233boy) · [nxtrace](https://github.com/nxtrace) · [go-gost](https://github.com/go-gost) · [zhboner](https://github.com/zhboner)

آمدن نام در این فهرست قدردانی و ذکر منبع است، نه تأیید امنیتی. دربارهٔ ملیت کسی هم چیزی نمی‌گوید. فهرست کامل با ریپازیتوری‌ها در [registries/community.json](registries/community.json) و یادداشت‌ها در [docs/community-review.md](docs/community-review.md) است.

## مشارکت

پنل، تونل و برنامهٔ تازه، مرحلهٔ نصب تأییدشده، راه برگشت امن‌تر، اصلاح منبع و ترجمه را با روی باز می‌پذیریم. یک pull request با لینک منبع معتبر به `nyxon-tech/vpnopsnyx` بفرستید. اول [CONTRIBUTING.md](CONTRIBUTING.md) را بخوانید و هرگز رمز، لینک ساب، IP واقعی یا دادهٔ کاربر را داخلش نگذارید.

مجوز MIT. پروژه‌ای غیررسمی است و به هیچ پنل، تونل یا پروژهٔ VPN که معرفی می‌کند وابسته نیست. بنر یک نشست نمونه را نشان می‌دهد، نه یک ناوگان واقعی.

<p align="center">
  <a href="https://nyxon.tech/fa/work/vpnopsnyx"><img src="./assets/readme/made-by-nyxon.svg" width="250" alt="Made by Nyxon"></a>
</p>
