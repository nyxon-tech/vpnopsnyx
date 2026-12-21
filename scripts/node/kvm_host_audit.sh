#!/bin/bash
# Read-only audit of a KVM host (plain libvirt, Virtualizor or Proxmox). Changes nothing.
#   ssh HOST 'bash -s' < scripts/node/kvm_host_audit.sh
# Prints: host, DNS, bridges, storage, licence (Virtualizor), and per VM: state, autostart, NIC type, bridge, tap name,
# NIC model, CPU pinning and RAM. Lines starting with "!" need a look (see guides/server/virtualization.md).
warn() { printf '! %s\n' "$*"; }
echo "== host"
printf 'virt=%s kvm=%s cores=%s mem_free=%sG bridge_nf=%s conntrack=%s/%s\n' "$(systemd-detect-virt 2>/dev/null)" \
  "$([ -e /dev/kvm ] && echo yes || echo NO)" "$(nproc)" "$(free -g | awk '/Mem/{print $7}')" \
  "$(sysctl -n net.bridge.bridge-nf-call-iptables 2>/dev/null || echo -)" \
  "$(cat /proc/sys/net/netfilter/nf_conntrack_count 2>/dev/null || echo -)" "$(cat /proc/sys/net/netfilter/nf_conntrack_max 2>/dev/null || echo -)"
lsmod | grep -q '^vhost_net' || warn "vhost_net not loaded (modprobe vhost_net)"
getent hosts example.com >/dev/null || warn "host DNS does not resolve (a panel bridge may have taken the NIC's DNS)"
echo "== bridges"; ip -br addr show type bridge 2>/dev/null
for b in $(ip -o link show type bridge | awk -F': ' '{print $2}' | cut -d@ -f1); do
  printf '%s ports: %s\n' "$b" "$(ls /sys/class/net/$b/brif 2>/dev/null | tr '\n' ' ')"; done
echo "== storage"; df -h / /home /vz /var/lib/libvirt/images /var/lib/vz 2>/dev/null | awk 'NR==1||!seen[$1]++'
command -v vgs >/dev/null && vgs 2>/dev/null
command -v virsh >/dev/null && virsh pool-list --all 2>/dev/null | sed -n '3,$p' | sed '/^$/d'
if [ -f /usr/local/virtualizor/cli.php ]; then
  echo "== virtualizor licence"; php=/usr/local/emps/bin/php; [ -x $php ] || php=php
  $php /usr/local/virtualizor/cli.php -l 2>/dev/null | grep -iE 'type|expir|primary|status' | head -6
fi
command -v virsh >/dev/null || { warn "virsh not found"; exit 0; }
echo "== VMs"
for v in $(virsh list --all --name); do
  st=$(virsh domstate "$v" 2>/dev/null); auto=$(virsh dominfo "$v" | awk '/Autostart/{print $2}')
  x=$(virsh dumpxml "$v"); i=$(echo "$x" | sed -n '/<interface /,/<\/interface>/p' | sed '/<\/interface>/q')
  nic=$(echo "$x" | grep -oE "<interface type='[a-z]+'" | head -1 | cut -d"'" -f2)
  src=$(echo "$i" | grep -oE "<source (bridge|dev|network)='[^']+'" | head -1 | cut -d"'" -f2)
  # tap name from the saved definition: a tap renamed live keeps its old name in libvirt's live XML
  tap=$(virsh dumpxml --inactive "$v" | sed -n '/<interface /,/<\/interface>/p' | grep -oE "<target dev='[^']+'" | head -1 | cut -d"'" -f2)
  model=$(echo "$i" | grep -oE "<model type='[^']+'" | head -1 | cut -d"'" -f2)
  q=$(echo "$i" | grep -oE "queues='[0-9]+'" | head -1 | cut -d"'" -f2)
  pin=$(echo "$x" | grep -c '<vcpupin')
  printf '%-14s %-9s auto=%-7s nic=%s:%s tap=%s model=%s queues=%s vcpu=%s mem=%sM pinned=%s\n' "$v" "$st" "$auto" \
    "$nic" "$src" "${tap:--}" "${model:--}" "${q:-1}" "$(virsh vcpucount "$v" --maximum --config 2>/dev/null)" \
    "$(( $(virsh dominfo "$v" | awk '/Max memory/{print $3}') / 1024 ))" "$pin"
  [ "$st" = running ] || warn "$v is $st"
  [ "$auto" = enable ] || warn "$v autostart off: it will not come back after a host reboot"
  [ "$nic" = direct ] && ip -o link show type bridge | grep -q . && warn "$v uses macvtap while the host has a bridge: it may have no network"
  [ "$model" = virtio ] || warn "$v NIC model is ${model:-unknown}, not virtio"
  [ "$pin" -gt 0 ] && warn "$v has CPU pinning: check it was planned (virsh vcpupin $v)"
  [ -f /usr/local/virtualizor/cli.php ] && case "$tap" in viif*) ;; *) warn "$v tap '${tap:-auto}' is not viif<name>: Virtualizor will count no traffic";; esac
done
