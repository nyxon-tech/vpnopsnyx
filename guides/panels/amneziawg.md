# AmneziaWG and self-hosted Amnezia runbook

**Source:** https://github.com/amnezia-vpn/amnezia-client, https://github.com/amnezia-vpn/amneziawg-linux-kernel-module, https://github.com/amnezia-vpn/amneziawg-go
**Trust:** `verified`, `official`. **Licence:** client GPL-3.0, kernel module GPL-2.0, Go version MIT.
**Upstream activity:** client 5.1.1 (build 10), last push 2026-12-16; kernel module 2026-11-13; Go 2026-12-09 (checked 2026-12-16).
**One line:** WireGuard with changed packet headers, sizes and junk packets, so simple filters do not recognise it.

Two ways to run it:

| Way | Good for | Watch out |
|---|---|---|
| **Amnezia app** installs the server over SSH | A few people, no panel | The app holds the server's SSH login. No quota, no API |
| **amneziawg tools** on the host, with or without a panel | Operators. Managed by hand, by [WGDashboard](wgdashboard.md), or inside [3x-ui](3x-ui.md) | Kernel module must match the kernel |

## 1. Facts

| Item | Host tools | Installed by the app |
|---|---|---|
| Config | `/etc/amnezia/amneziawg/awg0.conf` | in the container at `/opt/amnezia/awg/` |
| Commands | `awg`, `awg-quick` | `docker exec CONTAINER ...` |
| Service | `awg-quick@awg0` | a Docker container, privileged |
| Clients | any AmneziaWG client. A plain WireGuard client **cannot** connect once parameters are set | Amnezia app |

## 2. Install the host tools

Ubuntu, from the project's package archive:

```bash
apt-get install -y software-properties-common linux-headers-$(uname -r)
add-apt-repository -y ppa:amnezia/ppa       # needs deb-src enabled in the apt sources
apt-get install -y amneziawg
modprobe amneziawg && awg --version
```

RHEL family: `dnf copr enable amneziavpn/amneziawg`, then `amneziawg-dkms` and `amneziawg-tools`. Where a kernel module is not possible (some containers) use `amneziawg-go`.

## 3. Configure

```ini
[Interface]
PrivateKey = <SERVER_PRIVATE_KEY>
Address = 10.66.0.1/24
ListenPort = 443
Jc = 5
Jmin = 8
Jmax = 80
S1 = 57
S2 = 92
H1 = 1148613421
H2 = 1870354212
H3 = 2290117733
H4 = 3015422981

[Peer]
PublicKey = <CLIENT_PUBLIC_KEY>
AllowedIPs = 10.66.0.2/32
```

Make your own numbers. Do not copy these.

| Parameter | Rule |
|---|---|
| `Jc` | Junk packets before the handshake. 1 to 128, 4 to 12 is usual. May differ per side |
| `Jmin`, `Jmax` | Junk size range, `Jmax` at most 1280. May differ per side |
| `S1`, `S2` | Extra bytes on handshake packets. 15 to 150 is usual. `S1 + 56` must not equal `S2`. **Must match on both sides** |
| `H1` to `H4` | Packet type values, all different. **Must match on both sides** |
| `I1` to `I5` | Custom first packets, newer versions only. May differ per side |

If no parameter is set, it behaves as plain WireGuard. Newer options need new versions on **both** ends.

```bash
chmod 600 /etc/amnezia/amneziawg/awg0.conf
systemctl enable --now awg-quick@awg0
awg show
awg syncconf awg0 <(awg-quick strip awg0)   # apply peer changes with no drop
```

NAT and forwarding are the same as [wireguard.md](../tunnels/wireguard.md).

## 4. Backup, upgrade, rollback

- Back up `/etc/amnezia/amneziawg/`. For an app install also copy `/opt/amnezia/awg/` out with `docker cp`. Both hold private keys.
- **Changing S or H values disconnects every client** until each gets a new file. Run a second interface with the new values, move users, then remove the old one.
- **A kernel upgrade can break the module.** Before a reboot: `dkms status` must show it for the new kernel. Rollback: boot the old kernel.
- Restore test: same config on a spare host, one client pointed at it.

## 5. Troubleshooting

| Symptom | Likely cause | Check | Fix |
|---|---|---|---|
| `Unknown device type` | Module not built for this kernel | `dkms status`, `modprobe amneziawg` | Install matching headers, `dkms autoinstall` |
| No handshake, packets arrive | S or H values differ | Compare both files | Make them equal |
| Module build fails | `/tmp` is too small | Build log | Set `AWG_TEMP_DIR` to a bigger disk |
| Plain WireGuard app imports but never connects | It ignores the extra fields | | Use an AmneziaWG client |
| Works, then dies after minutes | UDP is limited on this path | Long transfer test | Other port, other operator, or a TCP protocol |
| Need details | | `echo "module amneziawg +p" > /sys/kernel/debug/dynamic_debug/control; dmesg -wT` | Turn off again with `-p` |

## 6. Use from a filtered country

> Collected in Iran. The relay pattern is the same elsewhere; what gets blocked is not: [Russia](../../references/russia-filtering.md), [China](../../references/china-filtering.md).

- It hides WireGuard from signature filters. It does **not** help where UDP itself is limited or the exit address is blocked. See the UDP row in [iran-filtering.md](../../references/iran-filtering.md#1-signature-table).
- Relays must forward UDP. A relay does not need to know the parameters.
- Always offer a TCP option next to it, for days when UDP is bad.
