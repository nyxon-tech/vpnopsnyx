#!/bin/bash
# Behaviour test of scripts/node/edge_guard.sh and egress_guard.sh in throwaway network namespaces.
# For CI or a disposable Linux VM only (needs root, nftables, systemd, python3). Never run it on a production host.
set -euo pipefail
[ "$(id -u)" = 0 ] || { echo "run as root"; exit 1; }
cd "$(dirname "$0")/.."
S=vt-srv; C=vt-cli
clean() { ip netns pids $S 2>/dev/null | xargs -r kill 2>/dev/null || true; ip netns del $S 2>/dev/null || true; ip netns del $C 2>/dev/null || true
  MODE=remove bash scripts/node/edge_guard.sh >/dev/null 2>&1 || true; MODE=remove bash scripts/node/egress_guard.sh >/dev/null 2>&1 || true; }
trap clean EXIT; clean
ip netns add $S; ip netns add $C
ip link add vt0 netns $S type veth peer name vt1 netns $C
ip -n $S addr add 192.0.2.1/24 dev vt0; ip -n $C addr add 192.0.2.2/24 dev vt1
ip -n $S link set lo up; ip -n $S link set vt0 up; ip -n $C link set lo up; ip -n $C link set vt1 up
ip -n $S route add default via 192.0.2.2
cat > /tmp/vt-srv.py <<'P'
import socket
s = socket.socket(); s.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
s.bind(("0.0.0.0", 8080)); s.listen(512)
while True:
    c, _ = s.accept(); c.close()
P
ip netns exec $S python3 /tmp/vt-srv.py & sleep 1
burst() { ip netns exec $C python3 - "$1" <<'P'
import socket, sys
ok = 0
for _ in range(int(sys.argv[1])):
    s = socket.socket(); s.settimeout(0.15)
    try: s.connect(("192.0.2.1", 8080)); ok += 1
    except OSError: pass
    s.close()
print(ok)
P
}
guard() { ip netns exec $S env "$@" bash scripts/node/edge_guard.sh; }
hits() { ip netns exec $S nft list table inet edge_guard | sed -n "s/.*packets \([0-9]*\) .*comment \"$1\".*/\1/p" | head -1; }
check() { if eval "$2"; then echo "ok   $1"; else echo "FAIL $1 ($2)"; exit 1; fi; }

n=$(burst 60); check "baseline: every connection works" "[ $n = 60 ]"
guard PORTS=8080 NEW_RATE=5 MODE=print >/dev/null
check "print changes nothing" "! ip netns exec $S nft list table inet edge_guard >/dev/null 2>&1"
guard PORTS=8080 NEW_RATE=5 MODE=observe >/dev/null; n=$(burst 60); h=$(hits "tcp new rate")
check "observe drops nothing" "[ $n = 60 ]"; check "observe counts the burst" "[ $h -gt 0 ]"
guard PORTS=8080 NEW_RATE=5 MODE=enforce >/dev/null; n=$(burst 60)
check "enforce limits a burst from one source" "[ $n -ge 5 ] && [ $n -lt 60 ]"
guard PORTS=8080 NEW_RATE=5 ALLOW=192.0.2.2 MODE=enforce >/dev/null; n=$(burst 60)
check "an allowed relay address is never limited" "[ $n = 60 ]"
guard PORTS=9999 NEW_RATE=5 MODE=enforce >/dev/null; n=$(burst 60)
check "other ports are not touched" "[ $n = 60 ]"
guard MODE=remove >/dev/null
check "remove deletes the table" "! ip netns exec $S nft list table inet edge_guard >/dev/null 2>&1"

ip -n $C addr add 10.200.0.1/32 dev lo; ip -n $C addr add 203.0.113.1/32 dev lo
ip netns exec $C python3 -c '
import socket,threading
for p in (25,80):
    s=socket.socket(); s.bind(("0.0.0.0",p)); s.listen(64)
    threading.Thread(target=lambda s=s:[s.accept() for _ in iter(int,1)],daemon=True).start()
threading.Event().wait()' & sleep 1
con() { ip netns exec $S timeout 2 bash -c "</dev/tcp/$1/$2" 2>/dev/null && echo yes || echo no; }
check "egress baseline: private range and mail reachable" "[ $(con 10.200.0.1 80)$(con 203.0.113.1 25) = yesyes ]"
ip netns exec $S env MODE=observe bash scripts/node/egress_guard.sh >/dev/null
check "egress observe blocks nothing" "[ $(con 10.200.0.1 80)$(con 203.0.113.1 25) = yesyes ]"
ip netns exec $S env MODE=apply bash scripts/node/egress_guard.sh >/dev/null
check "egress apply blocks private ranges and mail" "[ $(con 10.200.0.1 80)$(con 203.0.113.1 25) = nono ]"
check "egress apply leaves normal traffic" "[ $(con 203.0.113.1 80) = yes ]"
ip netns exec $S env MODE=apply EXCLUDE=10.200.0.0/24 bash scripts/node/egress_guard.sh >/dev/null
check "egress EXCLUDE keeps a needed range" "[ $(con 10.200.0.1 80) = yes ]"
echo "all guard tests passed"
