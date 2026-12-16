#!/bin/bash
# Per-source connection limits for a relay, exit or panel host, in its own nftables table.
# Operator approval required for MODE=enforce and MODE=persist.
#   ssh HOST 'PORTS="443 8443" ALLOW="198.51.100.10" bash -s' < scripts/node/edge_guard.sh               # print + syntax check
#   ssh HOST 'MODE=observe PORTS=... ALLOW=... bash -s' < scripts/node/edge_guard.sh    # count, drop nothing
#   ssh HOST 'MODE=enforce PORTS=... ALLOW=... bash -s' < scripts/node/edge_guard.sh    # drop; removes itself after REVERT_MIN
#   ssh HOST 'MODE=persist PORTS=... ALLOW=... bash -s' < scripts/node/edge_guard.sh    # keep, and load at boot
#   ssh HOST 'MODE=status bash -s' < scripts/node/edge_guard.sh
#   ssh HOST 'MODE=remove bash -s' < scripts/node/edge_guard.sh                         # undo everything
#
# PORTS       public TCP ports to protect (required).   UDP_PORTS  public UDP ports (optional).
# ALLOW       IPv4 addresses or CIDRs that are never limited. ON AN EXIT THIS MUST HOLD EVERY RELAY:
#             a relay masquerades, so thousands of users arrive from one address.
# NEW_RATE    new TCP connections per second per source (default 200, burst twice that).
# MAX_CONN    simultaneous TCP connections per source (default 4000).
# UDP_RATE    UDP packets per second per source (default 20000).
# SSH_PORT    limit new SSH connections to 10 per minute per source (default: not limited).
#
# The defaults are high on purpose. Mobile operators put many customers behind one address (carrier NAT),
# so a low limit disconnects paying users. Start with observe at peak hour, read the counters, then enforce.
# It stops connection floods from few sources. It cannot stop traffic that already fills the port.
set -eu
MODE=${MODE:-print}; TABLE=edge_guard; FILE=/etc/nftables-edge-guard.nft; UNIT=edge-guard
REVERT_MIN=${REVERT_MIN:-10}; NEW_RATE=${NEW_RATE:-200}; MAX_CONN=${MAX_CONN:-4000}; UDP_RATE=${UDP_RATE:-20000}
[ "$(id -u)" = 0 ] || { echo "run as root"; exit 1; }
command -v nft >/dev/null || { echo "nftables is not installed"; exit 1; }
cancel_timer() { systemctl stop $UNIT-revert.timer 2>/dev/null || true; }
case "$MODE" in
  status) nft list table inet $TABLE 2>/dev/null | grep -E 'counter|elements' || echo "edge_guard is not loaded"
          systemctl list-timers $UNIT-revert.timer --no-legend 2>/dev/null; exit 0 ;;
  remove) cancel_timer; systemctl disable --now $UNIT.service 2>/dev/null || true
          nft delete table inet $TABLE 2>/dev/null || true
          rm -f "$FILE" /etc/systemd/system/$UNIT.service; systemctl daemon-reload; echo "edge_guard removed"; exit 0 ;;
  print|observe|enforce|persist) ;;
  *) echo "MODE must be print, observe, enforce, persist, status or remove"; exit 1 ;;
