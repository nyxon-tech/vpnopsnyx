# Sales bots and VPN panels: creating, renewing and delivering accounts safely

How a sales or reseller bot should talk to a VPN panel so that no customer pays twice, gets free service, or loses
an account because one HTTP call timed out. Load this file when a bot says "connected" but cannot sell, when
renewals are in doubt, or before a new panel goes on sale.

Labels: **verified** = read in the upstream source or docs on 2026-12-16. `operator-observed` = seen in production,
not in any document. **(verify)** = check it on your version.

Related: endpoint cheat-sheet and installation in [panels.md](panels.md), PasarGuard internals in
[pasarguard.md](pasarguard.md), relays in [tunnels.md](tunnels.md), filtering tests in
[iran-filtering.md](iran-filtering.md).

## Contents

1. First five minutes: the bot says the panel is broken
2. Facts table: units, names, first use
3. Reaching the panel across the border
4. Health probing and backoff
5. Timeouts, retries and the three outcomes
6. Create
7. Renew
8. Delivery per protocol
9. Subscription links and migration
10. Reading usage, metering, resellers
11. Logging: what to keep, what never to write
12. Pre-sale test checklist
13. Troubleshooting
14. Sources

## 1. First five minutes: the bot says the panel is broken

Run these **from the bot's own server**, not from a laptop. Put the header in a file so that the token does not show
in the process list.

```bash
umask 077; printf 'Authorization: Bearer %s\n' "$(cat /root/panel.token)" > /root/panel.hdr
B='https://panel.example.com:8443/base'          # scheme, port and base path exactly as the bot uses them
F='code=%{http_code} type=%{content_type} bytes=%{size_download} connect=%{time_connect} tls=%{time_appconnect} total=%{time_total}\n'
# small answer (3x-ui status; for PasarGuard and Marzban use /api/system)
curl -sS -o /dev/null --connect-timeout 10 --max-time 30 -H @/root/panel.hdr -w "$F" "$B/panel/api/server/status"
# large answer (3x-ui; for PasarGuard and Marzban use /api/users?limit=1000)
curl -sS -o /dev/null --connect-timeout 10 --max-time 90 -H @/root/panel.hdr -w "$F" "$B/panel/api/inbounds/list"
```

| Result | Meaning | Go to |
|---|---|---|
| connect time 0, timeout | no path, wrong port, or firewall | section 3 |
| small answer fine, large answer stops after about 5 KB | plain HTTP across the border is being cut | section 3 |
| 200 but `type=text/html` | wrong base path: this is the dashboard page, not the API | section 4 |
| 401 | token expired or revoked: log in once, then stop and alert | section 5 |
| 403 | this admin's role may not do it | section 10 |
| both fine, bot still fails | the bot's saved URL, proxy or id mapping is wrong | section 13 |

## 2. Facts table: units, names, first use

Endpoints are in [panels.md](panels.md) section 8. Units are where money is lost. Convert at the edge of each panel
driver and keep **bytes and UTC seconds** inside the bot.

| | 3x-ui | Marzban | Marzneshin | PasarGuard | Hiddify |
|---|---|---|---|---|---|
| Volume | `totalGB` in **bytes**, 0 = unlimited | `data_limit` bytes, 0 = unlimited | `data_limit` bytes | `data_limit` bytes | `usage_limit_GB`, 1 GB = 1024^3 bytes |
| Fixed expiry | `expiryTime` in **milliseconds**, 0 = none | `expire` Unix **seconds**, 0 = none | `expire_strategy: fixed_date` + `expire_date` | `expire` as ISO date or Unix seconds | `package_days` counted from `start_date` |
| Start on first use | **negative** `expiryTime`: duration in ms | `status: on_hold` + `on_hold_expire_duration` (s), no `expire` | `start_on_first_use` + `usage_duration` (s) | same as Marzban | leave `start_date` empty |
| Latest start | none | `on_hold_timeout`, a **datetime** | `activation_deadline`, a datetime | `on_hold_timeout`, a datetime **or** seconds from now | none |
| Name rule | free text `email`, not `.` or `..` | 3 to 32 of `A-Z a-z 0-9 _ - @ .` | 3 to 32 word characters, **stored in lower case** | 3 to 128 of `A-Z a-z 0-9 - _ @ .`, no two specials in a row | free `name`, the id is a UUID |
| Name taken | `success:false`, "email already in use" | 409 | 409 | 409 | not checked |

