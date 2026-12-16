# PasarGuard internals for operators

PasarGuard is a Marzban fork (FastAPI + SQLAlchemy, MySQL/MariaDB/PostgreSQL/SQLite). Everything below
was verified on the 5.x series. Check your version before relying on a detail, because internals move
between releases.

## Contents
1. Layout and read-only DB access
2. Restart semantics (the most important section)
3. keep_alive: why nodes stop by themselves
4. Nodes, cores and inbounds
5. The inbound-cleanup trap when writing to the DB
6. Hosts, groups, users, resellers
7. Usage tables and heavy queries
8. Multi-node servers: port collisions
9. WARP inside Xray under heavy load
10. Subscriptions
11. Certificates behind relays
12. Rebooted exit with a stopped core
13. Host-service port collisions
14. Moving a node to a new server or IP (certificates)
15. Slow or lossy panel-to-node links
16. The panel and subscription domain behind relays
17. Failed admin logins and blocking a source
18. Inbounds without groups, and adding a tunnel inbound through the API
19. Database connection pool exhaustion
20. A panel domain behind Cloudflare's proxy, and turning the proxy off
21. Updating the panel image unattended, with a dump and an image rollback
22. Notification failures: HTTP 400 to administrators' Telegram ids
23. Cleanup and bulk changes
24. Losing the panel host
25. Backups to Telegram, and restoring from them
26. Two panels, moving back, and which database is live
27. What bots and scripts do to the panel

## 1. Layout and read-only DB access

- Panel: `/opt/pasarguard` (docker compose), container `pasarguard-pasarguard-1` plus a DB container.
- Nodes: one directory per instance, `/opt/<name>` with `.env` (`SERVICE_PORT`, `API_PORT`, `API_KEY`,
  cert paths) and `docker-compose.yml`. The image is `pasarguard/node`. Pin it by digest so every node
  runs the same build.
- Read the DB **without ever seeing the DB password** by running Python inside the panel container,
  using its own environment:
  ```bash
  ssh PANEL 'docker exec -i pasarguard-pasarguard-1 sh -c "cd /code && python -"' < query.py
  ```
  ```python
  import asyncio, os
  from sqlalchemy import text
  from sqlalchemy.ext.asyncio import create_async_engine
  async def main():
      e = create_async_engine(os.environ["SQLALCHEMY_DATABASE_URL"])
      async with e.connect() as c:
          await c.execute(text("SET SESSION TRANSACTION READ ONLY"))
          await c.execute(text("SET SESSION max_execution_time = 60000"))   # MySQL
          for r in (await c.execute(text("SELECT id, name, status, address FROM nodes"))).all():
              print(r)
      await e.dispose()
  asyncio.run(main())
  ```
- For **writes**, import the app's own models and CRUD (`app.db.crud.node.create_node`,
  `app.db.crud.core.create_core_config`, `app.models.node.NodeCreate`). You get the same validation the
  API applies, and you need no admin login. Keep keys and certs out of stdout: build the script in a
  temp file, pipe it in, delete it.

## 2. Restart semantics

- With NATS disabled (the default single-process setup), the running panel keeps nodes, cores and hosts
  **in memory**. A direct DB change takes effect only after `docker compose restart pasarguard`.
- The node health checker skips nodes it does not have in memory. A node inserted **directly in the
  database** therefore stays "connecting" until the next restart. A node created through the API does not:
  `POST /api/node` saves it, loads it into memory and connects it in the background (source: `create_node` in
  panel v5.6.0). Six nodes were added this way on a live panel with no restart (`operator-observed`,
  December 2026). A new node can show "Request timed out" for the first minute.
- **Restarting the panel restarts Xray on every node**: on startup the panel calls `Start` on each node
  and resends the config and all users. Users drop for a few seconds; a slow or overloaded node can take
  1–2 minutes. Batch DB changes, restart once, off-peak, and tell the operator first.
- **Newer versions can avoid that.** Read in the upstream source, not yet tested on a fleet: panel v5.6.0 has a
  general setting `stop_nodes_on_shutdown` (default on), and pg-node v0.5.5 and later attach to a core that
  already runs the same configuration instead of restarting it. With the setting off and all nodes on v0.5.5 or
  later, a panel restart should leave Xray running **(verify on one node first)**.
