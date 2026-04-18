#!/usr/bin/env bash
#
# setup-db.sh — provision a free Postgres database from instanode.dev
# and write DATABASE_URL into .env.
#
# Usage:   ./scripts/setup-db.sh [project-name]
# Default: project-name = "nextjs-app"
#
# Idempotent: if .env already contains a non-placeholder DATABASE_URL,
# the script no-ops with a friendly message.

set -euo pipefail

PROJECT_NAME="${1:-nextjs-app}"

# Resolve repo root (parent of scripts/) so the script works from anywhere.
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
ENV_FILE="$ROOT_DIR/.env"

log() { printf '\033[1;34m[setup-db]\033[0m %s\n' "$*"; }
err() { printf '\033[1;31m[setup-db]\033[0m %s\n' "$*" >&2; }

# --- dependency check -------------------------------------------------------

for dep in curl jq; do
  if ! command -v "$dep" >/dev/null 2>&1; then
    err "Missing required dependency: $dep"
    err "Install it (e.g. 'brew install $dep') and re-run."
    exit 1
  fi
done

# --- idempotency check ------------------------------------------------------

if [[ -f "$ENV_FILE" ]] && grep -Eq '^DATABASE_URL=(postgres|postgresql)://[^P]' "$ENV_FILE"; then
  # A real connection string is already present (not the PLACEHOLDER default).
  log "Already provisioned. DATABASE_URL exists in .env — nothing to do."
  log "Delete the DATABASE_URL line in .env to force re-provisioning."
  exit 0
fi

# --- validate project name --------------------------------------------------

if [[ -z "$PROJECT_NAME" || ${#PROJECT_NAME} -gt 64 ]]; then
  err "Project name must be 1–64 characters. Got: '$PROJECT_NAME'"
  exit 1
fi

# --- provision --------------------------------------------------------------

log "Provisioning database '$PROJECT_NAME' from instanode.dev ..."

TMP_BODY="$(mktemp)"
trap 'rm -f "$TMP_BODY"' EXIT

HTTP_CODE="$(
  curl -sS -o "$TMP_BODY" -w '%{http_code}' \
    -X POST https://instanode.dev/db/new \
    -H 'Content-Type: application/json' \
    -d "{\"name\":\"$PROJECT_NAME\"}"
)"

if [[ "$HTTP_CODE" != "201" ]]; then
  err "Provisioning failed (HTTP $HTTP_CODE):"
  cat "$TMP_BODY" >&2
  echo >&2
  exit 1
fi

CONN_URL="$(jq -r '.connection_url // empty' "$TMP_BODY")"
if [[ -z "$CONN_URL" ]]; then
  err "Response did not include a connection_url:"
  cat "$TMP_BODY" >&2
  exit 1
fi

NOTE="$(jq -r '.note // empty' "$TMP_BODY")"

# --- write .env -------------------------------------------------------------

touch "$ENV_FILE"

# Strip any existing DATABASE_URL line (including the PLACEHOLDER one) and append fresh.
TMP_ENV="$(mktemp)"
grep -v '^DATABASE_URL=' "$ENV_FILE" > "$TMP_ENV" || true
mv "$TMP_ENV" "$ENV_FILE"

printf 'DATABASE_URL="%s"\n' "$CONN_URL" >> "$ENV_FILE"

log "Wrote DATABASE_URL to .env"
if [[ -n "$NOTE" ]]; then
  log "Note: $NOTE"
fi
log "Database ready — run: pnpm prisma migrate dev --name init"
