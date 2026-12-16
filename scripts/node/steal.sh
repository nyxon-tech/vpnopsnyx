#!/bin/bash
# Read-only evidence of an oversold host (CPU steal), ready to paste into a provider ticket.
#   ssh HOST 'bash -s' < scripts/node/steal.sh
#   ssh HOST 'SAMPLES=3 SECS=20 DAYS=7 bash -s' < scripts/node/steal.sh
# Live samples, the share since boot, and per day the average and the worst 10 minutes when sysstat keeps history.
# Above about 10% for long periods, proxies and tunnels slow down and health checks time out (operator-observed).
SAMPLES=${SAMPLES:-3}; SECS=${SECS:-20}; DAYS=${DAYS:-7}; export LC_ALL=C
r() { awk '/^cpu /{t=0; for(i=2;i<=9;i++)t+=$i; print t, $9, $5; exit}' /proc/stat; }
echo "== $(hostname) $(date -u +%FT%TZ) cpus=$(nproc) load=$(cut -d' ' -f1-3 /proc/loadavg) up=$(uptime -p | sed 's/up //')"
read -r t s _ <<<"$(r)"; echo "steal since boot: $((t ? s*100/t : 0))%"
for _ in $(seq 1 "$SAMPLES"); do
  read -r t1 s1 i1 <<<"$(r)"; sleep "$SECS"; read -r t2 s2 i2 <<<"$(r)"
  awk -v t=$((t2-t1)) -v s=$((s2-s1)) -v i=$((i2-i1)) -v n="$SECS" 'BEGIN{printf "live %ds: steal %.1f%%  idle %.1f%%\n", n, t?100*s/t:0, t?100*i/t:0}'
done
if command -v sar >/dev/null; then
  d=/var/log/sysstat; [ -d "$d" ] || d=/var/log/sa
  for f in $(find "$d" -name 'sa[0-9]*' -mtime "-$DAYS" 2>/dev/null | sort); do
    sar -u -f "$f" 2>/dev/null | awk -v f="${f##*/}" '/^Linux/{for(i=1;i<=NF;i++) if($i ~ /[0-9]+[-\/][0-9]+[-\/][0-9]+/) day=$i}
      /%steal/{for(i=1;i<=NF;i++) if($i=="%steal") c=NF-i; next}
      /^Average/{avg=$(NF-c); next}
      $1 ~ /^[0-9]+:[0-9]+:[0-9]+$/ && NF>6 {v=$(NF-c); if(v+0>max+0){max=v; at=$1}}
      END{if(avg!="") printf "%s (%s): average %s%%, worst %s%% at %s\n", day, f, avg, max, at}'
  done
else echo "no history: apt-get install sysstat, then enable it in /etc/default/sysstat"; fi
