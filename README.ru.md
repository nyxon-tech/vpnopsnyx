<p align="center">
  <a href="https://nyxon.tech/en/work/vpnopsnyx"><img src="./assets/readme/banner-ru.svg" width="100%" alt="VPNOpsNyx: навык, с которым ИИ-агенты ведут парк VPN. Пример сеанса: релеи в Иране, России и Китае проверяются на шести выходах, найдены путь с потерями и мёртвая ветвь, изменение DNS ждёт одобрения"></a>
</p>

<h1 align="center">VPNOpsNyx</h1>

<p align="center">
  Навык, с которым Claude, Codex и другие ИИ-агенты ведут парк VPN-серверов:<br>
  панели, туннели, релеи, клиенты и серверы. Проверка реальными байтами, изменения только с вашего согласия.
</p>

<p align="center">
  <a href="https://nyxon.tech/en/work/vpnopsnyx"><b>Страница проекта на nyxon.tech</b></a> · <a href="#install">Установка</a> · <a href="#symptoms">Начать с симптома</a> · <a href="#covers">Что внутри</a> · <a href="#countries">Иран, Россия, Китай</a>
</p>

<p align="center">
  <a href="https://github.com/nyxon-tech/vpnopsnyx/actions/workflows/quality.yml"><img src="https://img.shields.io/github/actions/workflow/status/nyxon-tech/vpnopsnyx/quality.yml?branch=main&style=flat-square&color=a8b2ff&labelColor=303345&label=checks" alt="Checks"></a>
  <img src="https://img.shields.io/badge/version-1.0.0-a8b2ff?style=flat-square&labelColor=303345" alt="Version 1.0.0">
  <img src="https://img.shields.io/badge/Claude%20%C2%B7%20Codex%20%C2%B7%20any%20agent-a8b2ff?style=flat-square&labelColor=303345" alt="Claude, Codex and any agent">
  <a href="./LICENSE"><img src="https://img.shields.io/badge/license-MIT-a8b2ff?style=flat-square&labelColor=303345" alt="MIT license"></a>
</p>

<p align="center">
  <a href="README.md">English</a> · <a href="README.fa.md">فارسی</a> · <b>Русский</b> · <a href="README.zh-CN.md">简体中文</a>
</p>

Парк VPN ломается так, как не покажет ни одна страница статуса. Релей отвечает `200` и замирает после 15 КБ. Туннель пингуется, но ничего не передаёт. Из трёх выходов одной локации умирает один, и жалуется только треть клиентов.

**VPNOpsNyx** даёт вашему ИИ-агенту то, что опытный оператор держит в голове. Агент измеряет каждый путь доставленными байтами, находит причину, предлагает исправление вместе с откатом и ждёт вашего «да». Это не VPN, не туннель и не панель, а Markdown, JSON и небольшие скрипты, которые прочитает любой агент.

<a id="install"></a>

## Установка

**Claude Code**

```sh
git clone https://github.com/nyxon-tech/vpnopsnyx ~/.claude/skills/vpnopsnyx
```

**Codex**

```sh
git clone https://github.com/nyxon-tech/vpnopsnyx ~/.codex/skills/vpnopsnyx
```

**Любой другой агент:** клонируйте репозиторий и укажите агенту на [`SKILL.md`](SKILL.md). Подробнее: [docs/agent-compatibility.md](docs/agent-compatibility.md). Для обновления выполните `git pull` в той же папке.

Затем просто попросите на любом языке:

```text
проверь все серверы и скажи, что чувствуют мои клиенты
Германия тормозит со вчерашнего вечера, найди причину
по Wi-Fi работает, а через мобильный МТС нет, что изменилось?
клиент с Happ не может подключиться, что ему ответить?
нас сейчас не DDoS-ят?
перенеси панель на новый сервер, не потеряв пользователей
```

<a id="covers"></a>

## Что внутри

