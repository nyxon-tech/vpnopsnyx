# MikroTik RouterOS: User Manager, PPP and WireGuard users

**Source:** https://manual.mikrotik.com/docs (the old help.mikrotik.com pages redirect here)
**Trust:** `verified`, `official`. **Licence:** proprietary, the licence level limits sessions.
**Upstream activity:** manual covers RouterOS 7.26 (checked 2026-12-16).
**One line:** a router or CHR virtual machine that can hold VPN users itself, or through its own RADIUS server, User Manager.

- **Choose it** for L2TP, SSTP, PPPoE or hotspot users with quota and validity, or when the network is already MikroTik.
- **Do not choose it** for Xray protocols or subscriptions.
- **Before any firewall or address change** press Ctrl+X in the terminal (Safe Mode). If you lose the session, the change is undone.

## 1. What is on this router?

```routeros
/system/resource/print
/system/package/print
/ppp/active/print count-only
/user-manager/print
/radius/print
/interface/wireguard/print
/ip/service/print
```

`/radius/print` and `/user-manager/router/print` show the shared secret in some versions. Do not paste them.

| Need | Use | Quota | Validity |
|---|---|---|---|
| A few fixed users | PPP secrets (section 3) | per session only | no |
| Selling plans | User Manager (section 2) | yes | yes, also from first login |
| WireGuard peers | section 4 | no | no, disable by script |

## 2. User Manager (RouterOS 7)

A separate package, `user-manager`. Not available on SMIPS devices. Installing a package needs a **reboot: every user drops**.

```routeros
/user-manager/set enabled=yes
/user-manager/router/add name=self address=127.0.0.1 shared-secret=<SECRET>
/radius/add address=127.0.0.1 secret=<SECRET> service=ppp
/radius/incoming/set accept=yes
/ppp/aaa/set use-radius=yes interim-update=1m

/user-manager/limitation/add name=50g transfer-limit=50G rate-limit-rx=5M rate-limit-tx=10M
/user-manager/profile/add name=30d-50g validity=30d starts-when=first-auth
/user-manager/profile-limitation/add profile=30d-50g limitation=50g
/user-manager/user/add name=u1001 password=<PASSWORD> shared-users=1
/user-manager/user-profile/add user=u1001 profile=30d-50g
/user-manager/set use-profiles=yes
```

| Task | Command |
|---|---|
| Renew | `/user-manager/user-profile/add user=u1001 profile=30d-50g` |
| Usage | `/user-manager/user/monitor [find name=u1001] once` |
| Sessions | `/user-manager/session/print detail where user=u1001` |
| RADIUS errors | `/user-manager/router/monitor [find name=self] once` |
| Block | `/user-manager/user/disable [find name=u1001]`, then `/ppp/active/remove [find name=u1001]` |

Traps:

- `use-profiles=yes` applies to **everyone**. A user with no profile is refused at once. If router logins use RADIUS too, you can lock admins out. Keep one local admin.
- `starts-when=first-auth` is start at first use. `assigned` starts now.
- `rate-limit-rx` is the **user's upload**.
- A quota only cuts a live user with interim updates **and** `/radius/incoming accept=yes`. Without both the user stays connected.
- Some users report quotas not holding after a reconnect in 7.22.1 `unverified`. Test on your version.
- IPsec traffic ignores the rate limit.

**Backup trap: `/system/backup` and `/export` do not contain the User Manager database.**

```routeros
/user-manager/database/save name=um-backup overwrite=yes
/system/backup/save name=router password=<PASSWORD>
/export file=router-config
/file/print where name~"um-backup|router"
```

Copy all three off the router. Restore on a spare CHR with `/user-manager/database/load name=um-backup`. **It replaces the whole database.** Data from RouterOS 6 comes in with `/user-manager/database/migrate-legacy-db database-path=user-manager`.

## 3. PPP users without RADIUS

