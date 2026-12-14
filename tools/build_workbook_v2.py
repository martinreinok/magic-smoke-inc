"""Writes MagicSmoke_GameData.xlsx (v2) from a game-data JSON. Derived columns are Excel formulas."""
import json, sys
from openpyxl import Workbook
from openpyxl.styles import Font, PatternFill, Alignment, Border, Side
from openpyxl.utils import get_column_letter

G = json.load(open(sys.argv[1]))
OUT = sys.argv[2]
F = "Arial"
BLUE, BLACK, GREEN = Font(name=F, color="0000FF"), Font(name=F, color="000000"), Font(name=F, color="008000")
HB = Font(name=F, bold=True, color="FFFFFF")
TITLE, NOTE = Font(name=F, bold=True, size=14), Font(name=F, italic=True, color="666666")
HF, KEY, OFF = PatternFill("solid", fgColor="2F3B4C"), PatternFill("solid", fgColor="FFFF00"), PatternFill("solid", fgColor="EEEEEE")
th = Side(style="thin", color="CCCCCC"); BOX = Border(left=th, right=th, top=th, bottom=th)
SCI, EUR, PCT = "0.00E+00", '#,##0.00 "€"', "0.0%"
wb = Workbook()


def sheet(name, title, note):
    ws = wb.create_sheet(name)
    ws["A1"] = title; ws["A1"].font = TITLE
    ws["A2"] = note; ws["A2"].font = NOTE
    return ws


def header(ws, cols, widths):
    for i, c in enumerate(cols, 1):
        x = ws.cell(row=4, column=i, value=c); x.font = HB; x.fill = HF; x.border = BOX
        x.alignment = Alignment(wrap_text=True, vertical="center")
        ws.column_dimensions[get_column_letter(i)].width = widths[i - 1] if i - 1 < len(widths) else 14
    ws.row_dimensions[4].height = 32
    ws.freeze_panes = "A5"


def put(ws, r, c, v, font=None, fmt=None, fill=None):
    x = ws.cell(row=r, column=c, value=v)
    x.font = font or (BLACK if isinstance(v, str) and v.startswith("=") else BLUE)
    x.border = BOX
    if fmt: x.number_format = fmt
    if fill: x.fill = fill
    return x


def kv(name, title, note, rows):
    ws = sheet(name, title, note)
    header(ws, ["Key", "Value", "Meaning"], [28, 16, 100])
    pos = {}
    for i, (k, v, meaning) in enumerate(rows, 5):
        put(ws, i, 1, k, BLACK); put(ws, i, 2, v); put(ws, i, 3, meaning, BLACK)
        pos[k] = i
    return ws, pos


# ---------------------------------------------------------------- README
ws = wb.active; ws.title = "README"
ws["A1"] = "Magic Smoke Inc. — Game Data v2 (groups of companies with supply chains)"; ws["A1"].font = TITLE
txt = [
    "Single source of truth for every number in the game. sim/simulate.py plays it; sim/export_json.py turns it into the file the Godot game loads.",
    "",
    "COLOUR LEGEND — Blue text = input you can edit. Black = formula (don't overwrite). Green = pulled from another sheet. Yellow fill = key balance lever. Grey = defined, not used yet.",
    "",
    "HOW THE ECONOMY WORKS",
    "• You start with a €1,000,000 seed and found one company in one of seven specializations (Specializations sheet).",
    "• Every company has the same structure: up to three facilities (Tiers), each with three product lines (Slots), plus QA and Shipping like Idle Miner's elevator and warehouse.",
    "• All companies share one calibrated pacing template (Tiers, Slots, Research_Template, Managers), scaled by the company scale κ (Founding sheet). Content (what each line makes) differs.",
    "• A line's 'baseline value' is its profit per second with every part bought from outside. Units per second = baseline value ÷ baseline profit per unit (Lines sheet).",
    "• Real profit per unit = sell − conversion cost − bill of materials (Recipes). A part costs its 'buy' price (Items) unless your own companies make it:",
    "  then the in-house share s = min(1, group supply ÷ group demand) is charged at the wholesale 'sell' price. That is the supply chain.",
    "• Every company keeps its own cash. New companies are funded by the whole group (Founding sheet) and start with part of the money as working capital.",
    "• Research: solving the puzzle yourself costs the listed price; hiring a researcher costs hire_cost_mult × more and takes the hired time.",
    "",
    "SHEETS",
    "Constants, Founding, Physics — global rules, founding costs, constants for the furnace puzzle.",
    "Tiers, Slots, Research_Template, Managers — the economy template (prices at κ = 1; multiply by κ).",
    "Specializations, Facilities, Items, Lines, Recipes, Research — the content.",
    "Player_Profile, Pacing_Targets — what the simulator checks.   Future_Expansions — material families that are outsourced for now.",
    "",
    "WORKFLOW: edit blue cells → save in Excel/LibreOffice → python sim/simulate.py (check pacing) → python sim/export_json.py (update the game).",
]
for i, t in enumerate(txt, 3):
    ws.cell(row=i, column=1, value=t).font = Font(name=F, bold=t.isupper() or t.startswith(("COLOUR", "HOW", "SHEETS", "WORKFLOW")))
