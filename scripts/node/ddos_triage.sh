#!/bin/bash
# Read-only: is this host under attack, full, or just busy? One snapshot over a few seconds.
#   ssh HOST 'bash -s' < scripts/node/ddos_triage.sh
#   ssh HOST 'SECS=10 TOP=15 bash -s' < scripts/node/ddos_triage.sh
#
# Changes nothing. Source addresses are printed because you need them to decide: treat the output as
# private, and never paste customer addresses into a public issue.
# The hints at the end are operator-observed starting points, not verdicts. Read them with
# guides/security/ddos.md, above all the part about relays and carrier NAT before blocking anything.
set -u
SECS=${SECS:-5}; TOP=${TOP:-10}
nic=$(ip -o route show default 2>/dev/null | sed -n 's/.* dev \([^ ]*\).*/\1/p' | head -1)
[ -n "$nic" ] || { echo "no default route"; exit 1; }
d=/sys/class/net/$nic/statistics
snmp() { awk -v p="$1:" -v k="$2" '$1==p{ if(!h){for(i=2;i<=NF;i++)n[$i]=i;h=1} else {print $(n[k]); exit} }' "$3" 2>/dev/null; }
grab() {
  echo "$(cat $d/rx_packets) $(cat $d/tx_packets) $(cat $d/rx_bytes) $(cat $d/tx_bytes) $(cat $d/rx_dropped)" \
       "$(snmp TcpExt SyncookiesSent /proc/net/netstat) $(snmp TcpExt ListenDrops /proc/net/netstat)" \
       "$(snmp Tcp PassiveOpens /proc/net/snmp) $(snmp Udp NoPorts /proc/net/snmp) $(snmp Udp InErrors /proc/net/snmp)"
}
read -r a1 a2 a3 a4 a5 a6 a7 a8 a9 a10 <<<"$(grab)"; sleep "$SECS"
read -r b1 b2 b3 b4 b5 b6 b7 b8 b9 b10 <<<"$(grab)"
per() { echo $(( (${2:-0} - ${1:-0}) / SECS )); }
rxp=$(per "$a1" "$b1"); rxb=$(per "$a3" "$b3"); txb=$(per "$a4" "$b4")
avg=$(( rxp > 0 ? rxb / rxp : 0 ))
echo "== $(hostname) $(date -u +%FT%TZ) nic=$nic window=${SECS}s"
echo "rx=$((rxb*8/1000000))Mbit ${rxp}pps avg_pkt=${avg}B | tx=$((txb*8/1000000))Mbit $(per "$a2" "$b2")pps | nic_drops=$(per "$a5" "$b5")/s"
echo "tcp: accepted=$(per "$a8" "$b8")/s syncookies=$(per "$a6" "$b6")/s listen_drops=$(per "$a7" "$b7")/s | udp: to_closed_port=$(per "$a9" "$b9")/s errors=$(per "$a10" "$b10")/s"
synrecv=$(ss -Htn state syn-recv 2>/dev/null | wc -l | tr -d ' ')
echo "states: syn-recv=$synrecv established=$(ss -Htn state established | wc -l | tr -d ' ') time-wait=$(ss -Htn state time-wait | wc -l | tr -d ' ')"
cnt=$(cat /proc/sys/net/netfilter/nf_conntrack_count 2>/dev/null || echo 0)
max=$(cat /proc/sys/net/netfilter/nf_conntrack_max 2>/dev/null || echo 0)
ctp=$(( max > 0 ? cnt * 100 / max : 0 ))
echo "conntrack: $cnt/$max (${ctp}%) syncookies_enabled=$(cat /proc/sys/net/ipv4/tcp_syncookies)"
echo "softirq cpu since boot: $(awk '/^cpu[0-9]/{t=0;for(i=2;i<=NF;i++)t+=$i;printf "%s:%d%% ",$1,t?$8*100/t:0}' /proc/stat)"
src() { awk '{a=$NF; sub(/:[0-9]+$/,"",a); gsub(/[][]/,"",a); sub(/^::ffff:/,"",a); print a}' | sort | uniq -c | sort -rn | head -n "$TOP"; }
echo "-- top sources, half-open (syn-recv)";   ss -Htn state syn-recv | src
echo "-- top sources, established";            ss -Htn state established | src
echo "-- busiest local ports, established";    ss -Htn state established | awk '{n=split($3,p,":"); print p[n]}' | sort | uniq -c | sort -rn | head -n "$TOP"
if command -v conntrack >/dev/null 2>&1 && [ "$(id -u)" = 0 ]; then
  echo "-- forwarded and local flows by source (conntrack, first 200k)"
  conntrack -L 2>/dev/null | head -200000 | grep -oE 'src=[^ ]+' | awk 'NR%2==1' | sort | uniq -c | sort -rn | head -n "$TOP"
fi
echo "== hints"
h=0; hint() { echo "- $*"; h=1; }
[ "$synrecv" -gt 2000 ] && hint "many half-open connections: SYN flood, or the return path is broken. Check syncookies and ddos.md section 4."
[ "$rxp" -gt 50000 ] && [ "$avg" -lt 150 ] && hint "high packet rate with tiny packets: packet flood. The host can filter only what its port and CPU can receive."
[ "$(per "$a9" "$b9")" -gt 1000 ] && hint "UDP to closed ports: reflection or random UDP flood. Ask the provider for upstream filtering."
[ "$ctp" -ge 80 ] && hint "conntrack above 80%: new connections will be dropped. Raise it first (scripts/node/host_tune.sh), then look for the cause."
[ "$(per "$a7" "$b7")" -gt 10 ] && hint "listen queue drops: the application accepts too slowly, or somaxconn/backlog is small."
[ $h = 0 ] && echo "- no attack signature in this window. Compare with quota, CPU steal and the tunnel before calling it a DDoS."
exit 0