```routeros
/ip/pool/add name=vpn ranges=10.20.0.10-10.20.0.250
/ppp/profile/add name=vpn local-address=10.20.0.1 remote-address=vpn rate-limit=5M/10M only-one=yes
/ppp/secret/add name=u1001 password=<PASSWORD> profile=vpn service=l2tp
/interface/l2tp-server/server/set enabled=yes default-profile=vpn use-ipsec=required ipsec-secret=<PSK>
/ppp/active/print where name=u1001
/ppp/active/remove [find name=u1001]
```

L2TP needs UDP 500, 4500 and 1701. `limit-bytes-in` and `limit-bytes-out` start again with **each** session, so they are not a monthly quota. Disabling a secret does not end a live session.

## 4. WireGuard peers

```routeros
/interface/wireguard/add name=wg1 listen-port=13231
/ip/address/add address=10.30.0.1/24 interface=wg1
/interface/wireguard/peers/add interface=wg1 name=u1001 public-key="<CLIENT_PUBLIC_KEY>" allowed-address=10.30.0.2/32
/interface/wireguard/peers/print detail where name=u1001
/interface/wireguard/peers/disable [find name=u1001]
```

`show-client-config` prints a config and QR code when the router holds the client's key. Look at `last-handshake` for life signs.

## 5. REST API

`https://ROUTER/rest/...`, Basic login, RouterOS 7.1 or later. Needs `www-ssl` with a certificate. Make a user group with only `read,write,api,rest-api`, and limit the service to the bot's address:

```routeros
/ip/service/set www-ssl certificate=<CERT> disabled=no address=203.0.113.10/32
/ip/service/set www disabled=yes
```

```bash
# operator writes /root/.ros-netrc, mode 600
curl -sS -m 20 --netrc-file /root/.ros-netrc https://router.example.com/rest/ppp/active
curl -sS -m 20 --netrc-file /root/.ros-netrc -H 'Content-Type: application/json' \
  -X PUT https://router.example.com/rest/user-manager/user -d '{"name":"u1001","password":"<PASSWORD>"}'
curl -sS -m 20 --netrc-file /root/.ros-netrc -H 'Content-Type: application/json' \
  -X POST https://router.example.com/rest/user-manager/user/print -d '{".query":["name=u1001"]}'
```

| Verb | Action |
|---|---|
| GET | print |
| PUT | add |
| PATCH `/ID` | set |
| DELETE `/ID` | remove |
| POST | any command |

Every value is a **string**, also numbers and booleans. Ids look like `*1`. Without `Content-Type` you get 415.

## 6. Troubleshooting

| Symptom | Likely cause | Check | Fix |
|---|---|---|---|
| RADIUS timeout | Secret differs or the router entry is missing | `/radius/monitor 0 once`, `/log/print where topics~"radius"` | Same secret, right address |
| All users refused after a change | `use-profiles=yes` without profiles | `/user-manager/user-profile/print` | Assign profiles, or set it to `no` |
| Quota passed, still online | No interim update or CoA | `/ppp/aaa/print`, `/radius/incoming/print` | Section 2 |
| User missing after a restore | Database was not in the backup | | Load the `.umb` file |
| L2TP connects, no internet | NAT rule or DNS missing | `/ip/firewall/nat/print` | Masquerade the pool |
| Sites load half way | MTU | `max-mtu` on the server | Use 1400 and clamp MSS |
| No more users than N | Licence level | `/system/license/print` | Upgrade the licence |

## 7. Use from a filtered country

> Collected in Iran. The relay pattern is the same elsewhere; what gets blocked is not: [Russia](../../references/russia-filtering.md), [China](../../references/china-filtering.md).

A MikroTik in Iran is often a good **entry**: users connect inside the country with L2TP or SSTP, and the router sends their traffic to the exit through a tunnel ([gre.md](../tunnels/gre.md), [tunnels.md](../../references/tunnels.md)). L2TP straight to a foreign address is often blocked. Never leave Winbox (8291), API (8728, 8729), WebFig or DNS open to the internet. An open resolver here is used in attacks. See [firewall.md](../security/firewall.md).
