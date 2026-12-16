# Incident case studies (anonymized)

Short and factual: symptom → diagnosis → fix → lesson. Names, addresses and dates are removed.

1. **Relays accept tunnels but carry nothing.** Only one location worked; users on two relays fell to
   zero; tunnel control channels said "established". Diagnosis: those DCs dropped data on flows opened
   from abroad, and reboots didn't help. Fix: DNAT mode on both relays toward exits they could still reach
   (18/18 paths OK). Lesson: only data tests count, and relay egress can survive when ingress dies.
2. **Fresh exit IP blacklisted after ~8 hours.** A new exit took one location's traffic from two DNAT
   relays: ~1,100 users, 60–80 GB/h. Overnight its users fell to 1, with 100% ping loss from every
   in-country server while it stayed fine from abroad. Fix: move those relays back to the older exit, and
   drop from DNS the relay that could reach neither exit. Lesson: DNAT exposes exit IPs; reverse tunnels
   survive the blacklist, so plan to rotate IPs.
3. **A heavy node became slow for everyone (6–10 s per request).** Google failed, and client "ping"
   tests timed out. Cause: WARP running inside Xray stalled at ~30k connections. Fix: a node-specific
   cloned core with the WARP rules sent DIRECT. Lesson: in-process WARP doesn't scale; per-node cores need mirroring.
4. **Tunnel clients reached 1–2 GB each, and the OOM killer struck at peak.** Cause: 4 MiB mux buffers
   plus pool bloat after reconnect storms. Fix: 1 MiB buffers, coordinated restarts, 4 GB swap. RAM in
   use halved.
5. **Xray looped on `exit status 255` after a restart.** Causes: another container's random API port
   equal to a fixed inbound port, or a fixed port taken as an ephemeral source port. Fix: restart the
   offender, and reserve all fixed ports. Lesson: the real error is only in the panel log.
6. **A location went fully down for a minute while the panel was unreachable.** Cause: node
   `keep_alive = 60` stopped Xray on its own. Lesson: raise keep_alive, and count the stops per week.
7. **A 5-minute outage caused by our own loop.** In zsh, `set -- $pair` did not split, so an IP address
   was written into a tunnel's buffer setting and the tunnel crash-looped. Lesson: explicit per-host
   commands, and grep configs after every batch edit.
8. **A relay was reported "dead" while it was only down for 2 hours.** Lesson: find the outage window
   in the journal before declaring anything dead, and probe from two vantage points.
9. **A provider throttled an exit to 20 Mbit/s** once the monthly volume crossed a threshold: 5%
   retransmits, ICMP loss even to a nearby anycast address, daily volume more than halved. Fix: replace the
   server, reusing the same tunnel tokens, so no relay changes were needed.
10. **Another admin's node ate the CPU on a shared exit** (119% CPU), on top of 50–70% hypervisor steal.
    Lesson: identify tenants by panel IPs in node logs; remove only with the owner's go-ahead; send steal
    evidence to the host.
11. **The certificate renewal silently depended on a relay forwarding port 80.** Lesson: document such
    forwards and never remove them in cleanups.
12. **The panel was unreachable through one relay only.** Cause: `tcp_mtu_probing=1` collapsed the MSS
    to 48–1024 bytes on a lossy path. Fix: set probing to 0 and restart that tunnel.
13. **Subscriptions came out empty after a DB-created core.** Cause: the panel's inbound-cleanup job
    deleted the new tags before the panel restarted. Fix: re-attach the hosts and groups, then restart.
    Lesson: restart immediately after creating a core.
14. **A retired server stole a relay's control channel** after a reboot. Cause: its tunnel clients were
    stopped but still enabled. Lesson: always disable them on retirement.
15. **DIRECT users dropped at migration time.** The DNS moved before the panel switch, so users reached a
    server without config. Lesson: switch the panel first, put an nft bridge on the old IP, then move DNS.
16. **Reseller hit their data cap and all their users dropped at once.** Their notifications were
    broken, so nobody saw it coming. Lesson: track reseller quota burn yourself and warn days ahead.
17. **Most forward xDi links died in one night.** Units stayed `active`; peer ping 100%. Links dialed by
    the exits survived. Fix: rebuild as reverse links. Lesson: prefer the exit-dials-relay direction and
    re-check every link daily.
18. **A fresh link was filtered 40 minutes after it went live.** It was reported as fixed after a
    10-minute check. Lesson: never call a new path stable before the next-day check.
19. **Two reverse links on one exit, only one worked.** Each passed alone; together the second showed
    100% loss and "different tunnel's tag" warnings. Fix: one dialed xDi link per exit, other relays via
    other modes.
20. **Nodes on a moved server stayed "error".** The node certificates named the old IP and the panel's
    strict TLS check refused them. Fix: new certificates and an updated stored certificate in the panel.
21. **A relay went dark for hours: its traffic quota ran out.** Three locations that used only that relay
    dropped. Lesson: track relay quotas and give every location a second relay.
22. **A sales bot abroad could not create services.** It called the panel through an in-country relay
    that drops foreign-initiated flows. Fix: pin the panel name to the panel IP on the bot's server.
23. **The panel and subscriptions were erratic (1 s to timeout).** One busy relay carried the panel
    domain. Fix: timed each path, moved the domain to the steady ones and a direct record.
24. **A location was "unusable" though every unit was up.** Its only relay reached the exit with 50%
    loss; handshakes took 5–9 s. Fix: a reverse link from another relay; real-user bytes per connection
    roughly doubled.
