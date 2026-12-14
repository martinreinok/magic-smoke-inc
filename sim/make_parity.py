#!/usr/bin/env python3
"""Write game/tests/parity_expected.json: group states taken from simulator runs, with the incomes,
supply shares and prices the Python model computes for them. The Godot tests load each state and
must reproduce every number.

Usage:  python sim/make_parity.py [game data .json/.xlsx]
"""
import json, os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import simulate as S

ROOT = os.path.dirname(HERE)
src = sys.argv[1] if len(sys.argv) > 1 else os.path.join(ROOT, "data", "game_data.json")
g = S.load(src)
CASES = [("audio", 0.02), ("audio", 1.0), ("memory", 3.0), ("compute", 4.0), ("semis", 7.0), ("drones", 9.0), ("pcb", 12.0)]


def state(G):
    out = []
    for c in G.companies:
        out.append({"cid": c.cid, "spec": c.spec, "kappa": c.kappa, "cash": c.cash, "earned": c.earned,
                    "fac": {str(t): {"lv": F["lv"], "mgr": F["mgr"], "qa": F["qa"], "ship": F["ship"],
                                     "qa_mgr": F["qa_mgr"], "ship_mgr": F["ship_mgr"]} for t, F in c.fac.items()},
                    "research_done": sorted(c.research_done), "research_active": {}, "named": sorted(c.named)})
    return out


def expect(sim):
    G, D = sim.G, sim.D
    G.invalidate()
    per = []
    for c in G.companies:
        k = c.kappa
        t_last = max(c.fac)
        F = c.fac[t_last]
        T = D.tiers[t_last]
        lv = F["lv"][0]
        g_up = float(T["upgrade_growth"])
        first = float(D.slots[(t_last, 1)]["upgrade_base_cost"]) * k * g_up ** (lv - 1)
        qfirst = float(T["qa_upgrade_cost"]) * k * float(T["qa_cost_growth"]) ** (F["qa"] - 1)
        nt = len(c.fac)
        fac_price = None
        if nt in D.tiers:
            T2 = D.tiers[nt]
            fac_price = (float(T2["unlock_cost"]) + 2 * float(T2["logistics_manager_cost"]) + float(D.slots[(nt, 1)]["manager_cost"])) * k
        per.append({
            "income_online": G.income(c, True), "income_offline": G.income(c, False),
            "baseline_online": c.baseline_income(True), "offline_cap": c.offline_cap(),
            "flows": {str(t): c.flow(t, True)[0] for t in c.fac},
            "probe_tier": t_last,
            "upgrade_1": first, "upgrade_10": first * (g_up ** 10 - 1) / (g_up - 1),
            "qa_1": qfirst, "facility_price": fac_price,
            "research_R1_puzzle": float(D.rt["R1"]["cost"]) * k,
            "research_R1_hired": float(D.rt["R1"]["cost"]) * k * float(D.c["hire_cost_mult"]),
        })
    sh = G.shares(True)
    return {"companies": per, "group_online": G.group_income(True), "group_offline": G.group_income(False),
            "shares_online": sh, "shares_offline": G.shares(False),
            "found_costs": [S.found_cost(D.f, n) for n in range(2, 8)]}


cases = []
for spec, days in CASES:
    sim = S.Sim(g, spec)
    sim.sessions = [x for x in sim.sessions if x[0] < days * S.DAY]
    sim.go()
    cases.append({"name": f"{spec} after {days:g} days ({len(sim.G.companies)} companies)", "companies": state(sim.G), "expected": expect(sim)})
    print(cases[-1]["name"])

# furnace physics reference values (same formulas as sim/tests/test_v2.py)
import math
P = g["physics"]
def oxide_um(variant, temp_c, minutes):
    k = float(P["boltzmann_ev"]); T = temp_c + 273.15
    B = float(P[f"ox_{variant}_C1"]) * math.exp(-float(P[f"ox_{variant}_E1"]) / (k * T))
    BA = float(P[f"ox_{variant}_C2"]) / float(P["orientation_100_factor"]) * math.exp(-float(P[f"ox_{variant}_E2"]) / (k * T))
    A = B / BA
    return (-A + math.sqrt(A * A + 4 * B * minutes / 60)) / 2
def diffusion_um(dopant, temp_c, minutes):
    k = float(P["boltzmann_ev"]); T = temp_c + 273.15
    D = float(P[f"diff_{dopant}_D0"]) * math.exp(-float(P[f"diff_{dopant}_Ea"]) / (k * T))
    return 2 * math.sqrt(D * minutes * 60) * 1e4
phys = []
for temp in (800, 950, 1000, 1100, 1200):
    for mins in (10, 60, 240):
        phys.append({"temp": temp, "minutes": mins, "dry": oxide_um("dry", temp, mins), "wet": oxide_um("wet", temp, mins),
                     "phosphorus": diffusion_um("phosphorus", temp, mins), "boron": diffusion_um("boron", temp, mins)})

out = os.path.join(ROOT, "game", "tests", "parity_expected.json")
json.dump({"cases": cases, "physics": phys}, open(out, "w"), indent=1)
print("wrote", out)