esac
num() { [[ "$2" =~ ^[0-9]+$ ]] || { echo "$1 must be a number"; exit 1; }; }
num NEW_RATE "$NEW_RATE"; num MAX_CONN "$MAX_CONN"; num UDP_RATE "$UDP_RATE"; num REVERT_MIN "$REVERT_MIN"
list() { local out="" x; for x in $1; do [[ $x =~ $2 ]] || { echo "bad value: $x" >&2; exit 1; }; out="$out${out:+, }$x"; done; echo "$out"; }
ports=$(list "${PORTS:-}" '^[0-9]+(-[0-9]+)?$'); [ -n "$ports" ] || { echo "PORTS is empty"; exit 1; }
uports=$(list "${UDP_PORTS:-}" '^[0-9]+(-[0-9]+)?$')
allow=$(list "${ALLOW:-}" '^[0-9]+(\.[0-9]+){3}(/[0-9]+)?$')
[ -n "$allow" ] || echo "WARNING: ALLOW is empty. On an exit, every relay must be in it or its users will be limited as one source." >&2
verdict="counter drop"; [ "$MODE" = observe ] && verdict="counter"
NEW=$(mktemp); trap 'rm -f "$NEW"' EXIT
{
echo "table inet $TABLE {"
echo "  set allow4 { type ipv4_addr; flags interval; ${allow:+elements = { $allow \};} }"
echo "  set new4  { type ipv4_addr; size 262144; flags dynamic,timeout; timeout 1m; }"
echo "  set new6  { type ipv6_addr; size 262144; flags dynamic,timeout; timeout 1m; }"
echo "  set conn4 { type ipv4_addr; size 262144; flags dynamic; }"
[ -n "$uports" ] && echo "  set udp4  { type ipv4_addr; size 262144; flags dynamic,timeout; timeout 1m; }"
[ -n "${SSH_PORT:-}" ] && { num SSH_PORT "$SSH_PORT"; echo "  set ssh4  { type ipv4_addr; size 65536; flags dynamic,timeout; timeout 5m; }"; }
echo "  chain pre {"
echo "    # after conntrack (-200), before relay DNAT (-110): sees the port the user dialled"
echo "    type filter hook prerouting priority -140; policy accept;"
echo "    iifname \"lo\" accept"
echo "    ip saddr @allow4 accept"
echo "    tcp flags & (fin|syn) == (fin|syn) $verdict comment \"bogus fin+syn\""
echo "    tcp flags & (syn|rst) == (syn|rst) $verdict comment \"bogus syn+rst\""
echo "    tcp flags & (fin|syn|rst|psh|ack|urg) == 0x0 $verdict comment \"bogus null\""
[ -n "${SSH_PORT:-}" ] && echo "    tcp dport $SSH_PORT ct state new update @ssh4 { ip saddr limit rate over 10/minute burst 10 packets } $verdict comment \"ssh new rate\""
echo "    tcp dport { $ports } ct state new update @new4 { ip saddr limit rate over $NEW_RATE/second burst $((NEW_RATE*2)) packets } $verdict comment \"tcp new rate\""
echo "    tcp dport { $ports } ct state new update @new6 { ip6 saddr & ffff:ffff:ffff:ffff:: limit rate over $NEW_RATE/second burst $((NEW_RATE*2)) packets } $verdict comment \"tcp new rate v6\""
echo "    tcp dport { $ports } ct state new add @conn4 { ip saddr ct count over $MAX_CONN } $verdict comment \"tcp connections\""
[ -n "$uports" ] && echo "    udp dport { $uports } update @udp4 { ip saddr limit rate over $UDP_RATE/second burst $UDP_RATE packets } $verdict comment \"udp rate\""
echo "  }"
echo "}"
} > "$NEW"
sed "s/^table inet $TABLE /table inet ${TABLE}_check /" "$NEW" > "$NEW.check"
nft -c -f "$NEW.check" || { rm -f "$NEW.check"; echo "syntax check failed, nothing changed"; exit 1; }
rm -f "$NEW.check"
[ "$MODE" = print ] && { cat "$NEW"; echo "# syntax ok, nothing changed"; exit 0; }
# One transaction: the old table is replaced without a moment in between. Existing connections stay up.
{ echo "table inet $TABLE"; echo "delete table inet $TABLE"; cat "$NEW"; } | nft -f -
cancel_timer
if [ "$MODE" = persist ]; then
  [ -f "$FILE" ] && cp -a "$FILE" "$FILE.bak-$(date +%Y%m%d%H%M%S)"
  cp "$NEW" "$FILE"; chmod 644 "$FILE"
  cat > /etc/systemd/system/$UNIT.service <<EOF
[Unit]
Description=Per-source connection limits (nftables table $TABLE)
After=network-pre.target nftables.service
[Service]
Type=oneshot
RemainAfterExit=yes
ExecStartPre=-$(command -v nft) delete table inet $TABLE
ExecStart=$(command -v nft) -f $FILE
ExecStop=-$(command -v nft) delete table inet $TABLE
[Install]
WantedBy=multi-user.target
EOF
  systemctl daemon-reload; systemctl enable $UNIT.service >/dev/null 2>&1; systemctl restart $UNIT.service
  echo "edge_guard persistent: $(systemctl is-active $UNIT.service)/$(systemctl is-enabled $UNIT.service)"
elif [ "$MODE" = enforce ]; then
  systemctl reset-failed $UNIT-revert.service 2>/dev/null || true
  systemd-run --quiet --unit=$UNIT-revert --on-active="${REVERT_MIN}m" "$(command -v nft)" delete table inet $TABLE
  echo "edge_guard enforcing; it removes itself in $REVERT_MIN minutes unless you run MODE=persist"
else
  echo "edge_guard counting only (nothing is dropped). Read it with MODE=status, then MODE=remove."
fi
