# Server Hardening Runbook

A checklist for every relay, exit, panel and bot server. Start with the survey; it changes nothing:

```bash
ssh HOST 'bash -s' < scripts/node/security_audit.sh
```

## 1. SSH: keys only

Password login is the most common way in. Do this first, on every host.

1. Give each person and each automation **its own key**, with a comment that names it. Shared keys cannot be revoked for one person.

```bash
ssh-keygen -t ed25519 -C "name-device" -f ~/.ssh/fleet
ssh-copy-id -i ~/.ssh/fleet.pub root@HOST      # asks for the password once; the operator types it, never the agent
```

2. Confirm the key works in a new session, then turn passwords off with a timed undo:

```bash
ssh HOST 'bash -s' < scripts/node/ssh_harden.sh                  # show
ssh HOST 'MODE=apply bash -s' < scripts/node/ssh_harden.sh       # on, undone after 10 minutes
ssh HOST 'MODE=confirm bash -s' < scripts/node/ssh_harden.sh     # from a second session: keep
```

3. Before you do it on a fleet, find out **who still logs in with a password** (staff, a monitoring panel, a bot, a backup job):
   `journalctl -u ssh --since -30d | grep 'Accepted password'`. Move them to keys first.

- `sshd` uses the first value it reads. A cloud image may set `PasswordAuthentication yes` in `50-cloud-init.conf`; the script's file is named
  `00-` so that it wins. Check the result with `sshd -T | grep -i passwordauth`.
- Moving SSH to another port only makes the log quieter. On Ubuntu with socket activation the port is set in `ssh.socket`, and an upgrade can
  lose the listener ([incidents.md](../../references/incidents.md)).
- With passwords off, fail2ban adds little. Where passwords must stay for a while, install it and list your relays and probes in `ignoreip`:

```bash
apt-get install -y fail2ban
cat > /etc/fail2ban/jail.local <<'EOF'
[DEFAULT]
ignoreip = 127.0.0.1/8 198.51.100.10 198.51.100.11
bantime  = 1h
findtime = 10m
maxretry = 6
[sshd]
enabled = true
backend = systemd
EOF
systemctl restart fail2ban && fail2ban-client status sshd
```

[CrowdSec](https://github.com/crowdsecurity/crowdsec) does the same with shared blocklists and an nftables bouncer. Run one of the two, not both.

## 2. Panel

- A unique admin for each person and each bot. No `admin/admin`, no shared sudo account.
- Long random web path where the panel supports it, TLS with a valid certificate, two-factor login where it exists.
- Not reachable from the whole internet. When it must be, limit login attempts ([ddos.md](ddos.md) §4) and read failed logins weekly.
- Documentation and debug endpoints (`/docs`, `/redoc`) off in production when the panel has a switch for it.
- Restart the panel only with its own procedure: for some panels a restart also restarts every core
  ([pasarguard.md](../../references/pasarguard.md) §2).

## 3. Secrets on disk

```bash
chmod 600 /opt/*/.env /etc/wireguard/*.conf /etc/backhaul/*.toml 2>/dev/null
find / -xdev -name '.env' -perm /044 2>/dev/null        # old copies in backup folders count too
```

- Backups hold the same secrets as the live files. Keep their folders at mode 700 and encrypt what leaves the server.
- A token that appeared in a chat, a ticket, a screenshot or a shell history is burned: rotate it.
- Tools read secrets from a file or stdin, never from an argument: arguments are visible in `ps` to every user.

## 4. Updates

- Security updates automatically, reboots by hand: `unattended-upgrades` with `Automatic-Reboot "false"`.
- Hold Docker and the kernel on busy hosts and upgrade them in a window: `scripts/node/apt_upgrade_safe.sh`,
  [node-lifecycle.md](../../references/node-lifecycle.md) §7, §9 and §16.
- A panel or core upgrade has its own backup and rollback: the panel's runbook in [guides/panels](../panels/README.md).

## 5. Less to attack

```bash
systemctl list-unit-files --state=enabled --type=service     # what starts at boot and why
ss -Hltnup                                                   # what answers from outside
apt-get purge -y telnetd rsh-server 2>/dev/null; apt-get autoremove -y
```

- Old tunnel units, test listeners and dead panels stay reachable for years. Remove them on both ends when a test is over.
- One job per server where the budget allows it. A game server, a website and an exit on one host share every risk.

## 6. Know when something changed

- `auditd` is heavy on busy exits. A daily diff is enough for a small team:

```bash
( ss -Hltnup | awk '{print $1,$5}' | sort -u; cut -d: -f1,3,7 /etc/passwd; cat /root/.ssh/authorized_keys | awk '{print $NF}';
  systemctl list-unit-files --state=enabled --no-legend | awk '{print $1}'; crontab -l 2>/dev/null ) > /root/state.new
diff /root/state.old /root/state.new && echo unchanged; mv /root/state.new /root/state.old
```

- Send logins to the operator's phone: a short script in `/etc/ssh/sshrc`, or the monitoring panel's login event.
- Optional second opinion: [Lynis](https://github.com/CISOfy/lynis) (`lynis audit system`). Treat its score as a to-do list, not as a goal.

## 7. Order for a new server

Key login, updates, reboot once, SSH harden, firewall, time sync (`timedatectl`), host tuning audit (`scripts/node/host_tune.sh`), the service,
then backup and monitoring. Run `security_audit.sh` at the end and keep the output as the baseline.

## 8. Traps that locked operators out

All `operator-observed`.

- **An expired root password breaks key logins too** ("Password change required but no TTY available"). Run
  `chage -l root` on every new server and fix it through the provider console.
- **Never remove or rotate the only working key.** Add the new one, log in with it in a second session, then remove the old.
- **Ask for `ssh-copy-id`, never for a password in a chat.** Treat every password that was ever pasted as leaked and change it.
- **A changed host key is a question, not an obstacle.** Ask the owner whether the server was rebuilt. A matching host
  key alone does not prove identity either, because providers clone images.
- **Brute force fills the journal** (1 GB seen). Cap it with `SystemMaxUse=200M` in a file under
  `/etc/systemd/journald.conf.d/`, and turn password login off so that the noise means nothing.
- **A steady number of failed logins per interval** is usually a bot or script with an old password, not an attack.