| | |
| --- | --- |
| **[Панели](guides/panels/README.md)** | Установка, API, резервные копии, обновление, диагностика и перенос пользователей. 3x-ui, x-ui, PasarGuard, Marzban, Marzneshin, Remnawave, Hiddify, S-UI, Rebecca, GoGuard, WGDashboard, wg-easy, Amnezia, MikroTik, Xboard, V2Board, SSPanel, OpenVPN, SoftEther и другие. |
| **[Туннели и релеи](guides/tunnels/README.md)** | Конфигурации обеих сторон и выбор по измерениям. DNAT, GRE, IPIP, SIT, VXLAN, Backhaul, BackPack, rathole, FRP, GOST, Paqet, WireGuard, wstunnel, Chisel, SSH, DaggerConnect и другие. |
| **[Прямые методы](guides/direct/README.md)** | Подключение без релея: Reality, XHTTP и WebSocket за CDN, Hysteria2, TUIC, Trojan, Shadowsocks, WireGuard, AmneziaWG, OpenVPN, L2TP, IKEv2, SSTP, SSH, Workers, WARP и правила маршрутизации. |
| **[Клиенты](guides/clients/README.md)** | Какое приложение для какого телефона, ссылки импорта, форматы и заголовки подписок, готовые ответы клиентам. Happ, Hiddify, v2rayNG, v2rayN, Streisand, V2Box, Throne, sing-box, семейство Clash, WireGuard и другие. |
| **[DDoS и безопасность](guides/security/README.md)** | Как отличить атаку от вечернего пика, ограничить источники, не отрезав мобильных операторов, перейти на SSH по ключам с автоматическим откатом, что делать при взломе, утечке секретов и жалобах abuse. |
| **[Серверы](guides/server/README.md)** | Повседневные команды, полезные инструменты, резервные копии, которые восстанавливаются, мониторинг, ёмкость, квоты, безопасные обновления, перенос и вывод серверов, выделенные KVM-хосты и Virtualizor. |

Также внутри: [Cloudflare и DNS](references/cloudflare.md), [игры и smart DNS](references/gaming-and-dns.md), [связь ботов продаж с панелями](references/bot-panel-integration.md) и [113 реальных инцидентов](references/incidents.md) с описанием, как каждый нашли.

<a id="countries"></a>

## По странам

Фильтрация зависит от страны, оператора и месяца. Поэтому у каждой страны своя страница с датами, и агент открывает именно её.

|  | Что блокируют и как это понять | Релеи и входные серверы | Панели и инструменты | Готовые ответы поддержки |
| --- | --- | --- | --- | --- |
| **Россия** | [ТСПУ, белые списки, обрыв после 16 КБ](references/russia-filtering.md) | [Российские входные серверы](guides/tunnels/russia-entry-relays.md) | [Русскоязычная экосистема](guides/panels/russian-ecosystem.md) | [На русском](guides/clients/support-playbook-ru.md) |
| **Иран** | [Фильтрация в Иране](references/iran-filtering.md) | [Выбор туннеля](guides/tunnels/README.md) | [Панели](guides/panels/README.md) | [На персидском](guides/clients/support-playbook.md) |
| **Китай** | [GFW, маршруты операторов, CN2 и IEPL](references/china-filtering.md) | [Входы в Китае и Гонконге](guides/tunnels/china-relays.md) | [Xboard и V2Board](guides/panels/xboard-v2board.md), [SSPanel](guides/panels/sspanel-uim.md), [другие](guides/panels/chinese-ecosystem.md) | [На китайском](guides/clients/support-playbook-zh.md) |
| **Другие страны** | [Турция, Пакистан, страны Залива, Индия и другие](references/filtering-worldwide.md) | [Выбор туннеля](guides/tunnels/README.md) | [Классические проекты для своего сервера](guides/panels/self-hosted-classics.md) | [На английском](guides/clients/support-playbook.md) |

<a id="symptoms"></a>

## Начать с симптома

| Вы говорите | Агент начинает здесь |
| --- | --- |
| «локация тормозит или не работает» | [Зависшие туннели, мёртвые ветви, разделение по весам](references/tunnels.md) |
| «всё через один релей не работает» | [Сначала квота, затем международный путь, затем туннель](references/capacity.md) |
| «клиент не может подключиться» | [Руководство поддержки](guides/clients/support-playbook.md) |
| «подписка не обновляется» | [Подписки](guides/clients/subscriptions.md) |
| «бот не создаёт или не продлевает пользователей» | [Интеграция ботов и панелей](references/bot-panel-integration.md) |
| «нас атакуют?» | [Руководство по DDoS](guides/security/ddos.md) |
| «нас взломали» или жалоба abuse | [Реагирование на инциденты](guides/security/incident-response.md) |
| «нужно перенести или пересобрать сервер» | [Жизненный цикл узла](references/node-lifecycle.md) |

