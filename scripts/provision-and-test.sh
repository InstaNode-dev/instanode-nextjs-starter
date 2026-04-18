#!/usr/bin/env bash
#
# provision-and-test.sh — end-to-end smoke test.
#
# 1. Provisions a fresh Postgres database from instanode.dev
# 2. Connects with psql
# 3. CREATE TABLE, INSERT, SELECT
# 4. DROP TABLE to clean up
#
# Does NOT write to .env — this is a self-contained smoke test.

set -euo pipefail

PROJECT_NAME="${1:-nextjs-smoke-test}"

log() { printf '\033[1;34m[smoke]\033[0m %s\n' "$*"; }
ok()  { printf '\033[1;32m[smoke]\033[0m %s\n' "$*"; }
err() { printf '\033[1;31m[smoke]\033[0m %s\n' "$*" >&2; }

# --- dependency check -------------------------------------------------------

for dep in curl jq psql; do
  if ! command -v "$dep" >/dev/null 2>&1; then
    err "Missing required dependency: $dep"
    case "$dep" in
      psql) err "Install the Postgres client (e.g. 'brew install libpq && brew link --force libpq')" ;;
      *)    err "Install it (e.g. 'brew install $dep') and re-run." ;;
    esac
    exit 1
  fi
done

# --- provision --------------------------------------------------------------

log "Provisioning database '$PROJECT_NAME' ..."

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
  exit 1
fi

CONN_URL="$(jq -r '.connection_url' "$TMP_BODY")"
DB_ID="$(jq -r '.id' "$TMP_BODY")"
ok "Provisioned. id=$DB_ID"

# --- smoke test -------------------------------------------------------------

TABLE="smoke_$(date +%s)"

log "psql: CREATE TABLE $TABLE ..."
psql "$CONN_URL" -v ON_ERROR_STOP=1 -c "CREATE TABLE $TABLE (id serial PRIMARY KEY, msg text NOT NULL);"

log "psql: INSERT ..."
psql "$CONN_URL" -v ON_ERROR_STOP=1 -c "INSERT INTO $TABLE (msg) VALUES ('hello from instanode.dev');"

log "psql: SELECT ..."
COUNT="$(psql "$CONN_URL" -v ON_ERROR_STOP=1 -tAc "SELECT count(*) FROM $TABLE;")"
if [[ "$COUNT" != "1" ]]; then
  err "Expected 1 row, got $COUNT"
  exit 1
fi
ok "SELECT returned 1 row as expected."

log "psql: DROP TABLE $TABLE ..."
psql "$CONN_URL" -v ON_ERROR_STOP=1 -c "DROP TABLE $TABLE;"

ok "Smoke test passed. The database will be reaped after 24h (anonymous tier)."
