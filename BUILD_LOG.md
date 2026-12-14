# Build log — v2.1: the game is now drawn (2 Dec 2026, morning)

## What changed visually

Everything is drawn procedurally in one flat-2D style (dark outline, flat colour, light top strip, dark bottom strip), from keys in the workbook. The same key always gives the same picture: renders are pixel-identical run to run.

| What | How many | Where the key lives |
| --- | --- | --- |
| Items: materials, chips, boards, products | 88 items from 68 archetypes (DIP-8 vs DIP-28, 2- vs 10-layer PCB…) | Items → `icon` |
| Machines that make each line | 30 (soldering bench, toaster reflow, pick-and-place, tube furnace, spin coater, stepper, sputterer, implanter, fab bay…) | Lines → `machine` |
| QA and shipping stations | 5 QA (magnifier bench → AOI → X-ray, probe station, ATE tester), 3 shipping (hand cart → van → truck dock) | Facilities → `qa_art`, `ship_art` |
| Rooms | 14 (garage, bedroom, shed, workshop, factory, cleanroom with yellow litho light, fab…) | Facilities → `theme` |
| Research badges | 35 icons + machine minis | Research → `icon` |
| People | worker, operator, manager, cleanroom suit, scientist, driver | — |
| Map buildings | house, brick workshop, sawtooth factory, fab | from the theme |

**Upgrades are visible.** A machine gains modules, beacons and gold trim at Lv 10, 50 and 150. Crew size grows with level. Operators and managers appear at their stations when hired. Crates pile up in front of whichever station is the bottleneck.

## Choosing the visual loop

I built four prototypes from a real day-4 save (`docs/art/layout_prototypes.png`) and scored them on what this game needs:

| | A: building cross-section | B: horizontal hall | C: snake conveyor | D: group map |
| --- | --- | --- | --- | --- |
| See all 3 lines + QA + Shipping at once | yes | no (1 machine per screen) | yes, cluttered | n/a |
| Bottleneck readable | yes (lift, dock, piles) | partly | no | n/a |
| One-thumb portrait play | vertical scroll | sideways scroll | vertical | tap lots |
| Shows the supply chain | roof receiving dock | receiving bay | parts in | trucks between companies |
| Proven idle loop | Idle Miner's shaft | Factory Inc. style | — | — |

**Chosen:** A for the Factory page and D for the Group page.
- **Factory page:** each company is a building you scroll down through: the next facility's construction site on top, then the newest facility down to the oldest. Each facility has receiving on the roof, one floor per line, a QA lift and the shipping dock.
- **Tapping:**
  - the round arrow buys with ×1/×10/Max;
  - a floor opens its sheet (parts as pictures with own/bought, upgrade, operator);
  - the ground floor opens QA and Shipping;
  - Receiving jumps to the supply chain.
- **Group page:** a little town: one lot per specialization, your companies as buildings, and trucks carrying parts between them or from the outside suppliers' depot. Tapping a free lot founds a company there.

Icons now also appear on the founding screen, the supply list, research cards and the group list.

## Tests

- **Python: 29 tests**, including 4 new ones checking every art key against what the game can draw.
- **Godot: 605 checks.** The new ones:
  - every key is known;
  - all 196 drawings run to the end, with machines and stations in all four upgrade stages;
  - the factory view's order, tap targets, quick-buy, sheets and the map's tap-to-open.

---

# Build log — v2: companies and supply chains (2 Dec 2026)

v2 rebuilds the game around your idea: €1M seed, one specialized company, parts you can't make bought in at a steep price, and new companies founded to make them, with their output flowing into the others. All of it is grounded in how the real things are made. v1 (single company, Exit prestige) is kept in `archive_v1/`.

## Try it

- **Windows:** `builds/windows/MagicSmokeInc.exe`
- **Mac:** `builds/macos/MagicSmokeInc.zip` (unsigned: right-click → Open the first time)
- **Linux:** `builds/linux/MagicSmokeInc.x86_64`

