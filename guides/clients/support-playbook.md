# Support playbook: from a customer sentence to a cause

For an agent or a human who answers customers. Each case has: meaning, what to ask, what to check on the server, and short replies in Persian and English.
Filtering facts: [../../references/iran-filtering.md](../../references/iran-filtering.md). Apps: [README.md](README.md). Links: [subscriptions.md](subscriptions.md).

## First two minutes

Look before you ask. With the customer's user name or order number check in the panel:

| Check | Meaning if bad |
|---|---|
| Status, expiry, used and total traffic | Expired, limited or disabled: no technical fault |
| Last online, last subscription update | Never online: setup problem. Update days ago: old addresses in the app |
| App name at the last update | Wrong or old app |
| Device count and limit | Limit reached |
| Other users on the same server | Many tickets at once: server or route fault, not this customer |

Then ask only what is missing. The four useful questions:
1. Which phone or computer, and which app?
2. Wi-Fi or mobile data, and which carrier?
3. Since when, and did anything change?
4. A screenshot of the server list after the ping test.

**Never ask for** the subscription link or a config in a group. **Never send** one there. Find the user by name or order number.

Opening reply:

> سلام، وقتتون بخیر. الان بررسی می‌کنم. لطفاً بفرمایید با چه گوشی و چه برنامه‌ای وصل می‌شید، و اینترنتتون وای‌فای هست یا دیتای سیم‌کارت (کدوم اپراتور)؟

> Hi, I am checking it now. Which phone and which app do you use, and are you on Wi-Fi or mobile data (which carrier)?

## Split the problem in one step

| Same server tested on | Works | Fails |
|---|---|---|
| Another carrier or Wi-Fi | Network of the customer: carrier filter | Go on |
| Another phone, same network | Device or app of the customer | Go on |
| Another server in the list | That one server | Account, app or general outage |
| Your own test from inside the country | Customer side | Server or route: your job |

## 1. "Connects, but no internet"

"Connected" only means the app started its VPN. It does not prove that a server answered.

| Cause | How to see it | Fix |
|---|---|---|
| Account expired or traffic used up | Panel | Renew |
| Old server address in the app | Last update is old | Update the subscription, reconnect |
| Wrong phone clock | Time on the screenshot | Automatic time |
| Exit has no DNS or no internet | On the exit: `curl -sS -o /dev/null -w '%{http_code}\n' https://www.gstatic.com/generate_204` | Fix the exit |
| Relay alive, exit link dead | Port answers, data test fails | [../../references/tunnels.md](../../references/tunnels.md) |
| UDP or data dropped after the handshake | Works for seconds, WireGuard or Hysteria 2 | TCP method |
| Per-app list reversed, or a second VPN active | Screenshot of app settings | Correct it |

> مشکل معمولاً با به‌روزرسانی حل می‌شه. لطفاً اول وی‌پی‌ان رو خاموش کنید، داخل برنامه اشتراک رو آپدیت کنید و دوباره وصل بشید. اگر باز هم سایتی باز نشد، یک سرور دیگه رو هم امتحان کنید و نتیجه رو به من بگید.

> An update usually fixes this. Turn the VPN off, update the subscription inside the app, and connect again. If sites still do not open, try another server and tell me the result.

## 2. "Ping -1"

`-1` means that the test request did not come back through the tunnel (v2rayNG "real delay"). A TCP ping can be good at the same time.

| Pattern | Likely cause |
|---|---|
| All servers -1, on every network | Account ended, old subscription, wrong clock, very old app |
| All -1 on one carrier only | Carrier filter |
| One server -1 | That server or its route |
| -1, but sites open | The test address is blocked or slow. Not a fault |
| -1 while another VPN is on | Test goes through the other VPN |

Server side: test the same inbound from a relay or another in-country host, watch arrivals with `tcpdump`, then read the core's log. For REALITY use the [fallback test](../direct/vless-reality.md#9-verify).