Field rules: **verified** in the upstream models, except "latest start: none" and "not checked" **(verify)**.

```python
GIB = 1024**3
volume_bytes = 50 * GIB                          # 53687091200; never 50 * 10**9
expire_s  = int(now_utc.timestamp()) + 30*86400  # Marzban, PasarGuard
expire_ms = expire_s * 1000                      # 3x-ui, fixed date
first_use_ms = -30 * 86400 * 1000                # 3x-ui, 30 days from the first connection
```

- **A seconds value sent to 3x-ui is a date in January 1970:** the account is born expired. A milliseconds value sent
  to a seconds field is a date thousands of years away, or a 400. Test both bounds in the driver: `now < expiry < now + 5 years`.
- **0 means unlimited** almost everywhere. A missing price-list value that turns into 0 sells an unlimited account.
  Refuse 0 unless the product is marked unlimited.
- **on_hold and expire together are rejected** by Marzban and PasarGuard. Send one of them.
- Compare usernames in lower case. At least one panel lowers them, and then `Ali1` and `ali1` are one account.
- **Safe name for every panel in the table:** lower-case letters, digits, at most single underscores between them,
  5 to 20 characters. Some OpenVPN/L2TP systems accept only lower-case letters and digits.

## 3. Reaching the panel across the border

| Bot | Panel | What works | What fails |
|---|---|---|---|
| abroad | inside the country, HTTPS | usually works, also for lists of several MB | domain that points at an in-country relay: calls hang |
| abroad | inside the country, plain HTTP | login and small answers only | any answer above about 5 KB stalls |
| inside | abroad, HTTPS | works while the address and SNI are not filtered | a filtered panel domain: use another name on the certificate |
| inside | inside | works | a domestic-only route breaks messenger APIs, not the panel |

`operator-observed`. **The classic trap:** plain HTTP to a panel inside the country. Login is a small answer, so the
bot shows "connected". The inbound list of a panel with many users is several MB and stops after 4 or 5 packets. The
bot then reports "inbound not found" on every order. Smaller packets and a new panel IP did not help. The same panel
on the same server over HTTPS returned 2.8 MB in 2 to 7 seconds.

Fixes, in this order:

1. **HTTPS on the panel only.** Do not let a certificate tool switch the subscription server too, or every existing
   `http://` subscription link breaks ([panels.md](panels.md) section 9). Impact: the panel restarts, admins log in
   on the new URL. Rollback: clear the certificate paths in the panel settings and restart.
2. **An encrypting path from the bot:** SSH port forward, WireGuard, or a Shadowsocks client next to the bot.
3. **A panel name that resolves straight to the panel host,** not to a relay ([panels.md](panels.md) section 12).

```bash
# option 2, quick test: the panel appears on the bot's loopback. Stop with Ctrl-C; nothing to roll back.
ssh -N -o ExitOnForwardFailure=yes -L 127.0.0.1:18080:127.0.0.1:2053 ops@203.0.113.10
```

Proxy facts, `operator-observed`:

| Proxy kind | Result with a plain HTTP panel |
|---|---|
| Shadowsocks, exit abroad or inside | 4 MB list in about 1.5 s |
| SOCKS5 running on an in-country server | login passed, list timed out: **SOCKS5 does not encrypt** |
| HTTP proxy | plain requests worked, `CONNECT` (needed for HTTPS) failed on that provider |

