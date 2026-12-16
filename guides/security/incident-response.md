# Incident Response Runbook

For a break-in, a leaked secret, or an abuse ticket. Order matters: **contain, keep evidence, rotate, rebuild, explain.**

## 1. Is it real?

| Sign | Also caused by | Decide with |
|---|---|---|
| CPU at 100% by an unknown process | an upgrade, a backup | `ps -eo pid,ppid,lstart,user,pcpu,args --sort=-pcpu \| head`; a path in `/tmp`, `/dev/shm` or a random name is bad |
| Unknown SSH key or login | a colleague, an automation | ask the operator before removing anything |
| Panel admin nobody created | another agent or reseller tool | panel audit log, creation time |
| Outgoing packets to many addresses | a customer behind the proxy | does the proxy core own the sockets? `ss -tnp state syn-sent \| awk '{print $NF}' \| sort \| uniq -c` |
| Host key changed | the server was reinstalled | provider panel: was it rebuilt? **Never** bypass the warning without an answer |

## 2. Contain, without destroying evidence

```bash
d=/root/ir-$(date +%F-%H%M); mkdir -m 700 "$d"
{ date -u; last -n 50 -w; w; ps auxwwf; ss -antup; ip a; ip r; crontab -l; systemctl list-timers --all; nft list ruleset; } > "$d/state.txt" 2>&1
cp -a /var/log/auth.log* /root/.ssh /root/.bash_history "$d/" 2>/dev/null
journalctl --since -7d > "$d/journal.txt"
```

- Take a provider snapshot now. It is the best evidence and the only undo.
- Close the way in: block everything inbound except the operator's address. On a relay or exit, first move users to another relay or exit.
- Do not reboot: the malware in memory disappears, the way in stays.
- Copy `$d` off the host before you change anything else.

## 3. Find the way in

```bash
grep -h 'Accepted' /var/log/auth.log* | awk '{print $1,$2,$3,$9,$11}' | sort | uniq -c | sort -rn | head -30
find / -xdev -type f -newermt '2026-01-01' \( -path '/etc/*' -o -path '/root/*' -o -path '/usr/local/*' -o -path '/tmp/*' \) -printf '%T+ %p\n' 2>/dev/null | sort | tail -60
ls -la /proc/*/exe 2>/dev/null | grep deleted
cat /etc/ld.so.preload 2>/dev/null; systemctl list-unit-files --state=enabled --no-legend
docker ps -a; docker images
```

Usual entries on VPN servers: a guessed root password, an exposed Docker API or database, a default panel login, an installer from a chat group,
a leaked `.env`.

## 4. Rotate, in this order

1. SSH keys and passwords of the host, and of every host that trusted a key stored on it.
2. Provider and DNS accounts (with two-factor login), API tokens.
3. Panel admins, panel secret key, node certificates.
4. Database password, bot tokens, backup destinations, payment keys.
5. Tunnel tokens on both ends.
6. Reality private keys and user UUIDs, only when the panel or core config was read: this changes every customer's config, so plan it and warn
   customers. Rotating the subscription token alone is enough when only a link leaked.

## 5. Rebuild, do not clean

A root break-in is not cleaned, it is replaced. New server, restore data (not programs) from a backup taken before the entry, harden
([hardening.md](hardening.md)), move users, then delete the old server. [node-lifecycle.md](../../references/node-lifecycle.md) §5 keeps node ids.

## 6. A leaked secret without a break-in

| Leaked | Do |
|---|---|
| Subscription link | revoke the link in the panel; the user gets a new one |
| Panel admin or bot token | new token, check the audit log since the leak |
| SSH private key | remove the public key everywhere: `grep -rl 'key-comment' /root/.ssh /home/*/.ssh`, on every host |
| Git commit | rotate first. Deleting the commit does not help: it was already cloned and indexed |
| Cloudflare token | roll it; read the zone's audit log for changed records |

## 7. Abuse tickets

Providers suspend on silence, not on the first ticket. Answer within hours, even when the cause is not found yet.

| Ticket says | Usual cause on an exit | Fix |
|---|---|---|
| Netscan / port scan to 10.x, 172.16.x, 192.168.x | customers' apps looking for a home router through the VPN | `egress_guard.sh`, `geoip:private` block in the core |
| Port scan to public addresses, one port | one customer's malware or scanner | find the user in the core's access log for that minute, limit or suspend |
| Copyright / DMCA | torrents | block bittorrent in routing; answer that you are a transit service and have taken action |
| Spam, port 25 | infected customer | `egress_guard.sh` rejects direct SMTP |
| SSH brute force from your address | infected customer, or **your server is broken into** | check who owns the sockets before you answer |
| Phishing or malware page | somebody put a website on your server, or behind your proxy | section 2 |

```text
Hello,
Thank you for the report. The address is an exit of our VPN service; the traffic came from one customer, not from the server itself.
At 14:20 UTC we suspended that customer and blocked the destination ports on the host (private ranges and TCP 25).
We keep watching the outgoing traffic. Please tell us if you see it again after 14:30 UTC.
```

Send it only when it is true. Logging who connected where is a privacy decision of the operator: turn on access logs for a short window to find one user,
then turn them off.

## 8. Close the incident

Write down: how they came in, what they could read, what was rotated, what was rebuilt, who was told, and which check would have caught it earlier. Add that
check to the weekly routine in [guides/server](../server/README.md). Put a sanitized version into [incidents.md](../../references/incidents.md) when others can
learn from it.

## 9. Places people forget

- Passwords and tokens also sit in chat **titles**, exported chat lists, screenshots and shell history. Deleting the
  message does not remove the title.
- A backup sent to a chat contains `.env`, keys and certificates. Everyone who can read that chat owns the panel.
- An old panel host that comes back by itself still holds valid credentials and can drive the nodes
  (`references/incidents.md` 95). Retire it: stop the containers, remove the restart policy, close the node ports to it.
