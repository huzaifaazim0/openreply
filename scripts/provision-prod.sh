#!/usr/bin/env bash
# Provision Railway + Vercel for OpenReply after `railway login` and `vercel login`.
# Usage: from openreply/ — ./scripts/provision-prod.sh
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

if [[ ! -f .env.production.secrets ]]; then
  echo "Missing .env.production.secrets — copy from .env.production.secrets.example and fill secrets."
  exit 1
fi

# shellcheck disable=SC1091
set -a && source .env.production.secrets && set +a

need() { [[ -n "${!1:-}" ]] || { echo "Set $1 in .env.production.secrets"; exit 1; }; }
need NEXTAUTH_SECRET
need CRON_SECRET
need ENCRYPTION_KEY
need WEBHOOK_VERIFY_TOKEN

echo "==> Railway whoami"
railway whoami

if [[ ! -f .railway/project.json ]] && [[ -z "${RAILWAY_PROJECT_ID:-}" ]]; then
  echo "==> Creating Railway project"
  railway init --name openreply-dm || railway link
fi

echo "==> Ensure Postgres + Redis (add manually in Railway dashboard if CLI lacks add-database)"
echo "    railway add --database postgres"
echo "    railway add --database redis"

echo "==> Set shared secrets on Railway (current service)"
railway variables set \
  "NEXTAUTH_SECRET=$NEXTAUTH_SECRET" \
  "CRON_SECRET=$CRON_SECRET" \
  "ENCRYPTION_KEY=$ENCRYPTION_KEY" \
  "WEBHOOK_VERIFY_TOKEN=$WEBHOOK_VERIFY_TOKEN" \
  "META_GRAPH_API_VERSION=${META_GRAPH_API_VERSION:-v25.0}" \
  ${NEXTAUTH_URL:+NEXTAUTH_URL="$NEXTAUTH_URL"} \
  ${RESEND_API_KEY:+RESEND_API_KEY="$RESEND_API_KEY"} \
  ${EMAIL_FROM:+EMAIL_FROM="$EMAIL_FROM"} \
  ${INSTAGRAM_APP_ID:+INSTAGRAM_APP_ID="$INSTAGRAM_APP_ID"} \
  ${INSTAGRAM_APP_SECRET:+INSTAGRAM_APP_SECRET="$INSTAGRAM_APP_SECRET"} \
  ${FACEBOOK_APP_SECRET:+FACEBOOK_APP_SECRET="$FACEBOOK_APP_SECRET"} \
  ${ALLOWED_EMAILS:+ALLOWED_EMAILS="$ALLOWED_EMAILS"} \
  || true

echo "==> Vercel link / env"
vercel whoami
vercel link --yes || true

set_vercel() {
  local key="$1" val="$2"
  [[ -n "$val" ]] || return 0
  printf '%s' "$val" | vercel env add "$key" production --force 2>/dev/null \
    || printf '%s' "$val" | vercel env add "$key" production
}

set_vercel NEXTAUTH_SECRET "$NEXTAUTH_SECRET"
set_vercel CRON_SECRET "$CRON_SECRET"
set_vercel ENCRYPTION_KEY "$ENCRYPTION_KEY"
set_vercel WEBHOOK_VERIFY_TOKEN "$WEBHOOK_VERIFY_TOKEN"
set_vercel META_GRAPH_API_VERSION "${META_GRAPH_API_VERSION:-v25.0}"
[[ -n "${NEXTAUTH_URL:-}" ]] && set_vercel NEXTAUTH_URL "$NEXTAUTH_URL"
[[ -n "${DATABASE_URL:-}" ]] && set_vercel DATABASE_URL "$DATABASE_URL"
[[ -n "${REDIS_URL:-}" ]] && set_vercel REDIS_URL "$REDIS_URL"
[[ -n "${RESEND_API_KEY:-}" ]] && set_vercel RESEND_API_KEY "$RESEND_API_KEY"
[[ -n "${EMAIL_FROM:-}" ]] && set_vercel EMAIL_FROM "$EMAIL_FROM"
[[ -n "${INSTAGRAM_APP_ID:-}" ]] && set_vercel INSTAGRAM_APP_ID "$INSTAGRAM_APP_ID"
[[ -n "${INSTAGRAM_APP_SECRET:-}" ]] && set_vercel INSTAGRAM_APP_SECRET "$INSTAGRAM_APP_SECRET"
[[ -n "${FACEBOOK_APP_SECRET:-}" ]] && set_vercel FACEBOOK_APP_SECRET "$FACEBOOK_APP_SECRET"
[[ -n "${ALLOWED_EMAILS:-}" ]] && set_vercel ALLOWED_EMAILS "$ALLOWED_EMAILS"

echo "==> Deploy Vercel production"
vercel --prod --yes

echo "Done. Set DATABASE_URL/REDIS_URL from Railway public URLs, migrate with:"
echo "  DATABASE_URL=... npm run db:migrate"
echo "Then configure Meta per META_SETUP.md and re-check /api/health"