- Your SSH session to the panel host may drop briefly during the restart. That is harmless.
- A panel container that someone stopped by hand stays stopped under `restart: always` **until the Docker
  daemon restarts**, so a reboot of that host starts it again. A stopped panel is not noticed by nodes
  (they keep serving), only by subscription downloads and admins; look for `Exited` panel containers in
  every audit, and see `node-lifecycle.md` §7 to keep an intentional stop across a reboot.

## 3. keep_alive: why nodes stop by themselves

`nodes.keep_alive` (commonly 60 seconds) is sent to the node in `Start`. If the node hears nothing from
the panel for that long, **it stops Xray itself** and logs `disconnect automatically due to keep alive
timeout`, even though the tunnels and the users are fine. So a one-minute network blip between panel
and node becomes a full outage for that location.
- Count these stops with `docker logs --since 168h <node> | grep "keep alive timeout"`.
- Raising `keep_alive` (for example to 600) needs no panel restart; it applies at each node's next `Start`.
  Changing it through the API in v5.6.0 makes the panel send that `Start` at once, so do it off-peak, one node at
  a time. User changes made during a panel↔node gap are queued and flushed later.
- `0` switches the stop off (pg-node source). A node then serves its last user list for as long as the panel is
  gone: paying users stay online, and expired or disabled users do too. Choose the value by how long a panel
  outage may last, not by the length of a network blip. One lost panel host stopped a whole fleet in about a
  minute with the default of 60 (`incidents.md` 93).
- Panel 5.5 and later send a separate heartbeat to each node, so a slow node no longer starves the others. That
  helps on lossy links. It does nothing when the panel itself is gone.
- pg-node does not start a stopped core by itself. The panel must come back and reconnect it.
- When you migrate a node to a new server, the **old** server's Xray stops about `keep_alive` seconds
  after the panel repoints, so anything still aimed at the old IP dies at that moment (see `node-lifecycle.md`).

## 4. Nodes, cores and inbounds

- Each node has exactly **one** core (`core_config_id`), either Xray or WireGuard. WireGuard therefore
  needs a second node instance on the same server.
- Inbound tags that are identical across cores are merged by the panel. That enables a useful trick: clone
  the main core into a location-specific one that differs only in routing (for example with WARP rules
  sent to `DIRECT` for one heavy node). Hosts, groups and users stay untouched, because the tags are the
  same. From then on, **mirror every change** (new inbound, Reality keys, routing) into the clone.
- A cloned core that keeps every inbound also means that node listens on **other locations' ports**. Never
  DNAT or tunnel a different location's port to it, or those users will exit in the wrong country.
- Register a node with `server_ca` (its self-signed cert, CN or SAN equal to its IP), `api_key` from its
  `.env`, `port`/`api_port`, `connection_type="grpc"`, `keep_alive`, `usage_coefficient`, and `core_config_id`.
- To repoint existing node rows to a new server, update `address`, `port`, `api_port`, `api_key` and
  `server_ca` in place. The node id stays the same, so traffic history, groups and hosts stay attached.

## 5. The inbound-cleanup trap when writing to the DB

A scheduled job (`remove_old_inbounds`) deletes every `inbounds` row that is not in the in-memory core
manager. If you create a core with new inbound tags directly in the DB and **don't restart right away**,
the job deletes the new tags. `hosts.inbound_tag` has `ON DELETE SET NULL`, and a delete listener also
removes the group↔inbound links. The result: hosts lose their inbound, groups lose their inbounds, and
subscriptions come out empty.
**Order:** create the core → restart the panel immediately → then attach hosts and groups → restart again
(hosts are loaded only at startup). If you were too late, re-set the host tags, re-insert the group
links, and restart.
Before changing a host's tag, call `upsert_inbounds(db, [tag])`, or the foreign key fails. In MySQL,
`groups` is a reserved word, so backtick it.

## 6. Hosts, groups, users, resellers

- `hosts`: `remark` (name template), `address` (can be `{HOST_DOMAIN}`), `port` (NULL = the inbound's
  port), `inbound_tag`, `is_disabled`, SNI/host/path overrides, and WireGuard overrides (DNS, keepalive,
  MTU, allowed IPs).
- A user's config lines are all enabled hosts of every inbound in the user's groups.
- Resellers are `admins` with `data_limit`/`used_traffic`. If their role sets
  `disconnect_users_when_limited`, **all of their users are cut at once** when the limit is reached.
  Check the reseller quota burn rate yourself (24-hour usage from `node_user_usages` joined to users),
  because the panel's Telegram notifications may be misconfigured and resellers never see the warning.

## 7. Usage tables and heavy queries