- A SOCKS5 client that offers two auth methods in its first packet (`05 02 00 02`) was dropped on the way into the
  country, while one method (`05 01 02` or `05 01 00`) passed. `curl` worked and the bot library did not. Compare with
  `tcpdump -X` before blaming the password.
- The proxy's owner can read admin logins when the panel speaks plain HTTP.
- A proxy with a quota or an end date is one more thing that stops sales at night. Remove it from panels that work
  without it, and alert on its remaining volume.
- Self-signed certificate: pin it (`curl --cacert panel.pem --resolve name:port:ip`, or the fingerprint in the HTTP
  library). Do not turn verification off: the admin password travels on this link.

## 4. Health probing and backoff

"Login works" is not health. A useful probe does four things:

1. authenticates with the saved token,
2. fetches **one realistic large answer** (a page of users or the inbound list),
3. checks that the answer is JSON **and** has the expected keys,
4. confirms that the inbounds, groups or services the products use still exist and are enabled.

**200 is not proof.** Panels with a single-page dashboard answer unknown paths with 200 and HTML. A bot that accepts
any 200 saves a wrong base URL as good. `operator-observed` on two panel families.

URL clean-up when an admin pastes an address: cut everything from `/panel`, `/dashboard`, `/docs` or `#`, drop the last
slash, keep the secret base path. Then try `https`, then `http`, and follow redirects by hand. A chain such as
301, 307, `/` means the wrong scheme or base path.

| State | Enter | Action |
|---|---|---|
| up | probe passes | normal |
| degraded | 2 failed probes, or the large answer is slower than 20 s | keep selling, alert once |
| down | 3 failures in a row | stop new orders for this panel with an honest text; stop calling it from user requests |
| half-open | after 30 s, then 60, 120, 300 s with random spread | one probe; success moves to up |

- One dead panel must not hold the worker that serves all customers. Give each panel its own connection pool, limit and
  breaker.
- After a deploy every bot reconnects at once. Start the probes with a random delay of 0 to 60 s.
- Alert on a change of state, not on every failure.

## 5. Timeouts, retries and the three outcomes

Connect 10 s, read 30 to 60 s. Panels that write to several nodes can need 60 s for create and renew.

| Call | Retry |
|---|---|
| read | up to 3 times, 1 s, 3 s, 10 s; not the same large list that just timed out |
| write with an `Idempotency-Key` supported by the API | same key, same body, after 3 s and 10 s |
| write without a key | **never blindly.** Read back first |
| 401 | one new login, one repeat, then stop. Login loops trigger fail2ban and rate limits |
| 409 on create | treat as "maybe mine": read the user and compare with the order |
| 429 | wait for `Retry-After`; keep the order's current state |

None of the five panels in section 2 documents an idempotency key in the files read for this page. Some reseller APIs do.

Every write ends in one of **three** states. Two-state code (worked / failed) is the source of free accounts.

| Outcome | Evidence | Order | Money |
|---|---|---|---|
| landed | panel shows the new expiry, volume or user | done, deliver | charge stays |
| refused | panel **answered** and the old values are unchanged | failed, honest text | refund |
| unknown | panel did not answer, or the read-back did not answer | **in progress**, admin alert | **no refund yet** |

```text
write(order)
  answered 2xx            -> read back once -> landed
  answered 4xx            -> refused (409: compare with the order first)
  timeout, reset, 5xx     -> read back after 2, 5, 10, 15, 25 s
        target values seen              -> landed
        panel answers, old values, all 5 reads -> refused
        panel never answers             -> unknown, reconcile job every few minutes
```

- Refund on "unknown" plus a renewal that did land equals free service. `operator-observed`, several customers.
- The reconcile job asks the panel. It must not refund old "in progress" orders just because they are old.
- Store the **target** values (expiry and volume) in the order before the call. "Add 30 days" cannot be checked
  afterwards, "expiry must be 1798000000" can.
- Use one lock per account. Two taps on "renew" otherwise read the same old expiry.

## 6. Create