ws.column_dimensions["A"].width = 170

# ---------------------------------------------------------------- Constants
C = G["const"]
meanings = {
    "milestone_mult": "Output multiplier at each level in Milestones.", "start_cash_rel": "First company's working capital = start_cash_rel × κ.",
    "offline_cap_base": "Hours of offline earnings before research raises the cap.", "offline_efficiency": "Share of managed income earned while away.",
    "manual_efficiency": "Unmanaged stations run at this share while you play.", "conversion_share": "Labour, energy and overhead per unit, as a share of the sell price.",
    "product_buy_markup": "Outsourcing price of a finished product = sell × this.", "hire_cost_mult": "Hiring a researcher costs this many times the do-it-yourself price.",
    "decision_delay": "Seconds the simulated player spends per purchase.", "puzzle_share": "Share of research the simulated player solves by puzzle.",
    "bot_random_seed": "Simulator random seed.", "max_sim_days": "Simulator length in days.", "old_site_target_share": "Design target for older facilities' share of income.",
    "ads_enabled": "MONETIZATION HOOK (off).", "ad_boost_mult": "MONETIZATION HOOK (off).", "ad_boost_minutes": "MONETIZATION HOOK (off).",
    "ads_per_day_cap": "MONETIZATION HOOK (off).", "iap_enabled": "MONETIZATION HOOK (off).",
}
crow = [(k, v, meanings.get(k, "")) for k, v in C.items()]
crow += [("b1_value", 0.5, "Baseline value (€/s per level) of the first line of the first tier at κ = 1."),
         ("out_ratio", 20.0, "Each next line in a tier is worth this many times the previous one."),
         ("b1_cost", 5.0, "Upgrade price of the first line of the first tier at κ = 1."),
         ("cost_ratio", 20.0, "Each next line's upgrade prices are this many times the previous line's."),
         ("manager_factor", 8.0, "Operator price = unlock price × this (first line: first upgrade × this).")]
wsC, CP = kv("Constants", "Global constants", "Blue = editable. Monetization hooks are off (grey).", crow)
for k in ("ads_enabled", "ad_boost_mult", "ad_boost_minutes", "ads_per_day_cap", "iap_enabled"):
    for c in (1, 2, 3): wsC.cell(row=CP[k], column=c).fill = OFF
for k in ("out_ratio", "conversion_share", "hire_cost_mult"):
    wsC.cell(row=CP[k], column=2).fill = KEY


def cref(k): return f"Constants!$B${CP[k]}"


# ---------------------------------------------------------------- Founding
FO = G["founding"]
frows = [("seed_money", FO["seed_money"], "Starting money. The first company's equipment uses all but its working capital."),
         ("kappa_first", FO["kappa_first"], "Company scale κ: every price and output of every company is multiplied by this."),
         ("found_base", FO["found_base"], "Cost of founding the 2nd company."),
         ("found_growth", FO["found_growth"], "The 3rd company costs this many times the 2nd."),
         ("found_growth_late", FO["found_growth_late"], "Each company after the 3rd costs this many times the previous one."),
         ("capital_share", FO["capital_share"], "Share of the founding cost that arrives in the new company as working capital."),
         ("max_companies", FO["max_companies"], "One company per specialization.")]
