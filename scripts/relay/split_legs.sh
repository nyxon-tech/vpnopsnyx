#!/bin/bash
# Read-only: every exit behind every DNAT port of this relay, its weight, and whether it carries data.
# A location split over several exits hides a dead leg: 2 of 3 users connect and every service is "active".
#   ssh RELAY 'bash -s' < scripts/relay/split_legs.sh
#   ssh RELAY 'TRIES=20 ONLY="21001 21004" SNI=www.example.com bash -s' < scripts/relay/split_legs.sh
#
# TRIES   TLS tests per leg (default 10).     SPEED=1   also download 6 MB through each leg.
# ONLY    test only these ports.              SNI       name the inbound's fallback serves (default www.cloudflare.com).
# TCP     ports whose fallback never answers TLS: test the TCP connection only, for example TCP="21006".
#
# It probes from the relay straight to each exit, so it judges the relay-exit leg, not the way from users to the
# relay. For that run data_matrix.sh from another in-country host. "share" is the part of new connections
# that fails when the leg is dead.
TRIES=${TRIES:-10}; SNI=${SNI:-www.cloudflare.com}
command -v nft >/dev/null || { echo "nftables is not installed"; exit 1; }
legs() { # prints: port target weight total
  nft list ruleset 2>/dev/null | grep 'dport' | grep 'dnat' | awk '
  { port=""; for(i=1;i<=NF;i++) if($i=="dport"){port=$(i+1); break}
    if (port !~ /^[0-9]+$/) next
    rest=$0; sub(/.*dnat (ip )?to /,"",rest)
    if (rest ~ /map *\{/) {
      body=rest; sub(/^[^{]*\{/,"",body); tail=body; sub(/\}.*/,"",body)
      dp=port; sub(/^[^}]*\}/,"",tail); if (match(tail,/^ *: *[0-9]+/)) { dp=substr(tail,RSTART,RLENGTH); gsub(/[^0-9]/,"",dp) } n=split(body,e,","); total=0; m=0
      for(i=1;i<=n;i++){ if(split(e[i],kv," : ")<2) continue; gsub(/ /,"",kv[1]); gsub(/ /,"",kv[2])
        w=1; if(kv[1] ~ /-/){split(kv[1],r,"-"); w=r[2]-r[1]+1}
        ip=kv[2]; m++; W[m]=w; T[m]=ip; total+=w }
      for(i=1;i<=m;i++) print port, T[i] ":" dp, W[i], total
    } else { split(rest,a," "); print port, a[1], 1, 1 } }' | sort -u
}
echo "== $(hostname) $(date -u +%FT%TZ) tries=$TRIES"
bad=0
while read -r port target w total; do
  [ -n "${ONLY:-}" ] && ! grep -qw "$port" <<<"$ONLY" && continue
  ip=${target%%:*}; tp=$port; [[ $target == *:* ]] && tp=${target##*:}
  ok=0
  for _ in $(seq 1 "$TRIES"); do
    if grep -qw "$port" <<<"${TCP:-}"; then timeout 5 bash -c "</dev/tcp/$ip/$tp" 2>/dev/null && ok=$((ok+1))
    else c=$(curl -sk -m 6 --resolve "$SNI:$tp:$ip" -o /dev/null -w '%{http_code}' "https://$SNI:$tp/" </dev/null); [ "$c" != 000 ] && ok=$((ok+1)); fi
  done
  s=""; [ "${SPEED:-0}" = 1 ] && [ "$ok" -gt 0 ] && s=$(curl -sk -m 20 --resolve "speed.cloudflare.com:$tp:$ip" -o /dev/null -w '%{speed_download}' "https://speed.cloudflare.com:$tp/__down?bytes=6000000" </dev/null | awk '{printf " %.0f Mbit",$1*8/1e6}')
  flag=""; [ $((ok*10)) -lt $((TRIES*8)) ] && { flag="   <-- BAD LEG"; bad=$((bad+1)); }
  printf 'port %-6s -> %-21s share %3d%%  ok %d/%d%s%s\n' "$port" "$ip:$tp" $((w*100/total)) "$ok" "$TRIES" "$s" "$flag"
done < <(legs)
echo "== $bad bad leg(s)"
[ "$bad" = 0 ]