1. Save the order with the chosen username, limits and target expiry, state `creating`.
2. Send the create call once.
3. Read the user back, store panel id, username, subscription URL.
4. Deliver. Only then mark `done`.

Names and collisions:

- Put a short random part in the name. A counter collides after a restored backup or a second bot on the same panel.
- 409 (taken) and 422 (bad shape) are normal answers: try another name, at most 3 times, and log a warning, not an
  error.
- After a **timeout**, a 409 on the same name usually means the first call landed. Read that user. If its note or
  limits match the order, adopt it. If not, take a new name.
- Write the order id in the panel's note or comment field. It makes orphans searchable.

3x-ui, **verified** in its API description:

- `addClient`, `updateClient` and `getClientTraffics` under `/panel/api/inbounds/` exist up to v3.0.2 and are **gone from
  v3.1.0**. Newer panels use `POST /panel/api/clients/add` and `POST /panel/api/clients/update/{email}`.
- Create is applied per inbound. **`success:false` can still have created the client on some of the inbounds.** Read
  `GET /panel/api/clients/get/{email}` before trying again.
- Emails are compared without regard to case. Adding an email that exists, together with its stored `subId`, reuses the
  stored credentials. Generate the `subId` in the bot and save it with the order, and a repeated create stays one account.
- `obj.nodePending: true` means the master saved the change and a node has not confirmed it. Tell the customer to wait a
  minute, do not create a second account.
- An API token (Settings, Security) has scopes and an optional end date. `admin` is needed for selling. A token with an
  end date is an outage with a date: put it in the calendar.

```bash
cat > /tmp/new.json <<'JSON'
{"client":{"email":"u7k2m9","totalGB":53687091200,"expiryTime":-2592000000,"limitIp":0,"limitHwid":0,
 "enable":true,"comment":"order-1042"},"inboundIds":[3,5]}
JSON
curl -sS --max-time 60 -H @/root/panel.hdr -H 'Content-Type: application/json' -d @/tmp/new.json "$B/panel/api/clients/add"
curl -sS --max-time 30 -H @/root/panel.hdr "$B/panel/api/clients/get/u7k2m9"
# rollback: removes the test account from every inbound
curl -sS --max-time 30 -X POST -H @/root/panel.hdr "$B/panel/api/clients/del/u7k2m9"
```

## 7. Renew

Order of steps: **extend first, confirm, reset usage last.** Reset first gave free traffic when the extension then
failed and was refunded.

- New expiry = `max(now, current expiry) + days`. Decide in the product text whether unused volume is carried over.
- **An account on hold has no expiry yet.** Extend `on_hold_expire_duration` (or the negative `expiryTime`), not
  `expire`, or the remaining "first use" time is lost. Accounts in state `limited`, `expired` and `on_hold` must all
  stay renewable.
- **Read, change, write back.** Around 3x-ui v3.7 an edit without `limitHwid` set a manual HWID limit back to 0
  (`operator-observed`). The current API text says omitted fields keep their value and an explicit zero, empty or null
  clears them. Send the fields you read, so both versions behave.
- A disabled account: renewing limits does not always re-enable it. Check `enable` or `status` after the write.
- Some OpenVPN/L2TP systems **reserve** the next period while the current one runs. The date does not move and a second
  renewal returns 409. Say "reserved until the current period ends", or the customer pays again.
- Panels with a queued "next plan" (Marzban, PasarGuard) apply it when the current one ends. Do not mix it with direct
  extension on the same account.

## 8. Delivery per protocol

Rule: **paid and created means the customer gets something now.** If a file or the subscription cannot be fetched, send
the login data and the link, alert an admin, and retry the file later. A failed fetch must never delete a stored config
or the account.

| Protocol | Deliver | Notes |
|---|---|---|
| VLESS, VMess, Trojan, Shadowsocks, Hysteria2 | subscription link, plus single links on request | the link is the product: limits and new servers follow it |
| WireGuard | one `.conf` per device and location, plus a QR code | the official app does not read `wireguard://` links |
| OpenVPN | `.ovpn` exactly as issued, plus username and password as text | |
| L2TP/IPsec | server address or list, username, password, pre-shared key | copy the provider's sentence about the key as a whole |
| Cisco-compatible (AnyConnect) | gateway address, username, password | no share link exists |