## Как это работает

<p align="center">
  <img src="./assets/readme/how-it-works.svg" width="100%" alt="Пользователи приходят на релей внутри страны по DNS-имени, релей передаёт трафик на зарубежный выход через туннель, выходом управляет панель. VPNOpsNyx измеряет каждый слой и ничего не меняет без одобрения оператора">
</p>

- **Измеряйте байты, а не коды ответа.** Путь оценивается по объёму доставленных данных с проб в другом дата-центре. Релей, который проверяет сам себя, ничего не доказывает.
- **Один тест не приговор.** Локация на трёх выходах с одной мёртвой ветвью проходит два теста из трёх. Скрипты повторяют тест и печатают долю успеха.
- **Две пробы перед любым изменением DNS** и не меньше двух рабочих релеев за каждой локацией.
- **Сначала запасной порт, потом переключение.** Старый путь остаётся для отката.
- **Только чтение, пока вы не одобрите.** Агент не печатает и не хранит учётные данные и записывает, как отменить каждое изменение.

## Скрипты

Небольшие понятные помощники в [`scripts/`](scripts/README.md). В заголовке каждого написано, что он меняет и как это отменить.

| Скрипт | На что отвечает |
| --- | --- |
| [`relay/data_matrix.sh`](scripts/relay/data_matrix.sh) | Доставляет ли каждый релей данные до каждой локации? |
| [`relay/split_legs.sh`](scripts/relay/split_legs.sh) | Какой выход за разделённой локацией мёртв? |
| [`node/ddos_triage.sh`](scripts/node/ddos_triage.sh) | Это атака? Откуда? |
| [`node/edge_guard.sh`](scripts/node/edge_guard.sh) | Лимиты на источник: сначала подсчёт, затем включение с автоматическим откатом, затем постоянно. |
| [`node/security_audit.sh`](scripts/node/security_audit.sh) | Что на этом сервере открыто, устарело или доступно всем на чтение? |
| [`node/ssh_harden.sh`](scripts/node/ssh_harden.sh) | SSH только по ключам, с автоматическим откатом, если вы заперли себя снаружи. |

<details>
<summary><b>Что в репозитории</b></summary>

| Путь | Содержимое |
| --- | --- |
| [`SKILL.md`](SKILL.md) | Точка входа агента: правила безопасности, таблица симптомов, маршрутизация. |
| [`guides/`](guides/) | Руководства: [панели](guides/panels/README.md), [туннели](guides/tunnels/README.md), [прямые методы](guides/direct/README.md), [клиенты](guides/clients/README.md), [безопасность](guides/security/README.md), [серверы](guides/server/README.md). |
| [`references/`](references/README.md) | Архитектура, инциденты, ёмкость, фильтрация, Cloudflare, жизненный цикл узла, внутреннее устройство PasarGuard, боты, игры и DNS. |
| [`scripts/`](scripts/README.md) | Проверенные в работе помощники, сначала только читающие. |
| [`registries/`](registries/) | JSON-списки панелей, ядер, туннелей, клиентов и инструментов. |
| [`docs/`](docs/) | Рецепты установки и сети, журнал источников, ежемесячные наблюдения, сопровождение. |
| [`templates/fleet-inventory.example.md`](templates/fleet-inventory.example.md) | Шаблон приватного списка серверов. Никогда не коммитьте заполненный файл. |

</details>

<details>
<summary><b>Вопросы</b></summary>

**Агент сам изменит мои серверы?** Нет. Он только читает, пока вы не одобрите конкретное изменение, и у каждого изменения есть откат.

**Есть ли в репозитории IP, ключи или ссылки подписок?** Нет. CI отклоняет любой коммит с публичным адресом сервера, приватным ключом или токеном. Храните свой список серверов отдельно.

**Безопасны ли команды установки?** У команд, сверенных с первоисточником, указана дата проверки. Сторонние установщики помечены, и агент читает их перед запуском.

