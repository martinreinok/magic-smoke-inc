"""Tests for game data v2 and the simulator.  Run:  python -m pytest sim/tests -q"""
import json, math, os, sys
import pytest

HERE = os.path.dirname(os.path.abspath(__file__))
SIM = os.path.dirname(HERE)
ROOT = os.path.dirname(SIM)
sys.path.insert(0, SIM)
import simulate as S
from gamedata import read_workbook

WB = os.path.join(ROOT, "MagicSmoke_GameData.xlsx")


@pytest.fixture(scope="session")
def g():
    return read_workbook(WB)


@pytest.fixture(scope="session")
def D(g):
    return S.Data(g)


# ============================================================ data integrity
def test_every_spec_has_three_tiers_of_three_lines(g):
    for sp in g["specs"]:
        lines = [l for l in g["lines"] if l["spec_id"] == sp["spec_id"]]
        assert sorted((l["tier"], l["slot"]) for l in lines) == [(t, k) for t in range(3) for k in range(1, 4)], sp["spec_id"]


def test_every_spec_names_all_twelve_research_steps(g):
    rids = [r["rid"] for r in g["research_template"]]
    for sp in g["specs"]:
        mine = [r["rid"] for r in g["research"] if r["spec_id"] == sp["spec_id"]]
        assert sorted(mine) == sorted(rids), sp["spec_id"]


def test_recipes_only_use_known_items(g):
    ids = {i["item_id"] for i in g["items"]}
    for l in g["lines"]:
        assert l["item_id"] in ids
        assert l["bom"], l["line_id"]
        for item, q in l["bom"]:
            assert item in ids, (l["line_id"], item)
            assert q > 0


def test_recipes_have_no_cycles(g):
    makes = {}
    for l in g["lines"]:
        makes.setdefault(l["item_id"], set()).update(i for i, _ in l["bom"])
    def visit(item, stack):
        assert item not in stack, "cycle: " + " -> ".join(stack + [item])
        for sub in makes.get(item, ()):
            visit(sub, stack + [item])
    for item in makes:
        visit(item, [])


def test_component_producers_match_lines(g):
    lines = {(l["spec_id"], l["tier"], l["item_id"]) for l in g["lines"]}
    for it in g["items"]:
        if it["kind"] == "component" and it["producer_spec"]:
            assert (it["producer_spec"], it["producer_tier"], it["item_id"]) in lines, it["item_id"]


def test_arm64_must_be_outsourced_in_this_version(g):
    assert not any(l["item_id"] == "c_arm64" for l in g["lines"])
    arm = next(i for i in g["items"] if i["item_id"] == "c_arm64")
    assert arm["buy"] >= 2 * arm["sell"], "specialised parts carry a steep outsourcing premium"


def test_outsourcing_costs_more_than_making(g):
    for it in g["items"]:
        if it["kind"] != "material":
            assert it["buy"] > it["sell"] > 0, it["item_id"]


def test_materials_are_outsourced_only(g):
    made = {l["item_id"] for l in g["lines"]}
    for it in g["items"]:
        if it["kind"] == "material":
            assert it["item_id"] not in made
            assert it["family"], "materials name the future expansion that will make them"


def test_every_line_makes_money_with_outsourced_parts(g):
    sell = {i["item_id"]: i["sell"] for i in g["items"]}
    for l in g["lines"]:
        assert l["baseline_profit"] > 0.15 * sell[l["item_id"]], l["line_id"]


def test_research_prerequisites_and_gates(g):
    rt = {r["rid"]: r for r in g["research_template"]}
    slots = {s["slot_id"] for s in g["slots"]}
    for r in rt.values():
        if r["prerequisite"]:
            assert r["prerequisite"] in rt and rt[r["prerequisite"]]["tier"] <= r["tier"]
        if r["gates"]:
            assert r["gates"] in slots
    for s in g["slots"]:
        if s["research_required"]:
            assert rt[s["research_required"]]["gates"] == s["slot_id"]


def test_puzzle_types_are_known(g):
    for r in g["research"]:
        assert r["puzzle"] in ("routing", "etch", "thermal_diffusion", "thermal_oxidation"), r
        if r["puzzle"] == "thermal_oxidation":
            assert r["variant"] in ("dry", "wet")
        if r["puzzle"] == "thermal_diffusion":
            assert r["variant"] in ("phosphorus", "boron")


def test_memory_follows_the_shed_fab_process(g):
    names = [r["name"] for r in g["research"] if r["spec_id"] == "memory"]
    for step in ("cleaving", "oxidation", "lithography", "phosphorus", "HF", "sputtering"):
        assert any(step.lower() in n.lower() for n in names), step
    cells = next(l for l in g["lines"] if l["item_id"] == "r_cells")
    assert "5×4" in next(i["name"] for i in g["items"] if i["item_id"] == "r_cells")
    assert "2 ms" in cells["note"]


# ============================================================ physics behind the furnace puzzle
def oxide_um(P, wet, temp_c, hours):
    k = float(P["boltzmann_ev"]); T = temp_c + 273.15
    v = "wet" if wet else "dry"
    B = float(P[f"ox_{v}_C1"]) * math.exp(-float(P[f"ox_{v}_E1"]) / (k * T))
    BA = float(P[f"ox_{v}_C2"]) / float(P["orientation_100_factor"]) * math.exp(-float(P[f"ox_{v}_E2"]) / (k * T))
    A = B / BA
    return (-A + math.sqrt(A * A + 4 * B * hours)) / 2