25. **A rebooted exit's node failed to start.** First an inbound port was busy at start time, then the
    panel-to-node path lost half its packets so `Start` never arrived. The provider's network was the
    cause; a sibling node with a small user list still connected.
26. **Adding a location to a 1-core relay slowed two others on it.** Fix: moved a location that had a
    healthy alternative relay off it instead of removing the new one.
27. **A relay dropped packets after a provider reboot.** Its conntrack limits lived only in `sysctl.d`,
    which runs before the conntrack module loads, so the table was back at 8192 entries with a 5-day
    timeout and filled up (`table full, dropping packet`). Fix: higher limits applied immediately, module
    loaded at boot, sysctl re-applied by the DNAT unit. Lesson: check `nf_conntrack_max` after any reboot.
28. **GRE carried a whole fleet when TCP and xDi did not.** One relay's datacenter passed GRE to every
    exit; persistent GRE links plus DNAT gave every location a second relay and cut a 1-core relay's CPU
    from 60% to 1%. Another datacenter blocked GRE entirely. Lesson: measure GRE per relay.
29. **A relay's IP was rotated three times in two days.** Each time its tunnels died and a location that
    depended on it went down until someone noticed. On the new range only exit-dialed xDi worked, and a
    day later that died too. Lesson: a relay with an unstable address must never be a location's only
    relay; a health check that removes dead relays from DNS would have saved hours.
30. **Bot renewals failed for an hour after a relay was added to the panel domain.** The relay used an
    xDi path; reads worked, but `POST`/`PUT` bodies stalled ~16 minutes and returned `400`, so the bot
    refunded every order. Fix: removed the relay from the panel domain. Lesson: test a `POST`, not a page
    load, before putting a path behind the panel domain.
31. **A second dialed xDi link on four exits looked fine, then died.** Each passed its first test and was
    at 0 Mbit minutes later; the original links survived. Lesson: one dialed xDi link per exit, also on
    exits shared by two brands.
32. **A dead reverse link burned half a core on a saturated relay.** Fix: disabled it on both ends.
    Lesson: remove dead links as soon as they are confirmed dead.
33. **20,000 failed panel logins per day from one address went unnoticed for four days.** Found while
    debugging a bot failure. Fix: blocked with a dedicated nftables table after the operator confirmed.
    Lesson: review `auth_failures.sh` output during routine checks.
34. **Half of the users could not load their subscription.** The subscription domain listed a relay and
    the panel's direct IP; the direct IP answered small requests but delivered nothing from two of three
    in-country datacenters. Fix: removed the direct IP. Lesson: test a realistic download through every
    address (`scripts/relay/panel_path_check.sh`), not only a login.
35. **A location stayed down 30 minutes after its relay was fixed.** All of its records had been deleted
    while no relay worked, and resolvers had cached the NXDOMAIN. Lesson: never leave a name empty.
36. **A tunnel location had zero users for days with every path healthy.** Its inbound was in no group.
    Fix: added it to the same groups as the other tunnel inbounds (`scripts/panel/inbound_groups.py`).
37. **The same relay ran out of traffic quota twice in one week.** Each time the locations it served alone
    went dark until the operator bought more. Lesson: watch relay quotas and keep a second relay per
    location.
38. **A new exit could not carry a tunnel at any useful speed.** It downloaded at 680 Mbit but uploaded
    7–11 Mbit to anyone; every relay measured the same. The cause was the provider's upload cap, which no
    tunnel can fix.
39. **One relay rotated through four public IPs in four days.** Two ranges were usable (GRE and downloads
    fine), two were dead in every mode; another provider's new range was dead for days too. Lesson: when
    a new range fails every test, ask for a different range.
40. **A relay was pulled from DNS while ~1,500 users were on it.** The operator's own connection to the
    relay ports failed one evening (0 bytes), while every other in-country datacenter reached them fine.
    Fix: put the relay back. Lesson: confirm a dead relay from two independent in-country probes and from
    the exit side before touching DNS.
41. **The panel failed now and then for no visible reason.** Its database pool was at the default 5+5 and
    hit `QueuePool limit` 89 times in three hours. Fix: pool 20+40 and a recreate of the container
    (`pasarguard.md` §19).
42. **The panel did not open from Iran at all.** It sat behind Cloudflare's proxy, which in-country
    resolvers mapped to `188.114.98.0/.99.0`, and its direct IP was bulk-throttled. Fix: the panel port
    DNATed over GRE on two relays, a certificate covering the subscription name, then DNS-only records
    on the relays (`pasarguard.md` §20).
43. **An exit was pinned at 200 Mbit.** Idle CPU, no steal, and 2–4 Mbit for a fresh download: a provider
    throttle. Fix: the relay's path for that location moved to another exit over a new GRE link, tested on
    a spare port first (`node-lifecycle.md` §12): 10.7 → 92 Mbit per connection.
44. **A foreign panel's node was found on an exit.** Its control connection went to a panel IP outside the
    fleet and it carried ~54 users. Removed with the operator's go-ahead after backing up its compose
    directory and data.
45. **Two servers came back changed one morning.** One had new SSH host keys, the other half its cores; the
    provider had rebuilt or resized them. Lesson: verify a changed host key from abroad before trusting it
    (`node-lifecycle.md` §13).
46. **A reverse link to a relay lost 65% of its packets.** Packets of every size were lost, so it was not
    the MTU: the relay's network was dropping foreign traffic. Fix: removed that relay from the
    location's DNS.
