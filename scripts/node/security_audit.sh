#!/bin/bash
# Read-only security survey of one server. Prints PASS / WARN / INFO lines, never a secret.
#   ssh HOST 'bash -s' < scripts/node/security_audit.sh
# Fix what it finds with guides/security/hardening.md. A WARN is a question for the operator, not an order:
# a relay, an exit and a panel host have different needs.
set -u
[ "$(id -u)" = 0 ] || { echo "run as root"; exit 1; }
w=0; ok() { echo "PASS  $*"; }; warn() { echo "WARN  $*"; w=$((w+1)); }; info() { echo "INFO  $*"; }
echo "== $(hostname) $(date -u +%FT%TZ)"
# --- ssh
c=$(sshd -T 2>/dev/null || true); g() { awk -v k="$1" '$1==k{print $2; exit}' <<<"$c"; }
if [ -n "$c" ]; then
  if [ "$(g passwordauthentication)" = no ]; then ok "ssh: password login is off"; else warn "ssh: password login is on"; fi
  [ "$(g permitrootlogin)" = yes ] && [ "$(g passwordauthentication)" != no ] && warn "ssh: root can log in with a password"
  info "ssh ports: $(awk '$1=="port"{printf "%s ",$2}' <<<"$c")"
fi
for f in /root/.ssh/authorized_keys /home/*/.ssh/authorized_keys; do
  [ -s "$f" ] && info "ssh keys in $f: $(grep -cE '^[^#]*(ssh-|ecdsa-|sk-)' "$f") ($(awk '/^[^#]*(ssh-|ecdsa-|sk-)/{printf "%s, ",$NF}' "$f" | sed 's/, $//'))"
done
bad=$( (journalctl -u ssh -u sshd --since -24h --no-pager 2>/dev/null || true) | grep -cE 'Failed password|Invalid user|authentication failure')
info "ssh failed attempts in 24 h: $bad"
if systemctl is-active -q fail2ban 2>/dev/null || systemctl is-active -q crowdsec 2>/dev/null; then ok "brute-force protection is running"; else info "no fail2ban or crowdsec (little value when passwords are off)"; fi
# --- accounts
u0=$(awk -F: '$3==0 && $1!="root"{print $1}' /etc/passwd | tr '\n' ' '); if [ -n "$u0" ]; then warn "extra accounts with uid 0: $u0"; else ok "root is the only uid 0 account"; fi
info "accounts with a login shell: $(awk -F: '$7 ~ /(ba|z|da|fi)?sh$/{printf "%s ",$1}' /etc/passwd)"
# --- exposed listeners
echo "-- listeners reachable from outside (port process)"
# Outgoing UDP flows of a proxy core look like listeners: processes with many UDP ports are summed up.
ss -Hltnup 2>/dev/null | awk '{a=$5; if (a ~ /^(127\.|\[::1\])/) next; n=split(a,p,":"); proc="-"; if (match($0,/"[^"]+"/)) proc=substr($0,RSTART+1,RLENGTH-2); k=$1"/"p[n]" "proc; if (k in seen) next; seen[k]=1; if ($1=="udp") {c[proc]++; u[proc]=u[proc]"\n"k} else print k}
  END{for (q in c) if (c[q]>15) print "udp/("c[q]" ports) "q; else print substr(u[q],2)}' | sort -u | head -60
for p in 3306 5432 6379 27017 9200 2375 2376 11211; do
  ss -Hltn "( sport = :$p )" 2>/dev/null | awk '{print $4}' | grep -qvE '^(127\.|\[::1\])' && warn "port $p (database, cache or Docker API) listens on a non-loopback address"
done
# --- firewall
if command -v nft >/dev/null && [ "$(nft list ruleset 2>/dev/null | grep -c 'hook input')" -gt 0 ]; then info "nftables input chains: $(nft list ruleset | grep -c 'hook input'), default drop: $(nft list ruleset | grep 'hook input' | grep -c 'policy drop')"; else warn "no input firewall rules: everything listening above is open to the internet"; fi
command -v ufw >/dev/null && info "ufw: $(ufw status 2>/dev/null | head -1)"
command -v docker >/dev/null && docker ps --format '{{.Names}} {{.Ports}}' 2>/dev/null | grep -E '0\.0\.0\.0|\[?::\]?:' | sed 's/^/INFO  docker publishes past ufw: /' | head -20
# --- updates and reboot
if command -v apt-get >/dev/null; then info "pending security updates: $(apt-get -s upgrade 2>/dev/null | grep -ciE '^Inst.*security')"; fi
[ -f /var/run/reboot-required ] && info "a reboot is pending: $(sort -u /var/run/reboot-required.pkgs 2>/dev/null | tr '\n' ' ')"
# --- kernel
[ "$(sysctl -n net.ipv4.tcp_syncookies 2>/dev/null)" -ge 1 ] 2>/dev/null && ok "syncookies are on" || warn "syncookies are off"
# --- files that hold secrets
find /etc /opt /root /var/lib -xdev -maxdepth 4 -type f \( -name '.env' -o -name '*.key' -o -name 'privkey*.pem' -o -name 'wg*.conf' -o -name '*.token' \) -perm /044 2>/dev/null | head -15 | sed 's/^/WARN  readable by other users: /'
# --- signs of a break-in
p=$(ps -eo pid,pcpu,comm --sort=-pcpu | awk 'NR>1 && tolower($3) ~ /xmrig|kinsing|kdevtmpfsi|minerd|cryptonight|masscan|zmap/{print $3"("$1")"}' | tr '\n' ' '); if [ -n "$p" ]; then warn "known malware or scanner process: $p"; else ok "no known miner or scanner process"; fi
t=$(find /proc/[0-9]*/exe -maxdepth 0 -printf '%l\n' 2>/dev/null | grep -E '^/(tmp|var/tmp|dev/shm)/' | sort -u | head -5 | tr '\n' ' '); [ -n "$t" ] && warn "program running from a temp folder: $t"
[ -s /etc/ld.so.preload ] && warn "/etc/ld.so.preload is not empty (rootkits use it)"
info "cron and timers added in 14 days: $(find /etc/cron* /var/spool/cron /etc/systemd/system -type f -mtime -14 2>/dev/null | tr '\n' ' ')"
info "last logins: $(last -n 5 -w 2>/dev/null | awk 'NF>5 && $1!="reboot" && $1!="wtmp"{printf "%s@%s ",$1,$3}')"
echo "== $w warning(s)"
