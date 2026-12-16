<p align="center">
  <a href="https://nyxon.tech/fa/work/vpnopsnyx"><img src="./assets/readme/banner-fa.jpg" width="100%" alt="بنر VPNOpsNyx: تونل‌های روشن از چند برج رله روی آب تاریک به ردیفی از برج‌های خروجی دور می‌رسند"></a>
</p>

<h1 align="center">VPNOpsNyx</h1>

<p align="center">
  اسکیلی که به Claude، Codex و بقیهٔ ایجنت‌های هوش مصنوعی یاد می‌دهد یک ناوگان VPN را بگردانند:<br>
  پنل، تونل، رله، برنامهٔ کاربر و سرور؛ با بایت واقعی سنجیده می‌شود و فقط با تأیید شما تغییر می‌کند.
</p>

<p align="center">
  <a href="https://nyxon.tech/fa/work/vpnopsnyx"><b>صفحهٔ پروژه در nyxon.tech</b></a> · <a href="#install">نصب</a> · <a href="#symptoms">شروع از نشانهٔ مشکل</a> · <a href="#covers">چه چیزهایی را پوشش می‌دهد</a>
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

<p align="center">
  <img src="./assets/readme/hero.png" width="100%" alt="یک نشست ایجنت: جدول رله به خروجی که با بایت تحویل‌شده سنجیده شده، سلامت دو پنل، و یک تغییر DNS که منتظر تأیید اپراتور است">
