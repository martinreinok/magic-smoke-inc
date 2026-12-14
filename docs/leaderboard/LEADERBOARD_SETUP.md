# EpochPro leaderboard: setup (about 10 minutes, free)

The leaderboard is a small Cloudflare Worker with a D1 database, on the same Cloudflare account as the site.
It stores only what players who share stats send: company name, net worth, game day, game version, and a random save ID.
Until you set it up, the 🏆 button in the game says "Can't reach the leaderboard right now". Nothing else is affected.

Files: `worker.js` (the code) and `schema.sql` (the database tables).

## 1. Create the database

1. In Cloudflare, go to **Storage & databases → D1 SQL database → Create**.
2. Name it `epochpro-lb` and create it.
3. Open it, go to the **Console** tab, paste the single line from `schema_console.sql`, and click **Execute**. (The console takes one line, so `schema.sql` with its comments won't work there.)

## 2. Create the Worker

1. Go to **Compute → Workers & Pages → Create application**, and start from the **Hello World** Worker.
2. Name it `epochpro-api` and click **Deploy**.
3. Click **Edit code**, delete everything, paste the whole of `worker.js`, and click **Deploy**.

## 3. Connect the database and add a secret

In the `epochpro-api` Worker:

1. **Bindings → Add binding → D1 database**. Variable name: `DB`. Database: `epochpro-lb`. Save.
2. **Settings → Variables and Secrets → Add**. Type: **Secret**. Name: `SALT`. Value: any long random text (mash the keyboard). Save and deploy.

## 4. Give it the address the game uses

Once epochpro.org shows **Active**:
**Settings → Domains & Routes → Add → Custom domain →** `api.epochpro.org`.

The game only talks to `https://api.epochpro.org`. If you'd rather use a different address, tell Claude and the game will be rebuilt for it.

## 5. Check it

- Open `https://api.epochpro.org/`. You should see `{"ok":true,"service":"EpochPro leaderboard"}`.
- In the game, click **Join & share stats**, then 🏆. Your company should appear within a few seconds.

## Rules the server enforces

- Company names: 2 to 24 letters, numbers, spaces and `& ' . -`, plus a small block list of slurs and links.
- Only the save that created an entry can update it (it has a secret key).
- One update per save per minute. At most 20 new entries per network per day.
- Net worth must be plausible for the game day (at most €250k + €2,000 × day²), and game days can't advance faster than 16× speed allows.
- Turning stats off in the game deletes that save's entry.

A determined cheater can still fake a believable score, because the game runs on the player's computer. Remove such entries by hand (below).

## Moderation (D1 → epochpro-lb → Console)

Latest entries:
```sql
SELECT name, nw, day, ver, datetime(updated/1000, 'unixepoch') AS seen FROM scores ORDER BY updated DESC LIMIT 50;
```
Hide an entry (it stays in the database but isn't shown):
```sql
UPDATE scores SET hidden = 1 WHERE name = 'Bad Name Here';
```
Delete an entry for good:
```sql
DELETE FROM scores WHERE name = 'Bad Name Here';
```
Start the leaderboard over:
```sql
DELETE FROM scores; UPDATE meta SET v = 0 WHERE k = 'count';
```

## Cost

Free on Cloudflare's free plan for a long time. Workers allow 100,000 requests a day. D1 allows 5 million rows read
and 100,000 rows written a day. Each player sends one update every 5 minutes of play, so the free plan covers
several thousand hours of play per day. Past that, the Workers Paid plan is $5/month.
