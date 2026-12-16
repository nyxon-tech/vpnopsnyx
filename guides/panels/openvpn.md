# OpenVPN: script installs and Access Server

**Checked:** 2026-12-16.

| Product | Trust | Licence | Activity | Use |
|---|---|---|---|---|
| [angristan/openvpn-install](https://github.com/angristan/openvpn-install) | `verified`, `community` | MIT | push 2026-12-08 | One server, users as certificates, good command line |
| [hwdsl2/openvpn-install](https://github.com/hwdsl2/openvpn-install) | `community` | MIT | push 2026-12-15 | Same idea, with an image and an auto mode |
| [Nyr/openvpn-install](https://github.com/Nyr/openvpn-install) | `community` | MIT | push 2026-09-22 | Simple menu |
| [OpenVPN Access Server](https://openvpn.net/as-docs/) | `official` | proprietary, two connections free | docs cover 3.3 | Company VPN with a web panel |
| [primeZdev/ov-panel](https://github.com/primeZdev/ov-panel) | `community`, `unverified` | MIT | push 2026-12-15 | Web panel for OpenVPN, not reviewed here |

- **Choose OpenVPN** when a device or router supports nothing else.
- **Do not sell it on a direct path from Iran.** Its handshake is easy to recognise. Put it inside a relay tunnel. See section 7.
- Scripts have **no traffic quota**. Access Server has no simple quota either **(verify for your version)**. For quotas use RADIUS ([ibsng.md](ibsng.md), [mikrotik.md](mikrotik.md)) or a panel such as [eylanpanel.md](eylanpanel.md).

## 1. Facts: angristan script

| Item | Value |
|---|---|
| Server dir | `/etc/openvpn/server/` (`server.conf`, `easy-rsa/`, `crl.pem`, `ccd/`) |
| Service | `openvpn-server@server` |
| NAT rules | unit `iptables-openvpn` |
| Default port | 1194/udp, network 10.8.0.0/24 |
| Client files | `~/NAME.ovpn`, each holds a private key |
| Logs | `journalctl -u openvpn-server@server` |

Older versions of the script used `/etc/openvpn/` and `openvpn@server`. Check with `systemctl list-units 'openvpn*'`.

## 2. Install (reviewed)

The project has no stable command line and no tags that promise one. Pin a commit.

```bash
REF=b330a02a1a3004a40698a9f3f98305e2b56dc75b       # master on 2026-12-16
curl -fsSLo /root/openvpn-install.sh "https://raw.githubusercontent.com/angristan/openvpn-install/${REF}/openvpn-install.sh"
less /root/openvpn-install.sh
chmod 700 /root/openvpn-install.sh
/root/openvpn-install.sh install --endpoint relay-a.example.com --port 443 --protocol tcp --client first
```

Keep this exact file. Later versions may use other options.

## 3. Daily commands

```bash
S=/root/openvpn-install.sh
$S client list --format json
$S client add u1001 --cert-days 31
$S client renew u1001
$S client revoke u1001            # impact: this user is cut. It cannot be undone: issue a new file
$S server status --format json
systemctl restart openvpn-server@server   # impact: everyone drops for seconds
$S server renew                   # renews the server certificate; plan a quiet hour
```

A time limit is the certificate's life. A revoked user stays blocked only while `crl.pem` is valid. If **everyone** fails at once, check certificate dates first:

```bash
openssl crl -in /etc/openvpn/server/crl.pem -noout -nextupdate
for c in /etc/openvpn/server/easy-rsa/pki/issued/*.crt; do echo "$c $(openssl x509 -in "$c" -noout -enddate)"; done
```

## 4. Backup, restore, rollback

```bash
TS=$(date +%Y%m%d-%H%M%S); install -d -m 700 /root/backup
tar -czpf "/root/backup/openvpn-$TS.tgz" /etc/openvpn /root/openvpn-install.sh
```

This archive holds the **certificate authority key**. Whoever has it can make users. Restore: install the same OpenVPN version, unpack, restore NAT and `ip_forward`, start the service. Client files keep working if the endpoint name points to the new server, so use a name and not an IP.

## 5. Access Server basics

| Item | Value |
|---|---|
| Dir | `/usr/local/openvpn_as/`, tools in `scripts/` |
| Service | `openvpnas` |
| State | `etc/db/*.db`, `etc/as.conf` |
| Admin page | `/admin` on port 943 **(verify)** |

```bash
cd /usr/local/openvpn_as/scripts
./sacli --user u1001 --key type --value user_connect UserPropPut
./sacli --user u1001 --key user_auth_type --value local UserPropPut
./sacli --user u1001 --new_pass '<PASSWORD>' SetLocalPassword     # the operator runs this; it lands in shell history
./sacli --user u1001 --key prop_deny --value true UserPropPut     # block
./sacli --user u1001 DisconnectUser
./sacli --pfilt u1001 UserPropGet
./sacli start                                                     # apply changes
```

- `UserPropPut` with a typing mistake **creates a new user** and reports success.
- `UserPropDelAll` deletes the user.
- Users over the licence are refused. "Only two people can connect" means the free limit.

Backup while it runs, then copy away:

```bash
cd /usr/local/openvpn_as/etc/db; install -d -m 700 /root/backup/as
for f in *.db; do sqlite3 "$f" .dump > "/root/backup/as/$f.bak"; done
cp ../as.conf /root/backup/as/
```

Restore (impact: full outage): `systemctl stop openvpnas`, build each `.db` again from its dump, `chmod 600`, start. Test on another host first.

## 6. Troubleshooting

| Symptom | Likely cause | Check | Fix |
|---|---|---|---|
| `TLS key negotiation failed to occur within 60 seconds` | Port closed or filtered | `tcpdump -ni any port 1194` on the server | Firewall, other port, TCP, or a tunnel |
| `certificate has expired` or `CRL has expired` | Dates | Section 3 | Renew |
| Connected, no internet | NAT or forwarding lost after reboot | `systemctl status iptables-openvpn`, `sysctl net.ipv4.ip_forward` | Start the unit, set the sysctl |
| Sites load half way | MTU | `ping -M do -s 1372 1.1.1.1` | `--mtu` at install, or `mssfix` in the config |
| Two users kick each other | One file on two devices | `client list`, status | One file per device, or `--multi-client` |
| Slow on TCP | TCP inside TCP on a lossy path | Compare with UDP inside a tunnel | Use UDP inside the tunnel |

## 7. Use from a filtered country

> Collected in Iran. The relay pattern is the same elsewhere; what gets blocked is not: [Russia](../../references/russia-filtering.md), [China](../../references/china-filtering.md).

Shape that works: user to relay in Iran, relay to exit through an encrypted tunnel ([tunnels.md](../../references/tunnels.md)), OpenVPN server on the exit. The first hop stays inside the country. The endpoint in the `.ovpn` file is the relay name. Put two `remote` lines in each file, one per relay. `tls-crypt` hides the control channel but does not hide that this is OpenVPN.
