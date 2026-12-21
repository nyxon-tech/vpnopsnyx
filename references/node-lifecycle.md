# Node and relay lifecycle: build, register, migrate, retire

## Contents
1. First contact with a new server
2. Building an exit node (PasarGuard)
3. Registering it in the panel
4. Adding a relay
5. Migrating a location to a new server (keep the node ids)
6. Retiring a server
7. Upgrades and reboots
8. Package mirrors on restricted networks
9. Controlled package upgrade
10. Reboot verification
11. Moving a whole server (several nodes, tunnels and other tenants)
12. Moving one location's relay path to another exit
13. A server that was rebuilt, migrated or resized
14. Removing a whole location (every trace)
15. A relay received a new IP address
16. Rebooting hosts one by one
17. Taking a relay out of service
18. Adding several exits to a live fleet
19. Moving the panel to another host
20. Rebuilding a relay under the same address

## 1. First contact with a new server

- The operator installs your key (`ssh-copy-id -i key.pub root@IP`). Some clouds force a password change
  at first login, which makes `ssh-copy-id` fail silently. Confirm with `ssh -o BatchMode=yes`.
- If `ssh -v` shows `Authentications that can continue: password` only, the image disables key login
  (`PubkeyAuthentication no` in `/etc/ssh/sshd_config`). The operator, logged in on the server, checks
  `sshd -T | grep -i pubkey` and fixes the line, then `sshd -t && systemctl restart ssh`. Tell them
  explicitly to `ssh root@IP` first: commands meant for the server were run on the operator's own laptop
  more than once ("permission denied" on `/etc/ssh`).
- If the operator pastes a root password in chat, do not use it; ask for the key to be installed and the
  password to be changed.
- Refer to the server by IP (or a neutral alias) in your SSH config. Keep role and location labels in the
  private inventory, not in hostnames that other people see.
- Suggest disabling SSH password authentication once key login works.
- Take a baseline read-only snapshot: OS, kernel, cores, RAM, disk, NIC speed, free download
  (`scripts/node/health.sh`, `scripts/node/security_audit.sh`), plus what else already runs there
  (`panels_scan.sh`). Resold servers often come with another admin's node installed.

## 2. Building an exit node (PasarGuard)

1. Docker from the distro repos (`docker.io` + the compose plugin) avoids running third-party install
   scripts as root.
2. Pull the node image **by digest**, the same one as the rest of the fleet, and tag it `latest`, so the
   compose file stays generic.
3. Copy the node layout from a healthy node: the compose file, the node management script, the node API
   service binary and its unit. Verify sha256 on both ends. Never copy another node's `.env` or tunnel
   registry, because they contain keys and tokens.
4. Create the instance with a fresh self-signed cert (EC P-256; CN and SAN = the server IP) and a fresh
   `API_KEY`.
5. Tuning (`/etc/sysctl.d/99-vpn-node.conf`): BBR + fq; larger socket buffers;
   `ip_local_reserved_ports` covering every fixed listener; **`tcp_mtu_probing = 0`**;
   `nofile` limits raised. Add 2–4 GB of swap with `vm.swappiness=10` as a cushion against OOM kills.
6. Reverse-tunnel clients to each relay (configs: `guides/tunnels/`). Use a fresh token per tunnel, generated on
   the relay and piped across, never printed.

## 3. Registering it in the panel

- Preferred: create it through the API, `POST /api/node`. The panel loads and connects it at once, with **no
  panel restart** (source: panel v5.6.0; `pasarguard.md` §2).
- Otherwise write the node through the panel's own CRUD inside the panel container. Pass the key and cert through
  environment variables or a temp file that gets deleted, never through stdout.
- Choose the core deliberately. A node on a cloned core also listens on every port that core defines.
- Only after a direct database insert: restart the panel (announced, off-peak). Such a node stays "connecting"
  until then.
- Afterwards, check that the node shows "connected", that its users appear in `node_user_usages` within
  minutes, and that a data test from in-country passes through every relay that is supposed to reach it.

## 4. Adding a relay

