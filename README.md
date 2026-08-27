# Members merchandise store

A members-only merchandise storefront on **Cloudflare Workers** (Astro SSR + D1 + R2)
with **PayPal** checkout. Physical goods, inventory reservations, UK collection /
postage defaults, and optional member access (entire store or selective products).

**Fork of [ddyy/minshop](https://github.com/ddyy/minshop)** — same Cloudflare-native
core, with GBP/UK defaults in `src/store.config.ts` and PayPal as the default rail.
Deploy **this** repo (`halcycon/members-store`).

[![Deploy to Cloudflare](https://deploy.workers.cloudflare.com/button)](https://deploy.workers.cloudflare.com/?url=https://github.com/halcycon/members-store)

## Stack

| Piece | Choice |
|---|---|
| Framework | Astro SSR on Cloudflare Workers |
| Data | Cloudflare D1 |
| Images | Cloudflare R2 |
| Payments | PayPal (Admin vault) |
| Member gate | Admin → Member access (`off` / entire store / selective) |
| Admin | Setup password and/or Cloudflare Access |

## Local development

Requires **Node ≥ 22.12**.

```sh
npm install
npm run provision:local -- --seed
# fills SECRETS_KEK and AUTH_SECRET in .dev.vars

npm run dev          # http://localhost:4321
npm run preview      # production mode (admin gate active)
```

1. Complete `/admin/setup`.
2. **Admin → Member access** — set mode to *Entire store*, create an access code.
3. **Admin → Settings → Payments** — paste PayPal sandbox client id, secret, webhook id; set API URL to `https://api-m.sandbox.paypal.com`.
4. Open `/login` with your code.

```sh
npm test
npm run verify
```

## Deploy (one-click)

https://deploy.workers.cloudflare.com/?url=https://github.com/halcycon/members-store

The form prompts for the two Worker secrets in `.dev.vars.example` (`SECRETS_KEK`,
`AUTH_SECRET`). PayPal credentials are **not** Worker secrets — enter them in
**Admin → Settings → Payments** after first login.

After deploy:

1. Migrations run on deploy; if needed: `npx wrangler d1 migrations apply DB --remote`
2. `/admin/setup`, then **Member access** (entire store + codes) and **Payments** (PayPal).
3. Register webhook `https://<host>/api/webhook/paypal` (`PAYMENT.CAPTURE.COMPLETED`).
4. Optionally protect `/admin*` with Cloudflare Access.

## Updating an existing deployment (rebase / code pull)

**Do not flatten or re-provision D1/R2** unless you intentionally want a empty store.

| Resource | Effect of redeploy |
|---|---|
| **D1** (products, orders, settings, member codes) | **Kept** — run `npm run db:migrate:remote` (or deploy applies migrations) for new schema only |
| **R2** (images) | **Kept** |
| **Admin settings in D1** | **Kept** — set **Member access → Entire store** (replaces the old always-on gate; default mode is `off`) |
| **Worker secrets** | Keep `SECRETS_KEK` and `AUTH_SECRET`; `MEMBER_SESSION_SECRET` and env `PAYPAL_*` are unused — move PayPal into the admin vault |
| **Member cookies** | Members sign in once more (sessions use `AUTH_SECRET`) |

### Per-instance metadata (multi-store)

`npm run provision:cf -- <slug>` writes **`.instances/<slug>.env`** (gitignored) with
Worker/D1/R2 ids and the build-time theme. That file is how this machine knows
how to talk to that Cloudflare instance — it is not a backup of Admin settings
(those live in that store’s D1).

```bash
# Push current git code to an already-provisioned store:
npm run redeploy:cf -- merlin-members-store
```

Cutover checklist after pushing this rebase:

1. Deploy (Git push → Workers Builds, or `npm run deploy`).
2. `npx wrangler d1 migrations apply DB --remote` — applies `0041` (`members_only` columns) on stores that already had `0040`.
3. Admin → **Member access** → *Entire store*; confirm codes still listed.
4. Admin → **Settings → Payments** → PayPal keys + sandbox API URL if not already in vault.
5. Remove obsolete secrets from the Worker dashboard if present (`MEMBER_SESSION_SECRET`, `PAYPAL_CLIENT_*`).

## Architecture (short)

```
Public:     /login, /api/member-*, /api/webhook/paypal, /api/paypal/return
Members:    storefront, cart, checkout, order confirmation (when gate enabled)
Admin:      /admin/*, /api/admin/*
```

Stripe, Lightning, MCP, and other upstream rails remain for mergeability; configure only if needed.

## Customising

See [`CUSTOMIZING.md`](CUSTOMIZING.md) and [`AGENTS.md`](AGENTS.md):

1. Admin → Settings for runtime identity / email / payment toggles
2. `src/store.config.ts` for currency, shipping defaults, default payment rail
3. `src/themes/<theme>/tokens.css` for brand colours

Upstream template: [ddyy/minshop](https://github.com/ddyy/minshop)