def diffusion_um(P, dopant, temp_c, minutes):
    k = float(P["boltzmann_ev"]); T = temp_c + 273.15
    D = float(P[f"diff_{dopant}_D0"]) * math.exp(-float(P[f"diff_{dopant}_Ea"]) / (k * T))
    return 2 * math.sqrt(D * minutes * 60) * 1e4


def test_gate_oxide_matches_the_video(g):
    # Dr. Semiconductor grew ~200 Å (20 nm) of gate oxide at 950 °C
    x = oxide_um(g["physics"], False, 950, 1.0) * 1000
    assert 15 < x < 30, x


def test_wet_field_oxide_is_hundreds_of_nm(g):
    # Zeloof: field oxide 500–800 nm
    x = oxide_um(g["physics"], True, 1100, 1.0) * 1000
    assert 450 < x < 900, x


def test_phosphorus_diffusion_depth_is_sub_micron(g):
    x = diffusion_um(g["physics"], "phosphorus", 1100, 30)
    assert 0.2 < x < 1.0, x


# ============================================================ economy rules
def make_group(D, specs):
    G = S.Group(D, specs[0], 1)
    for sp in specs[1:]:
        G.companies.append(S.Company(D, len(G.companies) + 1, sp, float(D.f["kappa_first"]), 0.0))
    return G


def test_unit_profit_without_own_supply_is_baseline(D):
    G = make_group(D, ["audio"])
    for ln in D.lines.values():
        assert G.unit_profit(ln, {}) == pytest.approx(float(ln["baseline_profit"]), rel=1e-9)


def test_own_supply_replaces_buy_price_with_sell_price(D):
    G = make_group(D, ["compute"])
    ln = D.lines[("compute", 2, 3)]
    full = G.unit_profit(ln, {i: 1.0 for i, _ in ln["bom"]})
    none = G.unit_profit(ln, {})
    expected = sum((float(D.items[i]["buy"]) - float(D.items[i]["sell"])) * float(q) for i, q in ln["bom"])
    assert full - none == pytest.approx(expected, rel=1e-9)
    half = G.unit_profit(ln, {i: 0.5 for i, _ in ln["bom"]})
    assert half == pytest.approx((full + none) / 2, rel=1e-9)


def test_share_is_supply_over_demand_capped_at_one(D):
    G = make_group(D, ["compute", "memory"])
    comp, mem = G.companies
    comp.open_facility(1); comp.open_facility(2)
    mem.open_facility(1); mem.open_facility(2)
    for co in (comp, mem):
        for F in co.fac.values():
            F["lv"] = [40, 40, 40]; F["mgr"] = [True] * 3; F["qa"] = F["ship"] = 200; F["qa_mgr"] = F["ship_mgr"] = True
    S_, Dm = G.supply_demand(True)
    sh = G.shares(True)
    assert sh["c_dram"] == pytest.approx(min(1.0, S_["c_dram"] / Dm["c_dram"]))
    assert "c_arm64" not in sh
    assert G.income(comp, True) > sum(u * float(ln["baseline_profit"]) for ln, u in comp.line_units(True))


def test_qa_bottleneck_limits_every_line(D):
    G = make_group(D, ["audio"])
    co = G.companies[0]
    F = co.fac[0]
    F["lv"] = [50, 50, 50]; F["qa"] = 1; F["ship"] = 300
    flow, f, vals = co.flow(0, True)
    assert flow == pytest.approx(co.qa_cap(0) * 0.7)
    assert f == pytest.approx(flow / sum(vals))


def test_unmanaged_stations_stop_offline(D):
    G = make_group(D, ["audio"])
    co = G.companies[0]
    assert G.income(co, False) == 0
    co.fac[0]["mgr"][0] = co.fac[0]["qa_mgr"] = co.fac[0]["ship_mgr"] = True
    assert G.income(co, False) > 0


def test_founding_costs_rise_and_are_group_funded(D):
    F = D.f
    costs = [S.found_cost(F, n) for n in range(2, 8)]
    assert costs[0] == F["found_base"] and costs[1] == pytest.approx(F["found_base"] * F["found_growth"])
    assert all(b > a for a, b in zip(costs, costs[1:]))
    G = make_group(D, ["audio"])
    G.companies.append(S.Company(D, 2, "pcb", float(F["kappa_first"]), 0.0))
    G.companies[0].cash, G.companies[1].cash = 3 * costs[1], costs[1]
    new = G.found("memory")
    assert new is not None and new.spec == "memory" and new.kappa == F["kappa_first"]
    assert new.cash == pytest.approx(costs[1] * F["capital_share"])
    assert G.companies[0].cash == pytest.approx(3 * costs[1] - 0.75 * costs[1])
    assert G.companies[1].cash == pytest.approx(costs[1] - 0.25 * costs[1])
    assert G.found("memory") is None, "one company per specialization"


def test_hiring_research_costs_more(g):
    sim = S.Sim(g, "audio")
    co = sim.G.companies[0]
    co.cash = 1e9
    sim.online = False   # offline -> always hires
    cost = float(sim.D.rt["R1"]["cost"]) * co.kappa
    co.cash -= cost
    before = co.cash
    sim.apply(co, ("research", "R1", None, cost))
    assert co.research_active[1] == "hired"
    assert before - co.cash == pytest.approx(cost * (float(g["const"]["hire_cost_mult"]) - 1))


# ============================================================ pacing (slow: plays 12 days)
@pytest.mark.parametrize("start", ["audio", "compute", "memory"])
def test_pacing(g, start):
    sim, res = S.run(g, start, days=12)
    failing = [r[0] for r in res if not r[6]]
    assert len(failing) <= 1, failing
    marks = dict(sim.marks)
    assert marks["found_2"] < marks["found_3"] < marks["found_4"]
