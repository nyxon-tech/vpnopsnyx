# Iran-Focused Community Tunnels

Projects by Iranian developers, beyond the ones with their own runbook ([backhaul.md](backhaul.md), [paqet.md](paqet.md), [daggerconnect.md](daggerconnect.md), [backpack.md](backpack.md),
[wattunnel.md](wattunnel.md), [ctunnel.md](ctunnel.md)). Checked on GitHub on 2026-12-16. This is a list of what exists, not a recommendation. **None of these were run for this repo.**
Speed claims on the project pages are the authors' own.

## 1. How to look at one in ten minutes

```bash
R=owner/name
curl -s https://api.github.com/repos/$R | jq '{pushed_at,archived,license:.license.spdx_id,stargazers_count}'
curl -s https://api.github.com/repos/$R/releases/latest | jq '{tag_name,published_at,assets:[.assets[].name]}'
git clone --depth 1 https://github.com/$R /tmp/review && cd /tmp/review
grep -rnE 'curl|wget' --include='*.sh' --include='*.py' . | grep -vE 'github.com|githubusercontent' | head -30      # where else does it download from?
grep -rnE 'base64 -d|eval |chmod 777|authorized_keys|useradd|crontab|iptables -F|nft flush' . | head -30
```

| Finding | Meaning |
|---|---|
| Binary only, no source, or a licence server | you cannot know what it does. The author can also stop it |
| No licence file | all rights reserved. You may read it, but have no right to redistribute it |
| `iptables -F`, `nft flush ruleset` | it deletes your DNAT maps. Do not run it on a live relay |
| Fetches more scripts from `main` at run time | what you read is not what will run next week |
| Words like "nulled" or "cracked" | a modified paid program. Never run it on a server |

Install only on a new test pair first, with no customer data, no panel and no shared SSH key on it.

## 2. Active, worth a look

