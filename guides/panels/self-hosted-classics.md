# Self-hosted classics: scripts and team VPN servers

Checked 2026-12-16: repositories, licences, dates, tags and commits with the GitHub API. Installers were **read, not run**.

Most tools on this page are for **personal or team use**. They have no prices, no traffic quota, no reseller and no subscription link. To sell plans, use a panel from [the panel table](README.md). Two projects here also have licence or support limits that stop commercial resale: Pritunl and Firezone.

Nearly all of them use plain WireGuard, OpenVPN or IPsec. A DPI filter recognises these. If your users are in a filtered country, read [worldwide filtering](../../references/filtering-worldwide.md) first and choose from [direct methods](../direct/README.md).

## Contents
1. Choose
2. Facts table
3. Rules for every script here
4. Algo
5. hwdsl2: IPsec, WireGuard
6. Nyr: OpenVPN, WireGuard
7. angristan: WireGuard
8. PiVPN
9. Pritunl
10. Firezone
11. Defguard
12. WireGuard Portal
13. Nebula
14. Streisand (migration only)
15. Troubleshooting

## 1. Choose

| You need | Take | Why not the others |
|---|---|---|
| One WireGuard server, few people, scriptable | angristan/wireguard-install | The only small script here with real subcommands and JSON output |
| The same on a small or old distribution, with a menu | Nyr/wireguard-install or hwdsl2/wireguard-install | hwdsl2 adds flags to the Nyr script |
| VPN built into phones and laptops, no app | hwdsl2/setup-ipsec-vpn (IKEv2) | WireGuard always needs an app |
| A hardened throw-away server, rebuilt from code | Algo | It is not meant to be changed in place |
| Raspberry Pi at home | PiVPN | Maintained on a best-effort basis |
| OpenVPN with `.ovpn` files, menu | Nyr/openvpn-install | For automation see the [OpenVPN runbook](openvpn.md) |
| Web page for several WireGuard interfaces, company login | WireGuard Portal | No quota. For quota use [WGDashboard](wgdashboard.md) |
| Company VPN with MFA on the tunnel, roles, LDAP | Defguard | Several parts, some features need a paid licence |
| Company OpenVPN and WireGuard with a web console | Pritunl | Licence text forbids commercial use without an agreement |
| Access to private company resources, no server to run | Firezone (managed) | Not an exit VPN. Own control plane is not supported |
| Servers of one fleet see each other | Nebula, or [Headscale and NetBird](overlay-networks.md) | Not an exit VPN for customers |
| Sell plans with quota, expiry and links | [PasarGuard](pasarguard.md), [3x-ui](3x-ui.md) and others | Nothing on this page does this |

## 2. Facts table