**WireGuard**

- The tunnel name comes from the file name. **Verified** in the client sources:

| Client | Limit |
|---|---|
| Android app | 1 to 15 characters of `a-z A-Z 0-9 _ = + . -` |
| `wg-quick` on Linux | same 15 characters, taken from `NAME.conf` |
| Windows app | 1 to 32 characters, same set; not `CON`, `NUL`, `COM1` and similar |

- Panels build the file name from the host remark. A flag, an infinity sign, `|` or a long remark makes the app refuse
  the import. Rename in the bot: `de-u7k2m9.conf`, at most 15 characters before `.conf`.
- PasarGuard: `/sub/<token>/wireguard` returns a **zip** of `.conf` files (**verified**). Unpack it. Many phones cannot
  import from a zip sent by a messenger.
- WireGuard keeps **one endpoint per peer**. Two phones with one file push each other off every few seconds. Sell one
  key pair per device. IP-count and HWID limits do not work for it.
- Keep the server's private key when the node moves to another host. Then only the endpoint changes, and with a domain
  name in `Endpoint` nothing changes in the customer's file. The app resolves the name when the tunnel starts, so ask
  for one off and on.
- A panel with only VLESS inbounds never returns WireGuard, whatever the bot asks for. Check that the product's group
  includes a WireGuard host, with a temporary user.

**OpenVPN**

- Send the file **byte for byte**. No added comments, no edited lines. Customers compare files, and one changed line
  starts a support case.
- If the file has `auth-user-pass` without a login, the app asks once. A password change then needs no new file, and a
  forwarded file does not leak the password. If the panel writes the login inside the file, every password change needs
  new files. Look at one issued file before writing the help text.

**L2TP:** Android 12 and later cannot create new L2TP or PPTP profiles with the built-in client (third-party: vendor
support pages, not a Google document). Sell another protocol to those users.

**Messenger side:** files above the upload limit, forwarded one-time links and link previews. A preview fetch can use up
a one-time link: make the download a button press, not a plain GET.

## 9. Subscription links and migration

The subscription base is a separate setting, not the panel URL: 3x-ui has its own port and path (`subPort`, `subPath`),
Marzban has `XRAY_SUBSCRIPTION_URL_PREFIX`. Store it per panel in the bot. Guessing it from the admin URL leaks the
secret base path to customers.

What an existing link depends on, **verified** in the code:

| Panel | Link is | Survives a move when |
|---|---|---|
| 3x-ui | `subPath` + the client's `subId` | same host name, port, path and the same `subId`; `clients/add` accepts your own `subId`, `id` and `password` |
| Marzban | username + issue time, signed with a secret **stored in the database** | same database secret, same username, and the user's `created_at` is not later than the link |
| PasarGuard | user **id** + issue time, signed the same way; older username links still accepted | database restored. Users created again through the API get new ids, so their links die |
| Hiddify | client path + UUID | same client path and same UUID |

So: **move the database, not the users.** Where that is impossible, keep a name you own in front:
`https://sub.example.com/s/<random id>` served by a small proxy that maps the id to today's panel link. Customers never
see a panel address, and a migration is one table update. It is also one more service that must be up: run two.

Migration order (impact: new sales stop for the window, existing connections keep running until DNS moves):

1. Stop sales and renewals for this panel in the bot. Take a backup of both databases. SQLite: use
   `sqlite3 db ".backup out.db"`, a copied file misses the write-ahead log.
2. Restore on the new host, keep secrets, ids, `subId`, keys and the subscription host name.
3. Compare user count, total volume and ten random accounts.
4. Fetch five old links against the new host: `curl --resolve sub.example.com:443:198.51.100.20 URL`.
5. Change the panel address in the bot, then DNS. Open sales.
6. Rollback: point the bot and DNS back. Valid only until the first sale on the new panel; after that, sales must be
   copied by hand.

