# Dedicated Hosts and Virtualization (KVM, libvirt, Virtualizor)

How to accept a dedicated server, turn it into a KVM host, move relay and entry VMs onto it, and bill traffic from it.
Everything here was done on real hosts carrying VPN entries for thousands of users (`operator-observed`, December 2026).
Addresses below are documentation ranges; replace them with your own.

Read sections 1 and 2 before you buy or accept a host. Every network change on a host also needs section 3.

| Section | Covers |
|---|---|
| 1 | Checking a new dedicated server: hardware, disks, RAID, how clean it is, address block |
| 2 | Base preparation that must come before a panel |
| 3 | Network changes without losing the host |
| 4 | What a Virtualizor install changes, and the fixes |
| 5 | Moving VMs between hosts with plain libvirt, with or without a new IP |
| 6 | Bringing running VMs into the Virtualizor panel |
| 7 | Traffic accounting and billing from the panel |
| 8 | Licences bought from resellers, and giving a vendor temporary access |
| 9 | Relays and tunnels inside VMs after a move |
| 10 | Choosing a platform: plain libvirt, Proxmox VE, Virtualizor and others |
| 11 | Burn-in before the first VM |
| 12 | VM sizing and network performance for relays |
| 13 | Selling VMs: abuse protection, provider address rules, billing modules |
| 14 | Backups of VMs and of the panel |
| 15 | Checklist after any change on the host |

## 1. Checking a New Dedicated Server

Read-only, before anything is installed:

```bash
systemd-detect-virt                    # "none" means bare metal; anything else is a VM sold as dedicated
dmidecode -s system-product-name; lscpu | grep -E 'Model name|Socket|Thread|Virtualization'
ls -l /dev/kvm; egrep -c '(vmx|svm)' /proc/cpuinfo
free -g; lsblk -o NAME,SIZE,TYPE,MOUNTPOINT; df -h; vgs; lvs
ip -br a; ip route; cat /etc/netplan/*.yaml
ss -ltnup                              # a clean install listens on 22 only
getent group sudo; ls /home; last -n 20; journalctl -u ssh --since -1d | grep -c 'Failed password'
```

- **RAID behind a hardware controller is invisible from the OS.** A Smart Array or PERC controller shows one logical drive.
  Install the vendor tool (`ssacli`, `perccli`) or ask the provider. Treat RAID 0 or a single disk as no redundancy:
  plan backups to another server before the first customer VM.
- **Where the big disk actually is.** Hosts are often delivered with a small root (100 GB) and the rest unallocated in LVM,
  or with all space on `/` and a 2 GB `/home`. Note it now: virtualization panels default their storage to `/home/vms`
  (section 4), and VM disks on a 2 GB or 100 GB partition fill it within days.
- **How clean it is.** A provider user with sudo, root password login on and tens of thousands of failed logins a day are
  normal on delivery. Install your key, check key login in a second session, then decide on password login.
