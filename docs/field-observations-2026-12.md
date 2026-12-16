# Sanitized Field Observations - December 2026

## Scope And Trust

Continuation of `field-observations-2026-11.md`, covering 1 to 16 December: several small fleets with in-country relays
and foreign exits. Names, addresses, domains, providers, ports and tokens are removed. Everything here is
`operator-observed`, from single environments, and mostly short measurements. Treat the numbers as examples, not as
expected results; re-test on your own path. Statements marked `upstream source` were read in the public repositories on
16 December 2026.

The incidents behind these notes are 93 to 113 in [incidents.md](../references/incidents.md).

## Transports

- GRE is a property of one relay-exit pair on one day, not of a datacenter for good. Over a week one relay lost GRE to
  four exits one after another, while other relays kept theirs to the same machines.
- New GRE links from three relays to six exits all passed at first with no loss: about 80 to 100 ms to Europe, 165 to
  170 ms to the US east coast and 230 to 270 ms to Singapore. A fourth relay lost 100% of GRE to every exit and ran
  reverse ICMP-carried links instead.
- Direct TCP DNAT to an exit whose GRE link had died gave 10/10 and 27 to 30 Mbit in two cases. Days later one of those
  exits was unreachable over public TCP as well.
- Restarting the relay-side server of a wedged reverse tunnel took seconds and restored full success each time. Links
  broke again after about two days in one case.
- Kernel GRE cost almost no CPU on the relay. A relay that moved about the same traffic through user-space tunnels ran at
  the top of its CPU.

## Speed And Capacity

- One relay, single stream and four streams in Mbit/s: Central Europe about 270 and 1050, Northern Europe 150 to 215 and
  820 to 860, US East 115 and 447, South-East Asia 77 and 290.
- The same legs were 2 to 5 times slower in the evening than at midday.
- Moving half of one location from two loaded 4 to 6-core exits to two new ones raised a single-stream test from about
  4 to 40 Mbit on one relay and from 9 to 57 on another.
- An exit that answers all connection tests can still be useless: one leg gave 1 to 12 Mbit in 11 tries, next to 40 to
  54 on its siblings.
- Four relays moved between 15 and 23 TB each in seven days.
- A single-core relay with 2 GB RAM carried five locations over kernel GRE and DNAT in quiet hours. Its behaviour at the
  peak was not measured.
- An address assigned in the provider panel was not configured on the interface on any of five new servers.

## Panel And Backups

- `upstream source`: panel v5.6.0 connects a node created through the API without a restart, and has a setting that
  leaves cores running when the panel stops. pg-node v0.5.5 and later attach to a running core with the same
  configuration. Whether a panel restart is then invisible to users was not tested here.
- `upstream source`: the backup upload has no retry for HTTP 429, and dumps every non-system database.
- Importing 1.2 GB of SQL with about 25,000 users took about 6 minutes. A prepared move back to the first host
  interrupted the panel for 9 seconds.
- Six resellers were at 98 to 100% of their data limit at the same time. Their customers saw failed purchases.
- A panel with 25,000 users received about 4,500 administrator logins in six hours from bots that did not cache tokens.

## Attacks And Noise

- An attack on two provider addresses took down the panel host and the monitoring host together, because both addresses
  were public and both services lived next to production.
- During SSH brute force one 2-core exit spent about 80% of a core in PID 1. The link between the two was not
  established. The journal of another host had grown to 1 GB from failed logins; it was capped at 200 MB.
- About 1,200 half-open connections from mobile ranges on a relay, and about 3,500 from the fleet's own relays on an
  exit, were normal evening values.
- A fixed number of failed logins per half hour came from a bot with an old password.

## Carriers

- On two relays one mobile carrier had about 46 to 48% of the open connections and the second 29 to 30%. Median round
  trips were 57 and 62 ms, and the slowest tenth 226 to 318 ms. Complaints about one carrier were not visible in these
  numbers; they matched the hours in which a relay was dead in DNS. Connections that never open do not appear in such a
  count.

## IBSng-Type Panels (L2TP, OpenVPN, Cisco)

One reseller-facing panel of this type was connected to a sales system through its own HTTP API. Behaviour differs between
installations, so read the API description of yours.

- The username rule was strict: 5 to 32 lowercase letters and digits. Other characters were rejected, and a taken name
  returned 409. The first version of the API accepted no name at all and generated one.
- Renewing an account that is still active **reserves** the next period. It does not extend the date at once. A second
  reservation returned 409. Show "reserved" to the customer, or they pay twice.
- After a password change an OpenVPN file must be issued again only when the login is written inside the file. With a bare
  `auth-user-pass` line the app asks for the login and the same file stays valid.
- The L2TP secret was optional for that service. Give the customer the provider's full sentence, not only the secret.
- After a lost answer to "create", look the username up before creating again.
- In right-to-left messages a label that ends in Latin letters breaks the line order. Put U+200F before the colon.

## Operator Mistakes Worth Avoiding

- `docker exec -i` or `ssh` inside a script that is itself piped to `bash -s` reads the rest of the script as its input,
  and the script stops early without an error. Add `</dev/null` to each such command.
- A check on the relay itself gave zeros for healthy ports, because local traffic does not pass the DNAT rules.
- The operator's workstation lost direct SSH to five exits while the panel host still reached them. That was filtering
  near the workstation, not five dead servers. Use a `ProxyCommand` through a reachable host.
- A secret was printed three times in two weeks by `pgrep -a` or by reading an `.env` file. Each one needs rotation.
- A configuration file with Windows line ends made `sed` edits miss without an error. Check with `file NAME`.
- Root passwords were pasted into chats several times. They were not used, and each one counts as leaked.
- A reading of 3 of 5 was called noise. The next day a dead 30% leg was found. Repeat with 20.
- Two sessions edited the same DNS zone on the same day. Read again directly before writing, and give each backup file its
  own name.

## Recipe: Find The Dead Leg Of A Split

Read-only. Run the first block from an in-country server that is **not** one of the relays.

```bash
RELAY=203.0.113.10; PORT=21001; SNI=www.example.com; ok=0
for i in $(seq 1 40); do
  code=$(curl -sk -o /dev/null -m 8 -w '%{http_code}' --resolve "$SNI:$PORT:$RELAY" "https://$SNI:$PORT/")
  [ "$code" != 000 ] && ok=$((ok+1))
done; echo "$ok/40"
```

Use the server name of that inbound. An inbound without a web fallback gives 000 on every try, so test that one with
a TCP connect only. Then compare the failure share with the weights and look at the legs on the relay:

```bash
nft list table ip relay_dnat | grep -E 'numgen|counter'
for peer in 192.0.2.2 192.0.2.6 192.0.2.10; do
  printf '%s ' "$peer"; ping -c 10 -i 0.2 -W 1 -q "$peer" | grep -o '[0-9.]*% packet loss'
done
```

A leg with no ping loss can still drop data. If all legs answer, test each one through a temporary port as described in
[tunnels.md](../references/tunnels.md) section 22.
