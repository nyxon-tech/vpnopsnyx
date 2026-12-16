# GoGuard notes

**Source:** no public source code. Public site: https://goguard.erfjab.com (did not answer from our location on 2026-12-16).
**Trust:** `third-party`, `unverified`. **Licence:** not published.
**One line:** a closed panel by the author "erfjab" that gives out subscriptions backed by services on other panels **(verify)**.

A GitHub search found no GoGuard repository. The same author's public projects are GuardCoreApi (last push 2026-06-15) and LiteGuard (2025-09-10). Do not assume they are the same product.

- **Choose it** only as a customer of someone who runs it, or after the vendor answered your questions on backup and licence.
- Nothing here was confirmed with the vendor or against source code. The calls below are observed API behaviour and may differ on your panel. Treat the whole page as **(verify)**.

## 1. If you only have an API key

Each panel serves its own API description. Read that first, it wins over this page:

```bash
B=https://panel.example.com
curl -sS -m 20 "$B/docs/doc.json" | python3 -m json.tool | less
```

Login: `X-API-Key: <KEY>`, or a Bearer token from `POST /api/admins/token`.

```bash
# operator writes /root/.gg-auth, mode 600:  X-API-Key: <KEY>
curl -sS -m 20 -H @/root/.gg-auth "$B/api/admins/current"
curl -sS -m 20 -H @/root/.gg-auth "$B/api/services"
curl -sS -m 20 -H @/root/.gg-auth "$B/api/subscriptions?usernames=u1001"
curl -sS -m 20 -H @/root/.gg-auth -H 'Content-Type: application/json' -X POST "$B/api/subscriptions" -d '[
  {"username":"u1001","limit_usage":53687091200,"limit_expire":-2592000,"services":[1],"note":""}]'
curl -sS -m 20 -H @/root/.gg-auth -H 'Content-Type: application/json' -X POST "$B/api/subscriptions/reset" \
  -d '{"usernames":["u1001"]}'
```

| Field | Meaning **(verify on your panel)** |
|---|---|
| `limit_usage` | **Bytes**. `null` is unlimited |
| `limit_expire` | Unix **seconds**. 0 is none. **Negative is seconds that start at first use** |
| used traffic | `total_usage` minus `reset_usage` |

Traps:

- Create takes a **list**, even for one user.
- Update, delete, enable, disable, reset and revoke take `usernames`, a list. An empty or wrong list in a script can touch many users.
- `revoke` changes the link. Send the new one.

## 2. Operating it

No public install, backup or restore guide was found, so none is given. Before you depend on it, ask the vendor in writing: where is the data, how do I back up and restore, what happens when the licence server is down, how do I export users.

Keep your own daily export of users, quota and expiry. If the panel is not yours, the upstream's health is outside your control, so test with a real client before you tell customers the fault is on their side.
