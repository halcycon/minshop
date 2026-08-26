-- Members' access codes (Admin → Member access). Deployed stores may already
-- have this migration applied; do not add columns here — see 0041.

CREATE TABLE IF NOT EXISTS member_access_codes (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  code_hash TEXT NOT NULL,
  label TEXT NOT NULL,
  enabled INTEGER NOT NULL DEFAULT 1 CHECK (enabled IN (0, 1)),
  created_at TEXT NOT NULL DEFAULT (datetime('now')),
  expires_at TEXT,
  last_used_at TEXT
);

CREATE INDEX IF NOT EXISTS idx_member_access_codes_enabled
  ON member_access_codes(enabled, expires_at);
