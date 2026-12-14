# EpochPro - web release 1.0

Static website for **epochpro.org**. No server code, no database, no build step: upload this folder as it is.

```
index.html        the game itself (single file, saves in the player's browser), with the SEO tags and an About dialog
_redirects        sends old /play/ links to /
privacy.html      privacy page (needed because of the opt-in stats)
404.html          not-found page
robots.txt, sitemap.xml, site.webmanifest, favicon.svg, icon-512.png, og.png
_headers          security headers (Cloudflare Pages and Netlify read this file)
```

## 1. Host it (pick one, all free for a static site)

**Cloudflare Pages** (recommended, fast, free SSL)
1. Cloudflare dashboard → Workers & Pages → Create → Pages → *Upload assets* → drop this folder.
2. Custom domains → add `epochpro.org` (and `www.epochpro.org`). If the domain's DNS is on Cloudflare this is one click; otherwise add the CNAME record it shows you at your registrar.

**Netlify**: drag the folder onto app.netlify.com/drop, then Domain settings → add `epochpro.org`.

**GitHub Pages**: push the folder to a repository, Settings → Pages → deploy from branch, add `epochpro.org` as custom domain. (GitHub Pages ignores `_headers`; the pages still carry their own Content-Security-Policy.)

## 2. Turn on the stats (GoatCounter, free)

1. Sign up at https://www.goatcounter.com and choose the code **`epochpro`** (so the dashboard is `epochpro.goatcounter.com`).
2. Settings → *Allowed domains* (or "Sites"): add `epochpro.org`.
3. Done. The game page counts visits without cookies. Milestones and the leaderboard are sent **only** for players who press *Join & share stats*.

Using a different code? Replace `epochpro.goatcounter.com` in `index.html` (`TELE_URL` and the Content-Security-Policy). To switch game stats off completely, set `TELE_URL=''`.

**What you'll see** in the dashboard, as paths:

| Path | Meaning |
|---|---|
| `/` | game page visits (with referrers, countries, screen sizes) |
| `/game/opened` | a game session started (players who agreed to stats) |
| `/game/reached/day-7`, `day-30`, `day-100`, `day-365` … | how far people get |
| `/game/founded/chips` … | which companies people build |
| `/game/learned/board2` … | which items players fully learn |
| `/game/bought/ohm` … | rival buyouts |
| `/game/ceo/pcb`, `/game/planning-office` | automation people use |
| `/game/investor/1/took` or `/declined` | investor choices |
| `/game/bankrupt/d7-29` … | when games fail |
| `/game/new-game/after-d30-99` … | when people restart |
| `/game/cash/1M` … | wealth milestones |

Each milestone is sent once per saved game. The title of a hit holds the game day (for example "day 43"), so you can see when it happened.

## 3. Search engines

* Add the site in **Google Search Console** and **Bing Webmaster Tools** (verify by DNS), then submit `https://epochpro.org/sitemap.xml`.
* The game page has title, description, canonical URL, Open Graph / Twitter cards, structured data (VideoGame, Organization, WebSite), and a crawlable About/FAQ text.
* Good next steps: list the game on itch.io, CrazyGames, Newgrounds and r/incremental_games / r/tycoon with a link back; links from those sites matter more than anything on the page itself.

## 4. Security notes

* Everything runs in the visitor's browser. Saves live in the browser's local storage; the 💾 button downloads a file locally.
* The game page's Content-Security-Policy allows network connections **only** to `epochpro.goatcounter.com`; no other site can be contacted, and no third-party script is loaded anywhere.
* `_headers` adds HSTS, no-sniff, no framing (stops click-jacking) and a strict referrer policy.

## 5. Legal

The privacy page describes exactly what the stats send. If you run the site from Germany or Austria, you probably also need an *Impressum* (imprint) page with your name and contact address. Please check what applies to you; this isn't legal advice.


## Leaderboard

See `api/LEADERBOARD_SETUP.md`. The game talks to `https://api.epochpro.org` (a Cloudflare Worker + D1 database).
