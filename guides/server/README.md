# Server Management Runbook

The commands an operator needs every day on a relay, exit, panel or bot server, sorted by question. Everything in sections 1 to 8 is read-only.

| More detail | File |
|---|---|
| Backups that restore | [backup.md](backup.md) |
| Dedicated hosts, KVM, Virtualizor, moving VMs, billing from the hypervisor | [virtualization.md](virtualization.md) |
| Monitoring and alerts | [monitoring.md](monitoring.md) |
| Attacks, firewall, hardening, abuse tickets | [guides/security](../security/README.md) |
| Capacity, CPU steal, quotas, conntrack, BBR | [capacity.md](../../references/capacity.md) |
| Adding, moving, rebooting and retiring servers | [node-lifecycle.md](../../references/node-lifecycle.md) |
| DNS, mirrors, IPv4 preference, optimizers | [networking-recipes.md](../../docs/networking-recipes.md) |

## 1. One look at a server

```bash
ssh HOST 'LABEL=exit-de bash -s' < scripts/node/health.sh          # one line: load, steal, traffic, loss, disk, dead units
ssh HOST 'bash -s' < scripts/node/security_audit.sh                # security survey
hostnamectl; uptime; nproc; free -h; df -h /; systemctl --failed
```

## 2. CPU and memory

```bash
top -bn1 | head -20                                       # %st above 5 at peak: the provider oversells this host
ps -eo pid,user,pcpu,pmem,rss,etime,args --sort=-pcpu | head -15
ps -eo pid,rss,args --sort=-rss | head -10                # tunnel processes that grow for days
journalctl -k --since -7d | grep -iE 'out of memory|killed process'
vmstat 1 5; cat /proc/pressure/cpu                        # pressure: share of time tasks waited
```

## 3. Disk

```bash
df -h; df -i                                              # full inodes look like a full disk
du -xh / --max-depth=2 2>/dev/null | sort -rh | head -20
journalctl --disk-usage; docker system df
lsof +L1 2>/dev/null | head                               # deleted files still held open
```

Safe to free: `journalctl --vacuum-size=200M`, `apt-get clean`, `docker image prune` (unused images only). Never `docker system prune --volumes` on a
panel host: an unused volume can be the database of a stopped panel.

## 4. Network

```bash
ip -br a; ip -br link; ip r; ss -s
ss -Hltnup                                                # listeners
ss -Htn state established '( sport = :443 )' | wc -l      # connections on one port
ss -tin '( sport = :443 )' | grep -o 'rtt:[0-9.]*' | cut -d: -f2 | sort -n | awk '{a[NR]=$1} END{print "median rtt ms:", a[int(NR/2)+1]}'
mtr -rwzc 50 203.0.113.10                                 # loss on the last hop counts; loss only in the middle does not
mtr -rwzc 50 -T -P 443 203.0.113.10                       # the same with TCP, when ICMP is filtered
nstat -az TcpRetransSegs TcpOutSegs TcpExtListenDrops; ethtool -S eth0 2>/dev/null | grep -iE 'drop|err' | grep -v ': 0'
```

| Question | Command |
|---|---|
| Who uses the bandwidth right now, by address? | `iftop -nNP -i eth0` |
| By process? | `nethogs eth0` |
| This month, per day? | `vnstat -d`, `vnstat -m` |
| Live rate? | `nload eth0`, `btop` |
| Is there a packet at all? | `tcpdump -ni eth0 -c 20 'tcp port 443 and host 203.0.113.10'` |
| Does a tunnel peer answer? | `ping -c 20 -i 0.3 10.10.0.2`, then `ping -M do -s 1400 10.10.0.2` for MTU |
| Real speed between two own hosts? | `iperf3 -s -1` on one, `iperf3 -c HOST -P 4 -R` on the other, then close the port |
| Speed to the internet from an exit? | `curl -so /dev/null -w '%{speed_download}\n' 'https://speed.cloudflare.com/__down?bytes=50000000'` (bytes per second) |

A ping or an open port proves nothing about user traffic. Use the Real Data Test in [SKILL.md](../../SKILL.md).

## 5. Services and logs

```bash
systemctl status UNIT --no-pager; systemctl cat UNIT      # cat shows overrides too
journalctl -u UNIT --since '2 hours ago' --no-pager | tail -100
journalctl -u UNIT -f                                     # follow
systemctl list-timers --all; crontab -l; ls /etc/cron.d
docker ps -a; docker logs --since 1h --tail 200 NAME; docker inspect NAME --format '{{.HostConfig.RestartPolicy.Name}} {{.HostConfig.NetworkMode}}'
docker stats --no-stream
```

Check the restart policy before a reboot: a container without one stays down, and one that was stopped on purpose can come back.

## 6. TLS and DNS

```bash
echo | openssl s_client -connect HOST:443 -servername sub.example.com 2>/dev/null | openssl x509 -noout -subject -issuer -dates
certbot certificates; certbot renew --dry-run
dig +short sub.example.com @1.1.1.1; dig +short sub.example.com @8.8.8.8; dig NS example.com +short
curl -s -H 'accept: application/dns-json' 'https://cloudflare-dns.com/dns-query?name=sub.example.com&type=A'   # when UDP 53 is tampered with
```

## 7. Time, kernel, packages