- **Address math.** A block on the same link as the gateway loses the network address, the gateway, the host's own
  address and the broadcast: a /29 (8 addresses) leaves 4 for VMs, a /28 leaves 12. A routed block (the provider routes it
  to the host's main address) keeps every address usable. Ask which one you have before promising customers a count.
- **Same segment?** Before moving VMs from an old host and keeping their addresses, check from the new host that the old
  gateway and VM addresses answer ARP (`arping -c 3 ADDRESS`). If they do not, the addresses cannot follow the VMs and
  every VM needs a new address (section 5).
- **Measure the line to your exits, not only to speed-test servers.** On one in-country datacenter a single TCP stream
  reached 600 Mbit to a domestic mirror and about 190 Mbit to a CDN, but a direct download from a European exit was
  throttled to 1-2 Mbit on the first day, while the same exit reached the host at about 110 Mbit over GRE two days later.
  Results through foreign links change from day to day: measure again before choosing a path, and keep a path through
  another in-country relay as the fallback.
- **Is it faster than the old host?** Compare CPU model and generation, RAM, NIC speed and disk, then measure: a raw TCP
  download to the exits your users use (`curl -o /dev/null -w '%{speed_download}'`), `iperf3` to an exit, and `fio` on
  a scratch file. A newer CPU with more threads does not help a relay that is limited by its line.

## 2. Base Preparation

1. **Package mirror.** Check `apt-get update` first; where the default archive is unreachable, switch to a reachable mirror
   (back up `sources.list` first).
2. **Out-of-band console.** Ask for iLO/IPMI/KVM-over-IP before any bridge or firewall change. Without it, every network
   change needs the rollback timer in section 3.
3. **SSH.** Key login tested from a second session before any change. Do not type or store passwords that were pasted in chat;
   ask the owner to change them.
4. **Root password hash.** Virtualizor logs the admin in with the system root password. Ubuntu 22.04+ stores `yescrypt`
   hashes (`$y$`), which the panel login rejects. Set `sha512` in `/etc/pam.d/common-password`, then the owner runs
   `passwd` once so the hash becomes `$6$`.
5. **Host firewall.** Filter only the host's own `input` chain (SSH, 80/443 for certificates, panel ports 4081-4085).
   Never touch `forward`: that is the VMs' traffic. A plain `ufw enable` on a KVM host can cut every VM.
6. **Automatic updates.** Security updates only, with the kernel, `qemu*`, `libvirt*` and `grub*` held, and no automatic
   reboot. A kernel update on a panel host can break the panel's own kernel modules.
7. **fail2ban** on sshd if password login stays on.

## 3. Network Changes Without Losing the Host

Any change to the bridge, addresses, routes or firewall can cut the host. Arm an automatic rollback first:

```bash
cp -a /etc/netplan /root/netplan.bak-$(date +%F)
systemd-run --on-active=180 --unit=net-rollback /bin/sh -c \
  'cp -a /root/netplan.bak-*/. /etc/netplan/ && netplan apply'
# make the change, then from a NEW ssh session check the host and every VM answer
systemctl stop net-rollback.timer          # only after the new session works
```

`netplan try` gives the same protection for netplan-only changes. Never fix a cosmetic problem (a /24 mask where the block
is a /29) on a host carrying users without a console or a rollback timer: it works as long as the gateway is inside both.

## 4. What a Virtualizor Install Changes

Observed with `install.sh kernel=kvm` on Ubuntu 22.04. Check each item right after the installer finishes:

- **It reboots the host and builds a Linux bridge `viifbr0`.** The NIC is enslaved to it and the host address moves onto the
  bridge, sometimes with a wider mask (/24 for a /29). The original netplan file stays on disk but no longer describes the
  live state.
- **The host loses DNS.** systemd-resolved had the nameservers on the NIC, not on the bridge, so `getent hosts` fails,
  `apt` and the licence fetch fail, and the panel cron logs `Temporary failure resolving`. Fix it globally:

  ```bash
  mkdir -p /etc/systemd/resolved.conf.d
  printf '[Resolve]\nDNS=8.8.8.8 1.1.1.1\nFallbackDNS=9.9.9.9\n' > /etc/systemd/resolved.conf.d/dns.conf
  systemctl restart systemd-resolved; getent hosts example.com
  ```

- **VMs already running on the host lose their network.** VMs attached with macvtap (`<interface type='direct'>` on the NIC)
  stop working once the NIC is a bridge port, and after the reboot they may not even start. Reattach them to the bridge:
  `<interface type='bridge'><source bridge='viifbr0'/>` (save the old XML first), then start them and test from outside.
- **Plan the install as an outage of every VM on the host.** When a reseller installed the panel on a host already carrying
  three relay VMs, the VMs stayed off for about 25 minutes; one of them was one of three DNS answers for the main locations,
  so about a third of new connections failed. Take those addresses out of DNS first, or be on the host to reattach the VMs
  the moment the installer reboots.
- **Default storage is `/home/vms`.** On a host with a 2 GB `/home` the panel shows about 1 GB free. Add a storage on the big
  disk (type File at e.g. `/vz/vms`, or LVM on a volume group with free extents) and make it the primary storage; take
  primary off the old one. LVM storage needs a volume group with free space: a host whose whole disk is one ext4 `/` cannot
  offer LVM without a new disk or a reinstall.
- **A second address for the host itself goes on the bridge, not in netplan.** netplan describes only the NIC; the panel
  owns `viifbr0`. Add it with `ip addr add ADDRESS/32 dev viifbr0` from a unit that runs after the panel's network
  service, and keep that address out of the panel's IP pool.
- **OS templates list is empty** until templates are downloaded into a storage. Add the storage first.
- **Licence state** is in `php /usr/local/virtualizor/cli.php -l` (type, expiry, primary address). A trial licence expires
  in days: put the real licence on the host's primary address before that.

## 5. Moving VMs Between Hosts With Plain libvirt

When a panel licence is not ready yet, VMs can move with libvirt alone and be brought into the panel later (section 6).
Per VM, with users moved off it or warned:

```bash
# old host
virsh dumpxml --inactive --security-info VM > VM.old.xml
virsh shutdown VM            # wait for "shut off"; never copy a running disk
sha256sum DISK               # qcow2 file, or: qemu-img convert -O qcow2 /dev/vg/LV VM.qcow2 for an LVM disk
scp DISK newhost:/vz/vms/VM.qcow2   # host to host directly; compare sha256 on arrival

# new host: edit the XML
#  - emulator path of the new host (/usr/bin/qemu-system-x86_64)
#  - disk source -> the new path; type file, format qcow2
#  - interface -> the new host's bridge; keep the MAC; set the target name the panel expects (section 6)
#  - drop cdrom devices and <seclabel>; VNC listen 127.0.0.1
```

**When the VM gets a new address**, change it inside the disk while the VM is off:

```bash
modprobe nbd max_part=16; qemu-nbd -c /dev/nbd0 -f qcow2 /vz/vms/VM.qcow2
mount /dev/nbd0p1 /mnt/v            # the partition that holds /etc/netplan
grep -rl OLD_ADDRESS /mnt/v/etc/netplan /mnt/v/etc/systemd/system /mnt/v/usr/local 2>/dev/null
# netplan: new address/prefix and the new gateway; keep a copy of the old file inside the VM
echo 'network: {config: disabled}' > /mnt/v/etc/cloud/cloud.cfg.d/99-disable-network-config.cfg
umount /mnt/v; qemu-nbd -d /dev/nbd0
virsh define VM.xml; virsh autostart VM; virsh start VM
```

The `grep` also lists tunnel units inside the VM that name the old address as their local end (GRE `local`, bind
addresses). Those break silently: fix them in the same step, and fix the far ends (exits, DNS records, monitoring).

Then: answer from two in-country probes, real data test through every location the VM serves, and only then retire the old
copy. Rename the old disk (`*.moved`) and undefine the old VM instead of deleting, so the move can be undone.
The VM keeps its SSH host key (the disk was copied); a different host key after a move means a different machine.

## 6. Bringing Running VMs Into the Virtualizor Panel

A panel installed after the VMs exists knows nothing about them. With the same Virtualizor version on both panels the
database tables are identical, so rows can be copied. Read the configuration with the panel's own PHP
(`include '/usr/local/virtualizor/universal.php'`), never print the database password, and work like this:

1. Dump the new panel's database first (`mysqldump --defaults-extra-file=...` with a 0600 temporary file).
2. One transaction: a `storage` row for the real VM path and a matching `storage_servers` row; an `ippool` with the block's
   gateway and mask plus `ippool_servers`; one `ips` row per VM address; `users` rows copied with their password hashes
   (customers keep their passwords); `vps` and `disks` rows copied, with disk paths and storage ids pointed at the new
   storage. An e-mail that already exists in the new panel (the installer creates one user) must be mapped to that user,
   not inserted twice.
3. Compare columns of both panels before inserting (a hash of `SHOW COLUMNS` per table is enough).
4. Undo is the dump from step 1.

**The panel counts traffic only on interfaces it can name.** Virtualizor reads the counters of the tap called
`viif<vps name>` (for example `viifv1001`). A VM defined by hand gets `vnetN` and the panel records zero for it. Fix it in
the definition (`<target dev='viifv1001'/>`) and, to avoid a restart, rename the live tap:

```bash
T=$(virsh domiflist VM | awk 'NR>2 && $1{print $1; exit}')
ip link set dev $T down && ip link set dev $T name viifVM && ip link set dev viifVM up   # sub-second blip, TCP survives
```

After a live rename libvirt's live XML and `virsh domiflist` still show the old `vnetN` name until the VM restarts. Check
the bridge ports (`ls /sys/class/net/BRIDGE/brif`) and the saved definition (`virsh dumpxml --inactive VM`) instead.

## 7. Traffic Accounting and Billing

- The bandwidth table holds minute counter rows and one daily summary row per VM (`time = 0`, `date = YYYYMMDD`).
  The month's `used_bandwidth` is recomputed from the daily rows on each run, so writing `used_bandwidth` alone is
  overwritten within minutes. To carry history from an old panel, copy its daily rows for the month; to add traffic a VM
  made elsewhere, add it to a daily row.
- The counting mode is global or per plan: both directions, download only, or upload only ("upload free"). With one
  direction counted, a relay VM's total equals its users' traffic counted once, because every byte enters and leaves.
  Note the setting in the invoice terms.
- The totals reset on the first of the month. Write the figure down before then if you bill monthly.
- Units are binary (the panel's "GB" is GiB).
- **NIC traffic is higher than the VPN panel's user traffic.** On one relay VM the panel showed about 2,510 GB while the users
  of the same customer totalled about 2,310 GiB in the VPN panel over the same days: about 9% of framing, TLS and
  retransmissions. Agree with the customer which figure is billed. When the customer pays for the server and its line,
  the NIC figure is the fair one; when the customer pays for user traffic, use the VPN panel.
- Traffic that went through a temporary path (another entry server) is invisible to the VM's counters. Measure it on that
  path (bytes read by the tunnel process in `/proc/PID/io` until the moment it is switched off) and add it.

## 8. Licences From Resellers and Vendor Access

- A reseller's installer that fails with `The downloaded file is not valid with the signature` is a problem on the
  reseller's side when the same complete file arrives on every try (same size and checksum) and the host's outgoing address
  matches the licence. Reinstalling the panel or the OS does not change it. Never bypass the signature check, patch
  licence files or run the downloaded binary by hand: send the reseller the evidence (address, file size, checksum, exact
  message) or buy the licence from the vendor directly.
- A licence bound to an address follows the host's primary address. Register the new address before moving the panel.
- **Vendor access for a fixed time.** Use a dedicated key with an OpenSSH expiry and a timer that removes it:

  ```bash
  ssh-keygen -t ed25519 -N '' -C vendor-temp -f vendor_key
  echo "expiry-time=\"$(date -u -d '+72 hours' +%Y%m%d%H%M)\" $(cat vendor_key.pub)" >> /root/.ssh/authorized_keys
  systemd-run --on-calendar="$(date -u -d '+72 hours' '+%F %T') UTC" --unit=remove-vendor-key \
    sed -i '/vendor-temp$/d' /root/.ssh/authorized_keys
  ```

  OpenSSH 8.9 rejects an `expiry-time` with a trailing `Z`; the value is read in the server's local time zone.
  Test the key once, hand over the private key file only, and after the vendor finishes read `auth.log`, `sudo` lines,
  changes to `/etc/shadow`, `authorized_keys`, `/usr/bin` and the panel directory. Expect the vendor to change the root
  password; have the owner set a new one afterwards.

## 9. Relays and Tunnels Inside VMs After a Move

- **Every tunnel end that names an address must change.** Reverse tunnels (exit dials the entry): the exits' client config.
  GRE: both ends' `local`/`remote`. DNAT on relays and every DNS record that pointed at the old address.
- **conntrack limits fall back to defaults.** A limit set in `sysctl.d` is applied before `nf_conntrack` loads after a
  restart, so a busy entry can sit at 50% of a 262,144 default. Load the module early and persist the hash size:

  ```bash
  echo nf_conntrack > /etc/modules-load.d/conntrack.conf
  echo 'options nf_conntrack hashsize=262144' > /etc/modprobe.d/conntrack.conf
  sysctl -w net.netfilter.nf_conntrack_max=2097152
  ```

- **One entry for everything is a single point of failure.** When a second entry server expires, keep a spare built and
  out of DNS, and know how long it takes to put back.
- **Re-test the tunnel type when the load changes.** A reverse tcpmux tunnel that gave 53-193 Mbit with about 4,000 connections
  stalled at about 19,000; a GRE link between the same hosts gave 83-154 Mbit in tests with the users on it
  ([tunnels.md](../../references/tunnels.md) §25).

## 10. Choosing a Platform

| Platform | Label | Fits | Watch out |
|---|---|---|---|
| Plain KVM + libvirt (`virsh`) | `official` (libvirt project) | a few VMs of your own; moving VMs before a panel licence exists | no customer panel, no billing; you keep the XML, IPs and traffic counting yourself |
| [Proxmox VE](https://www.proxmox.com/proxmox-ve) | `official`, open source, paid support optional | your own fleet, clusters, ZFS, built-in backups, LXC and KVM | no reseller billing out of the box; it replaces the OS (Debian based), so install it on a clean host |
| [Virtualizor](https://www.virtualizor.com/docs/) | `official`, commercial licence bound to the host's main address | selling VMs: end-user panel, plans, bandwidth limits, suspend, billing modules | needs a licence that installs cleanly; the installer changes the host network (section 4) |
| VirtFusion, SolusVM 2 | `third-party` commercial | selling KVM VMs at scale | compare licence price and the billing module you use before choosing |
| [Incus](https://linuxcontainers.org/incus/) | `official`, open source | many system containers and some VMs on one host | not a billing panel |

Helper collections such as [community-scripts/ProxmoxVE](https://github.com/community-scripts/ProxmoxVE) (`community`, the
continuation of the original tteck scripts) save time on a lab host. They run as root on the hypervisor: read each script,
and beware of copycat sites that publish modified copies.

Whichever you choose, the relay itself does not care: a VM with a public address, virtio network and enough CPU behaves
like any VPS. Choose by who manages it (only you, or customers too) and by how you bill.

## 11. Burn-in Before the First VM

Run on the empty host; a fault found now costs nothing, the same fault under customers costs a migration.

```bash
smartctl -a /dev/sdX; smartctl -t long /dev/sdX        # behind a RAID controller: smartctl -d cciss,0 (HP) / -d megaraid,0
grep -r . /sys/devices/system/edac/mc/mc*/ce_count 2>/dev/null   # corrected memory errors: should stay 0
ipmitool sdr type temperature 2>/dev/null; journalctl -k | grep -iE 'mce|edac|hardware error'
fio --name=rr --filename=/vz/fio.tmp --size=4G --rw=randrw --bs=4k --iodepth=32 --direct=1 --runtime=60 --time_based; rm /vz/fio.tmp
iperf3 -c EXIT -P 4 -t 60; iperf3 -c EXIT -P 4 -t 60 -R   # both directions, several streams
ip -s link show dev NIC                                    # errors and drops after the run
```

- A memory module that already reports corrected errors on day one is a ticket to the provider, not something to watch.
- A run of `stress-ng --cpu 0 --timeout 30m` while reading temperatures shows throttling (a 1U server with failed fans
  throttles under load and looks like "slow tunnels" later).
- Keep the numbers. One dual-socket host from 2016 measured: 4k random read 62k IOPS, 4k random write 9k IOPS, sequential
  write 285 MB/s on a hardware RAID volume, AES-GCM about 3 GB/s per core. That is plenty for relays: a relay VM is limited
  by the line and the packet rate, not the disk.
- Benchmark before VMs exist. With VMs running the numbers mean nothing.

## 12. VM Sizing and Network Performance for Relays

- **RAM is not overcommitted on KVM.** Leave 10-12 GB to the host on a 128 GB machine; sell the rest. CPU can be overcommitted
  (2:1 to 4:1) for customers, never for your own busy relay.
- **No accidental CPU pinning.** A panel or an engineer may pin a 4-vCPU VM to two host cores, which halves it. Check
  `virsh vcpupin VM` and `virsh dumpxml VM | grep -E 'cputune|vcpupin'`; remove pinning unless you planned it per NUMA node.
- **virtio and vhost.** Every relay VM should use `model type='virtio'`, and the host should have `vhost_net` loaded
  (`lsmod | grep vhost`). Never the emulated `e1000`/`rtl8139` models.
- **Multi-queue** spreads one NIC over several vCPUs: `<driver name='vhost' queues='N'/>` with N = vCPUs (up to 16), then a
  VM restart and `ethtool -L eth0 combined N` inside. Red Hat notes it can slow small TCP sends, so measure a real
  download through the relay before and after instead of assuming it helps.
- **conntrack and sysctl inside the VM** follow the same rules as any relay ([capacity.md](../../references/capacity.md));
  the host's own conntrack does not matter for bridged VMs unless the host firewall tracks bridged traffic
  (`net.bridge.bridge-nf-call-iptables=1` makes every VM packet pass the host's netfilter: keep it 0 on a VM host unless you
  filter VMs there on purpose).
- **One host is one failure domain.** Two entry VMs of the same location on the same host do not satisfy "at least two
  relays per location": a host reboot or a panel install takes both away.

## 13. Selling VMs: Abuse Protection, Provider Address Rules, Billing

- **Spoofing.** A customer who sets another customer's address takes it over. libvirt's `clean-traffic` filter locks a VM to
  its MAC and address (`<filterref filter='clean-traffic'><parameter name='IP' value='ADDRESS'/></filterref>`); panels
  such as Virtualizor apply their own equivalent. Test it: change the address inside a test VM and confirm traffic stops.
- **Outbound mail.** Block destination port 25 from customer VMs unless a customer asks and is checked; spam from one VM gets
  the whole block listed or the server suspended by the datacenter. Answer abuse mail fast.
- **Rate limits per plan.** Set port speed and monthly traffic in the plan, and decide what happens at the limit (suspend, or
  cap the speed). Count one direction or both, and write it in the terms (section 7).
- **Provider address rules.** Some providers (Hetzner is the known example) accept traffic for an additional single address
  only from the MAC they assign to it: order a virtual MAC per address and put it on the VM, or use a routed setup (bridge
  not attached to the NIC, `ip_forward=1`, a `/32` route per VM address on the bridge, and the host as the VM's gateway).
  Subnets routed to the main address do not need per-address MACs. Read your provider's current guide before the first VM.
- **Billing modules.** Virtualizor's WHMCS module creates, suspends, unsuspends and terminates VMs and sets plan bandwidth.
  Modules for other billing systems (for example Paymenter) exist as third-party paid add-ons (`unverified`): test suspend,
  unsuspend and the traffic limit on a test VM before selling.
- **Root password and panel login.** Customers log in to the panel, not to the host. Keep host SSH key-only for staff, and
  rotate any password that a vendor or a chat has seen.

## 14. Backups of VMs and of the Panel

- **Panel database** every night (`mysqldump` of the panel database to another server) and before every import or upgrade.
- **VM disks:** a crash-consistent copy needs no downtime with libvirt's `virsh backup-begin` (libvirt 7.2+) or an external
  snapshot (`virsh snapshot-create-as VM tmp --disk-only --atomic --no-metadata`, copy the base file, then `virsh blockcommit
  VM vda --active --pivot`). Panels have their own scheduled backup to SFTP/NFS; point it at a server in another datacenter.
- **Inside relay VMs** back up what is small and precious: tunnel configs, nft files, unit files, panel/node `.env` and
  databases ([backup.md](backup.md)). A relay is rebuilt in minutes from those; a 30 GB disk image is the slow fallback.
- **Restore test:** define a restored VM under a new name with its NIC disconnected (`<link state='down'/>`), boot it, check
  the files, delete it. Never boot a copy with the same address on the same segment as the live VM.
- On a single-disk or RAID 0 host, these backups are the only redundancy.

## 15. Checklist After Any Change on the Host

`scripts/node/kvm_host_audit.sh` runs the host-side part read-only and marks what needs a look
(`ssh HOST 'bash -s' < scripts/node/kvm_host_audit.sh`). By hand:

```bash
virsh list --all                                     # every VM running and autostart on
for v in $(virsh list --name); do virsh domiflist $v | awk 'NR>2'; done   # bridge and tap names
ip -br a show viifbr0; ip route show default; getent hosts example.com
php /usr/local/virtualizor/cli.php -l | grep -iE 'type|expires|status'
ss -ltn | grep -E ':(4081|4082|4083|4084|4085) '
```

From two in-country probes: ping every VM address, then a real data test through every location each VM serves. A
service that is `active` proves nothing about users.
