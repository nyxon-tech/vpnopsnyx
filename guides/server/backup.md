# Backup And Restore Runbook

A backup counts after it was restored once. Keep three copies, on two kinds of storage, one of them outside the server's provider.

## 1. What to save

| Server | Save | Not needed |
|---|---|---|
| Panel | database dump, `.env`, compose file, certificates, custom templates | container images, logs |
| Exit / node | node config and certificates, tunnel configs, own systemd units | the core binary |
| Relay | `/etc/nftables-*.nft`, tunnel configs and units, `/etc/sysctl.d`, `/etc/modules-load.d` | |
| Sales bot | database, `.env`, uploaded files | virtual environment, `node_modules` |
| Outside servers | DNS zone export, provider list, domain registrar, the change log | |

## 2. Database dumps that are consistent

Copying a live database file gives a broken copy. Use the engine's own tool:

```bash
d=/root/backups/$(date +%F-%H%M); mkdir -p -m 700 "$d"; umask 077
# MariaDB / MySQL in a container; the password is read inside the container
docker exec DB sh -c 'mariadb-dump --single-transaction --quick --routines --all-databases -uroot -p"$MYSQL_ROOT_PASSWORD"' | gzip > "$d/db.sql.gz"
# PostgreSQL / TimescaleDB
docker exec DB sh -c 'pg_dump -Fc -U "$POSTGRES_USER" "$POSTGRES_DB"' > "$d/db.dump"
# SQLite (3x-ui, S-UI, many bots): .backup is safe while the panel runs
sqlite3 /etc/x-ui/x-ui.db ".backup '$d/x-ui.db'"
gzip -t "$d"/*.gz 2>/dev/null; ls -la "$d"
```

- `docker exec ... | gzip` hides a failed dump: check the size and the last line. A MariaDB dump ends with `-- Dump completed`:
  `zcat db.sql.gz | tail -1`.
- A dump of a large usage table takes minutes and I/O. Run it off-peak.

## 3. Files and encryption

```bash
tar czf "$d/files.tgz" /opt/PANEL/.env /opt/PANEL/docker-compose.yml /etc/letsencrypt /etc/systemd/system /etc/sysctl.d /etc/nftables-*.nft 2>/dev/null
```

Everything in it is secret. Encrypt before it leaves the server. [restic](https://github.com/restic/restic) encrypts, removes duplicates and keeps history:

```bash
apt-get install -y restic
install -m 600 /dev/null /root/.restic-env      # the operator fills in RESTIC_REPOSITORY, RESTIC_PASSWORD and storage keys
set -a; . /root/.restic-env; set +a
restic init                                     # once
restic backup /root/backups --tag panel
restic forget --keep-hourly 24 --keep-daily 14 --keep-weekly 8 --prune
restic check --read-data-subset=5%
```

Keep the restic password somewhere that is not the server. Without it the backup is noise.

## 4. Schedule, and notice when it stops

```ini
# /etc/systemd/system/backup.timer   (pair it with a backup.service that runs the script)
[Timer]
OnCalendar=*-*-* 03:30:00 UTC
RandomizedDelaySec=10m
Persistent=true
[Install]
WantedBy=timers.target
```

A backup that stops is silent. End the script with a ping to a dead-man check (a push monitor in Uptime Kuma, or healthchecks.io), sent **only** after the
upload was verified. No ping for a day raises the alarm.

**Telegram as a target.** Handy, and it loses parts:

- A bot can upload files up to 50 MB; larger backups are split, and every part must arrive.
- Many parts in a row hit `HTTP 429 Too Many Requests`. The answer carries `parameters.retry_after` in seconds. A script that ignores it reports success and the
  part is gone (`operator-observed`: whole hourly backups with zero parts delivered).
- So: wait `retry_after`, send again, count the parts, and alarm when the count is wrong. Encrypt first; everybody in that chat can open the file.

## 5. Restore test, monthly

On another machine, never on the live host:

```bash
restic restore latest --target /tmp/restore-test
docker run -d --name testdb -e MARIADB_ROOT_PASSWORD=test mariadb:11
sleep 20; zcat /tmp/restore-test/root/backups/*/db.sql.gz | docker exec -i testdb mariadb -uroot -ptest
docker exec testdb mariadb -uroot -ptest -e 'SELECT COUNT(*) FROM PANELDB.users'     # compare with the live panel
docker rm -f testdb; rm -rf /tmp/restore-test
```

Use the same major version as the live database. Write down the date, the row count and how long it took: that is your real recovery time.

## 6. When you really need it

1. Stop writes: close the panel and bot, so that sales do not land in a database you will replace.
2. Save the broken state too. It may hold the last hours of orders.
3. Restore the database, then `.env` (its secret key signs the subscription links: a new key breaks every link), then certificates.
4. Start the panel with the **same version** as the backup. Upgrade later.
5. Check the user count, one subscription, one node, and one real connection before reopening sales.
6. Compare the orders since the backup with the payment records and repair them by hand.

## 7. Traps

- **A renamed Compose project starts with empty volumes.** List volumes before and after, and never clean up with
  `docker compose down -v`.
- **`docker start` and `docker compose restart` do not apply a changed `.env`.** Use `docker compose up -d`, then prove which
  database is live by counting users.
- **A copied SQLite file misses the write-ahead log.** Use `.backup`, as in section 2.
- **A backup job fails silently after a folder is renamed.** Check the cron path, and alert on the age of the newest archive.
- **If a program encrypts stored logins, save its key too,** separately from the database. Without it the restore is useless.
- **Uploads in pieces:** one missing piece makes the archive worthless. Count delivered pieces after every run
  (`references/pasarguard.md` §25).
