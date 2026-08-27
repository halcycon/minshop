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
- Domestic only until customs fields are collected. Service price = GBP gross **without** collection.

### Later: Royal Mail Click & Drop (not OBA-as-primary)

Preference: integrate via **Click & Drop API** rather than a classic Online Business Account (OBA) shipping contract.

**Honest constraint:** Click & Drop’s OpenAPI marks **programmatic postage-label PDF generation as OBA-only** (`GET /orders/{id}/label` → 403 for non-OBA). Non-OBA accounts can still:

- Create / list / update orders via the API (push fulfilled minshop orders into C&D).
- Print labels from the Click & Drop dashboard.

So a non-OBA adapter is realistically “create C&D order + deep-link / instruct merchant to print”, not full in-admin PDF purchase like Shippo — unless the merchant links an OBA (then label GET works). Document that trade-off in Settings UI if we ship it.

References: [Click & Drop API help](https://help.parcel.royalmail.com/hc/en-gb/articles/360011462338-Integrating-with-the-Click-Drop-API), [OpenAPI](https://api.parcel.royalmail.com/doc/v1/click-and-drop-api-v1.yaml).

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