47. **Bot purchases failed again a week later.** Someone re-added a relay that was known to stall `POST`
    bodies to the panel domain (this time over GRE). Lesson: keep a list of addresses that must never be in
    the panel record, and run `scripts/relay/panel_path_check.sh` after anyone changes it.
48. **One exit carried a whole location while its sibling idled.** Re-pointing one relay to the idle exit
    halved the load in minutes (`capacity.md` §10).
49. **Two new exits got hosts and DNS but no group.** Neither would have reached a single user. Lesson:
    run `scripts/panel/inbound_groups.py` after adding any node or inbound.
50. **A bot abroad had to sell services on panels hosted in the country.** It could not reach them
    directly; a password-protected proxy on the one in-country relay that accepts flows started abroad,
    open only to the bot's IP, solved it (`scripts/relay/bot_panel_proxy.sh`).
51. **A location died after a provider reboot while the panel said `connected`.** The exit's Xray never
    restarted; re-saving the two nodes fixed it (`pasarguard.md` §12).
52. **A relay's xDi links all died in 20 minutes.** Four reverse links had tested at ~200 Mbit; after
    several ran together, ICMP from abroad to the relay was blocked (`tunnels.md` §15).
53. **A relay's direct DNAT to one exit gave users almost nothing.** 0.02 MB per connection through that
    relay while the exit served other paths at ~1 MB. A forward xDi link to the same exit passed
    100–140 Mbit; re-pointing the DNAT to the tunnel IP fixed it without a DNS change.
54. **Two servers' SSH host keys changed overnight.** The provider had migrated both (new cloud-init
    instance id, new hostnames, data intact). The keys matched from three vantage points and only known
    keys were authorized, so the entries were replaced (`node-lifecycle.md` §13).
55. **Two relays in one datacenter could not keep any tunnel.** GRE lost 70%, direct TCP to every exit
    carried ~0 while Cloudflare ran at 100+ Mbit. A single reverse xDi link ran at ~100 Mbit for 2–6
    minutes, then ICMP between that relay and that exit was blocked; exits without a link stayed open.
    Lesson: when a fresh link dies like this, disable it at once (each retry burns another pair) and ask
    the provider for an IP in another range (`tunnels.md` §15).
56. **The relay that stalls bot `POST` bodies was found in the panel record a third time**, this time
    replacing the working address instead of joining it. Lesson: run `scripts/relay/panel_path_check.sh`
    on every routine check, not only after a known DNS change.
57. **A GRE link answered from one end only.** Exit-to-relay ping worked, relay-to-exit lost 100%, and
    the location's ports were closed on that relay; restarting the relay's GRE unit fixed it
    (`tunnels.md` §16).
58. **A relay that was also every SSH jump host went dark.** Ping still answered but every TCP port,
    SSH included, was closed, so the operator lost SSH to the other relays too. Its users moved off once
    the record was removed. Lesson: keep a second jump host in the SSH config and probe relays with TCP,
    not ping.
59. **A new relay set up by someone else lacked one port.** Every location worked except one name whose
    host used a second port on the same exit. Lesson: map ports from the panel's host list
    (address, port), not from memory, and probe every port on every relay before adding it to DNS.
60. **A location had zero users while the panel showed its node connected.** The node had not
    rebooted; its core had stopped. Re-saving the node fixed it in seconds. Lesson: check listeners
    on every routine check (`scripts/local/listener_check.sh`, `pasarguard.md` §12).
61. **A 2-core relay ran out of CPU at 150 Mbit.** Two copies of a third-party tunnel tool, started by
    hand from an SSH session days earlier, were spinning at ~16% CPU each while listening on nothing;
    the binary ran from a deleted in-memory file under a one-character process name. Lesson: on a
    relay that is busier than its traffic explains, list processes by CPU, check
    `/proc/PID/cmdline` and `/proc/PID/exe`, and ask the operator before stopping anything you did not
    start.
62. **Offloading a saturated relay took three locations down.** To relieve one relay at its bandwidth
    ceiling, three names were left on the other relay only; that relay dropped an hour later and the three
    locations went dark. Lesson: never leave a name on one relay, even temporarily. Relieve a saturated
    relay by adding capacity, or by dropping it only from names that keep two other relays.
63. **Almost every node of a panel lost its core within a few hours.** Tunnel, WireGuard and direct nodes
    on seven exits all showed `connected` while their Xray was stopped; the panel log said
    `Stream failed ... backend not initialized` and also showed database lock timeouts and 5–15 s API
    responses. Re-saving every node brought them back. A port-listener check only covered the tunnel
    ports and missed the others. Lesson: scan every node container for `Code: Unavailable`
    (`docker logs --since 3m`), and consider a panel-side watchdog that re-saves nodes whose stream fails.

64. **Constant disconnects on one exit that every synthetic test called healthy.** Ping, bulk TCP and the
    panel were clean. Per-relay `ss -ti` on the exit showed one relay's users with 5x the retransmission
    and connections moving a tenth of the data. Moving that relay's port from DNAT to an exit-dialed stealth
    BackPack tunnel fixed it. Lesson: judge a relay-exit pair by its real user sockets, not by ping or
    `nc` throughput.

65. **Every direct config died at once, with every server healthy.** The direct names lived in a separate
    domain whose registration had lapsed; the registrar put it on `clientHold` and removed its nameservers,
    so the names stopped resolving everywhere. Exit ports, nodes and the panel were fine, and the direct
    ports simply had no connections. Moving the hosts to new names in a live domain restored them. Lesson:
    when every config under one domain fails together, run `dig @1.1.1.1` and `whois` before touching
    servers, and track the expiry date of every domain the subscription uses.
