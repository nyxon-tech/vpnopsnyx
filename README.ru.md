<p align="center">
  <a href="https://nyxon.tech/en/work/vpnopsnyx"><img src="./assets/readme/banner-ru.jpg" width="100%" alt="Баннер VPNOpsNyx: светящиеся туннели идут над тёмной водой от нескольких башен-релеев к ряду дальних башен-выходов"></a>
</p>

<h1 align="center">VPNOpsNyx</h1>

<p align="center">
  Навык, с которым Claude, Codex и другие ИИ-агенты ведут парк VPN-серверов:<br>
  панели, туннели, релеи, клиенты и серверы. Проверка реальными байтами, изменения только с вашего согласия.
</p>

<p align="center">
  <a href="https://nyxon.tech/en/work/vpnopsnyx"><b>Страница проекта на nyxon.tech</b></a> · <a href="#install">Установка</a> · <a href="#symptoms">Начать с симптома</a> · <a href="#covers">Что внутри</a>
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

<p align="center">
  <img src="./assets/readme/hero.png" width="100%" alt="Сеанс агента: матрица «релей × выход» в доставленных байтах, состояние двух панелей и изменение DNS, ожидающее одобрения оператора">
</p>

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
клиент с Happ не может подключиться, что ему ответить?
нас сейчас не DDoS-ят?
перенеси панель на новый сервер, не потеряв пользователей
```

<a id="covers"></a>

## Что внутри

<table>
  <tr>
    <td width="50%" valign="top">
      <a href="guides/panels/README.md"><img src="./assets/readme/card-panels.jpg" width="100%" alt="Иллюстрация: пульт управления и пять светящихся трубок к пяти башням"></a>
      <h3><a href="guides/panels/README.md">Панели</a></h3>
      Установка, API, резервные копии, обновление, диагностика и перенос пользователей. 3x-ui, x-ui, PasarGuard, Marzban, Marzneshin, Remnawave, Hiddify, S-UI, Rebecca, GoGuard, WGDashboard, wg-easy, MikroTik, IBSng, OpenVPN, SoftEther и другие.
    </td>
    <td width="50%" valign="top">
      <a href="guides/tunnels/README.md"><img src="./assets/readme/card-tunnels.jpg" width="100%" alt="Иллюстрация: четыре разные светящиеся трубки пересекают пропасть между скалами"></a>
      <h3><a href="guides/tunnels/README.md">Туннели и релеи</a></h3>
      Конфигурации обеих сторон и выбор по измерениям. DNAT, GRE, IPIP, SIT, VXLAN, Backhaul, BackPack, rathole, FRP, GOST, Paqet, WireGuard, wstunnel, Chisel, SSH, DaggerConnect и другие.
    </td>
  </tr>
  <tr>
    <td width="50%" valign="top">
      <a href="guides/direct/README.md"><img src="./assets/readme/card-direct.jpg" width="100%" alt="Иллюстрация: одна светящаяся линия идёт прямо от домика к высокой башне"></a>
      <h3><a href="guides/direct/README.md">Прямые методы</a></h3>
      Подключение без релея: Reality, XHTTP и WebSocket за CDN, Hysteria2, TUIC, Trojan, Shadowsocks, WireGuard, AmneziaWG, OpenVPN, L2TP, IKEv2, SSTP, SSH, Workers, WARP и правила маршрутизации.
    </td>
    <td width="50%" valign="top">
      <a href="guides/clients/README.md"><img src="./assets/readme/card-clients.jpg" width="100%" alt="Иллюстрация: телефон, планшет и ноутбук подключены к одной светящейся трубке"></a>
      <h3><a href="guides/clients/README.md">Клиенты</a></h3>
      Какое приложение для какого телефона, ссылки импорта, форматы и заголовки подписок, готовые ответы клиентам. Happ, Hiddify, v2rayNG, v2rayN, Streisand, V2Box, Throne, sing-box, семейство Clash, WireGuard и другие.
    </td>
  </tr>
  <tr>
    <td width="50%" valign="top">
      <a href="guides/security/README.md"><img src="./assets/readme/card-security.jpg" width="100%" alt="Иллюстрация: тёмные дробинки отскакивают от стеклянного купола над спокойными башнями"></a>
      <h3><a href="guides/security/README.md">DDoS и безопасность</a></h3>
      Как отличить атаку от вечернего пика, ограничить источники, не отрезав мобильных операторов, перейти на SSH по ключам с автоматическим откатом, что делать при взломе, утечке секретов и жалобах abuse.
    </td>
    <td width="50%" valign="top">
      <a href="guides/server/README.md"><img src="./assets/readme/card-servers.jpg" width="100%" alt="Иллюстрация: башня, открытая как кукольный домик, с аккуратными полками серверов"></a>
      <h3><a href="guides/server/README.md">Серверы</a></h3>
      Повседневные команды, полезные инструменты, резервные копии, которые восстанавливаются, мониторинг, ёмкость, квоты, безопасные обновления, перенос и вывод серверов.
    </td>
  </tr>
</table>

Также внутри: [фильтрация в Иране](references/iran-filtering.md), [Cloudflare и DNS](references/cloudflare.md), [игры и smart DNS](references/gaming-and-dns.md), [связь ботов продаж с панелями](references/bot-panel-integration.md) и [113 реальных инцидентов](references/incidents.md) с описанием, как каждый нашли.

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

VPNOpsNyx опирается на открытую работу мейнтейнеров, которые поддерживают инструменты для VPN, прокси, маршрутизации и обхода цензуры. Их репозитории легли в основу реестра сообщества и проверки источников:

erfjabplus · [AsanFillter](https://github.com/AsanFillter) · [rezazoom](https://github.com/rezazoom) · [azavaxhuman](https://github.com/azavaxhuman) · [ircfspace](https://github.com/ircfspace) · [primeZdev](https://github.com/primeZdev) · [ppouria](https://github.com/ppouria) · [MHSanaei](https://github.com/MHSanaei)

А также панели, туннели и инструменты, на которые ссылается проект:

[Azumi67](https://github.com/Azumi67) · [PasarGuard](https://github.com/PasarGuard) · [vpaneladmin](https://github.com/vpaneladmin) · [Gozargah](https://github.com/Gozargah) · [marzneshin](https://github.com/marzneshin) · [hiddify](https://github.com/hiddify) · [remnawave](https://github.com/remnawave) · [alireza0](https://github.com/alireza0) · [Musixal](https://github.com/Musixal) · [behzadea12](https://github.com/behzadea12) · [opiran-club](https://github.com/opiran-club) · [itsFLoKi](https://github.com/itsFLoKi) · [AminMGMT](https://github.com/AminMGMT)

Упоминание — это благодарность и указание источника, а не оценка безопасности. Заметки по каждому репозиторию — в [docs/community-review.md](docs/community-review.md).

## Участие

Приветствуются новые панели, туннели и клиенты, проверенные шаги установки, более безопасные откаты, исправления источников и переводы. Откройте pull request в `nyxon-tech/vpnopsnyx` со ссылками на авторитетные источники. Сначала прочитайте [CONTRIBUTING.md](CONTRIBUTING.md) и никогда не добавляйте учётные данные, ссылки подписок, реальные IP или данные пользователей.

Лицензия MIT. Неофициальный проект, не связан ни с одной панелью, туннелем или VPN-проектом, которые он описывает. Баннер и шесть картинок разделов созданы ИИ как иллюстрации, это не фотографии реальных серверов.

<p align="center">
  <a href="https://nyxon.tech/en/work/vpnopsnyx"><img src="./assets/readme/made-by-nyxon.svg" width="250" alt="Made by Nyxon"></a>
</p>
