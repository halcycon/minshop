-- Per-product/category members-only flags (selective access mode).
-- Safe on stores that already ran 0040 before this column existed.

ALTER TABLE products ADD COLUMN members_only INTEGER NOT NULL DEFAULT 0
  CHECK (members_only IN (0, 1));

ALTER TABLE categories ADD COLUMN members_only INTEGER NOT NULL DEFAULT 0
  CHECK (members_only IN (0, 1));
