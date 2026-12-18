# Magic Smoke Inc.

An electronics factory tycoon game. Start with one circuit board line, learn each production step through small skill puzzles, then grow into a group of companies that supply each other with parts.

**Play it free in your browser: [epochpro.org](https://epochpro.org/)**

![Circuit board production lines in EpochPro](docs/preview.png)

## What's in here

- `release/files/` is the web game, published as EpochPro. It's a single HTML file with no build step, so just open `index.html`.
- `docs/leaderboard/` is the leaderboard backend, a Cloudflare Worker.
- `game/` is the earlier Godot 4 version. Its data comes from `MagicSmoke_GameData.xlsx`.

To generate the data before opening the Godot project:

```
pip install -r requirements.txt
python sim/export_json.py
python sim/make_parity.py
```
