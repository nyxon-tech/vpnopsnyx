# Cloudflare DNS for relay fleets

## Contents
1. Record layout
2. Token handling
3. The helper script
4. Change patterns
5. Verifying
6. Brand domains, batches and token checks
7. Dead relays, lockouts, delegated names and proxied names

## 1. Record layout

- **DNS-only (grey cloud) A records.** Reality/Xray TCP on custom ports is not HTTP, and Cloudflare's
  proxy would terminate or refuse it. CDN-fronted designs (WS/gRPC over 443 through the proxy) are a
  separate architecture with their own trade-offs.
- One name per location (`de.example.com`, `nl.example.com`, …), with **one A record per relay** that
  can currently serve that location. Round-robin spreads users across relays.
- The subscription domain (`sub.example.com`) resolves to the relays that forward the panel port. If a
  host uses `{HOST_DOMAIN}`, it is also a tunnel address (see `architecture.md` §4).
- DIRECT names (`de.direct.example.com`) point at the exit IP itself.
- TTL "auto" (300 s) is fine. Clients and ISP resolvers cache anyway, so expect 5–15 minutes before most
  users follow a change.
- Resellers may CNAME their branded names to yours. One change then reaches all of their customers.

## 2. Token handling

- Create an API token scoped to **Zone → DNS → Edit** on only the zones you manage. Never use the global
  API key.
- Store it in a file with mode 600 (`~/.config/cloudflare/api_token`, directory 700). Never put it on a
  command line or in an environment variable that ends up in logs.
- Give it to curl through a header read from a process substitution, so the token never appears in argv
  (`ps`) or in the shell history:
  ```bash
  curl -s -H @<(printf 'Authorization: Bearer %s\n' "$(tr -d '\n' < "$TOKEN_FILE")") "$API$path"
  ```
- If a token was ever pasted into a chat or a terminal transcript, ask the operator to roll it.
- Use **Zone → DNS → Edit** plus **Zone → Zone → Read**, restricted to the required
  zones where possible. Confirm current permission names in Cloudflare's token UI.
- Secret input such as `read -rs` must happen in a real interactive terminal. A chat
  runner may provide empty stdin; verify the token file is non-empty with `wc -c`
  without displaying its contents.
- Use a separate helper and token file per Cloudflare account to avoid accidental
  cross-account changes.

## 3. The helper script

`scripts/local/cf.sh` wraps the API with the token handling above:
```text
cf.sh zones                                 list zones: name id
cf.sh records ZONE [name-substring]         name type content ttl proxied id
cf.sh add-a ZONE NAME IP [ttl]              add a DNS-only A record
cf.sh del-a ZONE NAME IP                    delete the A record NAME -> IP
cf.sh GET|POST|PUT|PATCH|DELETE PATH [json] raw call
```
`NAME` is the full name (`de.example.com`). If you give the helper its own permission rule in your agent
(for example `Bash(/full/path/cf.sh *)`), always call it by that exact path.

## 4. Change patterns

| Goal | Change |
|---|---|
| A relay cannot serve location X | `del-a` the relay's IP from X's name, and from the subscription domain if it doubles as X's tunnel address |
| A relay is back | Data-test it for every location first, then `add-a` it back to exactly those names |
| A relay is fully down (quota exhausted, provider outage) | Confirm it first from two in-country probes in other datacenters and from the exit side (tunnel receive counters at 0 B/s), never from one vantage point. Then remove it from every name. Check that each name still has at least one IP |
| New relay | Add it to a single location first, watch its users and data test, then extend |
| Shift load between relays | Change which names list which relays. You can't weight round-robin, but you can remove a relay from the heaviest names |
| A name would lose its last IP | Leave one record in place (or point it at a working relay) instead of deleting the last one. An empty name returns NXDOMAIN, and resolvers cache that for the zone's SOA minimum (1800 s on Cloudflare), so users stay broken for up to 30 minutes after you add a record back |

Record every change as `time | name | ip | added/removed | reason`. If the operator doesn't want backups,
this log is how you undo a change.

## 5. Verifying

