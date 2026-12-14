"""Builds the v2 game dictionary (same structure the workbook exports) from content + economy template.
Usage: python build_data_v2.py [params.json] [out.json]"""
import json, sys, math
import content_v2 as C

P = json.load(open(sys.argv[1])) if len(sys.argv) > 1 and sys.argv[1].endswith(".json") else {}
def g(k, d): return P.get(k, d)

OUTR, COSTR, MGRF = g("outr", 20.0), g("costr", 20.0), 8.0

# default (pre-calibration) prices for the template; calibrate_v2.py overrides them
DEFAULT_UNLOCK = {"T0-L2": 45, "T0-L3": 570, "T1": 1.0e7, "T1-L2": 3e8, "T1-L3": 1.3e10, "T2": 1.6e15, "T2-L2": 1.4e17, "T2-L3": 8.5e18}
DEFAULT_RCOST = {"R1": 94, "R2": 380, "R3": 1.4e5, "R4": 7.8e6, "R5": 1.8e7, "R6": 2e9, "R7": 4e12, "R8": 1.5e15,
                 "R9": 1.2e14, "R10": 7e17, "R11": 2.6e21, "R12": 3.9e23}
DEFAULT_MCOST = {"M1": 2.2e12, "M2": 4.6e7, "M3": 3.1e18}

RESEARCH_TEMPLATE = [
    # rid, tier, prereq, hired minutes, effect, target, value, gates line
    ("R1", 0, "", 3, "site_mult", "T0", 1.5, ""),
    ("R2", 0, "R1", 10, "qa_mult", "T0", 2.0, ""),
    ("R3", 0, "R2", 20, "ship_mult", "T0", 2.0, ""),
    ("R4", 0, "R1", 30, "offline_cap_add", "ALL", 2.0, ""),
    ("R5", 1, "", 45, "site_mult", "T1", 1.25, "T1-L3"),
    ("R6", 1, "R5", 90, "site_mult", "T1", 2.0, ""),
    ("R7", 1, "R5", 120, "qa_mult", "T1", 2.0, ""),
    ("R8", 1, "R6", 180, "offline_cap_add", "ALL", 2.0, ""),
    ("R9", 2, "", 240, "site_mult", "T2", 1.25, "T2-L2"),
    ("R10", 2, "R9", 360, "qa_mult", "T2", 2.0, ""),
    ("R11", 2, "R9", 480, "site_mult", "T2", 2.0, ""),
    ("R12", 2, "R10", 600, "offline_cap_add", "ALL", 2.0, ""),
]
MANAGERS = [
    ("M1", "Rudi", 1, "qa_mult", "ALL", 1.5, "Grumpy retired technician. 'That joint is a crime.' Trains this company's QA team."),
    ("M2", "Kevin the Intern", 1, "global_mult", "ALL", 1.1, "Cheap, keen, sometimes solders parts in backwards."),
    ("M3", "Dr. Priya Nair", 2, "research_speed", "ALL", 2.0, "The Datasheet Whisperer. Hired research runs twice as fast."),
]

MILESTONES = [10, 25, 50, 100, 150, 200, 250, 300, 400, 500, 600, 800, 1000]


def round2(a, b):
    """a × b rounded half up to cents using decimal arithmetic, like Excel's ROUND."""
    import decimal
    D = decimal.Decimal
    return float((D(str(a)) * D(str(b))).quantize(D("0.01"), rounding=decimal.ROUND_HALF_UP))


def nice(x):
    """Round a price the way a price list would: 2 significant figures, or cents below €10."""
    if x < 10:
        return round(x, 1)
    e = 10 ** (math.floor(math.log10(x)) - 1)
    return float(round(x / e) * e)


