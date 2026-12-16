# OpenVPN, L2TP/IPsec, IKEv2, SSTP and AnyConnect (ocserv)

Classic VPN protocols. They matter because corporate devices and system settings already speak them.
Upstream activity checked 2026-12-16.

| Protocol | Server project | Trust | Licence | Last release |
|---|---|---|---|---|
| OpenVPN | https://github.com/OpenVPN/openvpn | `official` | GPL-2.0 | 2.7.10 (2026-12-02) |
| OpenVPN installers | angristan/openvpn-install, Nyr/openvpn-install, hwdsl2/openvpn-install | `third-party` | MIT | pushes in 2026-12 and 2026-09 |
| L2TP/IPsec + IKEv2 | https://github.com/hwdsl2/setup-ipsec-vpn (Libreswan, xl2tpd) | `third-party` | CC BY-SA 3.0 | push 2026-12-13 |
| IKEv2 | https://github.com/strongswan/strongswan | `official` | GPL-2.0 | 6.2.0 (2026-12-07) |
| SSTP and others | https://github.com/SoftEtherVPN/SoftEtherVPN | `official` | Apache-2.0 | 5.2.5192 (2026-11-23) |
| AnyConnect compatible | https://gitlab.com/ocserv/ocserv | `official` | GPL-2.0 or later | 1.6.1 (2026-12-05). The GitHub copy is an archive from 2021 |

## 1. Which one

| Need | Use | Why |
|---|---|---|
| File per user, works on every system | OpenVPN | One `.ovpn`, good apps |
| Built-in client on iOS, macOS, Windows | IKEv2 | No app needed with a profile |
| UDP blocked, TLS on 443 only | ocserv | TLS first, DTLS is optional |
| Old device that has only L2TP | L2TP/IPsec | Compatibility only |
| Windows without any app | SSTP or IKEv2 | SSTP runs on TCP 443 |
| Customers inside Iran | None of these first | Fixed ports or known framing. Use [vless-reality.md](vless-reality.md), then ocserv |

PPTP is broken cryptography. Do not deploy it.

## 2. OpenVPN

### Install (reviewed)

```bash
curl -fsSL -o openvpn-install.sh https://raw.githubusercontent.com/angristan/openvpn-install/COMMIT_SHA/openvpn-install.sh
less openvpn-install.sh
chmod +x openvpn-install.sh
./openvpn-install.sh install --port 443 --protocol tcp --dns cloudflare --no-client
```

Upstream says the command interface may change between versions, so pin a commit. It supports Debian 12 and later, Ubuntu 22.04 and later, and the RHEL family from 8.

### Daily commands

```bash
./openvpn-install.sh client add user-1            # writes a .ovpn file in the home directory
./openvpn-install.sh client list --format json
./openvpn-install.sh client revoke user-1         # disconnects at once
./openvpn-install.sh client renew user-1 --cert-days 365
./openvpn-install.sh server status
./openvpn-install.sh server renew
systemctl list-units 'openvpn*' --no-pager         # find the real unit name first
```

Back up the whole `/etc/openvpn` directory (mode 0600, it holds the CA key). Restore test: unpack it on a spare VM and start the unit.

### Notes

- UDP 1194 is faster. TCP 443 passes more networks, and slows down on loss (TCP inside TCP).
- `tls-crypt` hides the OpenVPN handshake contents. It does **not** make it look like HTTPS: the framing is still recognisable.
- To hide it, carry it inside TLS (stunnel) or another tunnel. At that point VLESS is simpler.
- `AUTH_FAILED`, `TLS key negotiation failed to occur within 60 seconds` and `Cannot resolve host` are the three lines to look for in a customer's log.

## 3. L2TP/IPsec and IKEv2 with the hwdsl2 script

`vpnsetup.sh` is only a loader: it fetches the real script from `master`, so pinning it pins nothing. To run what you read, download the script for your system from a fixed commit: [self-hosted-classics.md](../panels/self-hosted-classics.md).

```bash
curl -fsSL -o vpnsetup.sh https://raw.githubusercontent.com/hwdsl2/setup-ipsec-vpn/master/vpnsetup.sh
less vpnsetup.sh
sh vpnsetup.sh          # generates a random PSK, user and password and prints them once
ikev2.sh -h             # IKEv2 helper: add, export, list, revoke clients
```

