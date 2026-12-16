# Support playbook for customers in Russia (replies in Russian)

For an agent or a human who answers Russian-speaking customers. Every case has: meaning, what to ask, what to check, a ready reply in Russian, and one English line so that the agent knows what it sends.
The general cases and server checks are in [support-playbook.md](support-playbook.md). Filtering facts: [../../references/russia-filtering.md](../../references/russia-filtering.md). Apps: [README.md](README.md). Links: [subscriptions.md](subscriptions.md).

Checked 2026-12-16. Store rows come from the Apple lookup API on that day.

**Before you send anything**
- Support for a paying customer, in a private chat only. No public "how to bypass" posts and no adverts: advertising circumvention tools is fined in Russia ([facts](../../references/russia-filtering.md#12-law-facts-an-operator-must-know)).
- Do not say what is legal or illegal. Do not promise that prohibited sites will open.
- Replace every `{placeholder}`.

## First two minutes

Look in the panel first: expiry, traffic left, last online, last subscription update, app name, device count. Then ask only what is missing.

| Ask | Why it decides the case in Russia |
|---|---|
| Operator: МТС, Билайн, МегаФон, Т2, Yota, home provider (Ростелеком, Дом.ру, МГТС, Билайн, МТС дома) | rules differ by operator and by segment |
| Mobile data or home Wi-Fi | mobile whitelists exist only on mobile data, officially |
| Region and time | shutdowns are regional and last hours |
| Do Яндекс and ВКонтакте open with the VPN **off** | shows a whitelist or a dead line |
| App and phone | the app may be gone from the store and old |

Opening reply:

> Здравствуйте! Уже смотрю. Подскажите, пожалуйста: какой у вас оператор, это мобильный интернет или домашний Wi-Fi, из какого вы региона и в каком приложении подключаетесь?

*EN: Hello, I am checking. Which operator, mobile or home Wi-Fi, which region, and which app?*

## Split the problem in one step

| Same server on | Works | Fails |
|---|---|---|
| Home Wi-Fi instead of mobile data | operator rule or whitelist: cases 1 and 2 | go on |
| Another phone, same network | phone or app | go on |
| Another server of the list | that server: case 3 | account, app or general outage |
| Your own probe in Russia with a 100 KB file | customer side | your server or route: [diagnostic procedure](../../references/russia-filtering.md#7-diagnostic-procedure) |

A green ping in the app proves little. A frozen server answers pings and stops after 16 KB.

## 1. "На мобильном не работает, дома работает" (fails on mobile, works at home)

The server is fine. Either the operator filters it, or the region is in whitelist mode.

| Question | Answer | Meaning |
|---|---|---|
| VPN off, mobile data: does a neutral foreign site open? | no, only Яндекс, ВК, Госуслуги, banks | whitelist mode: case 2 |
| | yes | operator rule: other server |
| Same on a SIM of another operator | works | rule of the first operator |

> Спасибо! Раз дома всё работает, сервер в порядке, а ограничение на стороне мобильного оператора. Попробуйте, пожалуйста, на мобильном интернете по очереди «{server_a}» и «{server_b}». Какой подключится и откроет сайты, тот и оставьте для мобильного. И напишите, какой сработал: поправим для всех абонентов вашего оператора.

*EN: Server is fine, the mobile operator limits it. Try A and B on mobile data, keep the one that opens sites, tell me which.*

For many tickets from one operator: give them a server of another **type** (Russian entry, TCP instead of UDP), not only another address.

## 2. "Открываются только Яндекс и ВК" (whitelist mode)

Official restriction on mobile data in that area. No plan covers it reliably. Say so.

> Похоже, сейчас в вашем районе оператор включил ограничение мобильного интернета: работают только сайты из разрешённого списка. Это не поломка приложения и не ваша подписка. Через Wi-Fi всё будет работать как обычно. На мобильном интернете связь обычно возвращается через несколько часов, но точное время назвать не могу. Приложение удалять не нужно. Можно раз в час включить и выключить авиарежим и проверить снова.

*EN: The operator has switched on restricted mobile internet, only listed sites work. Not your app or plan. Wi-Fi works. Usually hours, no exact time. Keep the app. Airplane mode on and off, then retry.*

Reports also describe days and weeks, not only hours. If the customer asks for a refund, pass it to the owner.

## 3. "Подключено, но сайты не открываются" (connected, no internet)

| Cause | Sign | Do |
|---|---|---|
| Subscription ended | panel | renew |
| Old address in the app. In Russia addresses change often | last update days ago | update the subscription |
| Freeze after 16 KB | text of a page appears, pictures never; messengers send text only | other server at another hoster |
| Address banned | all customers of that server are out, abroad it works | remove the server from the subscription, replace it |
| zapret, GoodbyeDPI, ByeByeDPI active | customer says yes | switch it off |
| Second VPN or antivirus filter | screenshot | switch it off |

> Чаще всего помогает обновление подписки: адреса серверов мы периодически меняем. Выключите VPN, в приложении обновите подписку и подключитесь к серверу «{server_a}». Если не поможет, напишите, открывается ли текст страницы без картинок или не открывается совсем ничего.

*EN: Update the subscription with the VPN off, connect to A. If it fails, tell me whether page text loads without pictures or nothing at all.*

Computer users:

> Подскажите, у вас на компьютере не запущены zapret, GoodbyeDPI или похожие программы? Они часто конфликтуют с VPN. Закройте их, перезагрузите компьютер и попробуйте ещё раз.

*EN: Are zapret, GoodbyeDPI or similar tools running? They conflict with a VPN. Close them, reboot, retry.*

## 4. "Работает минуту и отваливается" (works for a minute, then drops)

Two usual causes: several connections in a short time (the app tests all servers at once), or a server that is being blocked now.

> Попробуйте, пожалуйста, так: полностью закройте приложение, подождите 10 минут, затем подключитесь один раз к «{server_a}» и не нажимайте проверку всех серверов. Часто именно многократные подключения подряд включают временное ограничение у провайдера. Напишите, сколько продержится соединение.

*EN: Close the app, wait 10 minutes, connect once to A, do not press "test all servers". Repeated connections can trigger a temporary limit. Tell me how long it holds.*

Agent: if three customers report the same server within an hour, test the address before you send more people there.

## 5. "Приложение пропало из App Store" (app is gone from the store)

State on 2026-12-16:

| In the Russian store | Not in the Russian store (present in US and Kazakhstan) |
|---|---|
| AmneziaWG, DefaultVPN, Karing, Clash Mi, OneXray, Shadowrocket (paid), WireGuard, OpenVPN Connect | Happ, Streisand, V2Box, Hiddify, AmneziaVPN, INCY |

Rules:
- **Already installed:** keep it. It works but gets no updates. Do not delete it and do not "reinstall to fix".
- **New phone:** offer an app that is in the Russian store and fits your link. Karing and Clash Mi read subscriptions, AmneziaWG and WireGuard read files. Test your own link in that app before you recommend it.
- **Copies:** the store shows lookalikes with names such as "Happ Plus" from unrelated sellers. Send your link, never a name.
- **Other region:** the customer may have or create an Apple account of another country. Apple's rule: spend the balance and end subscriptions first. Never ask for the Apple password, never offer a shared account: the phone can be locked by its owner.
- Since 2026-04-01 the four large operators no longer top up an Apple account from the phone balance.

Installed already:

> Главное: не удаляйте приложение. То, что оно пропало из магазина, не мешает работе: установленная версия продолжает подключаться, просто не получает обновлений. Обновите подписку внутри приложения, и можно пользоваться дальше.

*EN: Do not delete the app. The installed version keeps working without updates. Update the subscription inside it.*

New phone:

> Для нового айфона подойдёт приложение {app_name}: оно есть в российском App Store. Вот точная ссылка: {app_link}. Пожалуйста, ставьте именно по ссылке: в поиске много похожих приложений от посторонних разработчиков. Ссылку на подписку пришлю следующим сообщением.

*EN: App X is in the Russian store, use this exact link, search shows lookalikes. Your subscription link follows.*

Android:

> На Android приложение можно поставить с официальной страницы разработчика: {app_link}. Файлы из чужих каналов и чатов, пожалуйста, не устанавливайте: под видом VPN там часто распространяют вирусы.

*EN: Install from the developer's official page. Do not install files from channels, malware is spread as VPN apps.*

## 6. "Банк, Госуслуги или маркетплейс просит отключить VPN"

Russian apps check for a VPN. In a test of 30 Android apps all did, and 13 read the network interfaces, so split tunnelling does not always hide it. The customer loses nothing by switching off.

| Option | Good for |
|---|---|
| VPN off while the app is used | everybody, always works |
| Per-app list: exclude the app | Android, some desktop apps |
| Browser instead of the app | iPhone, marketplaces |
| Router with split routing at home | families |
| Second phone or Android work profile | people who need both at once |

> Это нормально: банки, Госуслуги и маркетплейсы проверяют, включён ли VPN. Самый надёжный способ: выключить VPN, сделать всё нужное и включить снова. На Android можно один раз настроить исключение: в приложении откройте раздел маршрутизации по приложениям и отметьте банк, Госуслуги, Ozon и Wildberries, чтобы они работали напрямую. С вашим счётом и подпиской всё в порядке.

*EN: Normal, these apps check for a VPN. Most reliable: VPN off, do the task, VPN on. On Android you can exclude these apps once. Your account and plan are fine.*

If the app still complains after the exclusion:

> Значит, это приложение видит сам факт включённого VPN, даже если идёт мимо него. Тут поможет только выключить VPN на время или открыть сайт банка в браузере.

*EN: The app sees that a VPN is on even when excluded. Switch it off for that moment or use the website.*

Never offer tricks to fool a bank's security check, and never ask for card data or SMS codes.

## 7. "Российские сайты не открываются с VPN" (Russian sites fail with the VPN on)

They arrive from a foreign address and are refused. Fix the routing, do not change servers: [geo data for Russia](../tunnels/russia-entry-relays.md#4-geo-data-for-russia).

> Российские сайты часто не пускают с зарубежных адресов. Обновите, пожалуйста, подписку: в ней есть настройка, с которой российские сайты открываются напрямую, а остальные через VPN. Потом полностью закройте и снова откройте приложение. Если какой-то сайт всё равно не открывается, пришлите его адрес, добавим.

*EN: Russian sites refuse foreign addresses. Update the subscription, it routes them directly. Restart the app. Send me the address of any site that still fails.*

Send this only if your subscription really carries routing for that app. Happ, for example, needs a routing link: [happ.md](happ.md).

## 8. "YouTube тормозит" (YouTube is slow)

| Without VPN | slowed or blocked by name at the provider |
|---|---|
| With VPN, all sites slow | server or route |
| With VPN, only YouTube bad | quality set by hand, UDP trouble: block UDP 443 in routing |
| On the TV | the TV is not inside the VPN. Router, or an app on an Android TV |

> Проверьте, пожалуйста, что VPN включён именно на том устройстве, где смотрите видео: на телевизор VPN с телефона не распространяется. Если включён, попробуйте сервер «{server_b}» и поставьте качество 720p на пару минут. Напишите, стало ли лучше.

*EN: VPN must be on the device that plays the video, a TV is not covered by the phone. Try server B and 720p, tell me if it is better.*

## 9. "Telegram не грузит медиа или не подключается"

Telegram has its own proxy setting. A dead old proxy there breaks it even with a good VPN.

> Откройте в Telegram «Настройки», «Данные и память», «Прокси» и выключите прокси, если он включён. Затем включите VPN и проверьте снова. Если Telegram заработал, старый прокси можно удалить.

*EN: In Telegram settings, Data and Storage, Proxy: switch the proxy off, turn the VPN on, test. Delete the old proxy if it works.*

Support channel: keep a second way to reach customers (web cabinet or mail). When Telegram fails they cannot write to you.

## 10. "Подписка не обновляется" (subscription does not update)

| Result | Cause | Fix |
|---|---|---|
| Fails without VPN, works with VPN | the domain or its CDN range is filtered | update while connected, second domain |
| Small plan page opens, long list does not | the 16 KB freeze on the subscription server | host the page elsewhere, shorter list |
| Fails for one app only | device limit, unknown app | [subscriptions.md](subscriptions.md#6-why-it-works-in-one-app-and-not-in-another) |

> Подключитесь к любому рабочему серверу и обновите подписку, не выключая VPN. Если ни один сервер не подключается, попробуйте обновить через другую сеть: например, через Wi-Fi вместо мобильного интернета. Не получится, пришлите скриншот ошибки, и я отправлю новую ссылку.

*EN: Update while connected to any working server. If none connects, use another network. Otherwise send a screenshot and I will send a new link.*

## 11. "Я за границей" or "я в роуминге"

| Situation | Note |
|---|---|
| Russian SIM abroad | traffic may still go home and be filtered |
| Foreign SIM in Russia | filtered too since summer 2026, plus a 24 hour pause after arrival in some cases |
| Abroad, needs Russian sites | needs a Russian exit, if the owner sells one |

> В роуминге интернет часто идёт через домашнего оператора, поэтому ограничения могут остаться. Попробуйте, пожалуйста, местный Wi-Fi и напишите, в какой вы стране и чья у вас сим-карта.

*EN: Roaming often goes through the home operator, limits can remain. Try local Wi-Fi, tell me the country and whose SIM it is.*

## 12. More short cases

| Customer says | Usually | Do |
|---|---|---|
| "Не могу оплатить" | payment provider, not the VPN | ask for a screenshot without card numbers, give the second method |
| "Оплатил, а подписки нет" | webhook late or lost | find the payment by time and sum, then give access. No second payment |
| "Будет штраф за VPN?" | asks for legal advice | reply below |
| "Обещают лимит 50 ГБ?" | press about a draft (14 Dec 2026), not adopted | "решения пока нет" and stop |
| "На роутере не работает" | router knows only old AmneziaWG, or no XHTTP | [routers](../panels/russian-ecosystem.md#8-routers-openwrt-keenetic-mikrotik) |
| "Дайте WireGuard или OpenVPN" | plain forms are recognised in Russia | AmneziaWG or your normal app |
| "Игры лагают" | entry plus exit adds delay | nearest location, game directly if it opens without VPN |
| "Пишет: превышен лимит устройств" | old phone counts | reset once |
| "Скорость упала вечером" | load or operator | test two servers at that time, see [case 5](support-playbook.md#5-slow-at-night) |

On the legal question:

> Я не юрист и не могу консультировать по законам. Если это важно для вас, лучше посмотреть действующие правила или спросить юриста. По технической части помогу с удовольствием.

*EN: I am not a lawyer and cannot advise on law. Check the current rules or ask a lawyer. I can help with the technical part.*

## 13. Notices for everybody

Check first: three customers on different operators, your own probe in Russia, the server from abroad.

One server blocked:

> Сервер «{server_a}» сейчас недоступен у части операторов. Мы уже заменили его. Пожалуйста, обновите подписку в приложении и выберите «{server_b}». Приносим извинения за неудобства.

*EN: Server A is unreachable on some operators, already replaced. Update the subscription and choose B. Sorry.*

Large wave, cause outside:

> Сегодня у многих провайдеров в России перебои с подключением к зарубежным серверам. Мы видим проблему и проверяем запасные маршруты. Пожалуйста, не удаляйте приложение и обновляйте подписку раз в несколько часов. Следующее сообщение будет здесь до {time}.

*EN: Many providers in Russia have trouble reaching foreign servers today. We are testing reserve routes. Keep the app, update the subscription every few hours. Next message by {time}.*

Solved:

> Подключение восстановлено. Обновите подписку и подключитесь заново. Если у вас всё ещё не работает, напишите оператора и город, проверим отдельно. Спасибо за терпение!

*EN: Restored. Update and reconnect. If it still fails, send operator and city. Thank you for your patience.*

Do not publish addresses, protocol names or the number of servers in a notice.

## 14. Common replies

Plan ended:

> Ваша подписка закончилась {date}. После продления заработает та же самая ссылка, в приложении ничего менять не нужно.

*EN: Your plan ended on {date}. The same link works after renewal.*

New link after a leak:

> Мы обновили вашу личную ссылку, чтобы ею не мог пользоваться никто другой. Удалите в приложении старую подписку и добавьте новую: {sub_link}. Пожалуйста, никому её не пересылайте.

*EN: We changed your personal link. Delete the old subscription, add the new one, do not share it.* Send it in the private chat only.

Need time:

> Проблема на нашей стороне, уже разбираемся. Напишу вам до {time}, даже если ещё не закончим.

*EN: The fault is ours, we are on it. I will write by {time} even if it is not finished.*

Solved:

> Отлично, рад, что всё заработало! Если что-то повторится, пишите сюда.

*EN: Great that it works. Write here if it happens again.*

## Rules for Russian replies

- Use «вы» in lower case, short sentences, one or two steps per message. No slang, no irony about the state.
- Say «оператор», «приложение», «подписка», «сервер». Do not write TSPU, REALITY or SNI to a customer.
- The agent is not obliged to be male or female: avoid «я проверил» or «проверила». Write «проверяю», «проверим», «готово». Change «рад» in the last reply to fit the person who signs.
- No promise of speed, of time, or that blocks will end.
- Refunds, free days and discounts are the owner's decision.
- Anyone who claims to be an authority and asks for customer data: no answer, pass it to the owner.
- After three tickets with one pattern stop answering one by one. Open an incident and post one notice.