| Project | What it does | Licence, last push | Trust note |
|---|---|---|---|
| [radkesvat/WaterWall](https://github.com/radkesvat/WaterWall) | C core with JSON chains of nodes: TLS, REALITY-like, HTTP/2, raw IP and TCP header tricks, reverse, multiplexing | MPL-2.0, 2026-12-15, v1.6.4 | `community`, source open. Powerful but hard: a wrong chain fails without a clear error. Start from an example in its docs |
| [Azumi67/6TO4-GRE-IPIP-SIT](https://github.com/Azumi67/6TO4-GRE-IPIP-SIT) | menu script for kernel tunnels, also with IPsec | GPL-3.0, 2025-07-31 | `community`. Same commands as in [gre.md](gre.md), which you can do by hand |
| [Azumi67/icmp_tun](https://github.com/Azumi67/icmp_tun) | IP over ICMP with an optional shared key, MTU about 900 | Apache-2.0, 2026-02-18 | `community`. Alternative to xDi. Set the key |
| [Azumi67/Pacetun](https://github.com/Azumi67/Pacetun), [WG_Panel](https://github.com/Azumi67/WG_Panel) | newer tunnel; WireGuard panel | 2026-09-24; 2026-12-01 | `community`, `unverified` |
| [B3hnamR/EZTunnel](https://github.com/B3hnamR/EZTunnel) | reverse tunnel with Noise and about 15 transports | AGPL-3.0, 2026-12-10 | `community`. Installer checks SHA256SUMS. Young project |
| [LivingG0D/Golden-GRE](https://github.com/LivingG0D/Golden-GRE) | GRE inside packets that look like ping or DNS | Apache-2.0, 2026-10-21 | `community`. Its README holds useful path measurements: some paths cut every flow except ICMP and valid DNS on UDP 53 |
| [hedioum/Hedioum-Pool-Tunnel](https://github.com/hedioum/Hedioum-Pool-Tunnel) | pool tunnel that imitates SSH, HTTPS or mail | GPL-3.0, 2026-12-16 | `community`. Signed releases: verify them |
| [DrSaeedHub/Tunnel-Panel](https://github.com/DrSaeedHub/Tunnel-Panel) | web panel for GRE and port forwards, one binary, offline install | AGPL-3.0, 2026-10-28 | `community`. Runs as root: bind the panel to localhost |
| [pdnczone/hashem-panel](https://github.com/pdnczone/hashem-panel) | web panel on both ends for GRE, FRP, Backhaul, Xray and spoofing, with a timed automatic revert | no standard licence, 2026-12-13 | `community`, `unverified`. Some parts are paid |
| [ParsaKSH/TAQ-BOSTAN](https://github.com/ParsaKSH/TAQ-BOSTAN) | script for Hysteria2 plus a local SIT or WireGuard link | Apache-2.0, 2025-12-07 | `community`. By hand: [hysteria2-tunnel.md](hysteria2-tunnel.md) |
| [ParsaKSH/spoof-tunnel](https://github.com/ParsaKSH/spoof-tunnel) | both ends send packets with forged source addresses | Apache-2.0, 2026-05-22 | `community`, `high-impact`. Works only where the provider lets forged packets out, which breaks most providers' rules and uses the addresses of others. Expect suspension. Not recommended |
| [behzadea12/Paqet-Tunnel-Manager](https://github.com/behzadea12/Paqet-Tunnel-Manager), [g3ntrix/paqet-tunnel](https://github.com/g3ntrix/paqet-tunnel), [SamNet-dev/paqctl](https://github.com/SamNet-dev/paqctl) | managers for paqet | none, 2026-10-24; MIT, 2026-09-08; AGPL-3.0, 2026-07-17 | `community`. See [paqet.md](paqet.md) |
| [behzadea12/Gost-Tunnel-Manager](https://github.com/behzadea12/Gost-Tunnel-Manager) | menu for GOST | none, 2026-02-24 | `community`. See [gost.md](gost.md) |
| [Musixal/Rathole-Tunnel](https://github.com/Musixal/Rathole-Tunnel), [Azumi67/Backhaul_script](https://github.com/Azumi67/Backhaul_script) | menus for rathole and Backhaul | GPL-3.0, 2025-06-15; MIT, 2024-12-01 | `community`. Check which binary version they fetch |
| [EasyTier/EasyTier](https://github.com/EasyTier/EasyTier) | mesh VPN over TCP, UDP, WebSocket or WireGuard. Not Iranian, but used there | LGPL-3.0, 2026-12-15, v2.6.4 | `third-party`. For management networks. Use your own nodes, not public shared ones |
| [yisier/nps](https://github.com/yisier/nps) | reverse proxy with web panel, the living fork of `ehang-io/nps` | GPL-3.0, 2026-12-13, v0.26.41 | `third-party`. Change all default passwords and keys before it listens |
| [Ptechgithub/IPTables-Tunnel](https://github.com/Ptechgithub/IPTables-Tunnel) | iptables forward script | MIT, 2025-08-18 | `community`. See [dnat.md](dnat.md) for rules you control |

DNS-based ones (MasterDnsVPN, SlipStream-Plus) belong to [dns-icmp.md](dns-icmp.md).

## 3. Old or unmaintained: read for ideas only

| Project | Last push |
|---|---|
| radkesvat/ReverseTlsTunnel, FakeTlsTunnel, RTCF (replaced by WaterWall) | 2024-05-24, 2024-07-05, 2024-01-24 |
| opiran-club/pf-tun, quicktunnel, gre-tunnel, VPS-Optimizer | 2024-07-18, 2024-11-01, 2023-08-29, 2024-11-05 |
| Musixal/Easy-Mesh, HAProxy script, GamingVPN, Socat script | 2024-11-24, 2024-10-18, 2024-10-18, 2024-07-13 |
| MrAminiDev/LenaTunnel (VXLAN with HAProxy), NebulaTunnel (SIT with obfs4), NetOptix | 2025-09-15, 2025-05-23, 2025-06-09 |
| Azumi67/Reverse_tls, udp_tun, Layer2_TapTunnel, DNS_tun | 2025-04-07, 2025-03-26, 2025-07-31, 2025-07-31 |
| Azumi67/UDP2RAW_FEC, Rathole_reverseTunnel, FRP_Reverse_Loadbalance, Chisel_multipleServers | 2024-10-28, 2024-09-11, 2024-08-26, 2024-06-17 |
| azavaxhuman/Xray_ReverseTunnel: writes the old `bridges` and `portals`, which current Xray refuses | 2025-01-18 |

Kernel tricks in the old scripts still work: copy the single command you need, and not the script. "Optimizer" scripts overwrite sysctl and limits: use [capacity.md](../../references/capacity.md#13-host-tuning-baseline-bbr-conntrack-on-every-exit-rps-and-reading-the-survey) instead.

**Avoid:** repositories with "nulled" in the name, for example a copy of a Paqet panel seen in February 2026.

## 4. Rollback rule for all of them

Before the script runs, save the state on both hosts, and compare afterwards:

```bash
D=/root/before-$(date +%F-%H%M); mkdir -m 700 $D; cd $D
nft list ruleset > nft.txt; iptables-save > ipt.txt; ip -d link > link.txt; ip route show table all > route.txt; ip rule > rule.txt
sysctl -a 2>/dev/null > sysctl.txt; systemctl list-unit-files --state=enabled > units.txt; crontab -l > cron.txt 2>/dev/null; cp -a /etc/sysctl.conf /etc/sysctl.d .
```