def build():
    global TIER_SIGMA, GROWTH, CONST, FOUNDING
    TIER_SIGMA = [1.0, g("sig1", 2800.0), g("sig2", 7.84e6)]
    GROWTH = [1.13, 1.13 + g("g1add", 0.01), 1.13 + g("g2add", 0.01)]
    CONST = {
        "milestone_mult": 2.0, "start_cash_rel": 10.0, "offline_cap_base": 2.0, "offline_efficiency": 1.0,
        "manual_efficiency": 0.7, "conversion_share": 0.20, "product_buy_markup": 1.5, "hire_cost_mult": g("hire_mult", 2.0),
        "decision_delay": 2.0, "puzzle_share": 0.7, "bot_random_seed": 7, "max_sim_days": g("max_days", 14),
        "old_site_target_share": 0.03,
        "ads_enabled": "FALSE", "ad_boost_mult": 2.0, "ad_boost_minutes": 30, "ads_per_day_cap": 6, "iap_enabled": "FALSE",
    }
    FOUNDING = {"seed_money": 1.0e6, "kappa_first": 1000.0, "found_base": g("found_base", 1e15), "found_growth": g("found_growth", 100.0),
                "capital_share": g("capital_share", 0.5), "found_growth_late": g("found_growth_late", 8.0), "max_companies": len(C.SPECS)}
    tiers = []
    S1 = dict(qa_base_cap=2.0, qa_cap_growth=1.16, qa_upgrade_cost=15.0, qa_cost_growth=1.19,
              ship_base_cap=2.5, ship_cap_growth=1.16, ship_upgrade_cost=20.0, ship_cost_growth=1.19, logistics_manager_cost=150.0)
    for t in range(3):
        s = TIER_SIGMA[t]
        row = {"tier": t, "sigma": s, "upgrade_growth": round(GROWTH[t], 4),
               "unlock_cost": 0.0 if t == 0 else float(g("unlock_T%d" % t, DEFAULT_UNLOCK["T%d" % t])), "target_h": None}
        for k, v in S1.items():
            row[k] = v * s if k in ("qa_base_cap", "qa_upgrade_cost", "ship_base_cap", "ship_upgrade_cost", "logistics_manager_cost") else v
        tiers.append(row)
    slots = []
    for t in range(3):
        s = TIER_SIGMA[t]
        for k in range(1, 4):
            sid = "T%d-L%d" % (t, k)
            upg = 5.0 * COSTR ** (k - 1) * s
            unlock = 0.0 if k == 1 else float(g("unlock_" + sid, DEFAULT_UNLOCK[sid]))
            gate = next((r[0] for r in RESEARCH_TEMPLATE if r[7] == sid), "")
            slots.append({"slot_id": sid, "tier": t, "slot": k, "value_base": 0.5 * OUTR ** (k - 1) * s,
                          "upgrade_base_cost": upg, "unlock_cost": unlock,
                          "manager_cost": (upg if k == 1 else unlock) * MGRF, "research_required": gate})
    rt = [{"rid": r[0], "tier": r[1], "prerequisite": r[2], "hired_time": r[3], "effect_type": r[4], "effect_target": r[5],
           "effect_value": r[6], "gates": r[7], "cost": float(g("cost_" + r[0], DEFAULT_RCOST[r[0]]))} for r in RESEARCH_TEMPLATE]
    managers = [{"manager_id": m[0], "name": m[1], "tier_required": m[2], "effect_type": m[3], "effect_target": m[4],
                 "effect_value": m[5], "personality": m[6], "cost": float(g("cost_" + m[0], DEFAULT_MCOST[m[0]]))} for m in MANAGERS]
    specs = [{"spec_id": s[0], "name": s[1], "kind": s[2], "blurb": s[3], "note": s[4], "equipment": C.EQUIPMENT[s[0]]} for s in C.SPECS]
    facilities = [{"spec_id": sp, "tier": t, "name": C.FACILITY_NAMES[sp][t], "story": C.FACILITY_STORY[sp][t]}
                  for sp in [s[0] for s in C.SPECS] for t in range(3)]
    items = []
    for m in C.MATERIALS:
        items.append({"item_id": m[0], "name": m[1], "kind": "material", "sell": 0.0, "buy": m[2], "family": m[3],
                      "producer_spec": "", "producer_tier": -1, "note": m[4]})
    comp_ids = set()
    for c in C.COMPONENTS:
        comp_ids.add(c[0])
        items.append({"item_id": c[0], "name": c[1], "kind": "component", "sell": c[2], "buy": c[3], "family": "Electronics",
                      "producer_spec": c[4][0] if c[4] else "", "producer_tier": c[4][1] if c[4] else -1, "note": c[5]})
    markup = CONST["product_buy_markup"]
    buy = {i["item_id"]: i["buy"] for i in items}
    END = {s[0] for s in C.SPECS if s[2] == "End products"}
    sell_of = {}
    for l in C.LINES:   # lines are listed so that sub-assemblies come before the products that use them
        if l["item"] in comp_ids:
            continue
        price = l["sell"]
        if l["spec"] in END:
            # wholesale price: outsourced bill of materials is about half of it (typical for electronics)
            bom_out = sum(buy[i] * q for i, q in l["bom"].items())
            price = nice(bom_out / g("bom_share", 0.5))
        sell_of[l["item"]] = price
        buy[l["item"]] = round2(price, markup)
        items.append({"item_id": l["item"], "name": l["name"], "kind": "product", "sell": price, "buy": buy[l["item"]],
                      "family": "Electronics", "producer_spec": l["spec"], "producer_tier": l["tier"], "note": l["note"]})
    lines = []
    sell = {i["item_id"]: i["sell"] for i in items}
    for l in C.LINES:
        sp = sell[l["item"]]
        conv = round(CONST["conversion_share"] * sp, 6)
        bom_cost = sum(buy[i] * q for i, q in l["bom"].items())
        lines.append({"line_id": "%s-T%d-L%d" % (l["spec"], l["tier"], l["slot"]), "spec_id": l["spec"], "tier": l["tier"], "slot": l["slot"],
                      "item_id": l["item"], "conversion": conv, "bom": [[i, q] for i, q in l["bom"].items()],
                      "baseline_profit": round(sp - conv - bom_cost, 6), "note": l["note"]})
    research = []
    for sp, nodes in C.RESEARCH.items():
        assert len(nodes) == 12, sp
        for (name, puzzle, fact), r in zip(nodes, RESEARCH_TEMPLATE):
            variant = ""
            if puzzle == "thermal_oxidation":
                variant = "dry" if "Gate" in name else "wet"
            elif puzzle == "thermal_diffusion":
                variant = "boron" if "boron" in name.lower() else "phosphorus"
            research.append({"spec_id": sp, "rid": r[0], "name": name, "puzzle": puzzle, "variant": variant, "fact": fact})
    profile = [["Day1", 18.0, 45], ["Day1", 20.5, 15], ["Day1", 22.75, 10],
               ["Daily", 7.5, 8], ["Daily", 12.5, 10], ["Daily", 17.5, 8], ["Daily", 20.5, 15], ["Daily", 22.75, 8]]
    targets = [
        ["tier1", "Second facility opens (first company)", "milestone", 0.55, 0.9, "h"],
        ["tier2", "Third facility opens (first company)", "milestone", 24, 48, "h"],
        ["found_2", "Second company founded", "milestone", 36, 72, "h"],
        ["found_3", "Third company founded", "milestone", 72, 144, "h"],
        ["found_4", "Fourth company founded", "milestone", 120, 240, "h"],
        ["gap_0_10m", "Online seconds per +10% income, minutes 0–10", "gap_small", 3, 15, "s"],
        ["gap_10_60m", "Online seconds per +10% income, minutes 10–60", "gap_small", 15, 60, "s"],
        ["gap_d1_2", "Online seconds per +10% income, days 1–2", "gap_small", 30, 120, "s"],
        ["big_d1_2", "Average real time between big unlocks, days 1–2", "gap_big", 1, 3, "h"],
        ["takeover_T1", "Second facility's share of income 3 h after it opens", "share_new", 0.5, 1, "share"],
        ["takeover_T2", "Third facility's share of income 3 h after it opens", "share_new", 0.5, 1, "share"],
        ["share_old_T2", "Older facilities' share 24 h after the third opens", "share_old", 0, 0.03, "share"],
        ["supply_share", "Share of producible parts made in-house after 10 days", "supply", 0.2, 1.0, "share"],
        ["supply_uplift", "Profit uplift from own supply chain after 10 days", "uplift", 1.05, 3.0, "x"],
    ]
    physics = {
        "boltzmann_ev": 8.617e-5,
        "diff_phosphorus_D0": 10.5, "diff_phosphorus_Ea": 3.69,      # cm²/s, eV (intrinsic diffusion in Si)
        "diff_boron_D0": 0.76, "diff_boron_Ea": 3.46,
        "ox_dry_C1": 772.0, "ox_dry_E1": 1.23, "ox_dry_C2": 6.23e6, "ox_dry_E2": 2.0,   # Deal–Grove, B in µm²/h, B/A in µm/h
        "ox_wet_C1": 386.0, "ox_wet_E1": 0.78, "ox_wet_C2": 1.63e8, "ox_wet_E2": 2.05,
        "orientation_100_factor": 1.68,   # B/A on (100) silicon is the (111) value / 1.68
        "temp_min_c": 800, "temp_max_c": 1200, "temp_step_c": 10,
        "times_min": "5,10,15,20,30,45,60,90,120,180,240", "tolerance": 0.12,
        "etch_max_nicks": 2,
    }
    import content_art
    return content_art.apply({"format_version": 2, "physics": physics, "const": CONST, "founding": FOUNDING, "milestones": MILESTONES, "tiers": tiers, "slots": slots,
            "research_template": rt, "managers": managers, "specs": specs, "facilities": facilities, "items": items, "lines": lines,
            "research": research, "profile": [{"day_type": d, "start": a, "length": b} for d, a, b in profile],
            "targets": [dict(zip(["check_id", "description", "type", "min", "max", "unit"], t)) for t in targets]})


if __name__ == "__main__":
    out = sys.argv[2] if len(sys.argv) > 2 else "game_data_v2.json"
    json.dump(build(), open(out, "w"), indent=1, ensure_ascii=False)
    print("wrote", out)
