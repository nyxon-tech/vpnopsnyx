# SSH and SOCKS for users

**Source:** https://www.openssh.com, https://github.com/mkj/dropbear, https://github.com/ambrop72/badvpn
**Trust:** OpenSSH and Dropbear `official`. badvpn **archived and unmaintained** (repo archived 2021-08-22, last release 2015).
**Upstream activity:** Dropbear 2026.95 (2026-12-09). Checked 2026-12-16.
**One line:** an SSH login that can only forward traffic. Good for emergencies and for apps such as NPV Tunnel and HTTP Injector.

- **Choose it** for operator access, or when a customer app only speaks SSH.
- **Do not choose it** for many paying users. No traffic quota, one TCP connection for everything, no UDP.
- SSH reverse tunnels between relay and exit are another topic: [../../references/tunnels.md](../../references/tunnels.md#9-ssh-reverse-tunnels).

## 1. Operator: instant SOCKS proxy

```bash
ssh -N -D 127.0.0.1:1080 -o ServerAliveInterval=15 -o ServerAliveCountMax=3 -o ExitOnForwardFailure=yes ops@203.0.113.10
curl --socks5-hostname 127.0.0.1:1080 -s -o /dev/null -w '%{http_code} %{time_total}\n' https://www.gstatic.com/generate_204
```

Use `--socks5-hostname` (or `socks5h://`). With plain `socks5://` the DNS lookup happens locally and leaks, and filtered names fail.

Never bind to `0.0.0.0:1080` without a firewall: it becomes an open proxy within hours.

## 2. Server: forward-only users

Run user logins on a **second** sshd, so a mistake never locks you out of the main one.

```bash
groupadd -f tunnelusers
useradd -M -s /usr/sbin/nologin -g tunnelusers -e 2027-01-31 user-1     # -e is the expiry date
passwd user-1
ssh-keygen -t ed25519 -N '' -f /etc/ssh/tunnel_host_ed25519
```

`/etc/ssh/sshd_tunnel_config`:

```text
Port 2222
HostKey /etc/ssh/tunnel_host_ed25519
PidFile /run/sshd-tunnel.pid
UsePAM yes
PermitRootLogin no
PasswordAuthentication yes
AllowGroups tunnelusers
AllowTcpForwarding local
GatewayPorts no
X11Forwarding no
AllowAgentForwarding no
PermitTTY no
PermitTunnel no
MaxAuthTries 3
MaxSessions 2
ClientAliveInterval 30
ClientAliveCountMax 3
ForceCommand /bin/false
```

`/etc/systemd/system/sshd-tunnel.service`:

```ini
[Unit]
Description=SSH forward-only user service
After=network-online.target

[Service]
ExecStartPre=/usr/sbin/sshd -t -f /etc/ssh/sshd_tunnel_config
ExecStart=/usr/sbin/sshd -D -f /etc/ssh/sshd_tunnel_config
Restart=on-failure

[Install]
WantedBy=multi-user.target
```

```bash
sshd -t -f /etc/ssh/sshd_tunnel_config && systemctl daemon-reload && systemctl enable --now sshd-tunnel
ss -lntp | grep 2222
```

The customer must connect without a shell (`ssh -N`). Tunnel apps do this.

Stop users from reaching the server's own services and private ranges:

```bash
nft add table inet tunusers
nft add chain inet tunusers out '{ type filter hook output priority 0; policy accept; }'
nft add rule inet tunusers out meta skgid tunnelusers ip daddr '{ 127.0.0.0/8, 10.0.0.0/8, 172.16.0.0/12, 192.168.0.0/16, 169.254.0.0/16 }' tcp dport != 7300 counter reject
nft add rule inet tunusers out meta skgid tunnelusers tcp dport '{ 25, 465, 587 }' counter reject
```

The rules match the group of the process that opens the socket, so `tunnelusers` must be the **primary** group of each user (`useradd -g`, as above). Rollback: `nft delete table inet tunusers`.

## 3. Users

| Task | Command |
|---|---|
| Who is connected | `ps -eo user,lstart,cmd \| grep '[s]shd:'` |
| Sessions per user | `ps -C sshd -o user= \| sort \| uniq -c` |
| Set expiry | `chage -E 2027-02-28 user-1` |
| Lock and cut now | `usermod -L user-1; pkill -KILL -u user-1` |
| Delete | `pkill -KILL -u user-1; userdel user-1` |
| Limit concurrent logins | `/etc/security/limits.d/tunnel.conf`: `@tunnelusers hard maxlogins 2` |

`maxlogins` needs PAM and may not count sessions without a terminal (verify on your distribution). There is no built-in traffic quota. Sell this per time, not per GB.

## 4. Dropbear

Smaller and used by old injector apps. Debian and Ubuntu package: `dropbear`, settings in `/etc/default/dropbear`.

```ini
DROPBEAR_PORT=2223
DROPBEAR_EXTRA_ARGS="-w -k"
```

`-w` refuses root login, `-k` refuses remote forwarding. Do not add `-j`: it disables local forwarding, which is the whole purpose. The package's default port is 22 and collides with OpenSSH, so change the port **before** the first start.

## 5. UDP for calls and games: udpgw

SSH forwards TCP only. Apps of the HTTP Injector class can send UDP through a `badvpn-udpgw` process on the server's localhost.

```bash
git clone https://github.com/ambrop72/badvpn.git && cd badvpn && mkdir -p build && cd build
cmake .. -DBUILD_NOTHING_BY_DEFAULT=1 -DBUILD_UDPGW=1 && make
install -m 0755 udpgw/badvpn-udpgw /usr/local/bin/
badvpn-udpgw --listen-addr 127.0.0.1:7300 --max-clients 500 --max-connections-for-client 10
```

- Bind it to 127.0.0.1 only. On a public address it is an open UDP relay.
- Port 7300 is a habit of the apps, not a default. The customer's app must use the same one.
- The code is unmaintained since 2015 to 2021. Run it under its own user with `systemd` hardening, or move these customers to a protocol with real UDP.

## 6. Wrappers

| Wrapper | What it changes | Note |
|---|---|---|
| SSH over TLS (stunnel or HAProxy on 443) | Hides the banner | Needs a certificate, SNI can be blocked |
| SSH over WebSocket behind a CDN | Hides the IP | Same CDN rules as [xhttp-ws-grpc-cdn.md](xhttp-ws-grpc-cdn.md) |
| "Payload" and "SNI host" tricks in injector apps | Fake HTTP lines before SSH | Relies on carrier billing or filter bugs. Dies without notice. Using it to avoid paying a carrier is fraud: do not set it up |

Ready-made "SSH panel" scripts that install all of this with one pipe usually open many ports and store passwords in plain text. Avoid them.

## 7. Troubleshooting

| Symptom | Likely cause | Check | Fix |
|---|---|---|---|
| Connects and closes at once | App opens a shell, `ForceCommand` ends it | Log: `journalctl -u sshd-tunnel` | Turn on "no shell" or `-N` in the app |
| `administratively prohibited: open failed` | Forwarding off, or Dropbear with `-j` | Config | `AllowTcpForwarding local` |
| `open failed: connect failed` | Destination blocked or DNS fails on the server | `curl` from the server | Fix DNS, check the nft rule |
| Login refused, password right | Account expired or wrong group | `chage -l user-1`, `id user-1` | Extend, set group |
| Good for minutes, then very slow | Carrier throttles SSH | Compare port 22 with TLS wrapped | TLS wrapper or REALITY |
| Calls and games do not work | No UDP | App setting udpgw | Section 5 |
| Server load high, many logins in the log | Password guessing | `lastb \| head` | Rate limit, other port, long passwords |
| IP dead from Iran after hours of heavy use | Block after long encrypted flow | [README flow](README.md#my-ip-got-blocked-flow) | Other method |

## 8. Use from a filtered country

> Collected in Iran. The relay pattern is the same elsewhere; what gets blocked is not: [Russia](../../references/russia-filtering.md), [China](../../references/china-filtering.md).

- The SSH banner is sent in clear text on any port. Recognition is trivial.
- One public report (June 2026) saw server addresses blocked within about eight hours of dynamic forwarding. Do not do it on the address you need for administration.