wsF, FP = kv("Founding", "Founding companies", "Founding is paid by the whole group in proportion to each company's cash.", frows)
for k in ("found_base", "found_growth", "found_growth_late"): wsF.cell(row=FP[k], column=2).fill = KEY
r0 = 5 + len(frows) + 2
put(wsF, r0, 1, "Company #", BLACK); put(wsF, r0, 2, "Founding cost (€)", BLACK); put(wsF, r0, 3, "Working capital it starts with (€)", BLACK)
for j, n in enumerate(range(2, 8)):
    r = r0 + 1 + j
    put(wsF, r, 1, n, BLACK)
    fb, fg, fl = f"$B${FP['found_base']}", f"$B${FP['found_growth']}", f"$B${FP['found_growth_late']}"
    put(wsF, r, 2, f"=IF(A{r}=2,{fb},{fb}*{fg}*{fl}^(A{r}-3))", None, SCI)
    put(wsF, r, 3, f"=B{r}*$B${FP['capital_share']}", None, SCI)

# ---------------------------------------------------------------- Physics
PH = G["physics"]
pm = {"boltzmann_ev": "Boltzmann constant in eV/K.", "diff_phosphorus_D0": "Phosphorus in silicon: D = D0·exp(−Ea/kT), cm²/s.",
      "diff_phosphorus_Ea": "Activation energy, eV.", "diff_boron_D0": "Boron in silicon, cm²/s.", "diff_boron_Ea": "eV.",
      "ox_dry_C1": "Deal–Grove dry O₂: B = C1·exp(−E1/kT) in µm²/h.", "ox_dry_E1": "eV", "ox_dry_C2": "B/A = C2·exp(−E2/kT) in µm/h ((111) silicon).",
      "ox_dry_E2": "eV", "ox_wet_C1": "Deal–Grove wet (steam), µm²/h.", "ox_wet_E1": "eV", "ox_wet_C2": "µm/h", "ox_wet_E2": "eV",
      "orientation_100_factor": "(100) wafers oxidise slower: B/A is divided by this.", "temp_min_c": "Furnace slider minimum, °C.",
      "temp_max_c": "Furnace slider maximum, °C.", "temp_step_c": "Slider step, °C.", "times_min": "Time choices in minutes.",
      "tolerance": "How close to the target counts as a pass (±).", "etch_max_nicks": "Etch puzzle: masked cells you may touch before the chip is scrapped."}
kv("Physics", "Physics behind the furnace and etch puzzles",
   "Diffusion depth ≈ 2·√(D·t). Oxide thickness from Deal–Grove: x² + A·x = B·t, with A = B ÷ (B/A). Textbook values (Sze; Deal & Grove 1965).",
   [(k, v, pm.get(k, "")) for k, v in PH.items()])

# ---------------------------------------------------------------- Milestones
ws = sheet("Milestones", "Line level milestones", "Output multiplies by milestone_mult at each level listed.")
header(ws, ["Level"], [10])
for i, lv in enumerate(G["milestones"], 5): put(ws, i, 1, lv)

# ---------------------------------------------------------------- Tiers
ws = sheet("Tiers", "Facility tiers (economy template, κ = 1)", "Each company opens up to three facilities. Multiply every € by the company's κ.")
tcols = ["tier", "sigma", "unlock_cost", "upgrade_growth", "qa_base_cap", "qa_cap_growth", "qa_upgrade_cost", "qa_cost_growth",
         "ship_base_cap", "ship_cap_growth", "ship_upgrade_cost", "ship_cost_growth", "logistics_manager_cost", "target_h"]
header(ws, tcols, [6, 12, 14, 10, 12, 10, 12, 10, 12, 10, 12, 10, 14, 10])
TROW = {}
for i, t in enumerate(G["tiers"], 5):
    TROW[t["tier"]] = i
    for j, k in enumerate(tcols, 1):
        c = put(ws, i, j, t.get(k), BLACK if k == "tier" else BLUE, SCI if k in ("unlock_cost", "qa_base_cap", "qa_upgrade_cost", "ship_base_cap", "ship_upgrade_cost", "logistics_manager_cost", "sigma") else None)
        if k in ("sigma", "unlock_cost", "upgrade_growth"): c.fill = KEY
TR = f"Tiers!$A$5:$A${4 + len(G['tiers'])}"


def tref(col, tcell): return f"INDEX(Tiers!${col}$5:${col}${4 + len(G['tiers'])},MATCH({tcell},{TR},0))"