> عدد ۱- یعنی اون سرور الان از روی اینترنت شما جواب نداده. لطفاً اشتراک رو آپدیت کنید و یک بار هم با دیتای سیم‌کارت (یا وای‌فای) تست بگیرید. اگر همه سرورها ۱- بودن، یک اسکرین‌شات بفرستید تا از سمت سرور بررسی کنم.

> -1 means that server did not answer from your connection. Please update the subscription and test once on the other network (mobile data or Wi-Fi). If all servers show -1, send me a screenshot and I will check the server side.

## 3. "Works on Wi-Fi, not on mobile data"

The server is fine. The carrier treats the protocol, port, SNI or address differently.

1. Ask for the carrier and the city.
2. Check whether other customers of that carrier have the same problem.
3. Give a different **kind** of server: TCP instead of UDP, CDN instead of direct, another relay.
4. On the phone: data saver, APN, "restrict background data" for the app, IPv6-only mobile network.

> پس سرور سالمه و محدودیت از سمت اپراتور سیم‌کارته. لطفاً این سرورها رو روی دیتا امتحان کنید: «{server_a}» و «{server_b}». هر کدوم وصل شد، روی دیتا همون رو انتخاب کنید. اپراتورتون هم بگید تا برای بقیه هم اصلاح کنیم.

> So the server is fine and the limit comes from the mobile carrier. Please try "{server_a}" and "{server_b}" on mobile data and keep the one that connects. Tell me your carrier so that we can fix it for others too.

## 4. "Works in one app only"