**Всё проверено на живых серверах?** Нет. Заметки `operator-observed` взяты из реальных парков, `(verify)` отмечает то, что не удалось подтвердить, а формальная [лабораторная матрица](docs/lab-and-benchmark-program.md) ещё не выполнялась.

**С какими агентами работает?** Claude Code и Codex сразу, а также любой агент, который читает Markdown и выполняет команды.

</details>

## Сообщество

VPNOpsNyx опирается на открытую работу людей, которые поддерживают инструменты для VPN, прокси, маршрутизации и обхода цензуры в России, Иране, Китае и по всему миру.

**Популярно у русскоязычных операторов:** [bol-van](https://github.com/bol-van) · [Flowseal](https://github.com/Flowseal) · [ValdikSS](https://github.com/ValdikSS) · [hufrea](https://github.com/hufrea) · [romanvht](https://github.com/romanvht) · [nfqws](https://github.com/nfqws) · [runetfreedom](https://github.com/runetfreedom) · [1andrevich](https://github.com/1andrevich) · [hydraponique](https://github.com/hydraponique) · [hxehex](https://github.com/hxehex) · [C24Be](https://github.com/C24Be) · [itdoginfo](https://github.com/itdoginfo) · [podkop-net](https://github.com/podkop-net) · [Slava-Shchipunov](https://github.com/Slava-Shchipunov) · [jameszeroX](https://github.com/jameszeroX) · [zxc-rv](https://github.com/zxc-rv) · [hoaxisr](https://github.com/hoaxisr) · [Ground-Zerro](https://github.com/Ground-Zerro) · [timbrs](https://github.com/timbrs) · [hyperion-cs](https://github.com/hyperion-cs) · [Runnin4ik](https://github.com/Runnin4ik) · [MarkSinD](https://github.com/MarkSinD) · [LowderPlay](https://github.com/LowderPlay) · [xtclovver](https://github.com/xtclovver) · [remnawave](https://github.com/remnawave) · [eGamesAPI](https://github.com/eGamesAPI) · [DigneZzZ](https://github.com/DigneZzZ) · [distillium](https://github.com/distillium) · [legiz-ru](https://github.com/legiz-ru) · [remnashop](https://github.com/remnashop) · [BEDOLAGA-DEV](https://github.com/BEDOLAGA-DEV) · [kutovoys](https://github.com/kutovoys) · [bivlked](https://github.com/bivlked) · [r-slashslash](https://github.com/r-slashslash)

**Международные проекты и исследования:** [XTLS](https://github.com/XTLS) · [SagerNet](https://github.com/SagerNet) · [v2fly](https://github.com/v2fly) · [MetaCubeX](https://github.com/MetaCubeX) · [HyNetworks](https://github.com/HyNetworks) · [shadowsocks](https://github.com/shadowsocks) · [klzgrad](https://github.com/klzgrad) · [WireGuard](https://github.com/WireGuard) · [amnezia-vpn](https://github.com/amnezia-vpn) · [OpenVPN](https://github.com/OpenVPN) · [strongswan](https://github.com/strongswan) · [libreswan](https://github.com/libreswan) · [OutlineFoundation](https://github.com/OutlineFoundation) · [hwdsl2](https://github.com/hwdsl2) · [Nyr](https://github.com/Nyr) · [angristan](https://github.com/angristan) · [pivpn](https://github.com/pivpn) · [trailofbits](https://github.com/trailofbits) · [wg-easy](https://github.com/wg-easy) · [WGDashboard](https://github.com/WGDashboard) · [juanfont](https://github.com/juanfont) · [netbirdio](https://github.com/netbirdio) · [slackhq](https://github.com/slackhq) · [net4people](https://github.com/net4people) · [ooni](https://github.com/ooni) · [citizenlab](https://github.com/citizenlab) · [gfw-report](https://github.com/gfw-report) · [censoredplanet](https://github.com/censoredplanet) · [RIPE-NCC](https://github.com/RIPE-NCC) · [refraction-networking](https://github.com/refraction-networking) · [water-transports](https://github.com/water-transports) · [Psiphon-Labs](https://github.com/Psiphon-Labs) · [Psiphon-Inc](https://github.com/Psiphon-Inc) · [tladesignz](https://github.com/tladesignz) · [erebe](https://github.com/erebe) · [cbeuw](https://github.com/cbeuw) · [mullvad](https://github.com/mullvad) · [passteque](https://github.com/passteque) · [2dust](https://github.com/2dust) · [wgtunnel](https://github.com/wgtunnel)

**Популярно у персоязычных операторов:** erfjabplus · [AsanFillter](https://github.com/AsanFillter) · [rezazoom](https://github.com/rezazoom) · [azavaxhuman](https://github.com/azavaxhuman) · [ircfspace](https://github.com/ircfspace) · [primeZdev](https://github.com/primeZdev) · [ppouria](https://github.com/ppouria) · [MHSanaei](https://github.com/MHSanaei) · [Azumi67](https://github.com/Azumi67) · [PasarGuard](https://github.com/PasarGuard) · [vpaneladmin](https://github.com/vpaneladmin) · [Gozargah](https://github.com/Gozargah) · [marzneshin](https://github.com/marzneshin) · [hiddify](https://github.com/hiddify) · [alireza0](https://github.com/alireza0) · [Musixal](https://github.com/Musixal) · [behzadea12](https://github.com/behzadea12) · [opiran-club](https://github.com/opiran-club) · [itsFLoKi](https://github.com/itsFLoKi) · [AminMGMT](https://github.com/AminMGMT)

**Популярно у китаеязычных операторов:** [anytls](https://github.com/anytls) · [ihciah](https://github.com/ihciah) · [enfein](https://github.com/enfein) · [juicity](https://github.com/juicity) · [Itsusinn](https://github.com/Itsusinn) · [daeuniverse](https://github.com/daeuniverse) · [cedar2025](https://github.com/cedar2025) · [wyx2685](https://github.com/wyx2685) · [Anankke](https://github.com/Anankke) · [perfect-panel](https://github.com/perfect-panel) · [ProxyPanel](https://github.com/ProxyPanel) · [clash-verge-rev](https://github.com/clash-verge-rev) · [concord-net](https://github.com/concord-net) · [GUI-for-Cores](https://github.com/GUI-for-Cores) · [vernesong](https://github.com/vernesong) · [Openwrt-Passwall](https://github.com/Openwrt-Passwall) · [immortalwrt](https://github.com/immortalwrt) · [nikkinikki-org](https://github.com/nikkinikki-org) · [juewuy](https://github.com/juewuy) · [sub-store-org](https://github.com/sub-store-org) · [Loyalsoldier](https://github.com/Loyalsoldier) · [ACL4SSR](https://github.com/ACL4SSR) · [gaoyifan](https://github.com/gaoyifan) · [felixonmars](https://github.com/felixonmars) · [SukkaW](https://github.com/SukkaW) · [pymumu](https://github.com/pymumu) · [fscarmen](https://github.com/fscarmen) · [mack-a](https://github.com/mack-a) · [233boy](https://github.com/233boy) · [nxtrace](https://github.com/nxtrace) · [go-gost](https://github.com/go-gost) · [zhboner](https://github.com/zhboner)

Упоминание означает благодарность и указание источника. Это не оценка безопасности и не сведения о чьей-либо национальности. Полный список с репозиториями: [registries/community.json](registries/community.json), заметки: [docs/community-review.md](docs/community-review.md).

## Участие

Приветствуются новые панели, туннели и клиенты, проверенные шаги установки, более безопасные откаты, исправления источников и переводы. Откройте pull request в `nyxon-tech/vpnopsnyx` со ссылками на авторитетные источники. Сначала прочитайте [CONTRIBUTING.md](CONTRIBUTING.md) и никогда не добавляйте учётные данные, ссылки подписок, реальные IP или данные пользователей.

Лицензия MIT. Неофициальный проект, не связан ни с одной панелью, туннелем или VPN-проектом, которые он описывает. На баннере показан пример сеанса, а не реальный парк.

<p align="center">
  <a href="https://nyxon.tech/en/work/vpnopsnyx"><img src="./assets/readme/made-by-nyxon.svg" width="250" alt="Made by Nyxon"></a>
</p>