- `node_usages`: per node, time-bucketed uplink/downlink. Cheap.
- `node_user_usages`: per user per node per bucket. Millions of rows, so always filter on a recent
  `created_at` window and set `max_execution_time`.
- `node_stats` can be empty (CPU/RAM history is not always recorded).
- "Users and GB per node per hour for the last 24–26 h" is the best single outage detector: a node whose
  users collapse while its siblings don't has lost its path.
- To delete a node with a large history, remove `node_user_usages` in batches (`DELETE … LIMIT 20000`
  with a commit between batches), then `node_usages`, `node_usage_reset_logs` and `node_stats`, then the
  node row, then restart. Deleting through the UI can time out on large tables.

## 8. Multi-node servers: port collisions

Each node container gives Xray a random local API port. If that random port happens to equal a fixed
inbound port of another node on the same server, the victim's Xray never starts and loops on
`exit status 255`. The real error (`bind: address already in use`) appears only in the **panel** log.
Fix: restart the offending container so it picks another port, then restart the victim.

A related failure: with `ip_local_port_range = 1024 65535` and no reserved ports, a busy Xray can have
one of its own listener ports in use as an outbound source port at the moment it restarts. Prevent both
with `net.ipv4.ip_local_reserved_ports` listing every fixed port. It is harmless: explicit binds and
existing connections are not affected.

## 9. WARP inside Xray under heavy load

A WARP outbound implemented inside Xray (userspace WireGuard) stalled on a node with ~30k connections:
every request took 6–10 s, even locally on the node, and Google (routed via WARP) failed completely. The
client-side "ping" test (which fetches a Google URL) showed timeouts. A fresh Xray on the same box with
the same WARP key worked instantly, so the WARP path was saturated. If the exit IP is accepted by Google
without captchas, route those rules `DIRECT` in a node-specific cloned core. In that case request time
went from ~10 s to 0.06 s. Otherwise run WARP outside Xray (wireproxy or the kernel `warp-cli`) and point
an outbound at it.

## 10. Subscriptions

- `https://SUB_DOMAIN:PORT/sub/<token>` returns all links; `/sub/<token>/wireguard` returns a zip of
  `.conf` files (plain `wireguard://` links are not understood by the official WireGuard app).
- Tokens are derived from the numeric user id (`create_subscription_token(user_id)`), not the username.

## 11. Certificates behind relays

If the panel's subscription domain resolves to relays and the certificate is issued with ACME
standalone (HTTP-01 on port 80), the relay tunnels must forward port 80 to the panel. Remove that
forward and the next renewal fails silently weeks later. After a renewal, the reload command
(`docker compose restart pasarguard`) is a full panel restart, with the consequences in section 2.

## 12. Rebooted Exit With A Stopped Core

An operator observed that after an exit host reboot, its node container reconnected
while Xray remained stopped because the panel did not resend `Start`. Symptoms were
node RPC `Unavailable` errors, no inbound listeners, and a collapse in real usage.
Treat this as `operator-observed` until confirmed against the deployed PasarGuard
version. After every reboot verify Xray listeners and data flow, not only node status.
If approved, reconnect/restart the affected node or restart the panel during a
maintenance window. For a fleet reboot, exits first and panel host last can force a
fresh startup synchronization, but it also restarts every node and must be announced.

Field-confirmed (October 2026): after a provider reboot of a shared exit, two nodes of one panel showed
`connected` in the dashboard for about 1.5 hours while their Xray was not running (node log:
`Method: SyncUser, Code: Unavailable` every few seconds, tunnel ports not listening). Every relay's path
to that location failed, and the panel's own status gave no hint. Saving each node again with the same
address and port (`scripts/panel/node_edit.sh`) restarted its core in seconds. After any exit reboot,
run `ss -ltn` on the exit for each inbound port; do not trust the node status.
It also happens **without any reboot**: a node container that had been up for six days had a stopped core,
the panel still said `connected`, and the location carried zero users through every relay. Make a
listener check part of every routine check (`scripts/local/listener_check.sh`), not only after reboots.

## 13. Host-Service Port Collisions

Compare every core inbound port against host listeners before reboot or upgrade:

```bash
ss -ltnp
```

A field incident showed a tunnel tool's web UI and an Xray inbound racing for the
same port. After reboot the other service won, Xray exited, and unrelated inbounds in
the same core disappeared. Stop/disable or reconfigure the conflicting service,
reserve fixed listener ports, restart the core, and verify every inbound.

## 14. Moving A Node To A New Server Or IP (Certificates)

