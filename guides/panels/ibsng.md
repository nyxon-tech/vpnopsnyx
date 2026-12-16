# IBSng runbook

**Source:** docs at https://github.com/ParspooyeshFanavar/ibsng-docs (vendor: Parspooyesh)
**Trust:** `third-party`. The vendor's current versions are commercial. Community copies of the old open-source code are `community`, `unverified`.
**Upstream activity:** docs push 2026-02-02 (checked 2026-12-16).
**One line:** a RADIUS accounting and billing server, common in Iran for L2TP, PPTP, OpenVPN and PPPoE resellers.

- **Choose it** only to keep an existing business running, or with a vendor contract.
- **Do not build a new service on a community copy.** Those run on CentOS 7, which has had no security updates since mid 2024.

| Copy | Licence | Last push | Note |
|---|---|---|---|
| [AfazTech/IBSng](https://github.com/AfazTech/IBSng) | README says MIT, no licence file detected | 2026-12-08 | CentOS 7 |
| [ArashAfkandeh/iBsng-Installer](https://github.com/ArashAfkandeh/iBsng-Installer) | MIT | 2026-07-23 | Docker install |
| [aliamg1356/IBSng-manager](https://github.com/aliamg1356/IBSng-manager) | none | 2025-07-11 | Helper |
| [pouyadarabi/IBSng](https://github.com/pouyadarabi/IBSng), [epsil0n0/ibsng](https://github.com/epsil0n0/ibsng) | see repo | 2022-09-25 (archived), 2024-04-12 | unmaintained |

## 1. Facts

IBSng does **not** carry VPN traffic. A NAS does (MikroTik, OpenVPN, SoftEther) and asks IBSng "may this user connect?".

| Item | Value |
|---|---|
| Web | `http://HOST/IBSng/admin` |
| RADIUS | UDP 1812 (login), 1813 (accounting) |
| API | JSON-RPC on 127.0.0.1:1237 in the vendor docs. Old copies use XML-RPC on 1235 **(verify)** |
| Database | PostgreSQL, usually named `IBSng` **(verify)** |
| Install dir | `/usr/local/IBSng` on old copies **(verify)**; `/opt/ibsng` for the Docker installer |

## 2. Secure an existing server first

1. Community installers log in as `system` / `system`. The operator changes it today.
2. The web page is plain HTTP. Put it behind a VPN or an HTTPS proxy with an allow list.
3. RADIUS ports: only from the NAS addresses. API: localhost only. The API has no protection of its own.
4. Plan a move off CentOS 7. Until then nothing but RADIUS should reach this host.

```bash
cat /etc/os-release | head -2
ss -lntup
ps aux | grep -i [i]bs
systemctl list-units --type=service | grep -iE 'ibs|postgres|httpd'
```

## 3. API

```bash
curl -sS -m 20 http://127.0.0.1:1237 -H 'Content-Type: application/json' -d @/root/ibs-req.json
```

The request file (mode 600, it holds a password):

```json
{"method": "user.getUserInfo",
 "params": {"auth_type": "ADMIN", "auth_name": "<ADMIN>", "auth_pass": "<PASSWORD>",
            "auth_remoteaddr": "127.0.0.1", "date_type": "gregorian",
            "normal_username": "u1001"}}
```

| Job | Method |
|---|---|
| Read a user | `user.getUserInfo` (`user_id` or `normal_username`) |
| Create | `user.addNewUsers` (count, ISP, group), then `user.updateUserAttrs` sets name and password |
| Change group, expiry, credit | `user.updateUserAttrs` |
| Cut a live session | `user.killUser` |
| Delete | `user.delUser` |
| Online users | `report.getOnlineUsers` |
| Plans | `group.listGroups`, `group.getGroupInfo` |

Traps:

- An error is in `error` with HTTP 200.
- Create is two steps. If the second fails you have a nameless user. Note the returned id and finish or delete it.
- Set `date_type`. Without it dates can come back in the Jalali calendar.
- Plans belong to **groups**: expiry from first login, quota and speed are group attributes.
- Changing a user does not end the live session. Kill it.

## 4. Backup, restore

```bash
TS=$(date +%Y%m%d-%H%M%S); install -d -m 700 /root/backup
sudo -u postgres psql -l                                        # find the real database name
sudo -u postgres pg_dump -Fc IBSng > "/root/backup/ibsng-$TS.dump"
pg_restore -l "/root/backup/ibsng-$TS.dump" | head
```

Also copy the install directory, the web config and the NAS list with its shared secrets. **Restore test:** a spare host with the same version, load the dump, then one RADIUS test: `radtest u1001 <PASSWORD> 127.0.0.1 0 <SECRET>`. Accounting tables grow large. Check free disk before a dump.

There is no safe generic upgrade. Use a snapshot for rollback.

## 5. Troubleshooting

| Symptom | Likely cause | Check | Fix |
|---|---|---|---|
| Every user is refused | IBSng or PostgreSQL stopped, disk full | `df -h`, `ps`, IBSng log | Free space, start PostgreSQL, then IBSng |
| One NAS is refused | NAS not defined, or its IP or secret changed | `tcpdump -ni any udp port 1812` | Correct the NAS entry |
| User "already online" | Stop packet was lost | Online report | Clear that session |
| Usage is not counted | Accounting not sent | `tcpdump` on 1813 | Turn on accounting and interim updates on the NAS |
| Users expire at strange times | Clock or time zone | `timedatectl` | Fix time sync |

## 6. Use from a filtered country, and leaving it

> Collected in Iran. The relay pattern is the same elsewhere; what gets blocked is not: [Russia](../../references/russia-filtering.md), [China](../../references/china-filtering.md).

Keep IBSng close to the NAS. RADIUS across the border is plain UDP and gets lost, which looks like "wrong password". If the two are apart, run it through a tunnel.

To leave: export users with expiry and remaining quota, then create them on the new panel. Xray panels cannot use the old L2TP passwords, so each customer needs a new link. Where L2TP must stay, [MikroTik User Manager](mikrotik.md) is the simplest replacement.