Moving customers from one **bot** to another:

- Match by the panel's client name and panel id, never by display label.
- Take limits, expiry and link from the **panel**, not from the purchase date in the old bot.
- Presence has three values: present, absent, unknown. Deactivate only on "absent" with a healthy panel. A panel that
  was down during the import otherwise deletes everybody.
- Carry over who already had a trial account. Do not carry over payment keys.
- A second import overwrites sales made since the first one. Import once, then only add.
- The export contains panel logins. Delete the copies on both sides.
- Bots that encrypt stored panel logins lose them when the encryption key changes. Check at start-up that the key opens
  one stored record, and stop with a clear message if not.

## 10. Reading usage, metering, resellers

- **One paged read per panel, not one call per service.** A full list of 28,000 users was 41 MB and needed about 180 MB
  of memory in the bot. Pages of 1,000 to 2,000 rows, keep only the needed fields. 3x-ui has
  `GET /panel/api/clients/list/paged`, at most 200 rows per page (**verified**).
- Reading everything every 30 minutes through a paid proxy costs real traffic.
- A counter that went **down** means a reset or a rebuilt panel. Count 0 for that step and start from the new value.
- Billing by usage: set the panel's own limit to `used + small prepaid buffer`. If the bot dies, the account stops
  instead of running free. Book the charge and move the read position in one database transaction.

Resellers (a panel admin with a quota):

- PasarGuard admins have `data_limit`, `used_traffic` and a status, but **no expiry** in the model (**verified**). The
  bot has to disable them on the day.
- Disabling or limiting a reseller can cut **all** of their customers at once. Warn at 80, 90 and 95 percent, to the
  reseller and to yourself. Check that the warning arrives: one was lost because the messenger answered "chat not
  found".
- Do not give one reseller login to two bots. Usage, names and limits mix.
- A 403 for groups or hosts with a reseller login is normal. The fix is on the panel side, by its owner.

## 11. Logging: what to keep, what never to write

| Keep, per panel call | Never write |
|---|---|
| order id, panel id (not its URL), operation | admin password, token, cookie, API key, secret base path |
| outcome: landed, refused, unknown | subscription links and their tokens |
| HTTP status, error class, milliseconds, answer size | WireGuard private keys, `.ovpn` content, L2TP keys |
| old and target expiry and volume | customer passwords, phone numbers, payment data |
| attempt number, idempotency key | full request or response bodies |

- Log the **error class**: `connect timeout`, `read timeout`, `tls`, `401`, `not json`. "Panel error" helps nobody.
- HTTP libraries put the full URL in exception texts. Subscription URLs and bot tokens are in the path. Filter before the
  text reaches a log, an admin chat or an error tracker.
- Tell the customer the truth: "the server did not answer, your order is saved" and not "account not found".

## 12. Pre-sale test checklist

Do this with one temporary account per product, before the product is visible. Do it again after a panel upgrade.

| # | Test | Pass |
|---|---|---|
| 1 | Section 1 commands from the bot's server | both 200, JSON, large answer under 10 s |
| 2 | Create through the bot | one user on the panel, right bytes, right end date in local time |
| 3 | First-use product | the panel shows on hold or delayed start; the date appears after the first connection |
| 4 | Deliver | link opens, files import on Android, iOS and Windows, QR scans |
| 5 | Connect from a **mobile line inside the country** and load a real page | traffic flows, not only "connected" |
| 6 | Usage | the bot's number moves after 50 MB |
| 7 | Renew while active, when expired, when out of volume, while on hold | each ends with the expected date and volume |
| 8 | Two fast taps on "buy" and "renew" | one account, one charge |
| 9 | Name already taken | a new name, no error for the customer |
| 10 | Panel blocked during create and during renew (see below) | order "in progress", no refund, no second account; resolved after unblocking |
| 11 | Reseller quota empty, role without rights | honest text, admin alert |
| 12 | Revoke or change the link | old link dead, new link delivered |
| 13 | Logs of all the above | no token, key, password or link in them |
| 14 | Delete the test accounts | none left on the panel or in the bot |

