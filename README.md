# Magic Smoke Inc. — v2: companies and supply chains

You start with €1,000,000 and found one company in one of seven electronics specializations. Whatever it can't make, it buys in, and specialised parts are expensive (an ARM64 SoC costs €32 a unit and can only ever be bought). Get rich enough and you found the companies that make those parts. Their output then flows into your other companies at wholesale price, Factorio-style. **Start with `BUILD_LOG.md`.**

## What's here

| Path | What it is |
| --- | --- |
| `BUILD_LOG.md` | What changed in v2, how to run it, decisions made, next steps. |
| `builds/` | Ready-to-run v2 builds: Windows `.exe`, macOS `.zip`, Linux. |
| `game/` | The Godot 4.7.2 project (open `game/project.godot`). |
| `docs/screenshots/` | Screens rendered from the v2 game. |
| `docs/art/` | Every procedural drawing on review sheets, plus the four layout prototypes. |
| `GAMEPLAN.md` | Storyline and progression design, with the new "Companies and supply chains" section. |
| `MagicSmoke_GameData.xlsx` | **Single source of truth for every number and text**: 7 specializations, 21 facilities, 63 production lines with bills of materials, 88 items (24 bought-in materials), 84 research steps with their puzzles and real-world facts, the furnace physics, founding costs, pacing targets. Blue text = edit me, black = formula. |
| `sim/simulate.py` | Economy simulator: plays a whole group of companies with a bot and checks pacing. |
| `sim/export_json.py` | Exports the workbook to `data/game_data.json` and `game/data/game_data.json`. |
| `sim/make_parity.py` | Writes the Godot parity tests from simulator states. |
| `sim/tests/` | Python tests (`python -m pytest sim/tests`). |
| `sim_output/<start>/` | Latest simulation for each starting specialization: `report.md`, `income_over_time.png`, `purchases.csv`. |
| `tools/` | How the v2 data was made: `content_v2.py` (every product, part, research step and fact), `build_data_v2.py` + `params_v2.json` (calibrated prices), `build_workbook_v2.py`, and the calibration scripts. Run from the project root. |
| `archive_v1/` | The v1 game, data and builds (single company, Exit prestige). |

## Run it

```
pip install -r requirements.txt
python sim/simulate.py --all          # writes sim_output/<spec>/
python sim/export_json.py             # writes data/ and game/data/game_data.json
python -m pytest sim/tests -q         # 29 tests, ~35 s
python sim/make_parity.py             # refresh game/tests/parity_expected.json after balance changes
godot --path game --rendering-driver opengl3 -s res://tests/art_gallery.gd -- docs/art   # redraw the art sheets
```

**Fresh clone:** generated files (`data/`, `game/data/game_data.json`, `game/tests/parity_expected.json`, `sim_output/`, `builds/`, `docs/screenshots/`, `docs/art/`) are not in git. Run `python sim/export_json.py` and then `python sim/make_parity.py` before opening the Godot project. Builds come from Godot's *Project → Export* using `game/export_presets.cfg`. The EpochPro web game needs no build: `release/files/` is the site as deployed, and `docs/leaderboard/` is its Cloudflare Worker (see `docs/EpochPro_README.md`).

After editing the workbook, **save it in Excel or LibreOffice before running**. The simulator reads the calculated values, which only update when a spreadsheet program saves the file.

## How the v2 model works

- **A company = up to three facilities** (for Memory: Shed cleanroom → Pilot line → DRAM fab). Each facility is an Idle Miner mine: three production lines, then QA, then Shipping. A facility's flow is the slowest of the three.
- **Every line has a real bill of materials.** A fuzz pedal takes a 2-layer PCB, a through-hole passive kit, two transistors, jacks, an enclosure and solder. A unit's profit = sell price − assembly cost (20%) − parts.
- **Parts are bought at the outside ("buy") price** unless one of your companies makes them. Then the in-house share s = min(1, group supply ÷ group demand) is charged at the wholesale ("sell") price instead. The maker still earns the full wholesale price, so in-house supply is pure saving for the buyer.
- **Materials are always bought in** (FR-4 laminate, solder, wafers, chemicals, enclosures, batteries, motors…). Each is tagged with the future expansion that will make it: metals, plastics, chemicals, glass and ceramics, mining, optoelectronics.
- **Founding.** Company 2 costs ~3×10¹⁷, company 3 ×718 more, each after that ×4. All companies chip in, in proportion to their cash. Half the money is the new company's working capital, so it races through its first facility. One company per specialization, seven at most.
- **Research.** Twelve steps per specialization, each a real technique with a fact you learn. Solve the puzzle yourself for the base price, or hire R&D for 2× the price and wait (it keeps running offline).
- **Puzzles.** Routing (connect pads without crossing), Etch (scrape the oxide the mask left open; three nicks in the resist and the die is scrap) and Furnace (pick temperature and time to hit an oxide thickness or junction depth, using the real Deal–Grove and diffusion equations).

## Current result

The simulator plays 12 days for every starting specialization against 14 pacing checks:

| Start as | Checks passing |
| --- | --- |
| Audio, Computers, PCB, Passives, Memory, Semiconductors | 14 / 14 |
| Drones | 13 / 14 (own supply lifts profit just under the ×1.05 target) |

Second facility ≈ 40 min, third facility ≈ 37.5 h, company 2 ≈ 2.1 days, company 3 ≈ 3.6–4.6 days, company 4 ≈ 6.6 days.

## Known limits

- Content stops after facility 3 (the 180 nm fab, the DRAM fab, the PCB plant…). Around day 6 income stops growing because there's nothing new to build; the next content layer (later nodes, Contract Manufacturer, IPO) goes on top.
- Exit (v1's prestige) is removed in v2. Founding new companies replaces it as the "start over faster" loop. See GAMEPLAN → Decisions.
- The bot plays near-optimally, so treat simulated times as the fast edge.