A node can be moved by copying its compose directory (`/opt/<name>` with `.env`), its data directory
(`/var/lib/<name>`, including `certs/`) and its service unit, starting it on the new host, then changing
the node's address in the panel. Field notes (`operator-observed`):

- **Check the target first.** A "new" server already ran another panel's node on the default ports
  (62050/62051), and one target host ran a different panel whose Xray owned 443, an inbound port of the
  migrating core. Compare `ss -ltnp` on the target with every inbound port of the node's core and with
  the node's service/API ports; move the node to free ports when needed. Never stop a service you did not
  identify; ask the operator.
- **The certificate names the old IP.** The panel then reports
  `CERTIFICATE_VERIFY_FAILED ... IP address mismatch`. The panel stores the node's exact certificate
  (`server_ca`) and verifies with Python's default SSL context, which is strict on Python 3.13+, so a leaf
  signed by the old self-signed certificate fails and so does a re-issued certificate with the same key.
  Generate a new pair for the new IP (`scripts/node/node_cert.sh`) and store the new certificate in the
  panel together with the new address (dashboard, or `scripts/panel/node_edit.sh`).
- Order that kept users online: start the node on the new host, switch the panel address and certificate
  (node reconnects, Xray starts there), move the tunnels that carry users, then move direct DNS. Keep the
  old host running, untouched, until real users are confirmed on the new one.
- Inventory everything else on the old host (shops, bots, databases, other panels) before cancelling it.

## 15. Slow Or Lossy Panel-To-Node Links

`Start` sends the whole user list to the node. With thousands of users and a lossy panel-to-node path
(seconds of TLS setup, tens of percent loss) it times out: the node log shows `synced N users on startup`
or nothing at all, and the panel shows `Request timed out` while basic `GetBaseInfo` calls succeed. Per-node
`default_timeout` and `internal_timeout` (NodeModify) can be raised, but in the field even 60 seconds
did not help on a path with 50% loss; the cause was the exit provider's network. Measure the panel-to-node
path (`ping`, `curl -w '%{time_connect} %{time_appconnect}'`) before blaming the panel, and remember that
a second node on the same host may still connect if its user list is small.

## 16. The Panel And Subscription Domain Behind Relays

`operator-observed`, October 2026. Sales bots, reseller tools and users all reach the panel API through
one domain (often the subscription domain on the panel port). Which relays that domain points to decides
whether purchases work:

- **Never put an xDi relay (or any ICMP-carried L3 path) behind the panel domain.** The same relay later broke
  `POST`/`PUT` bodies again over a plain GRE link (same ~15-minute stall and 400), so the rule is about the
  relay, not the tunnel type: only addresses that pass `scripts/relay/panel_path_check.sh` belong in the
  record. It also came back twice because someone else re-added the relay to the record; keep a written
  list of addresses that must never be in it and re-run the check after anyone edits DNS.
  Through such a relay,
  `GET` requests (status, subscription pages) worked, but request bodies stalled: `POST /api/user` and
  `PUT /api/user/{name}` arrived after ~16 minutes and were answered `400 Bad Request`. A sales bot's
  renewals and new orders failed and refunded the customers for the whole hour that relay was in the
  record. Read the panel access log for 400s with huge durations from the relay's tunnel address.
- Prefer a reverse TCP tunnel (Backhaul) from the panel host to a steady relay, plus the panel's direct IP.
  Test with a `POST` (for example a login with a wrong password must return `401` in under a second)
  through every address in the record, not only a page load.
- A direct panel IP can time out from some in-country datacenters while it works from others; keep at
  least one relay path for users there.
- Test a realistic download too, not only a login. A direct panel IP answered `POST` logins in 0.3 s but
  delivered 0 bytes of the 200 KB panel page in 18 s from two of three in-country datacenters (bulk
  throttling of that foreign IP), so about half of the users got a broken subscription link. Check every
  address of the record from 2–3 datacenters with `scripts/relay/panel_path_check.sh`.
- Bots hosted abroad cannot reach an in-country relay that drops foreign-initiated flows; pin the panel
  name to the panel IP in the bot server's `/etc/hosts`, or give bots their own name.
- For panels hosted in the country, give the bot a proxy on an in-country server that accepts flows
  started abroad: `scripts/relay/bot_panel_proxy.sh` (tinyproxy, bot IP allowlist, password, no
  `ConnectPort` limits because the default config allows CONNECT only to 443/563). Panels abroad need no
  proxy; use the `/etc/hosts` pin above.

