#!/usr/bin/env bash
#
# Redeploy an EXISTING instance created by scripts/provision-cf.sh.
# Reads Cloudflare resource ids from .instances/<slug>.env (gitignored) and
# temporarily swaps wrangler.jsonc (+ optional theme.config.json) for the
# deploy, then restores both.
#
#   Usage:  scripts/redeploy-cf.sh <slug>
#
# Does NOT create D1/R2/Worker or rotate secrets. Catalog, orders, and Admin
# settings in that instance's D1 are left alone; only Worker code (+ pending
# SQL migrations) are pushed.
#
# Runtime store settings (payments, email, shipping JSON, member access, …)
# live in D1 — not in .instances/. Edit them in Admin on that store.
set -euo pipefail

SLUG="${1:-}"
if [[ ! "$SLUG" =~ ^[a-z][a-z0-9-]{1,40}$ ]]; then
  echo "usage: scripts/redeploy-cf.sh <slug>   (lowercase a-z, 0-9, '-')" >&2
  exit 1
fi

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"
META=".instances/${SLUG}.env"

if [[ ! -f "$META" ]]; then
  echo "✗ No metadata at $META" >&2
  echo "  provision:cf records this on first deploy. If the Worker exists but the" >&2
  echo "  file is missing, recreate it with SLUG, DB_NAME, DB_ID, BUCKET, FILES_BUCKET" >&2
  echo "  (and optional THEME=…) — see another .instances/*.env for the shape." >&2
  exit 1
fi

# shellcheck disable=SC1090
set -a
# shellcheck source=/dev/null
source "$META"
set +a

: "${SLUG:?SLUG missing in $META}"
: "${DB_NAME:?DB_NAME missing in $META}"
: "${DB_ID:?DB_ID missing in $META}"
: "${BUCKET:?BUCKET missing in $META}"
: "${FILES_BUCKET:?FILES_BUCKET missing in $META}"

if [[ "$SLUG" != "$1" ]]; then
  echo "✗ $META has SLUG=$SLUG but you asked for '$1'" >&2
  exit 1
fi

restore() {
  if [[ -f wrangler.jsonc.bak ]]; then
    mv -f wrangler.jsonc.bak wrangler.jsonc
  fi
  if [[ -f theme.config.json.bak ]]; then
    mv -f theme.config.json.bak theme.config.json
  fi
}
trap restore EXIT

echo "▸ Redeploying instance '$SLUG' from $META"

if [[ -n "${THEME:-}" ]]; then
  echo "▸ Applying theme '$THEME' for this deploy…"
  cp theme.config.json theme.config.json.bak
  printf '{\n  "theme": "%s"\n}\n' "$THEME" > theme.config.json
fi

echo "▸ Rendering instance wrangler.jsonc…"
[[ -f wrangler.jsonc ]] && cp wrangler.jsonc wrangler.jsonc.bak
sed -e "s/__NAME__/$SLUG/g" \
    -e "s/__DB_NAME__/$DB_NAME/g" \
    -e "s/__DB_ID__/$DB_ID/g" \
    -e "s/__BUCKET__/$BUCKET/g" \
    -e "s/__FILES_BUCKET__/$FILES_BUCKET/g" \
    wrangler.template.jsonc > wrangler.jsonc

echo "▸ Deploying (remote migrations + build + wrangler deploy)…"
npm run deploy

cat <<EOF

✓ Redeployed '$SLUG'.

  Metadata: $META
  Worker:   https://${SLUG}.workers.dev  (account subdomain may differ — check deploy log)
  Tear down: scripts/destroy-cf.sh $SLUG
EOF