| Item | Value |
|---|---|
| Ports | UDP 500 and 4500 |
| PSK | `/etc/ipsec.secrets` |
| L2TP users | `/etc/ppp/chap-secrets` |
| IPsec XAuth users | `/etc/ipsec.d/passwd` |
| Services | `ipsec`, `xl2tpd` |
| Status | `ipsec status`, `ipsec trafficstatus` |
| IKEv2 client files | `.p12` (Windows, Linux), `.mobileconfig` (iOS, macOS), `.sswan` (Android strongSwan app) |

- Run it on a server without another IPsec stack. It rewrites firewall and sysctl settings; the script keeps backups with an `.old-date` suffix.
- Android 12 and later have no built-in L2TP. New devices need IKEv2.
- Two L2TP clients behind one home router often break each other. IKEv2 does not have this problem.
- Uninstalling deletes all VPN configuration for good.

## 4. IKEv2 with strongSwan (password users)

Use a public certificate, so customers need no CA file.

```bash
apt-get install -y strongswan-swanctl charon-systemd libcharon-extra-plugins libstrongswan-extra-plugins
install -m 0644 /etc/letsencrypt/live/vpn.example.com/cert.pem      /etc/swanctl/x509/vpn.pem
install -m 0644 /etc/letsencrypt/live/vpn.example.com/chain.pem     /etc/swanctl/x509ca/chain.pem
install -m 0600 /etc/letsencrypt/live/vpn.example.com/privkey.pem   /etc/swanctl/private/vpn.pem
```

`/etc/swanctl/conf.d/rw.conf`:

```text
connections {
  rw {
    version = 2
    proposals = aes256-sha256-modp2048,aes256gcm16-prfsha384-ecp384,default
    pools = v4
    send_cert = always
    local {
      auth = pubkey
      certs = vpn.pem
      id = vpn.example.com
    }
    remote {
      auth = eap-mschapv2
      eap_id = %any
    }
    children {
      rw {
        local_ts = 0.0.0.0/0
        esp_proposals = aes256gcm16,aes256-sha256,default
        rekey_time = 0
      }
    }
  }
}
pools {
  v4 {
    addrs = 10.88.0.0/24
    dns = 1.1.1.1
  }
}
secrets {
  eap-user1 {
    id = user-1
    secret = "REPLACE_PASSWORD"
  }
}
```

```bash
systemctl enable --now strongswan
swanctl --load-all
swanctl --list-conns; swanctl --list-sas
swanctl --log
sysctl -w net.ipv4.ip_forward=1
iptables -t nat -A POSTROUTING -s 10.88.0.0/24 -o eth0 -j MASQUERADE
```

- `swanctl --load-all` keeps existing sessions. Use it after every certificate renewal, from a renewal hook that also copies the files.
- Windows proposes a weak group (modp1024) unless its registry value `NegotiateDH2048_AES256` is set. Do not add modp1024 on the server: change the client, with `Set-VpnConnectionIPsecConfiguration` or the registry value.
- `rekey_time = 0` avoids the Windows behind NAT rekey failure (error 13863).
- The EAP plugin for MSCHAPv2 must be installed, and MD4 must be available (`md4` or `openssl` plugin).

## 5. ocserv (Cisco AnyConnect, OpenConnect)

```bash
apt-get install -y ocserv
cp -a /etc/ocserv/ocserv.conf /etc/ocserv/ocserv.conf.orig
```

Set these lines in `/etc/ocserv/ocserv.conf`:

```ini
auth = "plain[passwd=/etc/ocserv/ocpasswd]"
tcp-port = 443
udp-port = 443
server-cert = /etc/letsencrypt/live/vpn.example.com/fullchain.pem
server-key = /etc/letsencrypt/live/vpn.example.com/privkey.pem
ipv4-network = 10.99.0.0/24
dns = 1.1.1.1
route = default
tunnel-all-dns = true
max-clients = 128
max-same-clients = 2
try-mtu-discovery = true
dpd = 90
mobile-dpd = 1800
use-occtl = true
cisco-client-compat = true
camouflage = true
camouflage_secret = "REPLACE_SECRET"
camouflage_realm = "Files"
```

```bash
ocserv -t -c /etc/ocserv/ocserv.conf
ocpasswd -c /etc/ocserv/ocpasswd user-1      # asks for the password
systemctl restart ocserv
occtl show users
occtl disconnect user user-1
```

