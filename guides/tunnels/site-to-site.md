# Site-To-Site VPNs: strongSwan, OpenVPN, SoftEther

Classic VPNs between one relay and one exit. Short file: on most Iranian paths they are easy to recognize and die early. [WireGuard](wireguard.md) is simpler when UDP survives, and
[gre.md](gre.md) is cheaper when protocol 47 passes.

| | strongSwan (IPsec, IKEv2) | OpenVPN | SoftEther |
|---|---|---|---|
| Source | https://github.com/strongswan/strongswan, 6.2.0 | https://github.com/OpenVPN/openvpn, v2.7.10 | https://github.com/SoftEtherVPN/SoftEtherVPN, 5.2.5192 |
| Trust, licence | `verified`, `official`, GPL | `verified`, `official`, GPL-2.0 | `verified`, `official`, Apache-2.0 |
| On the wire | UDP 500 and 4500, or ESP (protocol 50) | UDP or TCP on any port, own handshake | TLS on 443 |
| Speed | kernel, with AES-NI | userspace, or kernel with DCO | userspace |
| Pick it when | ESP passes, or the peer is a router (MikroTik, Cisco) | TCP is the only open protocol and both ends already use it | layer 2 is needed, or only TLS passes |

Checked 2026-12-16. Test ESP like GRE: `tcpdump -ni any 'ip proto 50'` on the far side. All three must be tested with bulk data and again after 24 hours.

## 1. strongSwan with an XFRM interface

`apt-get install -y charon-systemd strongswan-swanctl` on both. The relay dials. `/etc/swanctl/conf.d/exit-de.conf` on the relay, mode 600:

```text
connections {
  exit-de {
    version = 2
    mobike = no
    local_addrs = 203.0.113.10
    remote_addrs = 198.51.100.20
    proposals = aes128gcm16-prfsha256-x25519
    dpd_delay = 15s
    keyingtries = 0
    encap = yes
    if_id_in = 42
    if_id_out = 42
    local { auth = psk
            id = relay-a }
    remote { auth = psk
             id = exit-de }
    children {
      net {
        local_ts = 10.90.0.0/30
        remote_ts = 10.90.0.0/30
        esp_proposals = aes128gcm16-x25519
        start_action = start
        close_action = start
        dpd_action = restart
      }
    }
  }
}
secrets {
  ike-exit { id-1 = relay-a
             id-2 = exit-de
             secret = "REPLACE_WITH_openssl_rand_base64_32" }
}
```

On the exit swap addresses and ids, and set `start_action = none`, `close_action = none`. Then on both (address `10.90.0.1` on the relay, `10.90.0.2` on the exit):

```bash
ip link add ipsec0 type xfrm dev eth0 if_id 42
ip addr add 10.90.0.1/30 dev ipsec0; ip link set ipsec0 mtu 1380 up
systemctl enable --now strongswan; swanctl --load-all; swanctl --list-sas
ping -M do -s 1352 -c 5 10.90.0.2
```

`encap = yes` wraps ESP in UDP 4500. Set it to `no` when protocol 50 passes: less overhead. Put the `ip link` lines in a oneshot unit as in [gre.md](gre.md). Forward user ports to 10.90.0.2 with
[dnat.md](dnat.md).

## 2. OpenVPN, point to point with pinned certificates

Static-key mode (`secret`) is insecure and current versions refuse it by default. On each host make one certificate and print its fingerprint:

```bash
openssl req -x509 -newkey ec -pkeyopt ec_paramgen_curve:secp384r1 -nodes -days 3650 -subj /CN=relay-a -keyout /etc/openvpn/p2p.key -out /etc/openvpn/p2p.crt
chmod 600 /etc/openvpn/p2p.key; openssl x509 -noout -sha256 -fingerprint -in /etc/openvpn/p2p.crt
```

Exit, `/etc/openvpn/server/de.conf`:

```text
dev tun-ir
proto tcp-server
port 8443
tls-server
dh none
ifconfig 10.91.0.2 10.91.0.1
cert /etc/openvpn/p2p.crt
key /etc/openvpn/p2p.key
peer-fingerprint "FINGERPRINT_OF_RELAY"
data-ciphers AES-128-GCM:CHACHA20-POLY1305
keepalive 10 60
persist-tun
```

Relay, `/etc/openvpn/client/de.conf`:

```text
dev tun-de
proto tcp-client
remote 198.51.100.20 8443
nobind
tls-client
ifconfig 10.91.0.1 10.91.0.2
cert /etc/openvpn/p2p.crt
key /etc/openvpn/p2p.key
peer-fingerprint "FINGERPRINT_OF_EXIT"
data-ciphers AES-128-GCM:CHACHA20-POLY1305
keepalive 10 60
persist-tun
```

`systemctl enable --now openvpn-server@de` on the exit, `openvpn-client@de` on the relay. Use `proto udp` when UDP survives: TCP in TCP stalls on loss. Plain OpenVPN is a well-known signature, so run it inside
[wstunnel.md](wstunnel.md) when it resets after the handshake.

## 3. SoftEther cascade

Server install and hardening: [../panels/softether.md](../panels/softether.md). A cascade joins a hub on the relay to a hub on the exit over TLS on TCP 443:

```text
Hub VPN
CascadeCreate de /SERVER:198.51.100.20:443 /HUB:VPN /USERNAME:relay-a
CascadePasswordSet de /PASSWORD:REPLACE /TYPE:standard
CascadeOnline de
CascadeStatusGet de
```

Run these in `vpncmd` against the relay's server. It is a layer 2 join, so turn SecureNAT off on at least one end: two DHCP servers in one segment break both. To get an address on the host, bridge the hub to a tap device
(`BridgeCreate VPN /DEVICE:de /TAP:yes`) and put an address on `tap_de`.

## 4. Troubleshooting

| Symptom | Likely cause | Check | Fix |
|---|---|---|---|
| IKE retransmits, no answer | UDP 500 and 4500 filtered | `tcpdump -ni any udp port 500 or udp port 4500` | other method |
| SA up, no traffic | `if_id` differs, or ESP dropped after the handshake | `ip -s xfrm state`; `ip -d link show ipsec0` | same id, `encap = yes` |
| Small pings pass, transfers hang | MTU | `ping -M do -s 1352` | lower the MTU, MSS clamp |
| OpenVPN resets after TLS hello | recognized by DPI | `tcpdump` | wrap it, or use another method |
| OpenVPN: fingerprint mismatch | certificate made again | log | update `peer-fingerprint` |
| SoftEther: broadcast storm, wrong gateway | two SecureNATs or a loop | `SecureNatStatusGet` | one only, no second cascade back |

Rollback for all: stop and disable the unit on both ends, delete the interface, and start the previous path. No step here changes the default route: keep it so, or you lose SSH.
