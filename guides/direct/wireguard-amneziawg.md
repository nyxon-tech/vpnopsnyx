# WireGuard, AmneziaWG and WARP

**Source:** https://www.wireguard.com, https://github.com/amnezia-vpn (amneziawg-go, amneziawg-linux-kernel-module, amneziawg-tools, amnezia-client), https://github.com/ViRb3/wgcf
**Trust:** WireGuard and AmneziaWG `official`. wgcf `third-party`, unofficial client for Cloudflare WARP.
**Licence:** WireGuard tools GPL-2.0, amneziawg-go MIT, kernel module GPL-2.0, wgcf MIT.
**Upstream activity:** amneziawg-go 2026-12-09, kernel module 2026-11-13, amneziawg-tools v3.1.20260812, wgcf v2.3.1 (2026-10-11). Checked 2026-12-16.
**One line:** kernel-level VPN over UDP. Fast and simple, easy to recognise unless it is the AmneziaWG variant.

- **Choose WireGuard** between two foreign servers, or where nobody filters.
- **Choose AmneziaWG** when plain WireGuard handshakes are blocked but UDP itself passes.
- **Choose neither** when UDP flows die after a few packets. No parameter fixes that. Test: [hysteria2-tuic.md](hysteria2-tuic.md#1-does-udp-survive-on-this-path).
- WireGuard as a relay link: [../tunnels/wireguard.md](../tunnels/wireguard.md) and [../../references/tunnels.md](../../references/tunnels.md#10-wireguard-through-relays).

## 1. Facts

| Item | WireGuard | AmneziaWG |
|---|---|---|
| Packages | `wireguard-tools` | `amneziawg` (PPA), `amneziawg-dkms` and `amneziawg-tools` (COPR) |
| Commands | `wg`, `wg-quick` | `awg`, `awg-quick` |
| Config | `/etc/wireguard/wg0.conf` | `/etc/amnezia/amneziawg/awg0.conf` |
| Service | `wg-quick@wg0` | `awg-quick@awg0` |
| User space | `wireguard-go` | `amneziawg-go`, control socket in `/var/run/amneziawg/` |
| Port | UDP 51820 by habit | Any UDP port |

## 2. WireGuard server

```bash
apt-get update && apt-get install -y wireguard-tools qrencode
umask 077
cd /etc/wireguard
wg genkey | tee server.key | wg pubkey > server.pub
wg genkey | tee user-1.key | wg pubkey > user-1.pub
wg genpsk > user-1.psk
ip -4 route show default          # note the outgoing interface name
```

`/etc/wireguard/wg0.conf` (replace `eth0` and the key placeholders):

```ini
[Interface]
Address = 10.66.0.1/24
ListenPort = 51820
PrivateKey = SERVER_PRIVATE_KEY
PostUp = sysctl -w net.ipv4.ip_forward=1
PostUp = iptables -t nat -A POSTROUTING -s 10.66.0.0/24 -o eth0 -j MASQUERADE
PostUp = iptables -I FORWARD -i wg0 -j ACCEPT; iptables -I FORWARD -o wg0 -j ACCEPT
PostDown = iptables -t nat -D POSTROUTING -s 10.66.0.0/24 -o eth0 -j MASQUERADE
PostDown = iptables -D FORWARD -i wg0 -j ACCEPT; iptables -D FORWARD -o wg0 -j ACCEPT

[Peer]
# user-1
PublicKey = USER_1_PUBLIC_KEY
PresharedKey = USER_1_PSK
AllowedIPs = 10.66.0.2/32
```

Client file:

```ini
[Interface]
PrivateKey = USER_1_PRIVATE_KEY
Address = 10.66.0.2/32
DNS = 1.1.1.1
MTU = 1280

[Peer]
PublicKey = SERVER_PUBLIC_KEY
PresharedKey = USER_1_PSK
Endpoint = 203.0.113.10:51820
AllowedIPs = 0.0.0.0/0, ::/0
PersistentKeepalive = 25
```

```bash
systemctl enable --now wg-quick@wg0
wg show
qrencode -t ansiutf8 < user-1.conf
```

Add a user without dropping the others:

```bash
wg syncconf wg0 <(wg-quick strip wg0)
```

`systemctl restart wg-quick@wg0` drops everybody for a moment. Rollback: restore `wg0.conf` and run `syncconf` again.

One key per device. Two devices with one key steal the session from each other every few seconds.

## 3. AmneziaWG install

The upstream module README gives these steps for Ubuntu. `deb-src` must be enabled, because DKMS builds against your kernel source.

```bash
apt-get install -y software-properties-common python3-launchpadlib gnupg2 linux-headers-$(uname -r)
add-apt-repository ppa:amnezia/ppa
apt-get install -y amneziawg
modprobe amneziawg && awg --version
```

A kernel upgrade rebuilds the module. Keep headers installed, and check `dkms status` before you reboot a production server. No module (container, OpenVZ, LXC)? Use `amneziawg-go`.

The Amnezia VPN app can also install the server for you over SSH, as Docker containers. Then the files live inside the container, not in `/etc`.

## 4. AmneziaWG parameters

| Parameter | Meaning | Must match on both sides | Guidance from upstream |
|---|---|---|---|
| `Jc` | Number of junk packets before a handshake | No | 1 to 128, recommended 4 to 12 |
| `Jmin`, `Jmax` | Size range of junk packets | No | Recommended 8 and 80. `Jmax` below the path MTU |
| `S1`, `S2` | Random bytes before init and response | **Yes** | 15 to 150, and `S1 + 56` must not equal `S2` |
| `S3`, `S4` | Same for cookie and data packets | **Yes** | Version 2.0 and later. `S4` costs MTU on every packet |
| `H1` to `H4` | Message type numbers | **Yes** | Unique, 5 to 2147483647. From 2.0 a range `a-b`, ranges must not overlap |
| `I1` to `I5` | Custom packets sent before the handshake | No | Client side. Tags `<b 0x..>`, `<r N>`, `<rd N>`, `<rc N>`, `<t>` |
| `HeaderProtectionKey` | Encrypts header fields | **Yes** | Version 3. Needs `S1` to `S4` of at least 12 |
| `ContentPaddingAddition` | Random padding inside data | No | Version 3. Better on both |
| `RandomTrailers` | Random bytes after packets | **Yes** | 3.1. Use equal `S1` to `S4` |
| `DisableCookies` | No cookie replies | No | 3.1. Removes protection against handshake floods |

With `Jc`, `S*` at 0 and `H1` to `H4` at 1, 2, 3, 4 it is plain WireGuard.

Pick the set by the **oldest app** you must support. An old app that meets an unknown key refuses the file. Upstream does not publish a full version-to-key table, so the split below is **(verify)** with one test file per app.

| Set | Keys |
|---|---|
| 1.x apps | `Jc Jmin Jmax S1 S2 H1 H2 H3 H4` |
| 1.5 | adds `I1` to `I5` |
| 2.0 | adds `S3 S4` and header ranges |
| 3.x | adds header protection, padding, timing ranges, trailers |

Server example for the widest support. Use your own random numbers: a copied example becomes a fingerprint.

```ini
[Interface]
Address = 10.77.0.1/24
ListenPort = 38271
PrivateKey = SERVER_PRIVATE_KEY
Jc = 6
Jmin = 8
Jmax = 80
S1 = 47
S2 = 118
H1 = 1203948571
H2 = 873465120
H3 = 1984756301
H4 = 456123789
```

The client carries the same `S*` and `H*` in its own `[Interface]`. The rest (peers, NAT, MTU) is as in section 2, with `awg` and `awg-quick`.

```bash
systemctl enable --now awg-quick@awg0
awg show
```

Changing `S*` or `H*` on a live server cuts every existing client at once. Build a second interface on another port, move users, then remove the first.

## 5. WARP as an outbound

Use it on the exit server when a site rejects the datacentre address. It changes the exit address for chosen sites. It is **not** a way to hide the server, and direct WARP from Iran is often blocked.

```bash
mkdir -p /root/wgcf && cd /root/wgcf && umask 077
# place the wgcf v2.3.1 binary for your CPU from the GitHub release here and check its checksum
./wgcf register
./wgcf generate        # writes wgcf-profile.conf, MTU 1280
```

`wgcf-account.toml` and the profile hold keys. Keep mode 0600 and out of tickets. By registering you accept Cloudflare's WARP terms: the operator decides that, not the agent.

Never run `wg-quick up` with that profile on a production server: `AllowedIPs = 0.0.0.0/0` moves the default route and can cut your SSH. Use the keys inside Xray instead:

```json
{
  "tag": "warp",
  "protocol": "wireguard",
  "settings": {
    "secretKey": "PRIVATE_KEY_FROM_PROFILE",
    "address": ["172.16.0.2/32", "IPV6_FROM_PROFILE/128"],
    "peers": [
      {
        "publicKey": "PEER_PUBLIC_KEY_FROM_PROFILE",
        "endpoint": "engage.cloudflareclient.com:2408",
        "allowedIPs": ["0.0.0.0/0", "::/0"]
      }
    ],
    "mtu": 1280,
    "noKernelTun": true
  }
}
```

- `noKernelTun: true` is needed in containers and avoids routing table conflicts.
- 3x-ui has a WARP button in its Xray settings that writes the same outbound.
- sing-box: WireGuard is an `endpoint`, the old WireGuard outbound was removed in 1.13.
- Route only the needed sites: [routing-and-outbounds.md](routing-and-outbounds.md#5-send-chosen-sites-through-warp).
- Check with a client through that outbound: `https://www.cloudflare.com/cdn-cgi/trace` must show `warp=on`.

## 6. Troubleshooting

| Symptom | Likely cause | Check | Fix |
|---|---|---|---|
| No handshake at all | Port closed, wrong key, UDP blocked | `tcpdump -ni any udp port 51820` on the server | No packets: firewall or filtering. Packets: keys |
| Handshake, no internet | Forwarding or NAT | `sysctl net.ipv4.ip_forward`, `iptables -t nat -vnL POSTROUTING` | Correct interface name in the NAT rule |
| Handshake for a few seconds, then only upload counts | Filter drops data after the handshake | `wg show` transfer, tcpdump both ends | AmneziaWG, then a TCP method |
| Small sites open, large pages hang | MTU | Set client MTU 1280, then 1200 | Keep the working value |
| Sites do not open, IPs do | DNS blocked or wrong | `DNS =` line | 1.1.1.1 through the tunnel, or own resolver |
| Two devices take turns | Shared key | `wg show` endpoint flips | One key per device |
| AmneziaWG handshakes fail, packets arrive | `S*` or `H*` differ | Compare both files | Same values |
| App refuses the file | Newer parameter than the app knows | App version | Update the app, or use the 1.x set |
| `Unable to modify interface: Protocol not supported` or unknown device type | Module not loaded after a kernel update | `dkms status`, `modprobe amneziawg` | Install headers, rebuild |
| IPv6 sites leak or stall | `::/0` routed, no IPv6 on the server | `curl -6` | Add IPv6 NAT or remove the IPv6 address, keep `::/0` blocked |
| Android disconnects at night | Battery saver | App settings | Exclude the app, keepalive 25 |

## 7. Use from a filtered country

> Collected in Iran. The relay pattern is the same elsewhere; what gets blocked is not: [Russia](../../references/russia-filtering.md), [China](../../references/china-filtering.md).

- Plain WireGuard to a foreign address is recognised from its fixed header and packet sizes. Expect seconds to days.
- AmneziaWG helps against recognition, not against a general UDP limit or an IP block.
- Amnezia reports (2026, their own data) that version 2 with split tunnelling still carries users on mobile carriers in some provinces. Test it on your customers' carriers.