v2 saves to `savegame_v2.json` next to the v1 save (`%APPDATA%\Godot\app_userdata\Magic Smoke Inc\` on Windows), so a v1 save doesn't interfere. Reset is on the Team page.

## The loop

1. **Found your first company** with €1M: €990K of equipment, €10K of working capital. Choose from 7 specializations:
   - **End products:** Audio Electronics, Drones & Robotics, Computers.
   - **Components:** PCB Fabrication, Passive Components, Memory (DRAM), Semiconductors & Processors.
2. **Build it up, Idle Miner style:** three facilities, three lines each, QA and Shipping as moving bottlenecks, operators and managers for offline income, milestone doublings.
3. **Every line shows its bill of materials** and where each part comes from: bought, partly own (e.g. "35% own"), own, or "outsourced only" (ARM64). Materials such as FR-4, solder, wafers, enclosures and LiPo cells are always bought and tagged with the future expansion that will make them.
4. **Found more companies** (Group page) with the whole group's cash. The Group page ranks the specializations by how much of your outside parts bill they'd cut. As a new company grows, the Supply page shows parts switching from "bought" to "% own" and their cost falling to the wholesale price.
5. **Research** each company's 12 steps: solve the puzzle (base price) or hire R&D (2× price, takes time, runs offline).

## The real-world thread

The component companies follow how the real things are made:

- **Memory** starts in a shed cleanroom, following Dr. Semiconductor's homemade DRAM: diamond-scribe cleaving → 1100 °C wet oxidation → microscope-stepper lithography → spin-on phosphorus → HF contact windows → 20 nm gate oxide at 950 °C → sputtered aluminium. Its lines go MOS capacitor test chips → a 5×4-cell DRAM test array (~12 pF cells holding charge for ~2 ms) → photodiodes, then 1103-class 1 kbit DRAM and retro 4164s, then LPDDR4X, DDR4 chips and modules.
- **Semiconductors** follow Sam Zeloof's garage fab: junctions diffused from rust remover (phosphoric acid) and roach killer (boric acid), a tube furnace, DLP-projector lithography, evaporated aluminium, then polysilicon self-aligned gates, a 5 µm pilot line and a 180 nm fab.
- **PCB** goes toner transfer → ferric chloride → riveted vias → dry-film photoresist → plating → laser microvias.
- **Passives** go winding jigs and E-series sorting → screen-printed thick film → laser trimming → MLCC tape casting and co-firing.
- **ARM64 application processors** can't be made in v2 (a 7 nm SoC is far beyond a 180 nm fab). They are bought at €32 against €12 wholesale, which is the cost that makes a Computers or Drones player want a Semiconductors company.

Each research step carries a one-line fact the player learns when it's done (shown on the Research page under "Learned").

## Puzzles

| Puzzle | Used for | How it plays | Real basis |
| --- | --- | --- | --- |
| Routing | Design, firmware, process steps | Connect pad pairs; traces can't cross | PCB/IC routing |
| Etch | Cleaving, lithography, HF etch, toner transfer, screen printing, trenches | Drag to scrape the violet oxide in the mask's windows. Amber resist nicks; the 3rd nick scraps the die | Wet etch / mechanical scraping through a mask |
| Furnace: oxidation | Field oxide, gate oxide | Pick temperature (800–1200 °C) and time (5 min–4 h) to grow a target thickness within ±12% | Deal–Grove model, (100) silicon: dry 950 °C for 1 h ≈ 20 nm, wet 1100 °C for 1 h ≈ 0.64 µm |
| Furnace: diffusion | Junctions, spin-on dopant, implant anneal | Same dials, target junction depth | Depth ≈ 2√(Dt), D = D₀·e^(−Ea/kT) for phosphorus and boron |

If the research name states a temperature (e.g. "Thermal oxidation (1100 °C)"), that is the recipe temperature and the puzzle is finding the time, like reading a process sheet. Every target is generated from a real dial setting, so every puzzle is solvable; the tests prove it.

## Tests (all passing)

- **Python, 25 tests** (`python -m pytest sim/tests -q`):
  - data integrity: 9 lines and 12 research steps per specialization, known BOM items, no recipe cycles, producers match lines, ARM64 not producible, every line profitable, valid prerequisites, gates and puzzle variants;
  - furnace physics against published values;
  - economy rules: profit maths, supply shares, QA bottleneck, offline, founding cost, funding and capital, hire price;
  - 12-day pacing runs.
- **Godot, 586 checks** (`godot --headless --path game -s res://tests/run_tests.gd`):
  - parity with the simulator to 1e-8 on 7 real group states, from 1 to 4 companies: per-company incomes online and offline, facility flows, supply shares for every part, all prices, all 6 founding costs;
  - purchases and bulk buying, unlocks and research gates, supply-chain maths, research puzzle vs hire (and switching), founding, offline credit, save round-trip;
  - all three puzzle generators (200 trace, 200 etch, 400 furnace puzzles solvable), furnace equations equal to the Python reference to 1e-9, each puzzle view solved by playing it;
  - a UI smoke test that founds a company, opens every page and every puzzle type.

## Decisions I made (easy to change)

- **Exit is gone.** Founding companies is now the "start fresh, go faster" loop: each new company starts with half its founding cost as working capital. Your original Exit/IPO prestige could come back later as a group-level IPO.
- **One company per specialization, seven in total.** A second Audio company would add nothing to the supply chain.
- **All companies run at the same base scale.** Founding cost is the gate, not a bigger κ. Earlier attempts with bigger later companies let the newest one swamp everything.
- **Founding is paid by every company in proportion to its cash.** Otherwise the player has to shuffle money by hand, and nothing is gained by that.
- **In-house parts are charged at wholesale.** The supplying company keeps earning exactly what it earned selling outside, and the buyer saves (buy − sell) per unit. With partial supply, the shortfall is still bought in at the outside price.
- **Hired research costs 2× and switching from puzzle to hired pays the difference.** Switching back to the puzzle gives no refund.
- **Research is per company.** Each company has its own 12 steps, and named specialists (Rudi, Kevin, Priya) are hired per company at that company's prices.
- **A spec's late-tier parts count less in the founding hint** (×1, ×0.5, ×0.25 by facility), because they take days to come online.

## Rebuilding after a balance change

```
(edit and save MagicSmoke_GameData.xlsx)
python sim/export_json.py
python sim/simulate.py --all
python sim/make_parity.py
godot --headless --path game -s res://tests/run_tests.gd
```

## Not done yet (suggested next steps)

1. **Art polish**: the procedural style is a solid base. A next pass could add a few hand-drawn hero pieces, such as the app icon and the founding screen, and simple tweened arrivals for new machines.
2. **Content past facility 3**: later nodes (90 nm → 7 nm, which would finally make ARM64 in-house), Contract Manufacturer and the Gigafactory. Income currently plateaus around day 6.
3. **The material expansions**: metals (copper, aluminium, tin), plastics, chemicals, glass and ceramics, mining. They plug into the same BOM system: each material already names its family.
4. **More puzzle types**: a lithography-alignment puzzle (overlay marks) and a "find the Rev A bug" schematic puzzle.
5. **Sound**: UI clicks and a machine hum that grows with the factory.
6. **A parts graph** on the Supply page (which part flows where), next to the map.
7. **Big numbers** eventually: floats hold up to 1e308 and cash reaches about 1e20 by day 7, so a few more content layers fit first.
8. **Android and iOS exports**: the presets are ready, but they need the Android SDK/JDK and a Mac with Xcode (same as v1).
