# Run OpenReply locally (default for dm-automation)

No Vercel / Railway required for day-to-day work.

## Already configured in this clone

| Piece | Value |
|---|---|
| App | http://127.0.0.1:3020 |
| Postgres (Docker) | `127.0.0.1:15432` → db `openreply` / user `postgres` / pass `postgres` |
| Redis (Docker) | `127.0.0.1:16379` |
| Secrets | gitignored `.env` (generated `NEXTAUTH_*`, `ENCRYPTION_KEY`, `WEBHOOK_VERIFY_TOKEN`) |

## Start / stop

```bash
cd dm-automation/openreply

docker compose up -d          # Postgres + Redis
npm run db:migrate            # once / after pulls
npm run dev -- -p 3020 -H 127.0.0.1
npm run worker                # second terminal — required for DMs
```

Health: `curl -s http://127.0.0.1:3020/api/health` → `"status":"ok"` and `worker.healthy: true`.

## Login email (Mailpit — no Resend)

`docker compose` includes **Mailpit**. `.env` should have:

```bash
EMAIL_SERVER=smtp://127.0.0.1:11025
EMAIL_FROM=OpenReply <login@localhost>
ALLOWED_EMAILS=dev@localhost
```

1. Open http://127.0.0.1:3020/login
2. Request a magic link for `dev@localhost`
3. Open the message in http://127.0.0.1:18025 and click the link

## Instagram (Meta) on localhost

Meta cannot call `127.0.0.1`. Use a tunnel and point Meta + `NEXTAUTH_URL` at it:

```bash
cloudflared tunnel --url http://127.0.0.1:3020
# set NEXTAUTH_URL=https://YOUR-TUNNEL.trycloudflare.com in .env and restart web
```

Meta console (see [META_SETUP.md](META_SETUP.md)):

- OAuth redirect: `https://YOUR-TUNNEL/api/instagram/callback`
- Webhook: `https://YOUR-TUNNEL/api/webhook` + same `WEBHOOK_VERIFY_TOKEN`
- Fill `INSTAGRAM_APP_ID`, `INSTAGRAM_APP_SECRET`, `FACEBOOK_APP_SECRET` in `.env`

## First campaign

1. Sign in → connect IG Business/Creator
2. Campaign keyword `TEST` on a post
3. Comment `TEST` from a **different** account
4. Check DM Logs
