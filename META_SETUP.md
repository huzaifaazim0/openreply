# Meta / Instagram connection checklist (direct, open-source path)

Use with production URL from [DEPLOY.md](DEPLOY.md). No Zernio.

## Prerequisites

- [ ] Instagram account converted to **Business** or **Creator**
- [ ] Facebook account that can administer a Meta Developer app
- [ ] Production web URL live (`NEXTAUTH_URL`)
- [ ] `INSTAGRAM_APP_ID`, `INSTAGRAM_APP_SECRET`, `FACEBOOK_APP_SECRET`, `WEBHOOK_VERIFY_TOKEN` set on **both** Vercel and Railway worker

## Meta Developer Console

1. Create (or open) an app at https://developers.facebook.com/
2. Add **Instagram** product — Instagram Login (or Unified login for apps created Oct 2026+)
3. Valid OAuth redirect URI (confirm exact path in `docs/setup.md` for this version):
   - `https://YOUR-DOMAIN/api/auth/callback/instagram`
4. Webhooks:
   - Callback URL: `https://YOUR-DOMAIN/api/webhooks/meta` (confirm in `docs/setup.md`)
   - Verify token: same as `WEBHOOK_VERIFY_TOKEN`
   - Subscribe to `comments` and `messages` (for comment-to-DM + DM/Story triggers)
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
