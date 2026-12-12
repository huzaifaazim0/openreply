# Meta / Instagram connection checklist (direct, open-source path)

Default for this project is **local** ([LOCAL.md](LOCAL.md)). No Zernio.

For Meta webhooks/OAuth against a local app, run a tunnel (`cloudflared tunnel --url http://127.0.0.1:3020`) and set `NEXTAUTH_URL` / `AUTH_URL` to that HTTPS URL, then use the same host below as `YOUR-DOMAIN`.

## Prerequisites

- [ ] Instagram account converted to **Business** or **Creator**
- [ ] Facebook account that can administer a Meta Developer app
- [ ] Production web URL live (`NEXTAUTH_URL`)
- [ ] `INSTAGRAM_APP_ID`, `INSTAGRAM_APP_SECRET`, `FACEBOOK_APP_SECRET`, `WEBHOOK_VERIFY_TOKEN` set on **both** Vercel and Railway worker

## Meta Developer Console

1. Create (or open) an app at https://developers.facebook.com/
2. Add **Instagram** product — Instagram Login (or Unified login for apps created Oct 2026+)
3. Valid OAuth redirect URI:
   - `https://YOUR-DOMAIN/api/instagram/callback`
4. Webhooks:
   - Callback URL: `https://YOUR-DOMAIN/api/webhook`
   - Verify token: same as `WEBHOOK_VERIFY_TOKEN`
   - Subscribe to fields: `comments` and `messages`
5. App must be **Live** for real comment webhooks (Development mode only delivers console Test events)
5. Add Instagram testers under **Standard Access** for first end-to-end test
6. Start **App Review / Advanced Access** when ready for non-tester accounts — see [META_APP_REVIEW.md](META_APP_REVIEW.md)

## After deploy

1. Sign in via magic link (`ALLOWED_EMAILS` if set)
2. Connect Instagram from the dashboard (OAuth)
3. In Meta Business Suite, ensure conversation routing is not owned by ManyChat / another tool
4. Create campaign → keyword `TEST` → comment from a **different** IG account
5. Confirm DM in OpenReply **DM Logs** and `/api/health` → `worker.healthy: true`

## Secrets already generated locally

See gitignored `.env.production.secrets` in this directory for `NEXTAUTH_SECRET`, `CRON_SECRET`, `ENCRYPTION_KEY`, and `WEBHOOK_VERIFY_TOKEN`. Paste Meta + Resend values into that file, then into Vercel/Railway env UIs.
