# Future work

Ideas worth revisiting. Not commitments — notes so we don’t re-derive the same design from scratch.

## Shipping label providers

**Status:** `LabelProvider` port extracted; Shippo + Transglobal Express adapters.  
**Upstream:** [ddyy/minshop#32](https://github.com/ddyy/minshop/pull/32) (port + Shippo); TGE draft [ddyy/minshop#33](https://github.com/ddyy/minshop/pull/33) (blocked on #32).

Checkout stays on merchant zone rates. Labels are bought from the admin order page after payment via `LabelProvider` (`fetchRates` / `getRates` / `purchase` / `findTransactionForRate`). `labelStore` is already provider-agnostic.

### Transglobal Express (TGE) — in this fork

- Adapter: `src/features/shipping/tge.ts` (GetQuote + BookShipment V2).
- Vault: `tge_api_key`, `tge_api_password`; setting `tge_environment` = `live`|`staging`.
- Preference: `label_provider` = `shippo`|`tge` when both are configured.
- Ship-from email + phone required on the label form; consignment value = order total.
- Quotes embed rates in `shipment_id` (TGE has no re-list-by-quote endpoint).
- Reconcile: no TGE order-lookup API — merchant checks the dashboard / force-discard.
- Service price = GBP gross **without** collection.
- **Customs / international:** product `hs_code` + `country_of_origin` (+ optional description); settings `customs_eori` / `customs_vat`; `customs.ts` builds the declaration when ship-from ≠ ship-to. TGE sends `CommodityDetails` on GetQuote; Shippo creates a customs declaration then attaches it to the shipment.

### Royal Mail Click & Drop (not OBA-as-primary)

**Status:** implemented in this fork — push + dashboard deep-link (not in-admin PDF).  
**Upstream draft:** [ddyy/minshop#34](https://github.com/ddyy/minshop/pull/34) (independent of LabelProvider / TGE).

- Adapter: `src/features/shipping/clickDrop.ts` — `POST /api/v1/orders` with Bearer integration key.
- Sync: `clickDropSync.ts` polls `GET /orders/{id}` (cron + Admin “Sync status”). **No webhook** for custom API keys.
- Vault: `royal_mail_click_drop_api_key`.
- Schema: `orders.click_drop_order_id` / `click_drop_pushed_at` (migration `0043`).
- Admin order card: **Push to Click & Drop** → **Open in Click & Drop** → auto/manual sync fulfills with `royal_mail` + tracking when C&D shows printed/shipped.
- Does **not** purchase a label PDF in-admin (OBA-only API).

References: [OpenAPI](https://api.parcel.royalmail.com/doc/v1/click-and-drop-api-v1.yaml), [API portal](https://api.parcel.royalmail.com/).

### Out of scope for now

Live carrier rates at checkout (zone calculator remains the quote path).

---

## Multi-axis product options (Color × Size, …)

**Status:** idea only — not started.  
**Upstream:** would need an issue on [ddyy/minshop](https://github.com/ddyy/minshop) before a PR; landing is possible but not guaranteed (store is intentionally small).

### What we have today

- One product → many **variants** (each is the stock unit: price, stock, SKU, optional image/weight).
- One **variant group label** on the product (e.g. “Size”) — a single axis; labels are freeform.
- **Add-ons** are checkbox extras with no stock of their own.

Apparel with color × size works today as **compound labels** on one product, e.g. `Black / L`, `Black / XL`, `Blue / L`, `Blue / XL`. Separate products are **not** required for stock-keeping.

### What’s missing

Multi-axis UI: buyer picks Color and Size separately; admin defines axes/values and gets a combination matrix. Checkout already keys on `variant_id`, so the inventory model can stay as `product_variants` rows.

### Proposed shape (if we build it)

1. Keep **`product_variants` as the SKU / stock unit** — do not invent a second stock model.
2. Additive schema: option axes + values; each variant maps to one value per axis (or generated combo rows).
3. Admin: axis editor + list/matrix of combinations (create / update / deactivate SKUs).
4. Storefront: N picks that resolve to one `var_…`, with a **no-JS fallback** (single select of all combos) to match near-zero client JS.
5. Back-compat: existing single-axis products keep working (`variant_label` ≈ one axis).

Out of scope for a first cut: dependent options, Shopify-grade “image by option”, bundles.

### Effort / landing notes

- Ballpark **4–8 focused days** for an upstream-quality PR (schema, admin, storefront, API/tests/docs).
- Helps landing: SKU row stays the stock unit; progressive enhancement; additive migration; clear apparel motivation.
- Hurts landing: heavy admin JS, checkout/stock semantics changes, configurator scope creep.

### When to bother

Compound labels are enough for a small catalog. Revisit when editing/browsing many color×size (or similar) combinations becomes painful enough to justify the admin surface.

### Touch points in this codebase

- `src/features/products/variants.ts`, `migrations/0017_variants_extras.sql`
- Admin: `src/pages/admin/products/[id]/edit.astro`
- Storefront / cart / checkout already consume `variant_id` — prefer not to change that contract.
