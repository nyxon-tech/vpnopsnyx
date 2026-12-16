#!/bin/bash
# Turn off SSH password login, with a check that a key works and an automatic undo.
# Operator approval required. Run it over a KEY login:
#   ssh HOST 'bash -s' < scripts/node/ssh_harden.sh                   # show what would change
#   ssh HOST 'MODE=apply bash -s' < scripts/node/ssh_harden.sh        # apply; undone after REVERT_MIN (10)
#   (open a SECOND ssh session with the key, then)
#   ssh HOST 'MODE=confirm bash -s' < scripts/node/ssh_harden.sh      # keep it
#   ssh HOST 'MODE=undo bash -s' < scripts/node/ssh_harden.sh
#
# Writes one file: /etc/ssh/sshd_config.d/00-vpnopsnyx.conf. The SSH port is not changed here: on
# socket-activated Ubuntu the port lives in ssh.socket (references/incidents.md, "SSH listener lost").
# Open sessions stay connected; sshd is reloaded, not restarted.
set -eu
MODE=${MODE:-print}; REVERT_MIN=${REVERT_MIN:-10}; F=/etc/ssh/sshd_config.d/00-vpnopsnyx.conf; UNIT=ssh-harden-revert
[ "$(id -u)" = 0 ] || { echo "run as root"; exit 1; }
reload() { systemctl reload ssh 2>/dev/null || systemctl reload sshd; }
show() { sshd -T | grep -E '^(port|passwordauthentication|kbdinteractiveauthentication|permitrootlogin|pubkeyauthentication|maxauthtries|allowusers) '; }
case "$MODE" in
  undo) systemctl stop $UNIT.timer 2>/dev/null || true; rm -f "$F"; sshd -t; reload; echo "undone"; show; exit 0 ;;
  confirm) systemctl stop $UNIT.timer 2>/dev/null || true; [ -f "$F" ] || { echo "not applied, or already undone"; exit 1; }; echo "kept"; show; exit 0 ;;
  print|apply) ;;
  *) echo "MODE must be print, apply, confirm or undo"; exit 1 ;;
esac
want='PasswordAuthentication no
KbdInteractiveAuthentication no
PermitRootLogin prohibit-password
PubkeyAuthentication yes
MaxAuthTries 4
LoginGraceTime 30'
echo "-- now"; show; echo "-- would write $F"; echo "$want"
grep -qE '^[[:space:]]*Include[[:space:]]+/etc/ssh/sshd_config\.d/' /etc/ssh/sshd_config || { echo "ABORT: sshd_config does not include sshd_config.d; edit the main file by hand"; exit 1; }
me=${SUDO_USER:-root}; home=$(getent passwd "$me" | cut -d: -f6)
grep -qE '^[^#]*(ssh-|ecdsa-|sk-)' "$home/.ssh/authorized_keys" 2>/dev/null || { echo "ABORT: $me has no key in authorized_keys; add one first or you lock yourself out"; exit 1; }
[ "$MODE" = print ] && { echo "(nothing changed)"; exit 0; }
printf '%s\n' "$want" > "$F"; chmod 600 "$F"
sshd -t || { rm -f "$F"; echo "ABORT: sshd refused the file, removed it"; exit 1; }
systemctl stop $UNIT.timer 2>/dev/null || true
systemctl reset-failed $UNIT.service 2>/dev/null || true
systemd-run --quiet --unit=$UNIT --on-active="${REVERT_MIN}m" /bin/sh -c "rm -f $F; systemctl reload ssh 2>/dev/null || systemctl reload sshd"
reload
echo "-- after"; show
[ "$(sshd -T | awk '$1=="passwordauthentication"{print $2}')" = no ] || echo "WARNING: another file still turns passwords on (first match wins): grep -rn PasswordAuthentication /etc/ssh"
echo "Open a second session with your key NOW, then run MODE=confirm. Without it this is undone in $REVERT_MIN minutes."