| Case | Cause |
|---|---|
| Works in VPN app A, not in B | B lacks the protocol, is old, or got another format. See [subscriptions.md](subscriptions.md#6-why-it-works-in-one-app-and-not-in-another) |
| Browser works, other programs do not (computer) | System proxy instead of TUN |
| Telegram works, browser does not | Telegram has its own MTProto proxy set, the VPN is dead |
| Only one phone app fails | Per-app list, or that service blocks VPN addresses |

> این یعنی سرویس شما سالمه و فقط اون برنامه با این سرور سازگار نیست یا قدیمیه. لطفاً برنامه رو از لینک رسمی آپدیت کنید: {app_link}. اگر ترجیح می‌دید، با همون برنامه‌ای که وصل می‌شه ادامه بدید.

> Your service is fine. That app is either old or does not support this server. Please update it from the official link: {app_link}. You can also stay with the app that works.

## 5. "Slow at night"

Evening is peak time for the carrier, the relay and the exit. Find which one:

| Test at the time of the fault | If slow |
|---|---|
| Customer: speed test without VPN | Their line |
| Same server from another carrier | Carrier to relay |
| Exit itself to the internet | Exit or provider |
| Relay to exit, file test | Tunnel, see [../../references/iran-filtering.md](../../references/iran-filtering.md) |
| Bandwidth graph of relay and exit flat at the top | Port full, see [../../references/capacity.md](../../references/capacity.md) |

Do not promise a time. Move some users to another location when the port is full.

> حق با شماست، شب‌ها شلوغ‌ترین ساعت شبکه‌ست. لطفاً الان سرور «{server_a}» رو امتحان کنید که خلوت‌تره. اگر سرعتش بهتر بود بگید؛ ما هم هم‌زمان بار سرور قبلی رو بررسی می‌کنیم.

> You are right, evenings are the busiest hours. Please try "{server_a}" now, it is less loaded. Tell me if it is better. We are checking the load of the other server at the same time.

## 6. "The subscription will not update"

1. Ask for the exact message and the app.
2. Test the link with the app's User-Agent, see [subscriptions.md](subscriptions.md#5-test-a-subscription-like-an-app-without-showing-the-link).
3. Compare from abroad and from inside the country.

| Result | Cause | Fix |
|---|---|---|
| Works abroad, fails in Iran | Domain filtered | Second domain. Customer can update while connected |
| 404 or 403 for this app only | Device limit, HWID | Reset devices, or a supported app |
| 200 but empty | User ended or no host assigned | Panel |
| Fails for everybody | Certificate, panel or web server | [../../references/panels.md](../../references/panels.md#11-certificate-renewal-and-origin-checks) |

> لطفاً یک بار در حالی که به یکی از سرورها وصل هستید، اشتراک رو آپدیت کنید. اگر نشد، وی‌پی‌ان رو خاموش کنید و دوباره آپدیت بزنید. اگر باز هم خطا داد، از متن خطا عکس بفرستید تا لینک جدید براتون ارسال کنم.

> Please update the subscription once while you are connected to any server. If that fails, turn the VPN off and update again. If you still see an error, send a screenshot of the message and I will send you a new link.

## 7. "The clock is wrong"

VMess allows 120 seconds of difference. Shadowsocks 2022 and REALITY with `maxTimeDiff` check time too, and TLS fails when the date is far off. The time zone may be anything, the real UTC time must be right. Phones whose users change the clock by hand for the abolished daylight saving time are the classic case: the correct fix is the right zone (Tehran, UTC+3:30) plus automatic time.

Check the servers as well:

```bash
timedatectl | grep -E 'Universal|synchronized'
```

> ساعت گوشی شما با ساعت واقعی فرق داره و همین باعث قطع شدن اتصال می‌شه. لطفاً از تنظیمات، بخش تاریخ و ساعت، گزینه «تنظیم خودکار» رو روشن کنید و منطقه زمانی رو روی تهران بذارید. بعد دوباره وصل بشید.

> Your phone's clock is wrong and that breaks the connection. Open Settings, Date and time, turn on automatic time, and set the zone to Tehran. Then connect again.

## 8. "iPhone disconnects in the background"

| Cause | Fix |
|---|---|
| App uses too much memory (big rule sets, hundreds of servers) | Smaller subscription, update the app |
| Another VPN or profile takes over | Settings, General, VPN: delete the old ones |
| Low Power Mode, or Wi-Fi to mobile switch | Test without it. Turn on "connect on demand" or "always on" if the app has it |
| UDP protocol sleeps | Keepalive 25 for WireGuard, or a TCP method |
| iCloud Private Relay on | Turn it off for the test |

On Android the cause is nearly always battery optimisation: allow the app to run without restriction, and lock it in recent apps on Xiaomi, Huawei and Samsung.

> این قطع شدن معمولاً از خود آیفونه، نه از سرور. لطفاً برنامه رو آپدیت کنید، حالت کم‌مصرف باتری رو خاموش کنید و از تنظیمات، بخش VPN، پروفایل‌های قدیمی رو پاک کنید. بعد یک بار گوشی رو خاموش و روشن کنید و نتیجه رو بگید.

> This usually comes from the iPhone, not from the server. Please update the app, turn off Low Power Mode, and delete old profiles in Settings under VPN. Then restart the phone and tell me how it goes.

## 9. "Telegram works, Instagram does not"

| Cause | Check | Fix |
|---|---|---|
| Telegram uses its own proxy, the VPN is dead | Telegram settings, Data and storage, Proxy | Turn that proxy off and test again |
| MTU: small messages pass, pictures hang | WireGuard, GRE or a new tunnel | Lower MTU, see [../../references/tunnels.md](../../references/tunnels.md) |
| DNS of the exit | `getent hosts www.instagram.com` on the exit | Second resolver |
| Broken IPv6 on the exit | `curl -6 -sS -o /dev/null -w '%{http_code}\n' https://www.instagram.com/` | IPv4 only |
| Per-app list without Instagram | App setting | Add it |
| Address of the exit limited by the service | Other location works | Other location, or WARP for that site |
| QUIC blocked half way | App waits for UDP | Block UDP 443 so it falls back to TCP |

> لطفاً داخل تلگرام، قسمت «داده و ذخیره‌سازی» و بعد «پروکسی»، پروکسی رو خاموش کنید و ببینید تلگرام هنوز باز می‌شه یا نه. اگر باز نشد، یعنی خود وی‌پی‌ان وصل نیست؛ در این صورت اشتراک رو آپدیت کنید و یک سرور دیگه رو بزنید.

> In Telegram open Data and Storage, Proxy, and turn the proxy off. Does Telegram still work? If not, the VPN itself is not connected: update the subscription and choose another server.

## 10. More short cases

| Customer says | Usually | Do |
|---|---|---|
| "Bank app does not open" | Bank refuses VPN | Turn the VPN off, or exclude the app. Never route banks abroad |
| "Snapp, Divar do not open" | No split routing | Routing for Iran in the app |
| "My traffic finished too fast" | Video, automatic updates, shared link | Panel usage per day, online addresses, then reset the link |
| "It says device limit" | Old phone still counts | Reset devices once, then explain the limit |
| "ChatGPT says not available" | Exit address rejected | Another location |
| "Voice calls do not connect" | No UDP on this method | Server with UDP |
| "Google shows captchas" | Shared address | Other location |
| "Installed a new phone" | Needs the link again | Send it in the private chat |
| "App not in my App Store" | Country of the Apple ID | Another app, see [README.md](README.md#store-availability) |
| "Nothing at all, not even with another VPN" | Shutdown or their line | See below |

## 11. General outage or shutdown

Check before you write to everybody: three customers on different carriers, your own in-country test, the exit itself.

Our fault:

> سلام، از چند دقیقه پیش یکی از مسیرهای ما مشکل پیدا کرده و داریم درستش می‌کنیم. فعلاً لطفاً از سرور «{server_a}» استفاده کنید. به محض رفع شدن همین‌جا خبر می‌دیم. ممنون از صبوری شما.

> One of our routes has had a fault since a few minutes ago and we are fixing it. Please use "{server_a}" for now. We will post here as soon as it is solved. Thank you for your patience.

National restriction:

> الان دسترسی به اینترنت بین‌الملل روی بیشتر اپراتورها محدود شده و مشکل از سرویس شما نیست. ما مسیرهای جایگزین رو مدام تست می‌کنیم. لطفاً برنامه رو پاک نکنید و هر چند ساعت یک بار اشتراک رو آپدیت کنید.

> International access is restricted on most carriers right now. The problem is not your service. We keep testing other routes. Please do not delete the app, and update the subscription every few hours.

## 12. Common replies

Account ended:

> سرویس شما {date} تموم شده. با تمدید، همون لینک قبلی دوباره فعال می‌شه و لازم نیست چیزی رو عوض کنید.

> Your plan ended on {date}. After renewal the same link works again. You do not need to change anything.

New link after a leak:

> برای امنیت حساب شما لینک اشتراک رو عوض کردیم. لطفاً اشتراک قبلی رو از برنامه پاک کنید و این لینک جدید رو اضافه کنید. این لینک فقط برای شماست، لطفاً برای کسی نفرستید.

> We changed your subscription link to protect your account. Please delete the old subscription in the app and add this new link. It is only for you, please do not share it.

Solved:

> خوشحالم که درست شد. اگر باز هم مشکلی دیدید همین‌جا پیام بدید.

> Glad it works now. If it happens again, just write here.

## Rules for replies

- One step or two per message. No protocol names, no blame on the customer.
- Say what you are checking and when you will write again. Keep that time.
- Do not promise speed, uptime or that filtering will end.
- Refunds, free days and discounts are decided by the owner.
- Replace every `{placeholder}` before sending.
- Keep Persian replies in the same friendly tone, with half-spaces (می‌شه, وی‌پی‌ان), and without copied logs.
- After three tickets with the same pattern stop answering one by one: open an incident and post one notice.