## 17. Failed Admin Logins And Blocking A Source

The access log records every `POST /api/admin/token`. `scripts/panel/auth_failures.sh` counts failures and
successes per source. One source made ~20,000 failed logins per day for four days with no success: a
reseller integration with an old password or someone guessing passwords. Ask the operator which before
acting; to block, use `scripts/panel/blocklist.sh` (own nftables table and boot unit, only the listed
addresses). Never block a relay or `127.0.0.1`: those addresses are shared by every user and bot that
comes through a relay.

A constant number per interval points to a program, not a person. 356 failures in every half hour were one
bot with an old password on a timer (`incidents.md` 107). Compare the count of two intervals and the number of
distinct usernames before calling it an attack.

## 18. Inbounds Without Groups, And Adding A Tunnel Inbound Through The API

Users receive an inbound only through their groups. An inbound in no group is in nobody's subscription, even
with hosts, DNS and working relays: one tunnel location carried zero users for days for exactly this reason
and filled up within minutes of being added to the same groups as the other tunnel inbounds.
`scripts/panel/inbound_groups.py` lists every inbound with its groups, user counts and hosts, and flags the
ones nobody can receive. Group membership decides which customers see a location, so confirm it with the
operator.

Adding a tunnel inbound to an existing node (verified on a 2026 PasarGuard release; check your version):
1. `GET /api/core/{id}`, copy the node's working Reality inbound, give it a new tag and the tunnel port, append
   it, and `PUT /api/core/{id}?restart_nodes=true` with the same fields back. The query parameter is
   required, and the nodes using that core restart Xray (a few seconds for their users).
2. Confirm the node is `connected` again and the new port listens on the node (`ss -ltn`).
3. `GET /api/host/{id}` of the node's existing host, change `remark`, `address` (the relay DNS name),
   `port` and `inbound_tag`, then `POST /api/host/` (trailing slash; without it the panel answers 307).
4. `GET /api/group/{id}` and `PUT /api/group/{id}` with `name`, the full `inbound_tags` list plus the new tag,
   and `is_disabled`, for each group the operator chose.
5. Test through every relay: a TLS request with the Reality server name to `relay:port` should get the
   fallback site's answer (for example 404) in about a second, then watch real users with
   `scripts/node/realuse.sh`.
The admin token for these calls can be minted inside the panel container as in `scripts/panel/node_edit.sh`;
some panel versions have no `is_sudo` column, so pick the admin without it.

**Adding a location without restarting every node.** When one core is shared by all tunnel nodes, adding an
inbound to it restarts every node on that core (and some nodes may not come back, see section 12). A new
exit can instead run the same core and reuse an existing inbound tag: give its host its own address and a
new relay port (`port` on the host overrides the inbound port), and DNAT that relay port to the inbound's
real port on the new exit. Users who already have the tag get the new host at once. Prefer a tag whose own
hosts are disabled, so no group gains a location it should not have. A new exit's first core start can take
longer than the default node timeout when the panel has tens of thousands of users; raise
`default_timeout`/`internal_timeout` on that node (`scripts/panel/node_edit.sh`) if it keeps timing out.

## 19. Database Connection Pool Exhaustion

`operator-observed`, October 2026, PasarGuard 5.4 with MySQL. The panel loaded, but the user list, logins
and bot calls failed now and then. The log showed bursts of
`sqlalchemy.exc.TimeoutError: QueuePool limit of size 5 overflow 5 reached` (89 in three hours). The pool
was still at the defaults: the startup line `Database pool: size=5, max_overflow=5` says so, and in `.env`
the `SQLALCHEMY_POOL_SIZE` / `SQLALCHEMY_MAX_OVERFLOW` lines were commented out. A busy panel (19 nodes,
thousands of subscription fetches, sales bots) needs more.

- Count first: `docker logs --since 3h pasarguard-pasarguard-1 2>&1 | grep -c QueuePool`.
- Set `SQLALCHEMY_POOL_SIZE = 20` and `SQLALCHEMY_MAX_OVERFLOW = 40` (back up `.env` first) and check the
  database allows it (`SHOW VARIABLES LIKE 'max_connections'`, 151 by default on MySQL).
- Apply with `docker compose up -d --force-recreate pasarguard`. `docker compose restart` does not re-read
  `env_file`, so the old pool stays, and neither does `docker start` (`incidents.md` 96). After the change the
  timeouts went to zero.