</p>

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
یک مشتری با Happ وصل نمی‌شود، چه جوابی بدهم؟
الان زیر حملهٔ دیداس هستیم؟
پنل را به سرور تازه ببر بدون این که کاربری از دست برود
```

<a id="covers"></a>

## چه چیزهایی را پوشش می‌دهد

<table>
  <tr>
    <td width="50%" valign="top">
      <a href="guides/panels/README.md"><img src="./assets/readme/card-panels.jpg" width="100%" alt="تصویرسازی: یک میز کنترل با پنج لولهٔ روشن که به پنج برج می‌رسند"></a>
      <h3><a href="guides/panels/README.md">پنل‌ها</a></h3>
      نصب، API، بکاپ، به‌روزرسانی، رفع مشکل و انتقال کاربر. 3x-ui، x-ui، PasarGuard، Marzban، Marzneshin، Remnawave، Hiddify، S-UI، Rebecca، GoGuard، WGDashboard، wg-easy، MikroTik، IBSng، OpenVPN، SoftEther و بیشتر.
    </td>
    <td width="50%" valign="top">
      <a href="guides/tunnels/README.md"><img src="./assets/readme/card-tunnels.jpg" width="100%" alt="تصویرسازی: چهار نوع لولهٔ روشن که از درهٔ میان دو صخره می‌گذرند"></a>
      <h3><a href="guides/tunnels/README.md">تونل‌ها و رله‌ها</a></h3>
      کانفیگ هر دو سر و انتخاب بر پایهٔ اندازه‌گیری. DNAT، GRE، IPIP، SIT، VXLAN، Backhaul، BackPack، rathole، FRP، GOST، Paqet، WireGuard، wstunnel، Chisel، SSH، DaggerConnect و بیشتر.
    </td>
  </tr>
  <tr>
    <td width="50%" valign="top">
      <a href="guides/direct/README.md"><img src="./assets/readme/card-direct.jpg" width="100%" alt="تصویرسازی: یک خط روشن که از خانه‌ای کوچک مستقیم به برجی بلند می‌رسد"></a>
      <h3><a href="guides/direct/README.md">روش‌های مستقیم</a></h3>
      اتصال بدون رله: Reality، XHTTP و WebSocket پشت CDN، Hysteria2، TUIC، Trojan، Shadowsocks، WireGuard، AmneziaWG، OpenVPN، L2TP، IKEv2، SSTP، SSH، Workers، WARP و قانون‌های مسیریابی.
    </td>
    <td width="50%" valign="top">
      <a href="guides/clients/README.md"><img src="./assets/readme/card-clients.jpg" width="100%" alt="تصویرسازی: یک گوشی، یک تبلت و یک لپ‌تاپ که به یک لولهٔ روشن وصل‌اند"></a>
      <h3><a href="guides/clients/README.md">برنامه‌های کاربر</a></h3>
      کدام برنامه برای کدام گوشی، لینک‌های ورود خودکار، قالب و هدر ساب، و جواب آماده برای مشتری. Happ، Hiddify، v2rayNG، v2rayN، Streisand، V2Box، Throne، sing-box، خانوادهٔ Clash، WireGuard و بیشتر.
    </td>
  </tr>
  <tr>
    <td width="50%" valign="top">
      <a href="guides/security/README.md"><img src="./assets/readme/card-security.jpg" width="100%" alt="تصویرسازی: ساچمه‌های تیره از روی گنبد شیشه‌ای بالای چند برج آرام کمانه می‌کنند"></a>
      <h3><a href="guides/security/README.md">دیداس و امنیت</a></h3>
      تشخیص حمله از شلوغی شب، محدودیت برای هر مبدأ بدون قطع کردن اپراتورهای موبایل، SSH فقط با کلید و با برگشت خودکار، نفوذ، لو رفتن رمز و تیکت abuse.
    </td>
    <td width="50%" valign="top">
      <a href="guides/server/README.md"><img src="./assets/readme/card-servers.jpg" width="100%" alt="تصویرسازی: برجی که مثل خانهٔ عروسکی باز شده و قفسه‌های مرتب سرور در آن پیداست"></a>
      <h3><a href="guides/server/README.md">سرورها</a></h3>
      دستورهای روزمره، ابزارهایی که ارزش نصب دارند، بکاپی که واقعاً برمی‌گردد، پایشی که به دست شما می‌رسد، ظرفیت، سهمیه، به‌روزرسانی امن، جابه‌جایی و کنار گذاشتن سرور.
    </td>
  </tr>
</table>

این‌ها هم داخلش هست: [فیلترینگ ایران](references/iran-filtering.md)، [Cloudflare و DNS](references/cloudflare.md)، [گیمینگ و DNS هوشمند](references/gaming-and-dns.md)، [وصل کردن ربات فروش به پنل](references/bot-panel-integration.md)، و [۱۱۳ حادثهٔ واقعی](references/incidents.md) با توضیح این که هر کدام چطور پیدا شد.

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

VPNOpsNyx روی کار عمومی نگه‌دارندگانی بنا شده که ابزارهای VPN، پراکسی، مسیریابی و ضدسانسور را باز نگه می‌دارند. ریپازیتوری‌های آن‌ها پایهٔ فهرست کامیونیتی و بازبینی منابع بوده است:

erfjabplus · [AsanFillter](https://github.com/AsanFillter) · [rezazoom](https://github.com/rezazoom) · [azavaxhuman](https://github.com/azavaxhuman) · [ircfspace](https://github.com/ircfspace) · [primeZdev](https://github.com/primeZdev) · [ppouria](https://github.com/ppouria) · [MHSanaei](https://github.com/MHSanaei)

و پنل‌ها، تونل‌ها و ابزارهایی که در سراسر پروژه به آن‌ها ارجاع شده:

[Azumi67](https://github.com/Azumi67) · [PasarGuard](https://github.com/PasarGuard) · [vpaneladmin](https://github.com/vpaneladmin) · [Gozargah](https://github.com/Gozargah) · [marzneshin](https://github.com/marzneshin) · [hiddify](https://github.com/hiddify) · [remnawave](https://github.com/remnawave) · [alireza0](https://github.com/alireza0) · [Musixal](https://github.com/Musixal) · [behzadea12](https://github.com/behzadea12) · [opiran-club](https://github.com/opiran-club) · [itsFLoKi](https://github.com/itsFLoKi) · [AminMGMT](https://github.com/AminMGMT)

آمدن نام در این فهرست قدردانی و ذکر منبع است، نه تأیید امنیتی. یادداشت‌های هر ریپازیتوری در [docs/community-review.md](docs/community-review.md) است.

## مشارکت

پنل، تونل و برنامهٔ تازه، مرحلهٔ نصب تأییدشده، راه برگشت امن‌تر، اصلاح منبع و ترجمه را با روی باز می‌پذیریم. یک pull request با لینک منبع معتبر به `nyxon-tech/vpnopsnyx` بفرستید. اول [CONTRIBUTING.md](CONTRIBUTING.md) را بخوانید و هرگز رمز، لینک ساب، IP واقعی یا دادهٔ کاربر را داخلش نگذارید.

مجوز MIT. پروژه‌ای غیررسمی است و به هیچ پنل، تونل یا پروژهٔ VPN که معرفی می‌کند وابسته نیست. بنر و شش تصویر بخش‌ها تصویرسازی ساختهٔ هوش مصنوعی‌اند، نه عکس سرور واقعی.

<p align="center">
  <a href="https://nyxon.tech/fa/work/vpnopsnyx"><img src="./assets/readme/made-by-nyxon.svg" width="250" alt="Made by Nyxon"></a>
</p>