- With `camouflage`, customers connect to `https://vpn.example.com/?REPLACE_SECRET`. Anyone else sees a normal login prompt, or a 404 without a realm.
- Lock a user with `ocpasswd -c FILE -l user-1`, unlock with `-u`, delete with `-d`.
- Comment out `udp-port` where DTLS flows are dropped, otherwise clients connect and then stall.
- NAT and `ip_forward` as in section 4, with `10.99.0.0/24`.
- A restart drops all sessions. After certificate renewal `systemctl reload ocserv` is enough (verify on your package).
- Apps: Cisco Secure Client (iOS, Android, desktop) and OpenConnect. Cisco's licence covers its own servers only, so recommend OpenConnect where possible.

## 6. SSTP with SoftEther

SoftEther also speaks L2TP, OpenVPN and its own protocol. SSTP needs TCP 443 and a certificate whose name equals the host name the customer types.

```bash
vpncmd localhost /SERVER /CMD ServerInfoGet
vpncmd localhost /SERVER /CMD ProtoOptionsGet SSTP
vpncmd localhost /SERVER /CMD ProtoOptionsSet SSTP /NAME:Enabled /VALUE:true
vpncmd localhost /SERVER /ADMINHUB:DEFAULT /CMD UserList
```

- The `ProtoOptions` commands belong to version 5. The old `SstpEnable` command is not in its command table. Take the protocol and option names from the `ProtoOptionsGet` output (verify `SSTP` and `Enabled` on your build).
- Set the administrator password at first start. The management interface is on the same listeners (443, 992, 5555): close 992 and 5555 to the world.
- Enable SecureNAT only on small servers. It is user-space and slow. A local bridge with normal NAT scales better.
- Windows: Settings, VPN, type SSTP. No app needed. Other systems need a third-party client.

## 7. Troubleshooting

| Symptom | Likely cause | Check | Fix |
|---|---|---|---|
| OpenVPN: `TLS key negotiation failed` | Port closed or protocol filtered | `tcpdump` on the server port | TCP 443, else another method |
| OpenVPN: connects, no internet | NAT or forwarding | `iptables -t nat -vnL POSTROUTING` | Right interface |
| OpenVPN: certificate expired | Client or server certificate | `client list`, `server renew` | Renew, send a new file |
| Windows IKEv2 13801 (verify code) | Certificate not trusted, or wrong name | Name typed by the user equals the certificate | Public certificate, send the chain |
| Windows IKEv2 13868 (verify code) | No common proposal | `swanctl --log` shows proposals | Section 4 note on DH groups |
| Windows 809 | UDP 500/4500 blocked or NAT registry value missing | `tcpdump -ni any 'udp port 500 or udp port 4500'` | Other network or other protocol |
| IKEv2: iPhone stops after hours | Rekey mismatch | `swanctl --log` at that time | `rekey_time = 0`, default proposals |
| IKEv2: user rejected, password right | EAP plugin missing, or `DOMAIN\user` sent | Log: `loading EAP_MSCHAPV2 method failed` | Install the plugin, type the plain user name |
| L2TP: second user in one house kicks the first | NAT limit of L2TP | `ipsec status` | IKEv2 |
| ocserv: connects, then no traffic | DTLS dropped or MTU | Client statistics: DTLS yes or no | Disable UDP, lower MTU |
| ocserv: `Login failed` with camouflage | URL without the secret | Server log | Full URL |
| SSTP: 0x800B0109 | Untrusted certificate | Browser test of the same host | Public certificate |

## 8. Use from a filtered country

> Collected in Iran. The relay pattern is the same elsewhere; what gets blocked is not: [Russia](../../references/russia-filtering.md), [China](../../references/china-filtering.md).

- UDP 500, 4500 and 1194 are the first ports to close, and OpenVPN is recognised on any port.
- TLS-based ones (ocserv, SSTP) share the fate of any TLS server: IP or domain block. ocserv with camouflage is the best of this page.
- To pass a relay: forward TCP 443 raw for ocserv and SSTP. For IKEv2 forward UDP 500 **and** 4500, and keep the certificate name equal to the name the customer types.
- Do not sell only these. Add one method from the top of [README.md](README.md#decision-table).