# ---------------------------------------------------------------- Slots
ws = sheet("Slots", "Line slots (economy template, κ = 1)", "Values and upgrade prices are formulas from Constants and Tiers. Unlock prices are inputs (priced in time).")
scols = ["slot_id", "tier", "slot", "value_base", "upgrade_base_cost", "unlock_cost", "manager_cost", "research_required", "target_h"]
header(ws, scols, [10, 6, 6, 14, 14, 14, 14, 12, 10])
for i, s in enumerate(G["slots"], 5):
    put(ws, i, 1, s["slot_id"], BLACK); put(ws, i, 2, s["tier"], BLACK); put(ws, i, 3, s["slot"], BLACK)
    put(ws, i, 4, f"={cref('b1_value')}*{cref('out_ratio')}^(C{i}-1)*{tref('B', f'B{i}')}", None, SCI)
    put(ws, i, 5, f"={cref('b1_cost')}*{cref('cost_ratio')}^(C{i}-1)*{tref('B', f'B{i}')}", None, SCI)
    put(ws, i, 6, s["unlock_cost"], BLUE, SCI, KEY)
    put(ws, i, 7, f"=IF(C{i}=1,E{i},F{i})*{cref('manager_factor')}", None, SCI)
    put(ws, i, 8, s["research_required"] or "", BLUE)
    put(ws, i, 9, s.get("target_h"), BLUE)

# ---------------------------------------------------------------- Research_Template + Managers
ws = sheet("Research_Template", "Research template (effects and prices, κ = 1)", "Each specialization names these 12 steps in its own words (Research sheet). Hiring costs hire_cost_mult × more.")
rcols = ["rid", "tier", "prerequisite", "hired_time", "effect_type", "effect_target", "effect_value", "gates", "cost", "target_h"]
header(ws, rcols, [6, 6, 12, 12, 16, 12, 10, 10, 14, 10])
for i, r in enumerate(G["research_template"], 5):
    for j, k in enumerate(rcols, 1):
        put(ws, i, j, r.get(k), BLUE if k in ("hired_time", "effect_value", "cost") else BLACK, SCI if k == "cost" else None)
ws = sheet("Managers", "Named managers (hired per company, κ = 1)", "Each company can hire its own. Effects apply to that company only.")
mcols = ["manager_id", "name", "tier_required", "effect_type", "effect_target", "effect_value", "cost", "personality"]
header(ws, mcols, [10, 18, 10, 16, 10, 10, 14, 80])
for i, m in enumerate(G["managers"], 5):
    for j, k in enumerate(mcols, 1):
        put(ws, i, j, m.get(k), BLUE if k in ("effect_value", "cost") else BLACK, SCI if k == "cost" else None)

# ---------------------------------------------------------------- Specializations + Facilities
ws = sheet("Specializations", "Specializations", "One company per specialization. 'Components' companies make parts other companies use.")
header(ws, ["spec_id", "name", "kind", "blurb", "note", "equipment"], [10, 26, 14, 60, 60, 80])
for i, s in enumerate(G["specs"], 5):
    for j, k in enumerate(["spec_id", "name", "kind", "blurb", "note", "equipment"], 1):
        put(ws, i, j, s[k], BLACK)
ws = sheet("Facilities", "Facilities per specialization", "Names and story text for each tier. theme / qa_art / ship_art name the procedural drawings in game/scripts/art.gd.")
header(ws, ["spec_id", "tier", "name", "story", "theme", "qa_art", "ship_art"], [10, 6, 22, 100, 14, 12, 12])
for i, f in enumerate(G["facilities"], 5):
    for j, k in enumerate(["spec_id", "tier", "name", "story", "theme", "qa_art", "ship_art"], 1):
        put(ws, i, j, f[k], BLACK)

# ---------------------------------------------------------------- Items
ws = sheet("Items", "Items: materials, components and products",
           "sell = wholesale price a producer gets; buy = what you pay to outsource it. Materials are always bought (future expansions).")
icols = ["item_id", "name", "kind", "family", "sell", "buy", "producer_spec", "producer_tier", "note", "icon"]
header(ws, icols, [14, 40, 11, 16, 10, 10, 12, 10, 70, 16])
IROW = {}
for i, it in enumerate(G["items"], 5):
    IROW[it["item_id"]] = i
    for j, k in enumerate(icols, 1):
        v = it[k]
        if k == "buy" and it["kind"] == "product":
            put(ws, i, j, f"=ROUND(E{i}*{cref('product_buy_markup')},2)", None, EUR)
        else:
            put(ws, i, j, v, BLUE if k in ("sell", "buy") else BLACK, EUR if k in ("sell", "buy") else None)
NI = 4 + len(G["items"])
IR = f"Items!$A$5:$A${NI}"
def iref(col, cell): return f"INDEX(Items!${col}$5:${col}${NI},MATCH({cell},{IR},0))"

