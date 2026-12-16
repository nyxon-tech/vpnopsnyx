# SoftEther VPN runbook

**Source:** https://github.com/SoftEtherVPN/SoftEtherVPN_Stable and https://github.com/SoftEtherVPN/SoftEtherVPN (developer edition)
**Trust:** `verified`, `official`. **Licence:** Apache-2.0.
**Upstream activity:** stable v4.44-9807-rtm (published 2025-05-07; GitHub still marks v4.41-9787-rtm as "latest", so pick the tag by hand); developer edition 5.2.5192, last push 2026-12-09 (checked 2026-12-16).
**One line:** one server that speaks its own HTTPS VPN, L2TP/IPsec, SSTP and OpenVPN, with users in "virtual hubs".

- **Choose it** for L2TP and SSTP users who want no extra app, or to link offices.
- **Do not choose it** to sell by traffic. Users have an expiry date and speed limits but **no traffic quota**. A bot must add up usage and block the user.
- Use the **stable** edition in production. The developer edition adds WireGuard and is labelled experimental.

## 1. Facts

| Item | Stable from the archive | Developer package |
|---|---|---|
| Dir | where you unpack it, by habit `/usr/local/vpnserver` | distribution paths |
| Config | `vpn_server.config` in the same dir | same name, package state dir **(verify)** |
| Control | `./vpnserver start`, `stop` | `softether-vpnserver.service` |
| Admin tool | `vpncmd` | `vpncmd` |
| Container | `softethervpn/vpnserver:stable` | `softethervpn/vpnserver:latest` |
| Ports | TCP 443, 992, 1194, 5555; UDP 500, 4500, 1701 for L2TP; UDP 1194 for OpenVPN | same |

The config file is rewritten by the running server. **Stop it before you edit by hand**, or use `ConfigSet`.

## 2. Install and harden

1. Download the archive from the project's GitHub releases. Read the release note. Unpack to `/usr/local/vpnserver`, run `make`, and write a systemd unit with `Type=forking`.
2. The operator sets the server password at once. A new server has **no** password.

```text
vpncmd localhost:5555 /SERVER
ServerPasswordSet
HubCreate VPN
HubDelete DEFAULT
Hub VPN
SecureNatEnable
IPsecEnable /L2TP:yes /L2TPRAW:no /ETHERIP:no /PSK:<PSK> /DEFAULTHUB:VPN
VpnAzureSetEnable no
KeepDisable
ListenerDelete 992
```

Dynamic DNS registers a public name for your server by default. To turn it off, stop the server and set `bool Disable true` inside `declare DDnsClient` in the config. A quick way to see the current name is `DynamicDnsGetStatus`. Open 5555 to admins only.

`SecureNatEnable` is easy but slow. For many users make a local bridge with a tap device and normal NAT.

## 3. Daily commands

Run inside `vpncmd ... /SERVER`, after `Hub VPN`:

| Task | Command |
|---|---|
| Add a user | `UserCreate u1001 /GROUP:none /REALNAME:none /NOTE:none`, then `UserPasswordSet u1001` |
| Expiry | `UserExpiresSet u1001 /EXPIRES:"2027/01/31 00:00:00"` |
| Limits | `UserPolicySet u1001 /NAME:MultiLogins /VALUE:2` |
| Block | `UserPolicySet u1001 /NAME:Access /VALUE:no`, then end the session |
| Sessions | `SessionList`, `SessionDisconnect NAME` (impact: that user drops) |
| Status | `ServerStatusGet`, `UserList`, `UserGet u1001` |
| OpenVPN file | `OpenVpnMakeConfig /root/openvpn-config.zip` |

Changing the expiry does not end a live session.

## 4. API

JSON-RPC 2.0 at `https://HOST:5555/api/`. Headers: `X-VPNADMIN-PASSWORD`, and `X-VPNADMIN-HUBNAME` (empty for the whole server).

```bash
# operator writes /root/.se-auth, mode 600:  X-VPNADMIN-PASSWORD: <PASSWORD>
curl -sS -k -m 20 -H @/root/.se-auth -H 'Content-Type: application/json' https://127.0.0.1:5555/api/ -d '{
 "jsonrpc":"2.0","id":"1","method":"CreateUser","params":{
  "HubName_str":"VPN","Name_str":"u1001","AuthType_u32":1,"Auth_Password_str":"<USER_PASSWORD>",
  "ExpireTime_dt":"2027-01-31T00:00:00.000Z",
  "UsePolicy_bool":true,"policy:Access_bool":true,"policy:MultiLogins_u32":2,
  "policy:MaxDownload_u32":20000000}}'
```

- `AuthType_u32`: 0 **no password at all**, 1 password, 2 to 3 certificate, 4 RADIUS, 5 NT.
- Speed limits are bits per second.
- `GetUser` returns the byte counters. Errors come in `error`, with HTTP 200.
- `SetUser` replaces the user. Read first, change, then write.
- Read it only on localhost or through a tunnel. To switch it off set `DisableJsonRpcWebApi true` in the config.

## 5. Backup, upgrade, rollback

```text
ConfigGet /root/backup/vpn_server.config
```

That single file holds hubs, users, password hashes and keys. Restore test: same version on a spare host, put the file in place before the first start, or `ConfigSet`. **`ConfigSet` restarts the server and drops everyone.** Upgrade: stop, keep the old directory, unpack the new one, copy the config in, start. Rollback: start the old directory with its own config copy.

## 6. Troubleshooting

| Symptom | Likely cause | Check | Fix |
|---|---|---|---|
| L2TP does not connect | UDP 500 and 4500 closed, another IPsec daemon, wrong PSK | `ss -lunp`, firewall | Stop strongSwan or libreswan, open the ports |
| L2TP user is refused | User is in another hub | User name form `user@HUB` | Set the default hub |
| Connected, no internet | SecureNAT off or no bridge | `SecureNatStatusGet` | Enable one, never both |
| SSTP fails on Windows | Certificate name does not match | Browser test on 443 | Install a real certificate with `ServerCertSet` |
| Edits lost | File changed while the server ran | | Stop first |
| Port 443 busy | Another web server | `ss -lntp` | Delete that listener |

## 7. Use from a filtered country

> Collected in Iran. The relay pattern is the same elsewhere; what gets blocked is not: [Russia](../../references/russia-filtering.md), [China](../../references/china-filtering.md).

L2TP, SSTP and plain OpenVPN are easy to detect and often blocked to foreign addresses. Put the entry on a relay inside the country and carry it out through a tunnel. L2TP needs UDP 500 and 4500 from the relay **to one exit**, with the same source mapping for both. Azure and dynamic DNS names may not open there. See [tunnels.md](../../references/tunnels.md) and [iran-filtering.md](../../references/iran-filtering.md).