66. **Panel API scripts broke after a panel upgrade.** After PasarGuard 5.5, `create_admin_token` rejects
    database admins without the password hash (`Database admin tokens require a password hash`), so
    every helper that mints a token inside the container failed. Lesson: pass `hashed_password` from the
    `admins` row (see `scripts/panel/node_edit.sh`), and re-run one read-only API call after any panel
    upgrade before relying on the helpers.
67. **After a relay reboot one ICMP-carried tunnel never came back.** The relay ran a source-IP allowlist
    (customer-IP enforcement) that dropped ICMP echo requests from addresses not on its lists, in the
    `raw` table before any tunnel accept rule. The exit that dialed the tunnel had been admitted only by a
    runtime "learned" set, which is empty after a boot; the exit's handshake log said `did not answer in 6
    attempts` while a packet capture on the relay showed its echoes arriving. Adding the address to the
    live set was undone minutes later, because the service rebuilds its sets from the configuration it read
    at start. Fix: add the exit to the persistent trusted-sources setting **and restart the service** so it
    re-reads it. Lesson: after any relay reboot test every tunnel with a flood ping, not only unit status;
    any allowlist, ICMP rate limit or "learned" set on a relay also applies to tunnel carriers, so every
    exit that dials the relay must be in the persistent list.
68. **A relay went dark on every port, SSH included, from every vantage point.** An earlier reading of
    "down" on this host had been wrong (its own firewall drops ping and brute-force load made SSH banner
    exchanges time out; data ports still answered), so this time the evidence was stronger: TCP data ports
    from an in-country server, SSH from two other servers and the neighbouring address all failed, while
    its tunnels' far ends showed no traffic. It was the monthly traffic quota again (cf. 21, 37): the
    provider suspended it, and it came back minutes after the operator bought more. Lesson: when a host is
    unreachable on **all** ports from **all** vantage points, look at the provider panel's quota and billing
    first, before debugging routes; and judge "down" by data ports from an in-country server plus the
    tunnel far ends, never by ping or one SSH banner.
69. **A panel had been stopped for days and nobody noticed.** Its container showed `Exited (137)` since a
    graceful stop; nodes kept serving, so no alarm fired. `restart: always` does not restart a container
    that was stopped by hand, **but a reboot of the Docker daemon starts it again**, so a routine reboot
    would have revived a panel the operator might have stopped on purpose. Lesson: include `docker ps -a`
    (Exited panel or database containers) in every audit; before a scheduled reboot, either ask whether the
    stopped container should come back or pin the current state with
    `docker update --restart=unless-stopped CONTAINER`, and restore `always` when it is started again.
70. **An upgrade left the bootloader package half-configured.** On a server cloned from a template the
    bootloader's debconf setting named a disk that does not exist on this virtual machine, so the package
    failed in `dpkg` (`/dev/vda does not exist`) while everything else upgraded. Rebooting in that state is
    a gamble. Fix: `debconf-set-selections` with the real disk (`lsblk`), then `dpkg --configure -a`;
    confirm that `/boot` has the new kernel and `dpkg --audit` is empty. Lesson: finish every upgrade with
    `dpkg --audit`, and for cloned images compare the bootloader device with `lsblk` **before** the first
    upgrade (`scripts/node/apt_upgrade_safe.sh` now prints a warning).
71. **A relay lost its SSH listener after an OpenSSH upgrade, and it was the jump host for others.** The
    daemon uses a custom port; after the upgrade nothing listened on it until someone restarted it from
    the provider console, and every server reached through that jump was unreachable meanwhile. The cause
    was not isolated (a socket-activation drop-in with the custom port existed). Lesson: before upgrading
    `openssh-server` on a host that is anyone's only jump, set up a second jump path and provider-console
    access, take the `ss -tlnp` listener list before and after (the upgrade script prints both), and never
    reboot or upgrade a second relay while the first one's SSH is unconfirmed.
72. **A scheduled panel upgrade went through unattended.** A one-shot timer on the panel host (04:00 local,
    configured in UTC) took a database dump, pulled the new image, recreated only the panel service, then
    waited for the container, the HTTP port and **the same number of connected nodes as before** before
    declaring success; otherwise it re-tagged the old image and recreated the container. All nodes were
    connected 75 s later. Lesson: unattended panel upgrades are acceptable with a dump, a real health check
    (node count, not just "container up") and an image rollback; `scripts/panel/scheduled_panel_update.sh`
    does this. A rollback cannot undo a schema migration, so keep the dump until the next day.
73. **Small traps in the operator's own toolbox.** (a) A laptop running a full-tunnel VPN reached an
    in-country service from a foreign source address, while users inside the country connected fine; the
    service was healthy, the test path was wrong. Check `route -n get ADDRESS` before blaming a server, and
    test from an in-country server. (b) A local TUN/VPN makes `nc -z` report "open" for any address, so
    read a real protocol banner instead. (c) macOS has no `timeout`; run remote probes under `ssh -o
    ConnectTimeout` or use `bash -c` on the server. (d) `nft -c -f /dev/null` fails with "Not a regular
    file", so a "validate before replacing" step written that way aborts after the runtime change and
    leaves the persisted file stale; validate the real candidate file (`nft -c -f candidate`). (e) Reading
    a tunnel's configuration with `cat` printed its shared secret into the session log; show configs with
    `grep -v -i -E 'token|key|secret|pass'`. (f) A background job started as `a && b && c &` backgrounds the
    whole chain, so a file written from stdin ended up empty; install the file in one command and start
    the job in the next (preferably `systemd-run --unit=...`).
74. **A sysctl file said 3 hours; the kernel said 5 days, and an exit dropped connections.** On one exit the
    conntrack timeout was defined in a file, but the live value was the 5-day default, because `nf_conntrack`
    loaded after `sysctl` ran at boot. A 2-core exit with a 65k table reached 85% and the kernel log held
    `nf_conntrack: table full, dropping packet`; units, ping and node status all looked healthy while new
    connections were dropped. Lesson: audit the **live** values (`sysctl net.netfilter.nf_conntrack_max`,
    `..._tcp_timeout_established`) on every exit, not the files; load the module early
    (`/etc/modules-load.d/nf_conntrack.conf`); set ~7200 s and a table of at least 262144. Fleet-wide this took
    twelve hosts and no restarts (`scripts/node/host_tune.sh`; `capacity.md` §13).
75. **Half of all tests failed for one location, and the cause was one dead DNS member.** The location's
    round-robin name had a relay address that no longer answered from the test vantage point; every other
    record worked, so roughly every second connection stalled while each server looked healthy. Lesson:
    test every A record of a name separately (`dig +short NAME` then one probe per address) before blaming
    the exit; remove the dead member only after the others pass a real-data test, and never remove the
    last record of a name. Add the relay back only after it passes from an in-country probe and a mobile
    network.
76. **Mobile subscribers could not connect while fixed-line users could.** Users of two large mobile
    carriers reported that the game and VPN names timed out; a probe from a fixed line passed. From a phone
    hotspot the relay's old address timed out on every port while the same relay's neighbouring address
    answered. Lesson: when the complaint is limited to certain carriers, probe from a phone hotspot of each
    carrier, not only from servers. The fix was a provider ticket (concrete measurements, a working
    baseline, a request for a new address); until then a temporary forward through a second in-country
    relay carried the traffic. Remove temporary forwards afterwards and check that nothing still depends
    on them.
77. **A relay got a new address and the old one was in more places than anyone remembered.** The same
    server, new IP. References were found in: every exit's tunnel client (Backhaul and BackPack files), the
    relay's own web proxy listener and trusted-sources list, another relay's DNAT lines and its helper
    script, fail2ban whitelists, ~20 DNS records, the SSH alias and the operator's local scripts. Method that
    worked: (1) check the new address from the operator's network and a phone hotspot, (2) back up, (3) update
    the relay's own listeners and allowlists first, (4) re-point each exit client one at a time and wait
    for the tunnel to re-establish before the next, (5) move DNS last, one name at a time, adding the new
    record before deleting the old one, (6) prove each UDP/WireGuard path by sending three UDP packets
    to each relay port and counting them on the exit with `tcpdump udp dst port 51820`, (7) grep for the
    old address everywhere. See `node-lifecycle.md` §15.
78. **Secrets reached the session log twice in one night.** A `grep` over an access-control file printed the
    node-agent token in the same file; a root password was pasted into chat. Lesson: filter any config read
    with `grep -v -i -E 'token|key|secret|pass'`; treat a pasted password as burned (do not use it, tell
    the owner to rotate it) and ask the owner to install an SSH key instead; rotate a token that was
    printed.

79. **A short cross-border blip left two tunnels half-dead while the panel, the agents and `systemctl` all said healthy.**
    Around the same minute, the control channel of two relay-side BackPack servers dropped and never recovered:
    one location through one relay failed 100% of the time, another failed about 30% (one half of a numgen
    split). Clients still held connections and the nodes still showed "connected", so nothing alerted. A
    single probe passed by luck. Lesson: after any network event, run the relay x location matrix from a probe
    that is not one of the relays with `TRIES=6` (and `TRIES=20` for a split location) and read the
    ok-ratio, not one status code. A client-side restart did nothing; **restarting the relay-side server unit
    of that one tunnel** fixed it in seconds (only that path flaps). Ask first if your rules require it, and
    prefer the client restart as the cheaper first step. `scripts/relay/data_matrix.sh`, `tunnels.md` §20.
80. **After a reboot an exit's Xray would not start because a tunnel's outgoing connection took its port.**
    The exit came back, the node showed "backend not initialized", and Xray looped on exit status 255. A
    tunnel client dialing a local service port with `ip_local_port_range 1024 65535` and no reserved ports can
    connect to itself and hold the port (TIME-WAIT/ESTABLISHED on `127.0.0.1:PORT`). The same happened on a
    second brand's container that shares an exit: its ports were not in the reservation list. Lesson:
    reserve every fixed port, including the other brand's node and tunnel ports, **before** rebooting a host
    (`ip_local_reserved_ports`, `pasarguard.md` §8); `ss -K` frees an existing stuck connection; verify with
    `docker logs` that Xray reports "started"; the live `ip_local_port_range` can also fall back to the
    default after boot, so compare the live value with the file (`sysctl --system` re-applies). The sysctl
    list is normalized by the kernel (ranges merge), so a text diff of live vs file is cosmetic.
81. **Fixed-port alerts for random Xray ports after every reboot.** A monitoring panel baselined random
    local listener ports (Xray's internal API ports) and raised "port stopped listening" criticals after each
    restart. They are not service ports. Lesson: drop those baselines (a panel with a listener-baseline API
    should expose "forget this port") and treat only fixed service ports as outages; confirm with the
    relay x location matrix, not with the alert.
82. **Hundreds of HTTP 400 "notification delivery failed" lines a day, while the admin group received every
    alert.** The panel sends each user status-change message twice: to the shared group and to the Telegram
    id stored on the user's admin. For administrators who never pressed start on the notification bot (or
    whose id is wrong) Telegram answers `chat not found` and the panel retries three times. Lesson: check
    the group with `getChat`/`getChatMember` and topics with `sendChatAction` (nothing is posted), then
    `getChat` each admin id; ask those admins to start the bot. Do not clear their stored ids when another
    bot identifies them by that field. `pasarguard.md` §22.
83. **Rebooting a whole fleet, and a host with no swap that had already been OOM-killed.** Sequence that
    worked with no user-visible outage beyond seconds per host: snapshot services, containers and listening
    ports on each host first; reboot one host at a time; wait for a new `boot_id`; diff the snapshot; test
    the node in the panel. For a location split over two exits, first drain the exit (point the relay DNAT
    map at the sibling only; keep the matching masquerade rule), reboot, test the relay paths, then restore
    the split. An exit with no swap and a busy Xray was killed by the OOM killer: add a 2 GB swapfile and
    `vm.swappiness=10` (cheap insurance, not a fix for a too-small host). `node-lifecycle.md` §16.

Provider tickets: give a short table of measurements with time and time zone, compare the failing
destinations with a working baseline (1.1.1.1, domestic datacenters), state what changed (for example a
new IP), and ask for a concrete fix (re-routing, another IP range, removing a bandwidth limit, moving off
an overloaded host). For in-country providers, describe the problem as connectivity to foreign servers;
do not describe the workload.

84. **Relay DNS was changed on one zone only, and every reseller domain stayed on dead relays.** Resellers
    had their own configuration domains (a per-admin variable in the panel). Each relay change was applied to
    the main zone, so for brand users every location failed while the operator's checks passed. Lesson: read
    each administrator's configuration domain from the panel, make those tunnel, direct, WireGuard and
    subscription names CNAMEs of the main zone (list the names with no equivalent), and data-test every brand
    in a full check. The panel certificate must cover the brand subscription names.
85. **"Subscriptions are down" with a healthy panel.** A dead relay had been removed from the location names
    but was still one of two addresses on several subscription names, so part of the fetches went nowhere.
    Lesson: a relay-removal checklist covers location, subscription, WireGuard, direct, per-brand and
    nameserver records; save the removed values; test each remaining address several times from in-country.
86. **A relay lost only its international path.** It answered in-country and had not rebooted, but new
    connections to and from every foreign server failed (DNS included), so monitoring showed it offline.
    Old connections and kernel GRE links to some exits kept passing data. Lesson: test each location through
    it separately; with the operator's approval keep it in DNS only for locations where real users move data,
    and warn that the remaining links can be cut at any time. The opposite also happens: an agent keeps
    reporting (outbound works) while ping, SSH and every port are closed from in-country. A green heartbeat is
    not reachability.
87. **A relay came back with the same host key and nothing on it.** After a provider outage the SSH key was
    rejected and there were no tunnels, NAT rules or side services: the provider had reinstalled it from a
    template (which can ship the same host key) and issued a new address. Lesson: confirm identity with
    `ssh-copy-id -o HostKeyAlias=<old-ip>` (the operator types the password), rebuild tuning, tunnels, DNAT
    and agent, repoint the exits, list what was lost (side services, nameserver records, IP certificates), and
    add it to DNS only after every location passes.
88. **A relay accepted connections and reset new ones.** A saturated userspace-tunnel relay kept thousands of
    old connections while new ones sat in SYN-RECV and were reset after a few seconds. The probe alert was
    first dismissed because users were connected. Lesson: never silence a path alert on the evidence of old
    connections; open new ones, count SYN-RECV and listen drops, then offload.
89. **Reverse mux tunnels degraded again and again.** One path passed 0 to 2 of 6 probes while its siblings
    passed all: after several days of uptime, and every few hours on a relay short of CPU and memory. It also
    showed up as an unexplained imbalance between two sibling exits. Restarting the exit client and then the
    relay server relieved it each time; the cause was only inferred. Lesson: run the relay x location matrix
    before changing split weights, alert per path, and treat restarts as relief while capacity is fixed
    (`tunnels.md` §20).
90. **A new exit stopped serving overnight on a shared host.** The panel reported an API key mismatch: another
    tenant had re-created the default node install and replaced the key and port. At the same time a runtime
    allowlist entry for the tunnel was wiped by the daemon that owns the set. A tenth of one location failed
    for about 21 hours. Lesson: on a shared host use your own compose directory, container name and
    non-default ports; after an `env_file` change use `docker compose up -d --force-recreate` (a plain restart
    does not re-read it); edit the allowlist **file** and restart its daemon; re-check a new exit after a few
    hours.
91. **A public address was unreachable from the whole country while the server was healthy.** Ping, SSH and
    the user port failed from every in-country relay; the exit was reachable through another foreign server,
    and a packet capture on it showed that no packet from any relay arrived. Restarting both tunnel ends
    changed nothing, and an ICMP-carried tunnel cannot pass such a block. Lesson: capture on the far end
    before restarting anything. Options are a path through a relay that still has a working kernel or reverse
    link, a bridge through a reachable foreign exit, or a new address; say which users change egress.
92. **Root password logins from one of the fleet's own exits.** An audit found hundreds of failed and a few
    accepted password logins whose source was an exit with no matching interactive session: someone came
    through the VPN. The owner confirmed it was the team. Lesson: a familiar source address is not identity.
    Review accepted logins, ask before removing anything, and move to keys once every team key is in place.

93. **Every location failed within a minute while every tunnel, relay and exit was healthy.** The panel host
    had lost its network (its uptime did not change, so it had not rebooted). Nodes logged `disconnect
    automatically due to keep alive timeout`, then `xray core stopped`, about a minute later. All relay x
    location cells read 0/10 for about 100 minutes. The monitoring panel was silent, because its own host was
    down too. Check: when **all** locations die together, read one node's log for the keep-alive line and ping
    the panel host before touching a tunnel. Fix: bring up a panel on another host from the latest backup.
    Prevention: a larger `keep_alive`, a rehearsed standby, the panel address hidden behind relays, and a
    monitor on a host that shares nothing with the panel. `pasarguard.md` §3 and §24, `architecture.md` §7.
94. **The only backup was in a chat, and parts of it were missing.** The archive was one zip cut into raw
    pieces, and the SQL dump ran through all of them. The operator first had 2 of 6 pieces, then 5 of 6, while
    users were offline. A piece from another hour does not fit. Fix: all pieces of one timestamp, joined in
    order, checksum, import, then **count users and nodes before starting the panel**. About 25,000 users
    (1.2 GB of SQL) imported in about 6 minutes. Accounts created after the backup hour were missing, so sales
    bots got 404 for them. Prevention: keep the last archives on disk and on a second server, and rehearse a
    restore. `pasarguard.md` §25.
95. **Two panels drove the same nodes.** After a move, the old panel host came back by itself and its panel
    container was still set to restart. In 20 minutes one node took about 650 calls from the new panel and 370
    from the old one, each with a different user list, so accounts could appear and vanish. Check: list the
    distinct panel addresses in a node's log. Fix: stop the old container and
    `docker update --restart=no CONTAINER`. Prevention: the nodes' firewall accepts the node ports from the live
    panel address only, in the running rules and in the persisted file. `pasarguard.md` §26.
96. **A panel ran on the wrong database for 2.5 hours after `.env` had been corrected.** The operator edited
    the database address in `.env` and ran `docker start`. That starts the old container with the environment
    it was **created** with. 99 users were missing, 42 edits were reverted and bots got 404. Fix: recreate with
    `docker compose up -d`, then prove which database is in use by counting users through the API and in the
    database. The two copies had to be merged by hand. `docker start` and `docker compose restart` never apply
    an `.env` change. `pasarguard.md` §26.
97. **Off-site backups were incomplete for hours and nobody saw it.** A temporary database left after a
    restore doubled the hourly archive from 6 to 12 pieces, because the backup script dumps **every** database
    in the container. Telegram then answered HTTP 429 (`retry after` about 40 s) and the script, which does not
    retry, dropped the rest: some hours 0 of 7 pieces arrived, others 3 of 6. Check: grep the backup log for
    `successfully sent` and `Failed` and compare the number with the pieces. Fix: drop the temporary database
    after a last dump, and retry on 429. The next run delivered 7 of 7; whether a retry was needed in that run
    was not established. `pasarguard.md` §25.
98. **GRE links died one relay-exit pair at a time, with every unit `active`.** Over about a week a relay lost
    three of its six GRE links to new exits, later a fourth, while other relays kept GRE to the same exits. GRE
    packets left the relay and never arrived; the exit's public address still answered ping. A weighted split
    kept sending the dead leg its exact share: a dead 30% leg gave 28/40, a dead 65% leg 11/40. One link passed
    ping and still lost half of the data tests. Another died within minutes of getting 50% of a location. Check
    **each leg**, from both ends, with at least 20 data probes. Fix: take the dead leg out of the map, then give
    its share to live legs, or use a direct DNAT or a reverse ICMP link to the same exit. `tunnels.md` §22.
99. **A second exit passed the connection test 10/10 and delivered 1 to 12 Mbit.** It was added to repair a
    split. The success ratio went from 11/40 to 40/40, the change was reported as fixed, and users stayed slow.
    From the same relay three other exits gave 40 to 54 Mbit, and from another relay the same exit gave 36 to
    48. The defect belonged to one relay-exit pair. Lesson: a connect ratio proves reachability only. Measure
    throughput on every candidate leg, several times, before it gets weight. `capacity.md` §15.
100. **Monitoring said an exit was blacklisted from every relay, and its users were fine.** The monitor tested
    direct TCP from each relay to the exit's public address, and all of them failed. The relays reach that exit
    over GRE or through tunnels the exit dials, and the advertised location ports answered 19 to 20 of 20.
    Lesson: the direct test describes the exit's address, not the service. Judge the location by its advertised
    relay ports. The alert still matters for names that point straight at the exit and for DNAT failover.
    Blocks also end: one address blocked in late November was open again by the next day, and stayed open.
    `iran-filtering.md` §6.
101. **Reverse tunnels wedged on three days out of six.** Each unit was `active`, one with a connection nearly
    two days old, while a local test on the relay (`127.0.0.1` and the tunnel's own port) passed 0 to 2 of 10.
    Restarting only the relay-side server unit of that link restored it in seconds (10/10, then 30/30). One link
    broke again two days later and one recovered alone. The cause was not found. Prevention: run the local per-leg test on a timer and alert
    on the ratio; a unit state cannot show this. `tunnels.md` §20.
102. **A relay killed its own connections, then froze, and the sibling was blamed.** A 6-core relay with about
    24,000 connections logged `TCP: too many orphaned sockets` 142 times in a minute. Then its log was empty for
    40 minutes and every timer fired at once, with no reboot: the virtual machine had been frozen. Its users
    moved to a sibling, which then looked like the sick one. The first diagnosis (TCP memory) was wrong; the
    limit was `net.ipv4.tcp_max_orphans`. Fix: raise the limit and move load away. Lesson: compare the traffic
    graphs of siblings. The one that jumps **up** received the users; the one that drops is the patient.
    `capacity.md` §16.
103. **A relay answered ping and refused every VPN port, with the right SSH host key and a rejected key.** It
    happened twice in three days; its own services had not stopped, its logs held none of the failed logins,
    and its CPU fell. The connections never reached that machine. Suspected, not proven: another machine on the
    same address, or a filter in front of it. Providers ship templates with a fixed host key (incident 87), so a
    matching host key does not prove identity. Both times it ended with a reboot of the relay. Fix: take it out of
    DNS, open a ticket with times in UTC and ask about a duplicate address (ARP), an anti-DDoS filter and the
    switch. Return it to DNS only after 10/10 on every location **and** a working key login.
104. **Users reported "bad ping everywhere" after a relay was removed from two names.** Days later another
    relay died and stayed in DNS. The third relay now carried both shares: load 26 to 28 on 6 cores, with about
    60% softirq. About one connection in N also timed out on the dead address, and people call that bad ping.
    Load fell by half when the dead relay returned. Prevention: before removing a relay from a name, compute the
    load if one more relay dies; remove dead relays within minutes. `capacity.md` §15, `cloudflare.md` §7.
105. **Two exits of two locations went dark for about 90 minutes.** Their shares were moved to sibling exits in
    the **live** nft table only, with the files untouched, so restarting the DNAT unit was the rollback. The
    surviving exit passed 10/10 and delivered 1 to 3 Mbit, because it carried everything. After the return each
    leg was tested alone: one was still blocked from that relay, so only that change was written to the file. A
    web server and one tunnel had failed at boot because their address was not up yet. Lesson: use live-only rules
    for a short outage, persist only what must survive, and run `systemctl --failed` on every returned host.
106. **Sales bots timed out on "add volume" and the panel looked healthy.** The panel's 4-core virtual machine
    had 50 to 72% CPU steal for more than a day at only 60 Mbit. On top of it came full user lists
    (`limit=100000`, 20 to 62 s each), usage reports of 43 to 68 s, about 4,500 administrator logins in 6 hours
    and 45 pool timeouts. A bot read timeout says nothing about the result: the change may have been applied.
    Fix: ask the provider to move the machine, cache tokens, page the lists, and re-read the user before any
    retry. `pasarguard.md` §27.
107. **356 failed logins in every half hour, always the same number.** It looked like brute force. It was one
    bot with an old administrator password on a timer, and the same source also made valid calls. A real attack
    is irregular and tries many names. The many `404` answers on user lookups were bots polling deleted users.
    Lesson: count by source, name and interval before blocking anything. `pasarguard.md` §17.
108. **An exit hit its port limit and the VPN was not the main user.** About 870 Mbit in each direction, 1.2
    to 1.5% retransmits, load 13 to 19 on 8 cores. By listening port, the VPN's own inbound was 12% of the
    traffic and another tenant about 40%. After 40% of the location moved to new exits the load read about 4,
    although that reading was taken in a quiet hour. Lesson: split traffic by port before buying hardware. `capacity.md` §15.
109. **A relay was dead and could not be removed from DNS.** The Cloudflare API answered with error 10502 (too
    many authentication failures), then `Invalid API Token`. One of two token files on the workstation held a
    revoked token, and repeated tries had caused a lockout. The relay returned before a working token was found.
    Prevention: one token file per account, a weekly read-only call with each, and a person who can use the
    dashboard. Never loop on an authentication error. `cloudflare.md` §7.
110. **An exit could not deliver requests to a service hosted in Iran: 24% timed out.** The path from that exit
    was filtered. Routing only that address through the reverse tunnel to a relay, with masquerade there, fixed
    it, after the tunnel address was added to the relay's source allowlist. It failed again later, because the
    name had two A records and only one was routed. Lesson: route every address of the name and re-check when
    DNS changes. `tunnels.md` §24.
111. **A container restarted 766 times because its address did not exist.** The provider had assigned the
    server a second (floating) address, but nobody had configured it on the interface. A web server and a
    forwarder bound to it and failed, after weeks of "the server has two addresses" in the notes. Check:
    `ip -br addr` before using an extra address, and again after a reboot. The VPN on the first address was
    healthy throughout.
112. **Alerts about servers that had been changed on purpose hid the real one.** After an SSH port move, several
    rebuilds and retired tunnels, 84 stale listener baselines were open, plus path alerts for locations a relay
    never carried. Lesson: resetting baselines and the expected relay x location list is part of every planned
    change, not a later cleanup. Extends 81.
113. **A new DNS record existed in Cloudflare and nowhere else.** The subdomain was delegated with NS records to
    other name servers, so records under it in the parent zone are never served. A lookup made too early also
    cached the negative answer for about 5 minutes. Check: `dig +trace NAME`, then add the record on the servers
    that own the subdomain. `cloudflare.md` §7.
