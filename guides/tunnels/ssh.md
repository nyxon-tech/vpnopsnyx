# SSH Tunnels Runbook: -L, -R, -D, autossh, sshuttle

Already installed everywhere, encrypted, easy to reverse. One TCP connection carries everything, so it is a **management** path and a rescue path, not a
carrier for many users ([references/tunnels.md section 9](../../references/tunnels.md#9-ssh-reverse-tunnels)).

| | |
|---|---|
| Sources | `ssh(1)`, `sshd_config(5)`, `sshd(8)` at https://man.openbsd.org/ssh; https://github.com/sshuttle/sshuttle (LGPL-2.1, last push 2026-12-16, v2.1.0) |
| Trust | OpenSSH `verified`, `official`; sshuttle `verified`, `third-party`; autossh is a small wrapper from the distribution |
| Choose it when | a bot or panel must reach one port across the border, a relay needs a download path, or you need a tunnel in two minutes |
| Do not choose it when | real users go through it: head-of-line blocking, one throttled flow of about 1.2 to 1.5 Mbit/s when opened from abroad, and SSH to filtered datacenters that stalls after the banner |

## 1. Pick the form

| Need | Who runs it | Command |
|---|---|---|
| Open a remote-only panel on my laptop | laptop | `ssh -N -L 8443:127.0.0.1:8443 exit-de` |
| Relay port to a service on the exit, relay dials | relay | `ssh -N -L 0.0.0.0:21001:127.0.0.1:21001 tun@198.51.100.20` |
| Same, exit dials (reverse) | exit | `ssh -N -R 0.0.0.0:21001:127.0.0.1:21001 tun@203.0.113.10` |
| SOCKS proxy on the relay that leaves at the exit, relay dials | relay | `ssh -N -D 127.0.0.1:1080 tun@198.51.100.20` |
| Same, but the relay cannot dial out | exit | `ssh -N -R 127.0.0.1:1080 tun@203.0.113.10` (reverse dynamic, OpenSSH 7.6 or later) |
| Reach a host behind another one | laptop | `ssh -J relay-a exit-de` |

When a relay cannot download from abroad, the fourth or fifth form gives it a way:
`curl --socks5-hostname 127.0.0.1:1080 -fsSLO https://example.com/file`, or for apt `-o Acquire::http::Proxy=socks5h://127.0.0.1:1080`.

## 2. A user that can only forward

On the host that **accepts** the SSH connection:

```bash
useradd -m -s /usr/sbin/nologin tun; install -d -m 700 -o tun -g tun /home/tun/.ssh
```

`/home/tun/.ssh/authorized_keys`, mode 600, owner tun. First line for a reverse tunnel, second for a forward one:

```text
restrict,port-forwarding,permitlisten="0.0.0.0:21001" ssh-ed25519 AAAA... exit-de
restrict,port-forwarding,permitopen="127.0.0.1:21001" ssh-ed25519 AAAA... relay-a
```

`/etc/ssh/sshd_config.d/60-tun.conf`:

```text
Match User tun
    GatewayPorts clientspecified
    AllowTcpForwarding yes
    X11Forwarding no
    PermitTTY no
    ClientAliveInterval 15
    ClientAliveCountMax 3
```

Without `GatewayPorts clientspecified` a `-R` port listens on 127.0.0.1 only. `sshd -t && systemctl reload ssh` keeps open sessions. Test a new login in a
second window before you close the first.

## 3. Persistent tunnel with systemd

Key on the dialing side, no passphrase, used for nothing else:

```bash
ssh-keygen -t ed25519 -f /root/.ssh/tun_relay_a -N '' -C exit-de
ssh-keyscan -p 22 203.0.113.10 > /root/.ssh/known_tun      # compare the fingerprint with the relay's console
```

`/etc/systemd/system/sshtun-relay-a.service` on the exit (reverse form):

```ini
[Unit]
Description=SSH reverse tunnel to relay-a
After=network-online.target
Wants=network-online.target
StartLimitIntervalSec=0

[Service]
ExecStart=/usr/bin/ssh -NT -i /root/.ssh/tun_relay_a \
  -o UserKnownHostsFile=/root/.ssh/known_tun -o StrictHostKeyChecking=yes -o BatchMode=yes \
  -o ServerAliveInterval=15 -o ServerAliveCountMax=3 -o ExitOnForwardFailure=yes -o ConnectTimeout=10 \
  -R 0.0.0.0:21001:127.0.0.1:21001 tun@203.0.113.10
Restart=always
RestartSec=5

[Install]
WantedBy=multi-user.target
```

| Option | Why |
|---|---|
| `ServerAliveInterval=15`, `CountMax=3` | a silent path is closed after 45 s, then systemd dials again |
| `ExitOnForwardFailure=yes` | without it, ssh stays connected although the port did not open |
| `StartLimitIntervalSec=0` | systemd never gives up after a long outage |

autossh does the same without systemd: `AUTOSSH_GATETIME=0 autossh -M 0 -f -NT -o ServerAliveInterval=15 -o ServerAliveCountMax=3 -o ExitOnForwardFailure=yes -R ...`.
With systemd you do not need it.

Several tunnels spread the one-flow limit: run 4 units on ports 22101 to 22104 and balance them with HAProxy or nginx stream on the relay ([dnat.md](dnat.md)).

## 4. sshuttle

Routes whole networks from one host through SSH, with no server install. The far end needs Python. It carries TCP, and DNS with `--dns`.

```bash
sshuttle --dns -r tun2@198.51.100.20 0/0 -x 203.0.113.0/24 -x 10.0.0.0/8
```

Use it for an operator host or for one `apt upgrade`, not as a relay. It needs a normal shell account, so not the restricted `tun` user. Impact: the routes of this
host change until it stops. Exclude your own management address with `-x`, or your session may move into the tunnel. Rollback: Ctrl-C removes its rules.

## 5. Verify

```bash
systemctl status sshtun-relay-a --no-pager
ss -Hltnp '( sport = :21001 )'            # relay: owned by sshd, on 0.0.0.0
curl -sk -m 8 -o /dev/null -w '%{http_code} %{speed_download}\n' --resolve www.example.com:21001:203.0.113.10 https://www.example.com:21001/
```

Then break it once on purpose: `systemctl kill -s KILL sshtun-relay-a` and check that the port is back within 10 seconds.

## 6. Troubleshooting

| Symptom | Likely cause | Check | Fix |
|---|---|---|---|
| `remote port forwarding failed for listen port` | old session still holds the port, or `permitlisten` differs | relay: `ss -ltnp sport = :21001` | `ClientAliveInterval` on the relay; kill that one old sshd child |
| Port open on 127.0.0.1 only | `GatewayPorts` | `sshd -T -C user=tun \| grep gatewayports` | section 2 |
| Connects, then stalls after the banner or at `expecting SSH2_MSG_KEX_ECDH_REPLY` | path filters the SSH handshake, or MTU | `ssh -vvv`; `ping -M do -s 1400` | carry SSH in [wstunnel.md](wstunnel.md) or [chisel.md](chisel.md) |
| Tunnel up, nothing passes | keepalive missing on a dead path | no `ServerAlive*` options | section 3 |
| `administratively prohibited` | `permitopen`, `AllowTcpForwarding` | sshd log | correct the key line |
| Slow with many users | one flow | `ss -ti` shows one connection | other method |

## 7. Rollback

`systemctl disable --now sshtun-relay-a` on the dialing side. Remove the key line and `60-tun.conf` on the accepting side, `sshd -t && systemctl reload ssh`.
Users of the forwarded port lose it at once, so start the previous path first.