```bash
timedatectl | grep -E 'synchronized|Time zone'            # a wrong clock breaks TLS, VMess and TOTP
uname -r; sysctl net.ipv4.tcp_congestion_control net.core.default_qdisc net.ipv4.ip_forward
apt-get -s upgrade | grep -c ^Inst; cat /var/run/reboot-required.pkgs 2>/dev/null; dpkg --audit
```

## 8. Databases behind a panel

```bash
docker exec DB sh -c 'mariadb -uroot -p"$MYSQL_ROOT_PASSWORD" -e "SHOW FULL PROCESSLIST"'     # the password stays inside the container
docker exec DB sh -c 'mariadb -uroot -p"$MYSQL_ROOT_PASSWORD" -e "SELECT table_schema, ROUND(SUM(data_length+index_length)/1048576) mb FROM information_schema.tables GROUP BY 1"'
docker exec DB sh -c 'psql -U "$POSTGRES_USER" -c "select pid,state,now()-query_start t,left(query,80) from pg_stat_activity order by t desc nulls last limit 10"'
sqlite3 'file:/path/panel.db?mode=ro' 'pragma integrity_check;'
```

Older images ship the client as `mysql` instead of `mariadb`. Read through a replica or off-peak when a usage table holds millions of rows
([pasarguard.md](../../references/pasarguard.md) §7).

## 9. Changes, in the order that is safe

1. Say what changes, who is affected, and the undo. Wait for the yes.
2. Copy the old file next to it with a date: `cp -a FILE FILE.bak-$(date +%Y%m%d%H%M)`.
3. Use the tool's own check: `nft -c -f`, `nginx -t`, `sshd -t`, `xray run -test -c`, `sing-box check -c`, `haproxy -c -f`, `visudo -c`, `netplan try`.
4. Reload instead of restart where it exists. Know which restarts drop users: a core or tunnel does, nginx reload does not.
5. Test with real data, from outside. Then write one line in the change log: time, host, old value, new value, undo.

Long jobs run detached, so that a lost SSH session does not stop them halfway:

```bash
tmux new -s work            # detach: Ctrl-b d    attach: tmux attach -t work
systemd-run --unit=job1 --collect bash -c 'long command'; journalctl -u job1 -f
```

## 10. Tools worth installing

| Need | Tool | Note |
|---|---|---|
| Overview | [btop](https://github.com/aristocratos/btop), htop | |
| Traffic | iftop, nethogs, nload, vnstat | start vnstat on day one; it has no past |
| Path | [mtr](https://github.com/traviscross/mtr), [iperf3](https://github.com/esnet/iperf) | iperf3 `-s -1` serves one test and exits |
| Packets | tcpdump, [conntrack-tools](https://conntrack-tools.netfilter.org/) | |
| Disk | ncdu | |
| Many servers at once | Ansible, or a plain `for` loop over SSH aliases | read-only first; changes one host at a time |
| Backup | [restic](https://github.com/restic/restic), [rclone](https://github.com/rclone/rclone) | [backup.md](backup.md) |
| Monitoring | [Uptime Kuma](https://github.com/louislam/uptime-kuma), [Beszel](https://github.com/henrygd/beszel), [Netdata](https://github.com/netdata/netdata), Prometheus | [monitoring.md](monitoring.md) |
| Security | [CrowdSec](https://github.com/crowdsecurity/crowdsec), fail2ban, [Lynis](https://github.com/CISOfy/lynis) | [hardening.md](../security/hardening.md) |
| New server quality | [YABS](https://github.com/masonr/yet-another-bench-script) | remote script: read it first; it uses traffic quota and loads the disk |

```bash
apt-get install -y btop iftop nethogs nload vnstat mtr-tiny iperf3 tcpdump conntrack ncdu jq tmux dnsutils lsof
```

## 11. Weekly routine

| Check | Command or file | Act when |
|---|---|---|
| Every advertised relay and port carries data | `TRIES=20 scripts/relay/data_matrix.sh` | below 19 of 20 |
| Health line of every host | `scripts/node/health.sh` | steal above 5%, disk above 85%, a dead unit |
| Quota per server | provider panel, `vnstat -m` | above 80% with a week to go |
| Certificates | `certbot certificates` | less than 21 days |
| Backup arrived **and opens** | [backup.md](backup.md) §5 | anything missing |
| Failed panel logins, SSH state | `scripts/panel/auth_failures.sh`, `scripts/node/security_audit.sh` | new source, new WARN |
| Security updates and pending reboots | section 7 | plan a window |
| Unused tunnels, listeners, DNS names | `scripts/relay/forward_audit.sh`, `scripts/local/listener_check.sh` | remove on both ends |

## 12. Traps in daily work

- After a reboot: `systemctl --failed` first, then `ip -br addr` for floating addresses that did not come back. A service
  bound to one address needs `Wants=network-online.target` and `After=network-online.target`.
- A disk or CPU upgrade at the provider may need a restart from the provider panel before `lsblk` shows it.
- Web-hosting panels want an empty server. Never install one on a relay or an exit.
- Some in-country servers cannot reach every package source. Build or download elsewhere, copy, and compare `sha256sum`.
- A failed certbot timer can be one dead domain among healthy ones. Remove that certificate instead of ignoring the unit.
- A rebuilt server leaves old `known_hosts` lines and `ProxyJump` ports behind. Keep two jump paths to every relay.
- Inside a script piped to `bash -s`, give `ssh` and `docker exec -i` their own `</dev/null`, or they eat the rest of the script.
- Put a rollback command under its own heading, "only if it breaks", never in the same block as the fix: pasted together,
  the rollback undoes the fix.
