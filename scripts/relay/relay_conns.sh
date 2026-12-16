#!/bin/bash
# Read-only: users per local port and, per tunnel process, its connections and memory. Run on a relay:
#   ssh RELAY 'bash -s' < scripts/relay/relay_conns.sh
# A tunnel whose connections to the exit are several times its users, or whose memory keeps growing, has a bloated
# pool (references/tunnels.md section 3). DNAT users do not appear here: read them from conntrack.
echo "== $(hostname) $(date -u +%FT%TZ)"
echo "-- established connections per local port"
ss -Htn state established | awk '{n=split($3,a,":"); print a[n]}' | sort | uniq -c | sort -rn | head -n "${TOP:-15}"
echo "-- tunnel processes: rss_MB sockets uptime command"
for p in $(pgrep -d' ' -f 'backhaul|backpack|rathole|frps|frpc|gost|paqet|wattun|ctunnel|chisel|wstunnel' 2>/dev/null); do
  [ -r "/proc/$p/status" ] || continue
  [ "$p" = $$ ] && continue
  rss=$(awk '/^VmRSS/{printf "%d",$2/1024}' "/proc/$p/status"); [ -n "$rss" ] || continue
  n=$(find "/proc/$p/fd" -lname 'socket:*' 2>/dev/null | wc -l)
  printf '%7s %7s %14s  %s\n' "$rss" "$n" "$(ps -o etime= -p "$p" | tr -d ' ')" "$(ps -o comm= -p "$p") $(tr '\0' '\n' <"/proc/$p/cmdline" | grep -oE '[^/]+\.(toml|yml|yaml|json|ini)$' | head -1)"
done | sort -rn
if [ -r /proc/sys/net/netfilter/nf_conntrack_count ]; then echo "-- conntrack $(cat /proc/sys/net/netfilter/nf_conntrack_count)/$(cat /proc/sys/net/netfilter/nf_conntrack_max)"; fi
