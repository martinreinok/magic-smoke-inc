-- EpochPro leaderboard database (Cloudflare D1). Paste into the D1 console and run once.
CREATE TABLE IF NOT EXISTS scores (
  id      TEXT PRIMARY KEY,          -- random id the game makes for each save (not linked to a person)
  khash   TEXT NOT NULL,             -- SHA-256 of the save's secret key, so only that save can update its entry
  name    TEXT NOT NULL,             -- company name chosen by the player
  nw      INTEGER NOT NULL,          -- net worth in euros
  day     INTEGER NOT NULL,          -- game day
  ver     TEXT NOT NULL DEFAULT '',  -- game version
  created INTEGER NOT NULL,          -- unix ms
  updated INTEGER NOT NULL,          -- unix ms
  hidden  INTEGER NOT NULL DEFAULT 0 -- 1 = removed by you (moderation)
);
CREATE INDEX IF NOT EXISTS scores_rank ON scores (hidden, nw DESC);

-- How many new entries one network created per day. Holds a salted hash, never the IP address itself.
CREATE TABLE IF NOT EXISTS newids (
  ip  TEXT NOT NULL,
  dy  INTEGER NOT NULL,
  c   INTEGER NOT NULL,
  PRIMARY KEY (ip, dy)
);

-- Number of entries, so the game can show the total without counting the whole table.
CREATE TABLE IF NOT EXISTS meta (k TEXT PRIMARY KEY, v INTEGER NOT NULL);
INSERT OR IGNORE INTO meta (k, v) VALUES ('count', 0);