- A panel restart can take minutes: one panel failed twice with `[Errno 98] address already in use` on its
  own port (the previous process had not released it) and came up on the third attempt about three
  minutes later. Wait for `Uvicorn running` or a `401` from the login endpoint before declaring it broken.

## 20. A Panel Domain Behind Cloudflare's Proxy, And Turning The Proxy Off

`operator-observed`, October 2026. A panel and its subscription domain sat behind Cloudflare's proxy
(orange cloud) on port 2096. From abroad they worked. From Iran they worked from one datacenter, took
12 s from another and timed out from a third. In-country resolvers answered **`188.114.98.0` and
`188.114.99.0`** for every proxied name instead of the zone's usual Cloudflare addresses; names that point
straight at relays resolved normally. The panel's direct IP was bulk-throttled (page stalled after the
headers), so neither path was usable for everyone.

What fixed it:
1. On two relays that already had GRE to the panel host, DNAT the panel port to the panel's tunnel
   address (same pattern as a location port; persist it in the relay's nft file). Test a `GET` of the full
   page and a wrong-password `POST` through each relay from two other datacenters.
2. **Before turning the proxy off, give the panel a certificate for the name.** Behind the proxy, clients
   only see Cloudflare's certificate, so a mismatched origin certificate goes unnoticed. With the proxy
   off, every app checks the panel's own certificate and rejects subscriptions if the name is missing.
   While the record is still proxied, Let's Encrypt can validate over HTTP through Cloudflare to the
   panel host's port 80. With nginx already on port 80, use the webroot method:
   `certbot certonly --cert-name NAME --expand --webroot -w WEBROOT -d panel.example -d sub.example`,
   copy `fullchain.pem` and `privkey.pem` to the paths in `UVICORN_SSL_CERTFILE`/`KEYFILE` (back up the
   old ones) and restart the panel.
3. Verify with strict TLS (no `-k`) through every relay: `curl --resolve sub.example:2096:RELAY_IP
   https://sub.example:2096/` must return the full page.
4. Only then switch the records to the relays, DNS only. The subscription URL users have stays the same.

Renewal: once the names point at in-country relays, HTTP validation from abroad fails, because the
validators cannot reach the relays. Before the certificate expires, move it to DNS validation: add a
`_acme-challenge` CNAME for each name to a zone whose API token you hold and renew with DNS-01, or keep
one proxied name per certificate. Note the expiry date in the inventory. If the certificate is renewed
without a deploy hook, copy the files and restart the panel yourself.

## 21. Updating The Panel Image Unattended, With A Dump And An Image Rollback

`operator-observed`, November 2026 (a minor version step, 5.5.1 to 5.6.0, on a MySQL panel; the same script
was later used on a PostgreSQL panel). Nodes keep serving while the panel is down, so a panel update is safe
to schedule for the quietest hour if three conditions hold:

1. **Look first, change later.** Pull the new image early (this changes nothing that is running), read its
   version (`docker run --rm --entrypoint sh IMAGE -c 'cat /code/VERSION'`) and compare it with the running
   one. A change of the major or minor number needs the release notes; a patch step does not. After a panel
   upgrade re-run one read-only API call before trusting helper scripts (token minting changed in 5.5).
2. **Dump the database, then touch only the panel service.** `docker compose up -d --no-deps SERVICE`
   recreates the panel and leaves the database container alone. Check the dump with `gzip -t` and a size
   threshold; abort when it fails.
3. **Judge success by nodes, not by the container.** The container is up in seconds, the HTTP port answers
   after one to two minutes (the first start after an upgrade can take that long), and the nodes reconnect
   one by one. Compare the number of `connected` nodes before and after. If it does not recover within
   about five minutes, re-tag the old image (kept under a name before the update) to the tag the compose
   file uses and recreate. A rollback restores the code, not the schema; the dump is for that.

`scripts/panel/scheduled_panel_update.sh` does all of this for MySQL and PostgreSQL panels and logs every
step. Run it by hand as a transient unit, or let a one-shot timer on the panel host start it at the chosen
UTC time. Do not combine it with a host reboot in the same window.

## 22. Notification Failures: HTTP 400 To Administrators' Telegram Ids

The panel posts each user status change to the configured group/topic **and** to the `telegram_id` stored
on the user's administrator. A failed delivery is logged as `Notification delivery failed with HTTP 400`
and retried (`max_retries`, normally three lines per event) without saying why.

1. Verify the group and bot with the Bot API from the panel host (read the token inside the shell; never
   print it): `getMe`, `getChat` (type, `is_forum`), `getChatMember` for the bot (administrator,
   `can_manage_topics`). `sendChatAction` with `message_thread_id` checks that a topic exists without
   posting a message.
2. `getChat` every administrator's stored `telegram_id`. `chat not found` means the person never started the
   bot (or the id is wrong); the group alerts are unaffected.
3. Ask those administrators to start the notification bot. Do not clear the ids if a management bot looks
   administrators up by that field.

## 23. Cleanup And Bulk Changes Through The API

- Deleting a node whose host is unreachable can time out or return "Database temporarily unavailable".
  Re-read the node list, then retry with a longer timeout.
- Deleting administrators leaves their users with an empty `admin_id`, some of them active. List them with
  status, usage and last online, export the full list, get explicit confirmation for that exact list, then
  delete. This cannot be undone.
- Before changing administrators' roles in bulk, check which groups their users are in: a role without one
  group stops that administrator managing existing users. Save the old roles.
- An automation that holds an administrator's data cap only slightly above billed usage can flip a fast
  reseller to `limited` between two runs, so purchases fail. Give headroom well above one interval's burn.
  (Diagnosed from status and usage; the fix was not observed.)

## 24. Losing The Panel Host

`operator-observed`, December 2026 (`incidents.md` 93). Nodes stop their cores after `keep_alive`, so a dead
panel host becomes a full outage unless you prepared for it.

**Recognise it.** All locations fail together. On any node:

```bash
docker logs --since 30m NODE_CONTAINER 2>&1 | grep -iE 'keep alive timeout|core stopped'
```

Impact of the next steps: users are already offline, so speed matters more than elegance. Do not restart tunnels or
relays; they are healthy.

1. Ask the provider whether the host is powered off, attacked or null-routed. If it returns within minutes, the
   panel reconnects the nodes by itself.
2. If not, restore on another host (section 25). Pick one with free RAM that is not an exit under heavy load.
3. Before starting the panel there, count users and nodes in the imported database. **Never start it on an empty
   database**: it would manage the nodes with no users.
4. Allow the new panel address in every node's firewall, in the live rules and in the persisted file.
5. Point the panel and subscription names, and the relays' panel-port DNAT, at the new host.
6. Take the dead host out of every location map if it was also an exit.
7. Check: all nodes connected, one subscription URL returns 200 directly and through each relay, and the relay x
   location matrix passes.
8. Make sure the old panel cannot start when its host returns (section 26).

**Prepare for it.** Raise `keep_alive` (section 3). Publish the panel and subscription names through relays so the
host address is not public (section 16). Keep a second host with Docker, the same images and a nightly restored copy
of the database, with its panel container stopped. Rehearse the steps once and write down the time they took.

## 25. Backups To Telegram, And Restoring From Them

The upstream CLI (`pasarguard backup-service`) writes a cron line that dumps the database, adds `.env`, the Compose
file and the data directory, and sends the archive to a Telegram chat in pieces below 50 MB. Read in
`PasarGuard/scripts` on 16 December 2026:

- The dump covers **all** databases in the container except the system ones. A leftover test copy doubles the upload.
- The upload uses plain `curl` with no retry. An HTTP 429 loses that piece and the loop goes on.
- The CLI downloads its `lib/*.sh` again on each run, so a patch made there disappears.
- The pieces are raw cuts of one zip. One missing piece makes the archive unusable.
- The archive holds `.env`, keys and certificates. Whoever can read the chat owns the panel. Keep the chat private,
  and treat a leaked archive as a leaked panel: rotate the administrator passwords, API keys and node keys.

**Check delivery.** Send the cron output to a file with logrotate, and compare two numbers after each run:

```bash
grep -c 'successfully sent to Telegram' /var/log/pasarguard-backup.log
grep 'Failed to send backup part' /var/log/pasarguard-backup.log | tail
```

**Retry on 429** without touching the upstream files: a file named `curl`, in its own directory, that repeats only
`sendDocument` calls.

```bash
install -d /usr/local/lib/curl-tg
cat > /usr/local/lib/curl-tg/curl <<'EOF'
#!/bin/bash
# retries Telegram sendDocument on HTTP 429; every other call goes straight through
real=/usr/bin/curl
case "$*" in *"/sendDocument"*) ;; *) exec "$real" "$@" ;; esac
for _ in 1 2 3 4 5 6 7 8; do
  out=$("$real" "$@"); rc=$?
  case "$out" in *'"error_code":429'*) ;; *) break ;; esac
  wait_s=$(printf '%s' "$out" | sed -n 's/.*"retry_after":\([0-9][0-9]*\).*/\1/p' | head -n 1)
  sleep $(( ${wait_s:-30} + 2 ))
done
printf '%s\n' "$out"
exit "$rc"
EOF
chmod 755 /usr/local/lib/curl-tg/curl
```

Put `/usr/local/lib/curl-tg:` first in the `PATH=` of the panel's backup line in `crontab -e`. No user impact.
Rollback: remove it from the line. Running `pasarguard backup-service` again rewrites the line, so check it
afterwards.

**Restore.** Collect every piece with the same timestamp, then use the upstream command. `--check` changes nothing:

```bash
pasarguard restore /root/restore/backup_TIMESTAMP.part01.zip --check
pasarguard restore /root/restore/backup_TIMESTAMP.part01.zip --fresh   # empty server only
```

`--fresh` installs on an empty server with the image versions recorded in the backup. It needs recovery metadata,
which archives made by scripts older than October 2026 do not have; for those install the same versions first, or
restore by hand:

```bash
cat backup_TIMESTAMP.part*.zip > backup_TIMESTAMP.zip   # names sort in order: part01, part02, ...
unzip -t backup_TIMESTAMP.zip                           # must report no errors
```

- Use the image digests of the old installation for the panel and the database. A newer panel migrates the schema
  and the old host can then no longer use that database.
- MySQL with GTID on writes `SET @@GLOBAL.GTID_PURGED` into the dump, and the import may stop there. Remove that
  statement, or dump with `mysqldump --set-gtid-purged=OFF`.
- Compare the user and node counts with the last known numbers before starting the panel.
- Accounts created after the backup hour do not exist. Tell the bot operators, because their lookups return 404.
  Payments of that period must be matched by hand.

A backup counts when a restore from it worked. Rehearse one each month on a host with no route to the nodes, so that
the copy cannot drive them.

## 26. Two Panels, Moving Back, And Which Database Is Live

- **Only one panel may reach the nodes.** Two panels with different user lists overwrite each other. Stop the old one
  with `docker update --restart=no CONTAINER && docker stop CONTAINER`. Impact: with `stop_nodes_on_shutdown` on, a
  stopping panel also stops the cores it can reach, so **block its address in the node firewalls first**.
- **Find a second driver.** In a node's log, count the source addresses of API calls over 20 minutes. There must be
  one.
- **Changing `.env` needs a recreate**: `docker compose up -d SERVICE`. `docker start` and `docker compose restart`
  keep the old environment.
- **Prove which database is live.** Create or pick a user that exists in only one copy, ask the panel API for it, and
  compare the total user count with both databases.
- **Moving back with little downtime.** Import a full dump into a **new** database while the other panel still
  serves, then stop writes, apply the difference, switch, recreate. The switch itself took 9 seconds once.
- **Merging two copies after a mistake.** Users that exist on one side only are copied with their groups. Users edited
  on one side only take that edit. Users edited on both sides need a rule decided in advance; the copy that was
  serving won. Deletions and the usage of that period were not merged. Expect some double renewals and list them for
  the owner.
- A direct database edit reaches the nodes only after a user sync (`PUT /api/node/{id}/sync`) or a panel restart. The
  sync sends the panel's user list to that node again.
- Afterwards drop the temporary databases: check that nothing is connected, keep a dump, then drop. They are part of
  every backup until you do.

## 27. What Bots And Scripts Do To The Panel

`operator-observed`, December 2026, about 25,000 users. The panel was slow because of CPU steal, and these callers
made it unusable:

| Caller | Cost seen | Better |
|---|---|---|
| `GET /api/users?limit=100000` | 20 to 62 s each | page with `limit` and `offset`, or read one user |
| usage reports per administrator | 43 to 68 s each | one scheduled report, cached |
| `POST /api/admin/token` before every call | about 4,500 logins in 6 h | cache the token until it expires |
| polling users that were deleted | about 150 requests in 5 min | drop the user from the bot after a 404 |

- **A timeout is an unknown result.** The panel may finish the change after the bot gave up. Read the user again before
  retrying a volume or time extension, or the customer gets it twice.
- Order of work: CPU steal first (`capacity.md` §2), then the callers, then the pool (section 19). A bigger pool on a
  starved machine only queues more work in the database.
- Reseller limits fill silently. Check weekly for administrators above 95% of their data limit: their customers'
  purchases fail first, and it looks like a panel fault.