Test 10, on the **bot's** server. Impact: the bot loses this one panel. It ends by itself after 120 seconds:

```bash
P=203.0.113.10
iptables -I OUTPUT -d "$P" -j DROP; ( sleep 120; iptables -D OUTPUT -d "$P" -j DROP ) &
# bot in Docker: use the DOCKER-USER chain instead of OUTPUT
```

Drop **after** the order was sent as well: let the create call go out, then block the answer with
`iptables -I INPUT -s "$P" -j DROP` (remove it the same way). That is the case that makes free accounts.

## 13. Troubleshooting

| Symptom | Likely cause | Check | Fix |
|---|---|---|---|
| "Connected", but every order says inbound not found | large list cut over plain HTTP | section 1, second command | HTTPS on the panel |
| `curl` works, bot does not, SOCKS5 in use | two-method SOCKS5 greeting dropped | `tcpdump -X` on the first packet | other client or proxy type |
| 404 on create after a 3x-ui upgrade | old `addClient` path on v3.1.0 or later | panel's own API page | use `/panel/api/clients/` |
| 200, then "unexpected token <" | HTML from a wrong base path | `content_type` | fix the base URL |
| New account expired at once | seconds sent where ms are expected | raw expiry on the panel | section 2 |
| Customer has the renewal **and** the refund | timeout treated as failure | order time against panel change time | three outcomes, section 5 |
| Same customer, two accounts | blind retry of create | search the order id in notes | read back, then adopt |
| WireGuard file refused, "name is not valid" | emoji, spaces or more than 15 characters | file name | rename, section 8 |
| WireGuard drops every few seconds | one file on two devices | `wg show wg0 endpoints` twice, 10 s apart: the address flips | one key per device |
| OpenVPN asks for a password again and again | password changed, old login inside the file | open the file | issue new files |
| Subscription returns 404, user exists | HWID limit on, or link older than the user | app name; `created_at` | [panels.md](panels.md) section 9; issue a new link |
| All customers of one reseller offline | reseller quota used or admin disabled | admin status and usage | raise the quota; early warnings |
| Every bot slow, one panel down | shared worker waits for it | open connections per panel | breaker per panel, section 4 |
| Panel fine for hours, then 401 storms | token ended, every worker logs in | login count in the panel log | one shared login with a lock |

## 14. Sources

Read on 2026-12-16. Trust label: official, unless noted.

| Source | Used for |
|---|---|
| [3x-ui](https://github.com/MHSanaei/3x-ui) v3.12.0, `docs/public/openapi.json` and tags v2.9.4 to v3.12.0 | client endpoints, partial success, paging, tokens |
| [Marzban](https://github.com/Gozargah/Marzban) `app/models/user.py`, `app/utils/jwt.py`, `app/dependencies.py`; last release v0.8.4, January 2025 | names, on hold, link signing |
| [Marzneshin](https://github.com/marzneshin/marzneshin) user model; last push October 2025 | expiry strategies, lower-case names |
| [PasarGuard panel](https://github.com/PasarGuard/panel) v5.6.0, `app/models`, `app/utils/jwt.py`, `app/operation` | names, on hold, zip, links, admin model |
| [HiddifyPanel](https://github.com/hiddify/HiddifyPanel) `hiddifypanel/models/user.py` | units, start date |
| [wireguard-android](https://github.com/WireGuard/wireguard-android), [wireguard-windows](https://github.com/WireGuard/wireguard-windows), [wireguard-tools](https://github.com/WireGuard/wireguard-tools) | tunnel names |
| [OpenVPN 2.6 manual](https://openvpn.net/community-resources/reference-manual-for-openvpn-2-6/) | `auth-user-pass` inside the file |
