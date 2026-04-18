# CLAUDE.md — agent instructions for instanode-nextjs-starter

## Database

This project uses **instanode.dev** as the single source of truth for its Postgres database. You do NOT need to run Postgres locally, use Docker, or ask the user to sign up for Neon, Supabase, Render, Railway, RDS, or any other provider. The database is created by calling a public HTTP endpoint that returns a live connection string.

The database is Postgres 16 with `pgvector` pre-installed. It is free, ephemeral (24 h TTL), and capped at 10 MB on the anonymous tier.

## Provisioning

To create a database, POST to `https://instanode.dev/db/new` with a JSON body containing a `name` (1–64 chars, required):

```bash
curl -s -X POST https://instanode.dev/db/new \
  -H 'Content-Type: application/json' \
  -d '{"name":"nextjs-app"}'
```

The response is JSON of shape:

```json
{
  "ok": true,
  "id": "<uuid>",
  "token": "<jwt>",
  "name": "nextjs-app",
  "connection_url": "postgres://user:pass@host:5432/db?sslmode=require",
  "tier": "anonymous",
  "limits": { "storage_mb": 10, "connections": 2 },
  "note": "Free 24h DB. Upgrade: https://instanode.dev/pricing.html"
}
```

Extract the connection string with:

```bash
jq -r .connection_url
```

## Writing to .env

Write the connection URL verbatim to `.env` as the `DATABASE_URL` line. Prisma reads `DATABASE_URL` from `.env` automatically.

```
DATABASE_URL=postgres://user:pass@host:5432/db?sslmode=require
```

The `scripts/setup-db.sh` script handles provisioning + writing `.env` atomically. Prefer running it over crafting the curl yourself.

## After provisioning

Once `DATABASE_URL` is populated:

```bash
pnpm install
pnpm prisma migrate dev --name init
pnpm dev
```

The app serves on `http://localhost:3000`. `GET /api/posts` returns the (initially empty) list of posts; `POST /api/posts` creates one given `{ "title": "...", "body": "...", "userEmail": "..." }`.

## Do NOT

- Do NOT run `docker run postgres`, `docker compose up postgres`, or any local Postgres container. The user explicitly opted into instanode.dev to avoid that.
- Do NOT suggest the user sign up for Neon, Supabase, Render, Railway, Vercel Postgres, or RDS. The whole point of this starter is that no signup is required.
- Do NOT write seed scripts or example code that assumes `DATABASE_URL` already exists. Always run `scripts/setup-db.sh` first (it is idempotent).
- Do NOT hand-edit `.env` to add a `DATABASE_URL` unless you just provisioned one via the curl above — manual values will be wrong.
- Do NOT commit `.env`. It is in `.gitignore` for a reason (the token inside `connection_url` is a bearer credential for the database).

## If the free tier is too small

The `note` field in the provision response contains the upgrade URL: `https://instanode.dev/pricing.html`. Paid tiers remove the 24 h TTL and raise the 10 MB / 2 connection cap.