```bash
dig +short @1.1.1.1 de.example.com A
dig +short @8.8.8.8 de.example.com A
```
Then run the data test against **each** IP returned, using that name's port. A name is only healthy
when every IP in it passes.

Proxied (orange-cloud) names behave differently inside Iran: in-country resolvers answered
`188.114.98.0` / `188.114.99.0` for them, and those paths were slow or dead from some datacenters.
Resolve the name from an in-country server (`getent ahostsv4 NAME`) as well as from `1.1.1.1`. Keep the
panel and subscription domains DNS-only on relays (`pasarguard.md` §20).

## 6. Brand Domains, Batches And Token Checks

- Keep reseller or brand names as CNAMEs of the main zone so one relay change reaches everyone
  (`incidents.md` 84). Inventory them with `scripts/local/dns_brand_audit.sh`.
- Swapping several records, or A records for a CNAME, one call at a time can leave a name empty. Use
  `POST /zones/{zone_id}/dns_records/batch` with `deletes` and `posts` in one request, then check a public
  and an in-country resolver.
- In routine checks list zones and records read-only with **every** stored DNS token. A rotated or invalid
  token returns an empty zone list and is otherwise discovered during an outage.
- When writing a token file, use a silent prompt (`read -rs`) and a mode-600 file, and check its length
  before calling the API; pasting a copied command replaces the token in the clipboard.
- A DNS-only permission cannot read zone settings, rulesets or Pages projects. Verify the token's scope
  before planning SSL, redirect or hosting changes.
- After removing a relay from the busiest names, wait 20 to 30 minutes before judging the offload, and
  re-measure every receiving relay: clients move slowly and unevenly.

## 7. Dead Relays, Lockouts, Delegated Names And Proxied Names

`operator-observed`, December 2026.

**A dead relay left in DNS is an outage for 1 in N connections.** Clients try the dead address first, wait for a timeout
and then try the next one. Users report it as bad ping, not as a failure. Remove it within minutes and save the
records first. If removal leaves a name with one relay, say so to the operator before doing it, because the next failure
then takes the whole location (`incidents.md` 104).

**Authentication lockout.** Repeated calls with a revoked token ended in error 10502 ("too many authentication failures",
as observed; the code was not found in the Cloudflare docs). Every call was refused for a while. After that the API
answered `Invalid API Token`.

1. Stop. Further tries may extend the lockout **(verify)**. Do not test other tokens in a loop.
2. `GET /user/tokens/verify` once, after 20 minutes or more.
3. Meanwhile a person removes the record in the dashboard.
4. Afterwards keep **one** token file per account. Two files with different ages caused this one: the helper used the
   good token, another tool the revoked one.

**Names under a delegated subdomain.** If `sub.example.com` has NS records to other servers, records for
`x.sub.example.com` in the Cloudflare zone are stored and never served. Check before adding:

```bash
dig +short NS sub.example.com
dig +trace x.sub.example.com | tail -n 5
```

Do not query the new name before the record exists. Resolvers keep the negative answer for minutes.

**Proxied names**

- Proxied records are for HTTP and HTTPS on the ports Cloudflare supports. VPN location names, WireGuard and SSH names
  must stay DNS-only.
- When an origin is hidden because of attacks, every DNS-only record that still shows its address undoes it: SSH, mail,
  callback and tool names. List them with the zone export. A name that used to point at the origin is also in public DNS
  history, so move the origin to a new address **after** the records are proxied.
- A wildcard record catches every name without its own record. Export the zone before editing it, read it again just
  before the write, and do not assume that yours was the last edit.
- SSL mode Full needs an answer on the origin's port 443. If nothing listens, visitors get 521; 526 means the mode is
  Full (strict) and the origin certificate is not valid for the name. Flexible with an origin that redirects to HTTPS
  makes a redirect loop.
- A token with only DNS rights cannot change the SSL mode or "Always Use HTTPS", and cannot read analytics or the firewall
  rules. Say that to the operator instead of trying other tokens.

**Reading the statistics.** Zone analytics count proxied HTTP requests only. DNS-only relay and panel names are not in
them. "8 million requests" in a dashboard belonged to one unrelated proxied website, while the panel served about 3
requests per second. Read host and path before blocking anything.