1. Baseline it (CPU steal, RAM, disk, NIC, and what the DC filters: inbound from abroad, egress to each
   exit). Test it with steps F1 to F7 of `guides/tunnels/README.md` from the relay toward every exit, and from abroad toward the relay.
2. Pick the mode per location: reverse tunnel where inbound from abroad works, DNAT where only egress works.
3. Mirror an existing relay's tunnel set with new tokens: same forwards, different bind ports if you like.
4. On each node, add a client with the relay's token (piped).
5. Reserve every bind and forward port on the relay (`reserve_ports.sh relay`).
6. Data-test every location through the new relay from **another** in-country server.
7. Only then add it to DNS, one name at a time, and watch its load.

## 5. Migrating a location to a new server (keep the node ids)

The goal is to keep users, history, groups and hosts attached, with the shortest possible gap.

1. **Prepare** the new server fully: the node instances (same ports), tuning, and tunnel clients created
   **with the same tokens** as on the old server but not started (`PREPARE_ONLY=1`). The relays need no
   change at all.
2. **Repoint** the node rows in the panel DB to the new address, key and cert (`pg_repoint_nodes.sh`
   builds the script without printing keys). Keep the old row values for rollback.
3. **Restart the panel.** The new server receives its config within ~40 s. The old server stops Xray
   about `keep_alive` seconds later.
4. **As soon as the new ports listen**, stop and disable all old tunnel clients and start all new ones in
   one step, so the relay never sees two clients with one token. Poll for readiness with a simple loop
   whose arguments you write out explicitly (see the zsh warning in SKILL.md).
5. On the old server, add an nft **bridge** that DNATs the DIRECT ports to the new IP. The DIRECT DNS
   record can then move at any time.
6. Move the DIRECT DNS record. **Don't move it before step 3:** users would reach a server that has no
   config yet.
7. Data-test everything from in-country. Watch per-node users.
8. Retire the old server (section 6) once its traffic is gone.

## 6. Retiring a server

- Stop **and disable** every tunnel client. If a client is only stopped, a reboot revives it and it
  steals the relay's control channel from the new server.
- Stop your node containers and clear their restart policy. Leave alone any container whose logs show
  calls from a panel other than yours.
- Remove temporary `*_bridge` nft tables.
- Search the rest of the fleet and the panel DB (nodes, hosts) for the old IP. Clean up DNS, SSH config
  and `known_hosts`.
- Before cancelling a server, check whether the operator has reused it for something else. Look at the
  hostname, running services and recent logins.

## 7. Upgrades and reboots

- Run `apt-get upgrade` as a detached unit (`systemd-run --unit=ops-apt-upgrade …`) so an SSH drop can't
  kill it halfway. Use `NEEDRESTART_MODE=l` so nothing restarts silently. On busy relays, run it under
  `nice`/`ionice`.
- An upgrade of the docker package restarts every container. On a node that means every Xray instance;
  on the panel host it means a panel restart. Time it accordingly.
- Schedule kernel reboots one server at a time. A one-shot cron job that deletes itself before rebooting
  (and checks the year, so it can never fire again) works well. Afterwards, verify that the host came
  back, containers are up, tunnels are established, and the data test passes.
- Clocks: servers run in UTC; Iran is UTC+3:30. Always state both when you schedule something. Take the
  operator's offset from their own machine (`date +%z`) instead of assuming it, and install the job on the
  **server** (a one-shot systemd timer with `OnCalendar=YYYY-MM-DD HH:MM:SS UTC`, `Persistent=true`), not on
  a workstation that may be asleep. Write the job's result to a log on the server and read it afterwards.
- A reboot that is scheduled for a host also revives containers that were stopped by hand but carry
  `restart: always`. Look at `docker ps -a` first, and pin an intentionally stopped container with
  `docker update --restart=unless-stopped NAME`.

## 8. Package Mirrors On Restricted Networks

Mirror reachability and speed vary by network and date. Test candidate Ubuntu mirrors
by downloading the release-matched `Packages.gz`, record latency/throughput, back up
the current deb822 or `sources.list` configuration, and validate `apt-get update`.
Automatically restore the original configuration if Ubuntu indexes fail. Community
mirror scripts are discovery sources, not permission to execute them as root.

