#!/bin/bash
# Stop an exit from becoming the source of abuse: no traffic to private/reserved ranges through the public
# NIC, and no direct mail (TCP 25). These two cause most "netscan" and spam tickets on VPN exits.
# Operator approval required for MODE=apply.
#   ssh EXIT 'bash -s' < scripts/node/egress_guard.sh                 # print + syntax check
#   ssh EXIT 'MODE=observe bash -s' < scripts/node/egress_guard.sh    # count only
#   ssh EXIT 'MODE=apply bash -s' < scripts/node/egress_guard.sh      # reject, load at boot
#   ssh EXIT 'MODE=status bash -s' < scripts/node/egress_guard.sh
#   ssh EXIT 'MODE=remove bash -s' < scripts/node/egress_guard.sh     # undo everything
#
# EXCLUDE   private ranges this host really needs through the public NIC, for example a provider's private
#           network or internal DNS: EXCLUDE="10.0.0.0/16". The gateway and DNS servers in use are detected
#           and excluded. Tunnels and Docker bridges are other interfaces and are not touched.
# SMTP=0    leave TCP 25 alone (a host that really sends mail).
#
# Scanning of public addresses by one user is not covered: find the user in the panel and limit them.
set -eu
MODE=${MODE:-print}; TABLE=egress_guard; FILE=/etc/nftables-egress-guard.nft; UNIT=egress-guard
[ "$(id -u)" = 0 ] || { echo "run as root"; exit 1; }
command -v nft >/dev/null || { echo "nftables is not installed"; exit 1; }
case "$MODE" in
  status) nft list table inet $TABLE 2>/dev/null | grep counter || echo "egress_guard is not loaded"; exit 0 ;;
  remove) systemctl disable --now $UNIT.service 2>/dev/null || true; nft delete table inet $TABLE 2>/dev/null || true
          rm -f "$FILE" /etc/systemd/system/$UNIT.service; systemctl daemon-reload; echo "egress_guard removed"; exit 0 ;;
  print|observe|apply) ;;
  *) echo "MODE must be print, observe, apply, status or remove"; exit 1 ;;
esac
nic=$(ip -o route show default | sed -n 's/.* dev \([^ ]*\).*/\1/p' | head -1)
[ -n "$nic" ] || { echo "no default route"; exit 1; }
priv='^(10\.|127\.|169\.254\.|192\.168\.|172\.(1[6-9]|2[0-9]|3[01])\.|100\.(6[4-9]|[7-9][0-9]|1[01][0-9]|12[0-7])\.)'
auto=$( { ip -o route show default | sed -n 's/.* via \([0-9.]*\).*/\1/p'
          grep -hoE '^nameserver [0-9.]+' /etc/resolv.conf /run/systemd/resolve/resolv.conf 2>/dev/null | awk '{print $2}'; } | grep -E "$priv" | grep -v '^127\.' | sort -u || true)
ex=""; for x in $auto ${EXCLUDE:-}; do
  [[ $x =~ ^[0-9]+(\.[0-9]+){3}(/[0-9]+)?$ ]] || { echo "bad EXCLUDE value: $x"; exit 1; }; ex="$ex${ex:+, }$x"; done
act="counter reject with icmpx type admin-prohibited"; smtp="counter reject with tcp reset"
[ "$MODE" = observe ] && { act=counter; smtp=counter; }
NEW=$(mktemp); trap 'rm -f "$NEW"' EXIT
{
echo "table inet $TABLE {"
echo "  set needed4 { type ipv4_addr; flags interval; auto-merge; ${ex:+elements = { $ex \};} }"
echo "  set reserved4 { type ipv4_addr; flags interval; elements = { 0.0.0.0/8, 10.0.0.0/8, 100.64.0.0/10, 169.254.0.0/16, 172.16.0.0/12, 192.0.0.0/24, 192.168.0.0/16, 198.18.0.0/15, 240.0.0.0/4 }; }"
echo "  chain check {"
echo "    oifname != \"$nic\" return"
echo "    ct state established,related return"
echo "    ip daddr @needed4 return"
echo "    ip daddr 169.254.169.254 return comment \"cloud metadata\""
echo "    udp dport { 67, 68 } return"
echo "    ip daddr @reserved4 $act comment \"private or reserved destination\""
[ "${SMTP:-1}" = 1 ] && echo "    tcp dport 25 $smtp comment \"direct smtp\""
echo "  }"
echo "  chain local_out { type filter hook output priority 10; policy accept; jump check; }"
echo "  chain forwarded { type filter hook forward priority 10; policy accept; jump check; }"
echo "}"
} > "$NEW"
sed "s/^table inet $TABLE /table inet ${TABLE}_check /" "$NEW" > "$NEW.check"
nft -c -f "$NEW.check" || { rm -f "$NEW.check"; echo "syntax check failed, nothing changed"; exit 1; }
rm -f "$NEW.check"
[ "$MODE" = print ] && { cat "$NEW"; echo "# syntax ok, nothing changed"; exit 0; }
{ echo "table inet $TABLE"; echo "delete table inet $TABLE"; cat "$NEW"; } | nft -f -
[ "$MODE" = observe ] && { echo "egress_guard counting only on $nic"; exit 0; }
[ -f "$FILE" ] && cp -a "$FILE" "$FILE.bak-$(date +%Y%m%d%H%M%S)"
cp "$NEW" "$FILE"; chmod 644 "$FILE"
cat > /etc/systemd/system/$UNIT.service <<EOF
[Unit]
Description=Block private destinations and direct SMTP on the public NIC
After=network-online.target nftables.service
Wants=network-online.target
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
echo "egress_guard on $nic: $(systemctl is-active $UNIT.service)/$(systemctl is-enabled $UNIT.service)"
