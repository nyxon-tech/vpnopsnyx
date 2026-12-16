# 3x-ui (Sanaei) runbook

**Source:** https://github.com/MHSanaei/3x-ui (docs: https://docs.sanaei.dev, API description: `/openapi.json` under the panel's API path)
**Trust:** `verified`, `official`. **Licence:** GPL-3.0.
**Upstream activity:** v3.12.0 (2026-11-29), last push 2026-12-16 (checked 2026-12-16).
**One line:** a web panel for Xray where clients are attached to inbounds, with its own subscription server.

- **Choose it** for one server or a small set of servers, quick setup, and wide bot support.
- **Do not choose it** as the only brain of a large fleet. Upstream says the project is for personal use and not for production. For a central panel with many nodes see [pasarguard.md](pasarguard.md) or [remnawave.md](remnawave.md).
- It is not the same as [alireza0/x-ui or TX-UI](x-ui.md). They share paths and the `x-ui` service name, so they cannot live on one host. Never mix their commands.

Related: [panel setup checklist](../../references/panels.md), [traps that break customers](../../references/panels.md#9-traps-that-break-customers), [API and restore evidence](../../docs/api-restore-validation.md).

## 1. Facts

| Item | Value |
|---|---|
| Install dir | `/usr/local/x-ui` (binary `/usr/local/x-ui/x-ui`, Xray and geo files in `bin/`) |
| Menu script | `/usr/bin/x-ui` |
| Service | `x-ui.service` (systemd), OpenRC on Alpine |
| Database | `/etc/x-ui/x-ui.db` (SQLite), or PostgreSQL through `XUI_DB_TYPE=postgres` and `XUI_DB_DSN` |
| Env file | `/etc/default/x-ui` (Debian, Ubuntu), `/etc/sysconfig/x-ui` (RHEL), `/etc/conf.d/x-ui` (Arch, Alpine) |
| Logs | `journalctl -u x-ui`, `/var/log/x-ui` |
| Certificates | `/root/cert/` |
| Panel port | 2053 in source; a fresh install picks random port, path and login |
| Subscription port | 2096, a separate listener with its own path and TLS setting |
| Docker | `ghcr.io/mhsanaei/3x-ui`, host network, volumes `/etc/x-ui` and `/root/cert` |
| Unattended result | `/etc/x-ui/install-result.env`: holds the password and API token. Record them, then delete the file |

## 2. Which version is installed decides the API

Read this before touching a bot.

| Version | What changed |
|---|---|
| v2.x | Cookie login only. Client calls live under `/panel/api/inbounds/*` |
| v3.0.0 | Bearer API tokens. Cookie login now needs a CSRF token |
| v3.1.0 | **Old client calls removed:** `addClient`, `updateClient`, `delClient`, `getClientTraffics`, `resetClientTraffic`. Replaced by `/panel/api/clients/*` |
| v3.3.0 | `/panel/setting` and `/panel/xray` moved under `/panel/api` |

A bot written for v2 gets 404 on every client action after an upgrade to v3.1 or later. Upgrade the bot first, or pin the panel.

```bash
/usr/local/x-ui/x-ui -v
/usr/local/x-ui/bin/xray-linux-amd64 version | head -1
```

## 3. Install (reviewed)

Never pipe an unread script into root's shell. Download, read, then run, pinned to a tag.

```bash
VER=v3.12.0
curl -fsSLo /root/3x-ui-install.sh "https://raw.githubusercontent.com/MHSanaei/3x-ui/${VER}/install.sh"
less /root/3x-ui-install.sh
bash /root/3x-ui-install.sh "$VER"
```

The operator types the username and password. Do not generate or enter them for the operator.

Unattended installs use `XUI_NONINTERACTIVE=1` with `XUI_PANEL_PORT`, `XUI_WEB_BASE_PATH`, `XUI_SSL_MODE` (`none`, `domain`, `ip`), `XUI_DOMAIN`, `XUI_ACME_EMAIL`. Delete `/etc/x-ui/install-result.env` afterwards.

First-run hardening:

1. Set a long web base path and a non-default port. Allow the panel port only from admin addresses.
2. Turn on two-factor login.
3. Set the certificate from the web settings. The CLI certificate menu can also switch the **subscription** server to HTTPS and break every `http://` link already given to customers.
4. Create an API token per integration (Settings, Security, API Token) with the smallest scope: `monitor`, `node-sync`, `node-admin` or `admin`. Set an expiry. It is shown once.
5. Leave HWID limits off until you know every customer app sends the header (section 8).

## 4. Daily commands

```bash
systemctl status x-ui --no-pager
journalctl -u x-ui -n 200 --no-pager
/usr/local/x-ui/x-ui setting -show      # port and path; output is sensitive
ss -lntup | grep -E 'x-ui|xray'
x-ui restart-xray                        # impact: drops every live connection on this server
```

| Action | Command | Impact and rollback |
|---|---|---|
| Restart panel | `x-ui restart` | Xray normally keeps running. If the 75 s stop budget runs out, the supervisor restarts it and users drop for seconds |
| Restart Xray | `x-ui restart-xray` | All users reconnect. If it does not come back, restore the last config (section 6) |
| Reset login | `x-ui`, menu 7 | Operator types the new login |
| Change port or path | `x-ui`, menu 10 or 8 | Bots and relay rules must change too. Roll back by setting the old value |
| New API token | `/usr/local/x-ui/x-ui setting -getApiToken -tokenName bot` | **Invalidates the previous token with that name.** Use the web page to add a second one |
| Certificates | `x-ui`, menu 20 (ACME) or 21 (Cloudflare) | Read section 3 point 3 first |
| SSH forward only | `x-ui`, menu 24 | Binds the panel to localhost. Reach it with `ssh -L` |
| Uninstall | `x-ui uninstall` | **Deletes `/etc/x-ui/` with the database.** Back up first |

## 5. API

Base: `https://HOST:PORT/BASEPATH/panel/api`. Keep the token off the command line:

```bash
install -m 600 /dev/null /root/.3xui-auth     # operator writes: Authorization: Bearer <TOKEN>
B='https://panel.example.com:8443/BASEPATH/panel/api'
A='-H @/root/.3xui-auth'

curl -sS -m 20 $A "$B/server/status"
curl -sS -m 20 $A "$B/inbounds/options"                  # light list: id, remark, port
curl -sS -m 20 $A "$B/clients/traffic/u1001"             # up, down, total, expiryTime
curl -sS -m 20 $A -H 'Content-Type: application/json' -X POST "$B/clients/add" -d '{
  "client": {"email":"u1001","totalGB":53687091200,"expiryTime":-2592000000,"limitIp":0,"enable":true},
  "inboundIds":[3,5]}'
curl -sS -m 20 $A -H 'Content-Type: application/json' -X POST "$B/clients/bulkAdjust" \
  -d '{"emails":["u1001"],"addDays":30,"addBytes":0}'
curl -sS -m 20 $A -X POST "$B/clients/resetTraffic/u1001"
curl -sS -m 20 $A -X POST "$B/clients/del/u1001"
curl -sS -m 20 $A "$B/clients/subLinks/SUBID"
```

That example is 50 GB for 30 days from the first connection. In bash the unquoted `$A` splits into two words on purpose; in zsh write the header out.

| Field | Meaning |
|---|---|
| `totalGB` | **Bytes**, despite the name. 0 is unlimited |
| `expiryTime` | Milliseconds since epoch. 0 is none. **Negative is a duration in ms that starts at first use** |
| `subId` | One subscription link lists every inbound that shares it |
| `inboundIds` | Inbounds the client is attached to |

Update is `POST /clients/update/{email}`. Fields you leave out keep their value. An explicit `0` or `null` clears them.

Response traps:

- HTTP 200 with `"success": false` is a failure. It can also be **partly applied**: the message names the inbound that failed, such as `inbound 7: ...`. Read the client back before you retry.
- `obj.nodePending` or `obj.nodeResults` means a child panel has not synced yet. Do not send the link as ready.
- A wrong token returns 401. A call with no login returns **404**, which looks like a wrong path.
- Five failed logins in 5 minutes lock that source for 15 minutes.
- Cookie login on v3: `GET /csrf-token`, then `POST /login` with header `X-CSRF-Token`. Without it you get 403. Prefer tokens.
- v2.x only: `POST /panel/api/inbounds/addClient` with `id` and `settings` (a JSON **string** holding `clients[]`).

## 6. Backup, restore test, upgrade, rollback

```bash
TS=$(date +%Y%m%d-%H%M%S); install -d -m 700 /root/backup
sqlite3 /etc/x-ui/x-ui.db ".backup '/root/backup/x-ui-$TS.db'"
sqlite3 "/root/backup/x-ui-$TS.db" 'PRAGMA integrity_check;'
tar -czf "/root/backup/x-ui-files-$TS.tgz" /root/cert /etc/default/x-ui \
  /usr/local/x-ui/bin/config.json /etc/systemd/system/x-ui.service.d 2>/dev/null
/usr/local/x-ui/x-ui -v > "/root/backup/x-ui-version-$TS.txt"
```

On PostgreSQL use `pg_dump` with the DSN from the env file. Copy the files off the server. Take a provider snapshot as well.

**Restore test:** on a throwaway host install the **same version**, stop `x-ui`, put the copy at `/etc/x-ui/x-ui.db` (mode 600), start, then check login, inbound count, one client's expiry and quota, and one real connection.

**Upgrade** (impact: Xray restarts, users drop for seconds):

```bash
bash /root/3x-ui-install.sh v3.12.0     # the reviewed script and an explicit tag
```

**Rollback:** the new version may have migrated the database, so restore both parts together.

```bash
systemctl stop x-ui
bash /root/3x-ui-install.sh PREVIOUS_TAG
systemctl stop x-ui
install -m 600 /root/backup/x-ui-TS.db /etc/x-ui/x-ui.db
rm -f /etc/x-ui/x-ui.db-wal /etc/x-ui/x-ui.db-shm
systemctl start x-ui
```

SQLite to PostgreSQL: use `x-ui migrateDB` or the binary's `migrate-db`. The docs write `x-ui migrate-db`, but the menu script only knows `migrateDB`.

`POST /server/importDB` replaces the whole database and restarts the panel. Treat it as a restore, not as an import.

## 7. Multi-node

Version 3 can add other 3x-ui panels as nodes with an API token (`node-sync` scope) or mutual TLS. The master pushes inbounds and clients and shows "Config sync pending" until a node accepts. "Hosts" override the address, port and SNI in subscriptions, which is how you publish relay names instead of the exit IP.

Limits to know: each node is a full panel with its own login to protect, and a node that is down leaves its clients pending. Test a delete and a quota cut on a node before you sell on it.

## 8. Troubleshooting

| Symptom | Likely cause | Check | Fix |
|---|---|---|---|
| Panel gives 404 | Wrong base path, or no login on an API call | `x-ui settings` | Use the right path and the token |
| Login returns 403 | Missing CSRF token (v3) or stale cookie | Bot log, browser private window | Use an API token |
| All bot calls 404 after upgrade | v3.1 removed the old client API | `x-ui -v` | Update the bot or roll back |
| Subscription returns 404 for some apps | HWID limit is on and the app sends no `X-HWID`, or the device limit is full | Client `limitHwid`; try the link with `curl -i` | Set `limitHwid` to 0 for that client, or clear its devices |
| All `http://` subscription links died | Certificate was applied to the subscription server | `curl -ikm 10 https://sub.example.com:2096/PATH/ID` | Remove the certificate from the subscription settings, or reissue links |
| Subscription returns 429 | `subRateLimitEnable` is on and many users share one relay IP | Sub settings | Raise the limit or pass the real client IP |
| Clients expired far too early | Seconds were sent instead of milliseconds | Read `expiryTime`; 10 digits is wrong | Multiply by 1000 and update |
| Quota is tiny | GB was sent instead of bytes | `totalGB` value | Multiply by 1073741824 |
| Xray will not start | Port clash or a bad inbound | `journalctl -u x-ui -n 100`, `ss -lntup` | Disable the last inbound you added |
| Everyone dropped at once for seconds | Xray is restarted when a client is disabled or runs out. `restartXrayOnClientDisable` is on by default, and `restartXrayOnClientDepleted` follows it until set | Time of the drop against client expiry | Turn the options off in settings. A cut client may then stay connected until it reconnects |
| Panel fine, no traffic | Firewall, dead SNI target, or filtered path | Test from a real client, not from the server | [iran-filtering.md](../../references/iran-filtering.md) |
| Config files moved and the service fails | The systemd unit is sandboxed | `systemctl cat x-ui` | Reinstall so the drop-in is rewritten |

## 9. Use from a filtered country

> Collected in Iran. The relay pattern is the same elsewhere; what gets blocked is not: [Russia](../../references/russia-filtering.md), [China](../../references/china-filtering.md).

- Put the panel and Xray on the foreign exit. Put relays in Iran in front. See [architecture.md](../../references/architecture.md) and [tunnels.md](../../references/tunnels.md).
- Give customers relay names through "Hosts" or the client link's address, never the raw exit IP.
- Keep at least two relays per location.
- A panel hosted **inside** Iran and read from abroad over plain HTTP stalls after about 5 KB. `inbounds/list` never finishes while `server/status` works. Use HTTPS, and prefer `inbounds/options`.
- `raw.githubusercontent.com` and release downloads may fail from an Iranian host. Download on the exit, check the published `.sha256`, then copy with `scp`. Do not use random mirror scripts and do not pin GitHub addresses in `/etc/hosts`.
- Subscriptions need a name that opens in Iran. Serve it through a relay or a CDN name. See [cloudflare.md](../../references/cloudflare.md).