## 9. Controlled Package Upgrade

Upgrade one host at a time, off-peak, with a provider console available. Hold Docker
Engine, containerd, and related plugins during the general OS upgrade when restarting
all containers would be unsafe; upgrade that stack separately in its own window.
Use noninteractive package settings only after reviewing config-file behavior, keep
the old configuration (`--force-confold`) where appropriate, and run detached with a
durable log. `NEEDRESTART_MODE=l` lists restart requirements rather than silently
restarting services; confirm behavior against https://github.com/liske/needrestart.

Around every upgrade, record: the SSH listener ports (before and after; an OpenSSH upgrade on a custom
port has left a relay without sshd while it was another host's only jump), `dpkg --audit` (empty), and on
cloned or template-based servers the bootloader device (`debconf-show grub-pc`, compared with `lsblk`; a
disk name that does not exist makes the bootloader package fail half-configured, fix it with
`debconf-set-selections` and `dpkg --configure -a` before any reboot). `scripts/node/apt_upgrade_safe.sh`
prints all three. Never upgrade or reboot a second relay while the first one's SSH is unconfirmed.

## 10. Reboot Verification

Detect a completed reboot by a changed `/proc/sys/kernel/random/boot_id`, not ping
alone. Then verify failed units, every enabled tunnel/DNAT unit, nftables tables,
`net.ipv4.ip_forward`, containers, core listeners, and a real data test from another
in-country server. Start with the least risky host; reboot the panel host last when
its startup is relied upon to resynchronize nodes.

## 11. Moving A Whole Server (Several Nodes, Tunnels And Other Tenants)

`operator-observed` checklist from moving two exits that each hosted nodes of two panels. For relay or entry VMs moving
between KVM hosts (new address inside the disk, Virtualizor, VM traffic accounting) see
[virtualization.md](../guides/server/virtualization.md).

1. **Inventory the old server**: every node container with its `.env` ports, its panel and node id;
   every tunnel client and BackPack link and whether it carries users (`scripts/node/realuse.sh`); every
   DNS record pointing at the IP in *all* DNS accounts (some zones may sit in accounts you cannot edit);
   and every non-VPN workload (shops, bots, databases, panels). Ask about the non-VPN ones.
2. **Inventory the new server**: listeners and containers. A delivered server may already run someone
   else's node or panel; never stop what you did not identify.
3. Test the new IP from every in-country relay (ping plus a test file) before moving anything.
4. Copy the node directories and units, change service ports that collide, start the nodes, issue new
   node certificates (`pasarguard.md` §14), then switch each node in its own panel.
5. Move tunnels that carry users only after Xray listens on the new host; move idle ones any time.
6. Move direct DNS records last. Keep the old server untouched until real users are confirmed on the new
   one and the operator has checked nothing else depends on it.
7. When two brands share a server, decide with the operator whether the other brand's nodes move with
   it or go to that brand's own server.

## 12. Moving One Location's Relay Path To Another Exit

`operator-observed`, October 2026. One exit sat flat at about 200 Mbit in and out with an idle CPU, and a
fresh download on it got 2–4 Mbit (a provider throttle, `capacity.md` §3). The operator had a second exit
for the same location. The move, without dropping anyone:

1. Check the new exit already serves the location port (`ss -ltn`) and has headroom (cores, CPU, free
   download).
2. Build a temporary GRE test (`scripts/relay/gretest.sh`) between the relay and the new exit, then the
   persistent link (`scripts/relay/greunit.sh`) on a free tunnel subnet. Delete the test links first; the
   kernel refuses a second GRE tunnel with the same endpoints.
3. On the relay, DNAT a **spare port** to the new exit's tunnel address and test it from two in-country
   probes: the full page, and a 20 MB download through the Reality fallback (`capacity.md` §4). Here:
   92 Mbit on the new path against 10.7 Mbit on the old one.
4. Change the location port's DNAT target in the relay's nft file and in the live rules (`nft -a` to find
   the handles), and remove the spare-port rules.
5. Do not flush conntrack. Existing flows keep their old mapping and drain to the old exit; new
   connections go to the new one. About 6,000 of 10,000 users moved within ten minutes, with no visible
   drop.
6. Watch the new exit's CPU while users arrive, and keep the old tunnel up for a day so that rolling back
   is one edit.

## 13. A Server That Was Rebuilt, Migrated Or Resized

`operator-observed`, October 2026. Two servers came back one morning with
`REMOTE HOST IDENTIFICATION HAS CHANGED` on one of them and four cores instead of eight on the other.
Both had a new directory under `/var/lib/cloud/instances/` (a new cloud-init instance id, so the provider
rebuilt, migrated or resized them).

- Do not accept a changed host key blindly. Fetch it from a foreign server too
  (`ssh-keyscan HOST | ssh-keygen -lf -`); the fingerprint must match. Check that the services still show
  their known state (here, the same panel certificate and data). Only then back up `known_hosts`, replace
  the entry and log in. Tell the operator in case nobody on their side did it.
- Once logged in, compare the host key files' timestamps with the boot time
  (`ls -l /etc/ssh/ssh_host_*_key.pub; uptime -s`), and review the accepted logins since then
  (`journalctl -u ssh --since -24h | grep Accepted`) and `authorized_keys`. Keys created at the first boot
  of a new cloud-init instance, with only known keys and source addresses, point to a provider action.
- Re-take the baseline (`nproc`, RAM, disk, free download). The resized server ran at 85–95% CPU with
  the same users on half the cores.
- After any such event, check that tunnels, DNAT and nodes came back (`scripts/local/reboot_verify.sh`).
- A matching host key is not proof either. Provider templates can ship a fixed host key, so two machines can share
  one. A key that is suddenly rejected behind a matching host key means "maybe another machine"
  (`incidents.md` 87 and 103).
- A disk or RAM upgrade bought in the provider panel may appear only after the machine is restarted from there.
  Check with `lsblk` and `nproc` before you plan with the new size.

## 14. Removing A Whole Location (Every Trace)

`operator-observed`, November 2026. A decommissioned exit left references in seven places, three of them on
other hosts. Back up first (panel database dump, DNS record listing, the relays' nft files), then remove in
this order and finish with a search for the old address everywhere:

1. **Panel (through its API, not the database):** the hosts, then the nodes, then the inbound's tag from
   every group, then the core configuration that only that location used. Hosts that were already disabled
   still count. Mint the token as in `pasarguard.md` §2 (password hash). Check the nodes list afterwards.
2. **DNS:** every record that points at the exit **and** every relay name that carried that location
   (`LOC.tunnel.example`, `wg-LOC.example`, the direct name). Record the name, type and value in a backup file
   before deleting, and list the same names again afterwards.
3. **Relays:** the DNAT lines for the location's port in **both** the running table and the persisted file
   (delete the running rules by handle, `nft -a list chain ... | grep PORT`, then rewrite the file from the
   backup copy without those lines and check the candidate with `nft -c -f CANDIDATE`; do not flush the table).
   Stop **and disable** the location's tunnel/backhaul/BackPack units and move their configuration files to a
   dated backup directory (they hold shared secrets).
4. **Other brand's fleet:** repeat for every relay that forwarded the same exit (a second panel may have had
   no node for it and still have relay rules and units).
5. **Workstation:** SSH alias, `known_hosts`, inventory and audit scripts (the exit list in the fleet check).
6. **Verify:** a fleet check shows no error row for the location, `nft list ruleset | grep OLDIP` is empty
   on every relay, no failed units, and real-user bytes on the other locations are unchanged.

## 15. A Relay Received A New IP Address

`operator-observed`, November 2026. The provider changed a relay's public IP (same server) after mobile
carriers could no longer reach the old one. The old address was referenced in eight kinds of place; use this
as the checklist and finish with a search for the old address:

1. **Prove the new address first:** SSH and the service ports from the operator's network, and one service
   port from a phone hotspot. Confirm the server is the same one (host key, uptime, running units).
2. **The relay itself:** web or proxy listeners bound to the address, trusted-sources / allowlist files
   (restart the service that reads them only at start), fail2ban `ignoreip`, anything with the address in
   its configuration. Back up each file as `FILE.bak-DATE`.
3. **Exits:** tunnel clients that dial the relay (Backhaul `remote_addr`, BackPack peer, xDi targets).
   Change one exit at a time and wait for the link to come back before the next.
4. **Other relays:** DNAT lines and masquerade lines that point at the address, the persisted nft file and
   the running table, and helper scripts that name it.
5. **DNS:** records that point at the relay (list them into a backup file first). For each name add the
   new record, confirm it, then delete the old one; never leave a name without an address.
6. **Operator side:** SSH alias, inventory, audit scripts, the skill or notes that name the address.
7. **Verify with data:** three UDP packets to each WireGuard relay port counted on the exit; a TLS
   handshake through each TCP port; the service's own status ping from an in-country probe; the fleet check.
8. **Late finds:** `grep -R OLDIP /etc` on the relay and the exits, `nft list ruleset | grep OLDIP`, and
   the DNS listing again.

## 16. Rebooting Hosts One By One (Pending-Reboot Packages)

Do it in a quiet window with the owner's yes, one host at a time, exits before relays.

1. Snapshot first (running services, containers, listening TCP/UDP ports, reserved ports and port range,
   nft rule count) and keep it for the diff.
2. Check that every fixed port of every brand on that host is in `net.ipv4.ip_local_reserved_ports` and that
   the sysctl files hold the intended values (`pasarguard.md` §8). Add what is missing **before** the reboot.
3. A location split over two exits: drain the exit being rebooted by pointing the relay DNAT map (or
   the redirect rule) at its sibling only, check the sibling's headroom (free RAM, cores), reboot, test
   every relay path to it (`scripts/relay/data_matrix.sh`), then restore the split. Keep the masquerade
   rule for the sibling in place throughout.
4. Reboot (`scripts/local/reboot_verify.sh` waits for a new `boot_id`). The jump host itself is rebooted
   by connecting directly, not through itself.
5. Diff against the snapshot: ignore random Xray/containerd local ports; investigate any fixed port that
   did not come back, a node whose Xray exited 255, and a live sysctl that differs from its file.
6. Panel: all nodes connected, node usage back to the normal level, subscription URL answers.
7. Hosts with no swap: add a swapfile (`fallocate -l 2G`, `mkswap`, `swapon`, fstab line,
   `vm.swappiness=10`) before the next busy period.

## 17. Taking A Relay Out Of Service, And Reboot Checks

1. Inventory every use first: location, subscription, WireGuard, direct, brand and nameserver records,
   forwarding rules, tunnel units, and non-VPN services sharing the host.
2. DNS removal alone leaves clients with cached or saved addresses. If the relay must stop carrying traffic,
   also disable its forwarding and tunnel units, keep the configurations, and leave a restore note on the
   host.
3. Before any reboot, check the co-tenants and say what stops.
4. After a reboot run `systemctl --failed`: a proxy that resolves a hostname at start can fail when name
   resolution is not ready, while tunnels and DNAT look fine.

If SSH "disappears" but forwarding works, suspect a moved port or a changed access rule: ask who changed it
before reporting the service as down. Before reporting "no access" from a raw address, retry with the fleet
key (`-i KEY -o IdentitiesOnly=yes`); an alias may carry it and the address does not.

## 18. Adding Several Exits To A Live Fleet

`operator-observed`, December 2026: six new exits in four regions, joined to four live locations in one night without a
panel restart and without a reported outage. The order that worked:

1. **Survey, read-only:** cores, RAM, disk, virtualization, steal, kernel, open ports, addresses on the interface
   (`ip -br addr`). A second address shown in the provider's panel may not exist on the interface (`incidents.md` 111).
2. **Base:** Docker, BBR and `fq`, conntrack values loaded after the module, swap, reserved ports before the first
   start of Xray (`scripts/node/host_tune.sh`, `capacity.md` §13).
3. **Node:** the same image digest as the rest of the fleet, its own key and certificate, node ports open only to the
   panel address. Write that rule to the persistent firewall file too.
4. **Register through the API** with the core of its location. All exits of one location need the same core, or
   at least the same Reality keys, because users do not know which exit they get.
5. **Link every relay to every exit** and test each pair on a temporary port, 8 to 10 probes plus throughput. Expect
   one relay to fail: GRE passed from three relays and lost everything from the fourth, which got reverse xDi links.
6. **One location at a time**, 10 to 30% weight, worst location first. Back up the rule file, check, replace in one
   transaction, read the counters, run the data matrix with 20 probes.
7. **Remove the temporary ports**, add the hosts to monitoring, write the splits into the inventory.
8. **Next day:** test every leg again. Four links of one relay were dead within two days (`tunnels.md` §22).

Small traps of that night:

- A large binary pushed from the operator's workstation through a filtered link arrived truncated. Compare the sha256
  on both sides. Pulling it over HTTP from a sibling server worked.
- `Text file busy` while replacing a binary: a dead upload still held the file. Find it with `fuser -v FILE`.
- A public speed-test endpoint answered 403 to some datacenter addresses. Use the provider's own mirror or a file on a
  sibling.
- A relay tested from itself gives false zeros, because local traffic skips the DNAT rules. A server that becomes a
  relay stops being a valid probe.

## 19. Moving The Panel To Another Host

For a planned move or after losing the host (`pasarguard.md` §24 and §25). Impact: administrators, bots and
subscriptions are interrupted during the switch. Users stay connected if the nodes' `keep_alive` is longer than the
switch. Rollback: start the old panel again on its unchanged database and point the names back; changes made on the new
panel are then lost or need a merge.

| Step | Check |
|---|---|
| Lower the DNS TTL and raise `keep_alive` the day before | nodes show the new value after their next start |
| Copy the Compose file, `.env`, data directory, certificates; same image digests | `docker compose config -q` |
| Import a fresh dump into the new database | user and node counts equal the old panel |
| Add the new panel address to every node's firewall, live and in the file | from the new host, a TCP connect to each node port |
| Block the old panel address on the nodes, then stop the old panel and turn off its restart policy | one caller address in each node log |
| Start the new panel | all nodes connected |
| Change the panel-port DNAT on the relays, the subscription and panel names | `GET` of a subscription and a wrong-password `POST` through every address |
| Pins in `/etc/hosts` of bot servers, firewall lists of co-tenants, monitoring | one purchase test in the bot |
| Backups: cron line, retry wrapper, destination | pieces delivered after the first run |

The old host may return on its own weeks later. The restart policy and the node firewalls are what protect you.

## 20. Rebuilding A Relay Under The Same Address

`operator-observed`, December 2026. A relay whose SSH never came back was reinstalled by the provider.

1. Save and remove its DNS records first: location, subscription, WireGuard, direct and brand names. The forwarding may
   still work until the reinstall, so this costs nothing.
2. After the reinstall the host key changes. Read the fingerprint in the provider console
   (`ssh-keygen -lf /etc/ssh/ssh_host_ed25519_key.pub`), compare it with what two networks see, and only then
   `ssh-keygen -R ADDRESS`. The owner does this, and installs the fleet key; never use a password from a chat.
3. Compare `nproc` and RAM with the old server. This one came back with 1 core and 2 GB. Such a relay may carry kernel GRE
   links and DNAT, not user-space tunnel servers.
4. Rebuild: upgrade, tuning, GRE to every exit, the split map, the DNAT unit, modules at boot. The exits' GRE ends still
   point at the same address and come up without a change; new exits need their end built.
5. Test each location from two other in-country servers with 20 probes, then add only those names. Two locations were left
   out because their exits were reachable from that relay only through tunnels it did not have.
6. List what the old server did besides the VPN, and what is **not** restored: UDP and WireGuard rules, a
   subscription forward, DNS services, certificates.
7. Fix every SSH alias and `ProxyJump` that used it. Its SSH port had changed, so servers behind it looked dead. Keep a
   second jump path at all times.