| Project | Trust | Licence | Last push | Pin used here |
|---|---|---|---|---|
| [trailofbits/algo](https://github.com/trailofbits/algo) | `verified`, `official` | AGPL-3.0 | 2026-12-16 | tag `v2.0.1` (2025-11-27) |
| [hwdsl2/setup-ipsec-vpn](https://github.com/hwdsl2/setup-ipsec-vpn) | `verified`, `official` | CC BY-SA 3.0 (script header) | 2026-12-13 | commit `ab2c4290e41f` |
| [hwdsl2/wireguard-install](https://github.com/hwdsl2/wireguard-install) | `verified`, `official` | MIT | 2026-12-13 | commit `e978f6499d29` |
| [Nyr/openvpn-install](https://github.com/Nyr/openvpn-install) | `verified`, `official` | MIT | 2026-09-22 | commit `7ff931a00c37` |
| [Nyr/wireguard-install](https://github.com/Nyr/wireguard-install) | `verified`, `official` | MIT | 2026-09-16 | commit `775238b7f71b` |
| [angristan/wireguard-install](https://github.com/angristan/wireguard-install) | `verified`, `official` | MIT | 2026-12-14 | commit `76c22c1f7cbd` |
| [pivpn/pivpn](https://github.com/pivpn/pivpn) | `verified`, `official` | MIT | 2026-12-04 | tag `v4.11.2` (2026-12-04) |
| [pritunl/pritunl](https://github.com/pritunl/pritunl) | `verified`, `official` | Own licence, non-commercial, no redistribution | 2026-12-13 | 1.34.4822.59 (2026-11-25) |
| [firezone/firezone](https://github.com/firezone/firezone) | `verified`, `official` | Apache-2.0 | 2026-12-16 | gateway 1.6.7 (2026-12-16) |
| [DefGuard/defguard](https://github.com/DefGuard/defguard) | `verified`, `official` | AGPL core, separate enterprise licence | 2026-12-16 | v2.2.1 (2026-11-27) |
| [h44z/wg-portal](https://github.com/h44z/wg-portal) | `verified`, `official` | MIT | 2026-12-14 | v2.3.1 (2026-06-12) |
| [slackhq/nebula](https://github.com/slackhq/nebula) | `verified`, `official` | MIT | 2026-12-15 | v1.12.0 (2026-10-29) |
| [StreisandEffect/streisand](https://github.com/StreisandEffect/streisand) | `deprecated`, unmaintained | see repo | last commit 2020-04-12, archived | do not install |

`verified` means: the repository is the project's own, and we read the code paths named here. It does not mean we ran it.

## 3. Rules for every script here

- **Use a fresh server.** These scripts write firewall rules, `sysctl` files and package sources. Never run one on a relay, a panel host or a node that has users.
- **Download, read, run.** The pattern below is used in every section. A commit in the URL makes sure you run the file you read.
- **Pinning has a limit.** Some scripts download more files while they run. Each section says which ones.
- **Client files are secrets.** A `.conf`, `.ovpn`, `.p12` or QR picture is a login. Send it through a private channel, delete the copy on the server's home directory, never paste it in a ticket.
- **One file per device.** Two devices with one WireGuard file knock each other off.
- **Hosters have a second firewall.** Open the UDP port there too.
- Take a snapshot or a [backup](../server/backup.md) before any upgrade or removal.

## 4. Algo

**Choose it** for a small server that you build from code and throw away later: WireGuard plus IKEv2, strong ciphers only, optional ad-blocking DNS, one config file.
**Do not choose it** to sell, to change often, or to pass a censor. The authors say it does not aim at censorship avoidance.

| Item | Value |
|---|---|
| Runs on | your own computer, with Ansible over SSH. Python 3.11+, fetched by `uv` if missing |
| Server | Ubuntu 22.04 LTS only in v2.0.1 |
| Ports | 4160/tcp SSH on cloud servers, 500 and 4500/udp, 51820/udp |
| Networks | 10.49.0.0/16 WireGuard, 10.48.0.0/16 IPsec |
| Output | `configs/<server-ip>/`: `wireguard/<user>.conf` and `.png`, `ipsec/apple/*.mobileconfig`, `ipsec/manual/*.p12`, `ssh_config` |
| Logs | short rotation, 7 days |

```bash
git clone --branch v2.0.1 --depth 1 https://github.com/trailofbits/algo.git
cd algo
less algo config.cfg          # edit "users:", one name per device
./algo                        # asks for provider or existing server
```

Answer **yes** to "retain the keys (PKI)" if you want to add IPsec users later. The `.p12` and CA passwords appear once at the end.

| Task | Command |
|---|---|
| Add or remove users | edit `users:` in `config.cfg`, then `./algo update-users` |
| SSH to the server | `ssh -F configs/203.0.113.10/ssh_config algo` (host name is the server name you gave) |
| Backup | the whole `algo` directory. Without `configs/` you cannot manage users any more. Store it encrypted |
| Upgrade | no in-place path. Deploy a new server with the new tag, move users, delete the old one |
| Uninstall | none. Destroy the server |

**Traps**
- Deploying onto an existing server replaces its firewall rules. Impact: other services there go dark. Rollback: restore the snapshot.
- Clients cannot see each other by default (`BetweenClients_DROP: true`).
- Phones behind NAT may go silent because `wireguard_PersistentKeepalive` is 0. Set 25 **before** deploying.
- Pages that hang on mobile data: set `reduce_mtu` before deploying. Most options are read only at deployment.

## 5. hwdsl2: IPsec and WireGuard

### 5.1 setup-ipsec-vpn

**Choose it** when users must connect with the VPN client built into iOS, macOS, Windows or Android. IKEv2 is the mode to use. L2TP and XAuth are there for old devices.
**Do not choose it** for filtered countries: IPsec is easy to recognise and needs UDP 500 and 4500.

The [direct guide](../direct/openvpn-l2tp-ikev2-sstp.md) shows the short install. This section adds the pinning problem, the paths and the removal.

| Item | Value |
|---|---|
| Systems | Ubuntu 22.04 to 26.04, Debian 12 and 13, EL 9 and 10 family, Alpine and more |
| Services | `ipsec` (Libreswan, built from source to `/usr/local/sbin/ipsec`), `xl2tpd` |
| Config | `/etc/ipsec.conf`, `/etc/ipsec.secrets`, `/etc/ipsec.d/ikev2.conf`, `/etc/xl2tpd/xl2tpd.conf`, `/etc/ppp/options.xl2tpd` |
| Users | `/etc/ppp/chap-secrets` (L2TP), `/etc/ipsec.d/passwd` (XAuth), certificate store in `/etc/ipsec.d` (IKEv2) |
| Helpers | `/opt/src/ikev2.sh`, `addvpnuser.sh`, `delvpnuser.sh`, linked into `/usr/bin` |
| Ports | 500/udp, 4500/udp |
| Networks | 192.168.42.0/24 L2TP, 192.168.43.0/24 XAuth and IKEv2 |

**Pinning trap.** The short command and `vpnsetup.sh` are only a wrapper. The wrapper downloads the real script for your system from the `master` branch, so a commit in its URL pins nothing. Take the real file:

```bash
REV=ab2c4290e41f03921595657157e03d29ffb70a65
curl -fsSLo vpnsetup_ubuntu.sh "https://raw.githubusercontent.com/hwdsl2/setup-ipsec-vpn/${REV}/vpnsetup_ubuntu.sh"   # Ubuntu and Debian
less vpnsetup_ubuntu.sh
sudo VPN_DNS_NAME=vpn.example.com VPN_CLIENT_NAME=laptop sh vpnsetup_ubuntu.sh
```

Even this file still fetches three helper scripts from `master` and the Libreswan source from the project's release page. Read `/opt/src/*.sh` after the install. The script prints the shared key and the first user, `vpnuser`, on the screen. Do not run it in a logged or shared terminal.

| Task | Command |
|---|---|
| Add an IKEv2 device | `sudo ikev2.sh --addclient phone1` |
| List, export again | `sudo ikev2.sh --listclients`, `sudo ikev2.sh --exportclient phone1` |
| Block a lost device | `sudo ikev2.sh --revokeclient phone1`. `--deleteclient` removes the certificate and does not revoke it |
| Add or remove an L2TP/XAuth user | `sudo addvpnuser.sh 'user1' 'PASSWORD'`, `sudo delvpnuser.sh 'user1'` |
| State | `sudo ipsec status`, `sudo ipsec trafficstatus`, `journalctl -u ipsec -n 50 --no-pager` |
| Restart | `sudo systemctl restart ipsec`. Impact: all tunnels drop, clients reconnect |

A password typed on a command line stays in the shell history. Use a throw-away value or clear the line.

```bash
# Backup. Contains all keys: store it encrypted.
umask 077
sudo tar czf "ipsec-$(date +%F).tgz" /etc/ipsec.conf /etc/ipsec.secrets /etc/ipsec.d \
  /etc/ppp/chap-secrets /etc/ppp/options.xl2tpd /etc/xl2tpd/xl2tpd.conf
```

- **Upgrade Libreswan:** `extras/vpnupgrade.sh` of the same repository, downloaded and read first. Impact: tunnels drop during the build and restart. Rollback: snapshot.
- **Uninstall:** `extras/vpnuninstall.sh`. It deletes `/etc/ipsec.conf*`, `/etc/ipsec.secrets*` and `/etc/ppp/chap-secrets*` with a wildcard, so **old backup copies next to them go too**. Move your backup off the server first.

**Traps**
- `extras` has an "update users" script that **replaces all users** with one list. It is not "add".
- The licence is Creative Commons BY-SA, not a software licence. If you ship a changed copy, credit it and keep the licence.
- Container VPS without kernel IPsec support fails. Use a KVM server.

### 5.2 hwdsl2 wireguard-install

The Nyr script plus flags. Choose it for an unattended install.

```bash
REV=e978f6499d2953b8d0cdf91b3ea326dd1fc9a346
curl -fsSLo wireguard.sh "https://raw.githubusercontent.com/hwdsl2/wireguard-install/${REV}/wireguard-install.sh"
less wireguard.sh
sudo bash wireguard.sh --auto --serveraddr vpn.example.com --port 51820 --clientname phone1
sudo bash wireguard.sh --addclient phone2
sudo bash wireguard.sh --listclients
sudo bash wireguard.sh --showclientqr phone2
sudo bash wireguard.sh --removeclient phone2 -y
```

State is `/etc/wireguard/wg0.conf`, units are `wg-quick@wg0` and `wg-iptables`. Client files go to the calling user's home with mode 600. The installer also downloads a network tuning file. `--uninstall` removes `/etc/wireguard` completely. Backup: `tar` of `/etc/wireguard`.

## 6. Nyr: OpenVPN and WireGuard

**Choose them** for a first server: one menu, no questions you cannot answer.
**Do not choose them** for automation. There are no flags. Run the file again to add, remove or uninstall.

```bash
REV=775238b7f71bdb4f447179452e46eb4208a20b20
curl -fsSLo wireguard-install.sh "https://raw.githubusercontent.com/Nyr/wireguard-install/${REV}/wireguard-install.sh"
less wireguard-install.sh
sudo bash wireguard-install.sh
```

```bash
REV=7ff931a00c37a6806bd1fa8cb61bf3369d963e94
curl -fsSLo openvpn-install.sh "https://raw.githubusercontent.com/Nyr/openvpn-install/${REV}/openvpn-install.sh"
less openvpn-install.sh
sudo bash openvpn-install.sh
```

| | WireGuard | OpenVPN |
|---|---|---|
| State | `/etc/wireguard/wg0.conf`, peers between `# BEGIN_PEER name` and `# END_PEER name` | `/etc/openvpn/server/`: `server.conf`, `easy-rsa/`, `tc.key`, `crl.pem`, `client-common.txt` |
| Units | `wg-quick@wg0`, `wg-iptables` | `openvpn-server@server`, `openvpn-iptables` |
| Network | 10.7.0.0/24 | 10.8.0.0/24 |
| Default port | 51820/udp | 1194/udp |
| Client file | `NAME.conf` beside the script | `NAME.ovpn` beside the script |
| Backup | `tar` of `/etc/wireguard` | `tar` of `/etc/openvpn/server` |
| Uninstall | menu entry, deletes `/etc/wireguard` | menu entry, deletes `/etc/openvpn/server` with the CA |
| Upgrade | system packages only. Do not run a newer script over an old install | same |

**Traps**
- About 250 WireGuard clients fit in the one `/24`.
- In a container without the WireGuard module, the script downloads a BoringTun binary **without version or checksum**, and can add a daily job that updates it by itself. Say no, or use a KVM server.
- The OpenVPN CA key has no password and sits on the server. Whoever gets root can create users. Certificates and the revocation list last ten years.
- The script asks an outside service for your public address. Behind NAT, check the endpoint in the client file.
- Removing a WireGuard peer in the menu works at once. Removing an OpenVPN user stops new connections, and an open session can stay until it reconnects **(verify)**.

## 7. angristan: WireGuard

**Choose it** when a script or a bot must create peers. It has subcommands, JSON output and does not drop users on a change.
**Do not choose it** when you need quota or expiry. The command line is young and may change, so keep the exact file you tested.

```bash
REV=76c22c1f7cbd8fef329434c1ad33697bc6336bdb
curl -fsSLo /root/wireguard-install.sh "https://raw.githubusercontent.com/angristan/wireguard-install/${REV}/wireguard-install.sh"
less /root/wireguard-install.sh
bash /root/wireguard-install.sh install --endpoint vpn.example.com --port 51820 --client phone1
```

Without `--port` it takes a random port from 49152 to 65535. Read it from `/etc/wireguard/params` or the client file, and open it in the hoster's firewall.

| Task | Command |
|---|---|
| Add | `bash /root/wireguard-install.sh client add u1001 --output /root/clients/u1001.conf` |
| List | `bash /root/wireguard-install.sh client list --format json` |
| Remove | `bash /root/wireguard-install.sh client revoke u1001 --force` |
| State | `bash /root/wireguard-install.sh server status --format json` |
| Uninstall | `bash /root/wireguard-install.sh uninstall --force` |

| Item | Value |
|---|---|
| Systems | Debian 12+, Ubuntu 22.04+, EL 8+ family, recent Fedora and more |
| State | `/etc/wireguard/wg0.conf`, `/etc/wireguard/params`, `add-wg0-rules.sh`, `rm-wg0-rules.sh`, `/etc/sysctl.d/99-wireguard.conf` |
| Unit | `wg-quick@wg0` |
| Networks | 10.66.66.0/24 and fd42:42:42::/64 by default |
| Backup | `tar` of `/etc/wireguard`, plus the script file itself |

**Traps**
- `params` holds the server's private key and is read as shell code. Keep it mode 600 and never edit it with untrusted input.
- Clients cannot reach private networks behind the server unless you pass `--local-network` or `--client-to-client`.
- Uninstall also deletes client files under `/root` and `/home`. Impact: all users offline. Rollback: restore `/etc/wireguard` and start `wg-quick@wg0`.
- For OpenVPN by the same author, see the [OpenVPN runbook](openvpn.md).

## 8. PiVPN

**Choose it** for a Raspberry Pi or small Debian box at home. WireGuard or OpenVPN, one `pivpn` command.
**Do not choose it** for customers. The maintainers describe the support as best effort.

The normal one-liner clones the **master** branch, even if you pinned the installer. Pass the tag twice:

```bash
git clone --branch v4.11.2 --depth 1 https://github.com/pivpn/pivpn.git
less pivpn/auto_install/install.sh
bash pivpn/auto_install/install.sh --gitbranch v4.11.2
```

For an unattended install, copy `examples/unattended_wireguard_example.conf`, edit it and add `--unattended FILE`.

| Task | Command |
|---|---|
| Add | `pivpn -a -n phone1` |
| List, connected | `pivpn -l`, `pivpn -c` |
| QR code | `pivpn -qr phone1` |
| Switch off and on | `pivpn -off phone1`, `pivpn -on phone1` (WireGuard) |
| Remove | `pivpn -r phone1` |
| Self-check | `pivpn -d` |
| Backup | `pivpn -bk`, result in `~/pivpnbackup/` |
| Upgrade | packages by `apt`. `pivpn -up` is switched off upstream |
| Uninstall | `pivpn -u` |

Paths: `/etc/pivpn/wireguard/setupVars.conf` or `/etc/pivpn/openvpn/setupVars.conf`, `/opt/pivpn`, `/etc/wireguard/wg0.conf`, client files in `~/configs` (WireGuard) or `~/ovpns` (OpenVPN).

**Traps**
- The WireGuard backup holds `/etc/wireguard` and `~/configs`, **not** `/etc/pivpn`. Save that directory too, or the `pivpn` command is lost after a restore.
- Home lines behind carrier NAT cannot receive connections. Compare the router's WAN address with your public address before you start.
- A changing home address needs a dynamic DNS name in `pivpnHOST`.

## 9. Pritunl

**Choose it** for a company that wants OpenVPN and WireGuard with organisations, users, two-factor login and several servers in one console.
**Do not choose it to sell plans.** The licence in the repository allows non-commercial use only. It counts it as commercial when a third party has to pay to access the software. It also forbids resale and distribution of changed copies. Ask the vendor for written terms first. We did not check what a paid subscription changes **(verify)**.

| Item | Value |
|---|---|
| Parts | `pritunl` service, web console, MongoDB 8.0 in the current docs |
| System | vendor recommends AlmaLinux 9 or similar. For Ubuntu 24.04 the docs say it is not tested or guaranteed |
| Ports | 443/tcp and 80/tcp web, plus one port per VPN server |
| Config | `/etc/pritunl.conf`, `/var/lib/pritunl/pritunl.uuid` (host ID) |
| State | MongoDB database `pritunl` |
| Log | `/var/log/pritunl.log`, or `sudo pritunl logs` |

Follow the [vendor's install page](https://docs.pritunl.com/) for the package sources, then:

```bash
sudo dnf -y install pritunl pritunl-openvpn wireguard-tools mongodb-org
sudo systemctl enable --now mongod pritunl
sudo pritunl setup-key            # paste into the web setup
sudo pritunl default-password     # first login, change it at once
```

The docs tell you to switch off `ufw` or `firewalld`, because Pritunl writes its own rules. Use the hoster's firewall and allow the web port only from your own address.

Users live in **organisations**. An organisation must be attached to a server, or its users get no profile. Add, disable and delete users in the web console.

```bash
# Backup. The dump holds all user keys.
umask 077
mongodump --db=pritunl
sudo tar czf "pritunl-$(date +%F).tgz" dump /etc/pritunl.conf /var/lib/pritunl/pritunl.uuid
# Restore on the same or a new host. Impact: overwrites users and servers.
# mongorestore dump && sudo pritunl clear-message-cache && sudo systemctl restart pritunl
```

- **Upgrade:** backup, then `sudo dnf upgrade pritunl`, then restart. Impact: tunnels drop. MongoDB moves one major version at a time.
- **Uninstall:** stop and disable both services, remove the packages, then `/etc/pritunl.conf`, `/var/lib/pritunl` and the database.
- **Traps:** keep MongoDB on 127.0.0.1. If `pritunl.uuid` changes, the host shows up as a new host and the old one stays offline. Marketplace images by other companies are not from the vendor.

## 10. Firezone

**Choose it** for staff access to private servers and apps, with company login, when a managed control plane is fine.
**Do not choose it** as a customer VPN or for self-hosting. The README says that production self-hosting is not officially supported, and that published clients are only sure to work with the managed service.

You run only the **gateway**:

| Item | Value |
|---|---|
| Image | `ghcr.io/firezone/gateway:1`. Use an exact version in production |
| Needs | `FIREZONE_TOKEN` from the admin portal, a fixed `FIREZONE_ID`, outgoing internet |
| Docs | [Docker](https://www.firezone.dev/kb/deploy/docker), [systemd](https://www.firezone.dev/kb/deploy/systemd), [Debian](https://www.firezone.dev/kb/deploy/debian) |
| Backup | nothing but the token and the ID. Users and policies are in the portal |
| Upgrade | start a second gateway, then replace the first one. One gateway alone means a short cut |
| Remove | stop the container or unit, delete the gateway in the portal |

**Traps**
- Old guides and videos show Firezone **0.7**, a self-hosted WireGuard panel. Its last release is 0.7.36 of 2023-11-09. Treat it as unmaintained and move to [wg-easy](wg-easy.md), WireGuard Portal or Defguard.
- Two gateways with one token fight each other. Make one token per gateway.

## 11. Defguard

**Choose it** for a company that wants WireGuard with login and a second factor on the connection, its own identity server, and LDAP or OpenID sync.
**Do not choose it** for a handful of peers, or to sell. Parts of the code are under an enterprise licence, and several identity and MFA features need a paid plan.

| Item | Value |
|---|---|
| Parts | core (web and API, 8000/tcp), edge or proxy (80, 443, 8080/tcp), gateway (51820/udp), PostgreSQL 18 |
| Images | `ghcr.io/defguard/defguard`, `ghcr.io/defguard/defguard-proxy`, `ghcr.io/defguard/gateway` |
| Tags | no `v`: core `2.2.1`, proxy `2.2.1`, gateway `2.2.0` (all present in the registry on 2026-12-16) |
| State | `.volumes/db`, `.volumes/certs`, `.env` |

The one-line `setup.sh` is for a trial, says upstream. It takes the compose file from `main` and floating tags `2`. A pinned start:

```bash
REV=b68171ae383ca2351dc656422af212c5591401ed
mkdir -p /opt/defguard && cd /opt/defguard
curl -fsSLo docker-compose.yaml "https://raw.githubusercontent.com/DefGuard/deployment/${REV}/docker-compose2.0/docker-compose.setup.yaml"
less docker-compose.yaml
umask 077
PW=$(openssl rand -hex 24)
cat > .env <<ENV
DEFGUARD_CORE_TAG=2.2.1
DEFGUARD_PROXY_TAG=2.2.1
DEFGUARD_GATEWAY_TAG=2.2.0
POSTGRES_DB=defguard
POSTGRES_USER=defguard
POSTGRES_PASSWORD=${PW}
DEFGUARD_DB_NAME=defguard
DEFGUARD_DB_USER=defguard
DEFGUARD_DB_PASSWORD=${PW}
DEFGUARD_MASQUERADE=true
ENV
unset PW
mkdir -p .volumes/certs/edge .volumes/certs/gateway .volumes/db
sed -i 's/"8000:8000"/"127.0.0.1:8000:8000"/' docker-compose.yaml
docker compose up -d
docker compose ps
```

The `sed` line matters: upstream opens the setup wizard on port 8000 over plain HTTP to everybody, and Docker goes around `ufw`. Reach the wizard through `ssh -L 8000:127.0.0.1:8000 root@vpn.example.com`. We did not run this stack. Test it on an empty server first, the `DEFGUARD_MASQUERADE` value included **(verify)**.

```bash
cd /opt/defguard && umask 077
docker compose exec -T db pg_dump -U defguard defguard | gzip > "defguard-$(date +%F).sql.gz"
tar czf "defguard-files-$(date +%F).tgz" .env docker-compose.yaml .volumes/certs
```

- **Users:** in the web page. People enrol their own device with a link, or an admin adds the device.
- **Upgrade:** read the [upgrade page](https://docs.defguard.net/deployment-strategies/upgrading), back up, change the tags in `.env`, `docker compose pull`, `docker compose up -d`. Impact: the gateway restarts, tunnels drop for seconds. Rollback: old tags **and** the old database dump.
- **Uninstall:** `docker compose down`, then delete `/opt/defguard` after you saved the backup.
- **Trap:** version 1 and version 2 use different parts and names. Do not mix guides.

## 12. WireGuard Portal

**Choose it** to manage several WireGuard interfaces of one host in a web page, with LDAP or OpenID login, self-service and peer expiry. It can import existing interfaces.
**Do not choose it** for data plans. There is expiry but no traffic quota.

| Item | Value |
|---|---|
| Image | `wgportal/wg-portal:v2.3.1` |
| State | `/etc/wireguard`, `./data/sqlite.db`, `./config/config.yaml` |
| Ports | 8888/tcp web, 8787/tcp metrics, your WireGuard ports |
| Network | host mode with `NET_ADMIN` |

Write the config **before** the first start. The defaults are public: user `admin@wgportal.local`, a known password and known session secrets.

```bash
mkdir -p /opt/wg-portal/config /opt/wg-portal/data && cd /opt/wg-portal
umask 077
cat > config/config.yaml <<CFG
core:
  admin_user: admin@example.com
  admin_password: "$(openssl rand -hex 16)"
web:
  listening_address: 127.0.0.1:8888
  external_url: https://wg.example.com
  session_secret: "$(openssl rand -hex 32)"
  csrf_secret: "$(openssl rand -hex 32)"
CFG
cat > docker-compose.yml <<'YML'
services:
  wg-portal:
    image: wgportal/wg-portal:v2.3.1
    container_name: wg-portal
    restart: unless-stopped
    cap_add: [NET_ADMIN]
    network_mode: host
    volumes:
      - /etc/wireguard:/etc/wireguard
      - ./data:/app/data
      - ./config:/app/config
YML
docker compose up -d
```

Put a reverse proxy with HTTPS in front. Read the admin password once from the file in your own terminal.

- **Users:** web page, or the REST API. The API needs an `admin_api_token` in the config.
- **Backup:** stop the container for a moment, then `tar` of `/opt/wg-portal` and `/etc/wireguard`. Tunnels stay up, the kernel keeps them **(verify)**.
- **Upgrade:** new tag, `docker compose pull && docker compose up -d`. From version 1 use `-migrateFrom=` with the old database into an **empty** new one.
- **Uninstall:** `docker compose down`, then remove the interfaces in `/etc/wireguard` you no longer need.

**Traps**
- It writes **no NAT or firewall rules**. Clients connect and have no internet. Add forwarding and masquerade in the interface's PostUp and PostDown, see [WireGuard](../direct/wireguard-amneziawg.md).
- `systemd-networkd` can delete its routes on restart. Upstream advises `ManageForeignRoutes=no` and `ManageForeignRoutingPolicyRules=no` in `networkd.conf`.
- An encryption passphrase for the database cannot be changed or removed later. Save it outside the server.
- Close 8787 if you do not read metrics from outside.

## 13. Nebula

**Choose it** to join your own servers into one private network with certificates and group rules. Good for panels, backups and monitoring between hosts.
**Do not choose it** as a customer VPN, or against a censor. It is UDP 4242 with its own handshake. More options are in [overlay networks](overlay-networks.md).

```bash
VER=v1.12.0
cd "$(mktemp -d)"
curl -fsSLO "https://github.com/slackhq/nebula/releases/download/${VER}/nebula-linux-amd64.tar.gz"
curl -fsSLO "https://github.com/slackhq/nebula/releases/download/${VER}/SHASUM256.txt"
grep ' nebula-linux-amd64.tar.gz$' SHASUM256.txt | sha256sum -c -
tar xzf nebula-linux-amd64.tar.gz
sudo install -m 755 nebula nebula-cert /usr/local/bin/
```

Make the certificates on your **own computer**, not on a server:

```bash
nebula-cert ca -name "Example Org" -duration 43800h -encrypt
nebula-cert sign -name lighthouse1 -networks "10.90.0.1/24"
nebula-cert sign -name panel1 -networks "10.90.0.10/24" -groups "servers,panel"
```

Copy to each host only `ca.crt` and its own `.crt` and `.key`, as `/etc/nebula/ca.crt`, `host.crt` and `host.key`. Take `examples/config.yml` of the same tag, set `static_host_map`, `lighthouse` and `firewall`, and save it as `/etc/nebula/config.yml`.

```ini
# /etc/systemd/system/nebula.service
[Unit]
Description=Nebula overlay
Wants=network-online.target
After=network-online.target

[Service]
ExecStart=/usr/local/bin/nebula -config /etc/nebula/config.yml
ExecReload=/bin/kill -HUP $MAINPID
Restart=always

[Install]
WantedBy=multi-user.target
```

| Task | How |
|---|---|
| Test the config | `sudo nebula -test -config /etc/nebula/config.yml` |
| Add a host | sign a new certificate, copy three files, start the unit |
| Remove a host | put its fingerprint (`nebula-cert print -path host.crt`) under `pki.blocklist` on **every** host, reload |
| Backup | `ca.key` and `ca.crt` offline and encrypted. All other files can be made again |
| Upgrade | replace the binaries, lighthouses one after the other. Impact: that host is off the overlay for seconds |
| Uninstall | disable the unit, delete `/etc/nebula` and the binaries |

**Traps**
- The CA lasts **one year** by default. When it ends, the whole network stops at once. Put the date in your calendar and roll out a second CA early.
- Whoever has `ca.key` owns the network. Never copy it to a server.
- Incoming traffic is denied until a firewall rule allows it. Keep SSH on the public address until the overlay is proven, or you lock yourself out.
- Since 1.12 a wrong entry in the blocklist stops the service from starting. Run the test command before you reload many hosts.
- The old `-ip` option of `sign` is deprecated. Use `-networks`.

## 14. Streisand (migration only)

**Do not install it.** The repository is archived. The last commit is from 2020-04-12 and it was built for Ubuntu 16.04, which has no free security updates any more. The site and videos still rank in search results.

An old Streisand server may run OpenConnect, OpenVPN with stunnel, Shadowsocks, SSH, WireGuard and a Tor bridge at the same time.

1. List what people really use: `ss -tulpn`, `wg show`, and the logs of the last month.
2. Build a **new** server with a current tool. Do not upgrade the old system in place.
3. Choose the replacement:

| Old part | New choice |
|---|---|
| WireGuard | [wg-easy](wg-easy.md) or angristan's script |
| OpenVPN with stunnel | [OpenVPN runbook](openvpn.md), or a TLS method from [direct methods](../direct/README.md) |
| Shadowsocks with plugin | [Trojan, VMess, Shadowsocks](../direct/trojan-vmess-shadowsocks.md) |
| OpenConnect | ocserv in [this guide](../direct/openvpn-l2tp-ikev2-sstp.md) |
| Tor bridge | [censorship tools](../direct/censorship-tools.md) |

4. Give out **new** keys. Do not copy old ones from an unpatched host.
5. Run both for one or two weeks, then switch off the old server and delete its disk.

## 15. Troubleshooting

| Symptom | Likely cause | Check |
|---|---|---|
| WireGuard shows no handshake | Port closed at the hoster, wrong endpoint, or UDP blocked | `wg show`, then `tcpdump -ni any udp port 51820` on the server while the client connects |
| Handshake, but no internet | No forwarding or NAT | `sysctl net.ipv4.ip_forward`, then `iptables -t nat -S` or `nft list ruleset` |
| Connects, some pages hang | MTU | Set 1280 in the client and compare |
| Works, then goes silent on mobile | NAT timer | `PersistentKeepalive = 25` in the client |
| Two devices disconnect each other | Same file on both | One client per device |
| IKEv2 fails on Windows only | Certificate or cipher setting on the client | Upstream's IKEv2 page, then `journalctl -u ipsec` |
| OpenVPN: `VERIFY ERROR` or `CRL has expired` | Certificate or revocation list end date | `openssl crl -in /etc/openvpn/server/crl.pem -noout -nextupdate` |
| After a reboot nothing works | Unit not enabled, or rules not loaded | `systemctl is-enabled wg-quick@wg0`, `systemctl --failed` |
| Works abroad, fails in one country | Protocol filter | [Diagnostic procedure](../../references/filtering-worldwide.md#6-diagnostic-procedure-for-any-country) |

From a filtered country, none of these tools is the first choice. Plain WireGuard, OpenVPN and IPsec are the first protocols a DPI box names. Use them for servers, staff in free countries and private networks, and use [VLESS Reality](../direct/vless-reality.md), [AmneziaWG](amneziawg.md) or [a CDN transport](../direct/xhttp-ws-grpc-cdn.md) for people behind a filter.

The sources are the repositories in section 2, read at the pinned versions, and the vendor docs linked in each section.