# ---------------------------------------------------------------- Recipes
ws = sheet("Recipes", "Recipes (bill of materials per line)", "One row per input. Cost uses the outsourcing (buy) price; the game swaps in the wholesale price for parts your companies make.")
header(ws, ["line_id", "input_item", "qty", "input name", "buy price (€)", "outsourced cost (€)"], [22, 16, 8, 40, 12, 14])
r = 5
for ln in G["lines"]:
    for item, q in ln["bom"]:
        put(ws, r, 1, ln["line_id"], BLACK); put(ws, r, 2, item); put(ws, r, 3, q)
        put(ws, r, 4, f"={iref('B', f'B{r}')}", GREEN)
        put(ws, r, 5, f"={iref('F', f'B{r}')}", GREEN, EUR)
        put(ws, r, 6, f"=C{r}*E{r}", None, EUR)
        r += 1
RL = r - 1

# ---------------------------------------------------------------- Lines
ws = sheet("Lines", "Product lines (every path in the game)", "Which product each facility slot makes. Profit and margin are formulas.")
lcols = ["line_id", "spec_id", "tier", "slot", "item_id", "product", "sell (€)", "conversion (€)", "BOM outsourced (€)", "baseline profit (€)", "margin", "note", "machine"]
header(ws, lcols, [22, 10, 6, 6, 14, 34, 10, 12, 14, 14, 9, 80, 18])
for i, ln in enumerate(G["lines"], 5):
    put(ws, i, 1, ln["line_id"], BLACK); put(ws, i, 2, ln["spec_id"]); put(ws, i, 3, ln["tier"]); put(ws, i, 4, ln["slot"]); put(ws, i, 5, ln["item_id"])
    put(ws, i, 6, f"={iref('B', f'E{i}')}", GREEN)
    put(ws, i, 7, f"={iref('E', f'E{i}')}", GREEN, EUR)
    put(ws, i, 8, f"=G{i}*{cref('conversion_share')}", None, EUR)
    put(ws, i, 9, f"=SUMIFS(Recipes!$F$5:$F${RL},Recipes!$A$5:$A${RL},A{i})", None, EUR)
    put(ws, i, 10, f"=G{i}-H{i}-I{i}", None, EUR)
    put(ws, i, 11, f"=IF(G{i}>0,J{i}/G{i},0)", None, PCT)
    put(ws, i, 12, ln["note"], BLACK)
    put(ws, i, 13, ln["machine"], BLACK)

# ---------------------------------------------------------------- Research (content)
ws = sheet("Research", "Research per specialization", "Names and real-world facts for each template step. Puzzle: routing, etch, thermal_diffusion or thermal_oxidation.")
header(ws, ["spec_id", "rid", "name", "puzzle", "variant", "fact", "icon"], [10, 6, 40, 18, 12, 110, 22])
for i, r in enumerate(G["research"], 5):
    for j, k in enumerate(["spec_id", "rid", "name", "puzzle", "variant", "fact", "icon"], 1):
        put(ws, i, j, r[k], BLACK)

# ---------------------------------------------------------------- Profile, targets, future
ws = sheet("Player_Profile", "Player profile: engaged player", "When the simulated player opens the game (hour of day, minutes).")
header(ws, ["day_type", "start", "length"], [12, 10, 10])
for i, p in enumerate(G["profile"], 5):
    put(ws, i, 1, p["day_type"], BLACK); put(ws, i, 2, p["start"]); put(ws, i, 3, p["length"])
ws = sheet("Pacing_Targets", "Pacing targets", "What the simulator checks.")
header(ws, ["check_id", "description", "type", "min", "max", "unit"], [16, 60, 12, 10, 10, 8])
for i, t in enumerate(G["targets"], 5):
    for j, k in enumerate(["check_id", "description", "type", "min", "max", "unit"], 1):
        put(ws, i, j, t[k], BLUE if k in ("min", "max") else BLACK)
ws = sheet("Future_Expansions", "Future expansions (outsourced for now)", "Material families that later get their own specializations.")
header(ws, ["family", "materials bought today"], [20, 120])
fam = {}
for it in G["items"]:
    if it["kind"] == "material":
        fam.setdefault(it["family"], []).append(it["name"])
for i, (k, v) in enumerate(sorted(fam.items()), 5):
    put(ws, i, 1, k, BLACK, None, OFF); put(ws, i, 2, "; ".join(v), BLACK, None, OFF)

wb.save(OUT)
print("saved", OUT)
