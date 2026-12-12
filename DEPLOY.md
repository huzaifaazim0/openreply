# Deploy OpenReply (dm-automation Phase 1)

Fork: https://github.com/huzaifaazim0/openreply  
Upstream: https://github.com/diwennee/openreply (MIT)  
Connection: **direct Meta only** (no Zernio).

## Architecture

- **Vercel** — Next.js web (dashboard, OAuth, webhooks)
- **Railway** — PostgreSQL + Redis + always-on `npm run worker`
- **Resend** — magic-link login email

Web and worker **must** share the same `ENCRYPTION_KEY` (and reachable Postgres/Redis).

## 1. Generate secrets (once)

```bash
openssl rand -base64 32   # NEXTAUTH_SECRET
openssl rand -base64 32   # CRON_SECRET
openssl rand -hex 32      # ENCRYPTION_KEY
openssl rand -hex 24      # WEBHOOK_VERIFY_TOKEN
```

Copy values into a local gitignored file (never commit):

```bash
cp .env.production.secrets.example .env.production.secrets
# fill Meta + Resend keys, then:
set -a && source .env.production.secrets && set +a
```

## 2. Railway (Postgres, Redis, worker)

```bash
railway login
railway init   # link or create project in this directory
railway add --database postgres
railway add --database redis
```

Create a **worker** service from this GitHub repo:

| Setting | Value |
|---|---|
| Build command | `npm run db:generate` |
| Start command | `npm run worker` |

Worker variables (use Railway **internal** DB/Redis URLs):

- `DATABASE_URL`, `REDIS_URL` (internal)
- `ENCRYPTION_KEY`, `NEXTAUTH_SECRET`, `CRON_SECRET`
- `NEXTAUTH_URL` = final Vercel HTTPS URL (set after Vercel deploy)
- Meta + Resend vars from the table below

## 3. Migrate database (once, from your machine)

Use Railway **public** Postgres URL:

```bash
DATABASE_URL="postgresql://...proxy.rlwy.net.../railway" npm run db:migrate
```

## 4. Vercel (web)

```bash
vercel login
vercel link
vercel env add   # or paste in dashboard
vercel --prod
```

Vercel variables (use Railway **public** proxy URLs for DB/Redis):

| Variable | Notes |
|---|---|
| `NEXTAUTH_URL` | `https://YOUR-PROJECT.vercel.app` |
| `NEXTAUTH_SECRET` | same as worker |
| `CRON_SECRET` | same as worker |
| `ENCRYPTION_KEY` | **identical** to worker |
| `DATABASE_URL` | Railway public Postgres |
| `REDIS_URL` | Railway public Redis |
| `RESEND_API_KEY` | from Resend |
| `EMAIL_FROM` | verified sender, e.g. `OpenReply <login@yourdomain.com>` |
| `ALLOWED_EMAILS` | optional allowlist |
| `META_GRAPH_API_VERSION` | `v25.0` |
| `INSTAGRAM_APP_ID` | Meta app |
| `INSTAGRAM_APP_SECRET` | Meta app |
| `FACEBOOK_APP_SECRET` | Meta app secret |
| `WEBHOOK_VERIFY_TOKEN` | must match Meta webhook |
| `META_LOGIN_CONFIG_ID` / `META_APP_ID` | only if Unified login (Oct 2026+ apps) |

## 5. Health check

```bash
curl -s https://YOUR-PROJECT.vercel.app/api/health | jq
```

Expect `worker.healthy: true`. If false, webhooks may arrive but **no DMs send**.

## 6. Meta / Instagram

1. Instagram **Business or Creator** account.
2. Meta Developer app → Instagram Login (or Unified login).
3. OAuth redirect: `https://YOUR-PROJECT.vercel.app/api/auth/callback/instagram` (confirm path in OpenReply docs/setup.md).
4. Webhook callback URL + verify token = `WEBHOOK_VERIFY_TOKEN`; subscribe to `comments` and `messages` as needed.
5. Add yourself as tester under Standard Access; start App Review for non-testers.
6. Disconnect ManyChat / other conversation owners so OpenReply owns the thread.

Full walkthrough: [docs/setup.md](docs/setup.md), [META_APP_REVIEW.md](META_APP_REVIEW.md).

## 7. First campaign

1. Magic-link sign-in.
2. Connect Instagram.
3. Create campaign, keyword `TEST`, pick a post.
4. Comment `TEST` from a **different** IG account.
5. Confirm private reply + DM Logs.

## Local Docker (verified smoke path)

On machines that already use Postgres/Redis on 5432/6379, this fork’s `docker-compose.yml` maps:

- Postgres → host **15432**
- Redis → host **16379**

```bash
docker compose up -d
cp .env.example .env   # fill secrets; set DATABASE_URL/REDIS_URL to the ports above
npm install
npm run db:generate && npm run db:migrate
npm run dev -- -p 3020 -H 127.0.0.1   # if 3000 is taken
npm run worker
curl -s http://127.0.0.1:3020/api/health   # expect worker.healthy: true
```

Verified locally: DB + Redis + queue + worker heartbeat all `ok`.

Cloud Vercel/Railway still requires one-time CLI login (`railway login` + `vercel login`), then `./scripts/provision-prod.sh`.
