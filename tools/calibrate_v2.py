"""Sequential price-in-time calibration of the v2 economy template (one company, no founding)."""
import json, math, sys
sys.path.insert(0, "sim")
import build_data_v2 as B
import simulate as S

SCHED = [("R1", 0.03), ("T0-L2", 0.10), ("R2", 0.12), ("T0-L3", 0.25), ("R3", 0.30), ("R4", 0.45), ("T1", 0.72),
         ("R5", 0.80), ("M2", 0.85), ("T1-L2", 2.55), ("R6", 2.65), ("T1-L3", 4.80), ("M1", 13.6), ("R7", 18.6),
         ("R8", 26.6), ("T2", 37.6), ("R9", 38.0), ("T2-L2", 47.6), ("R10", 50.6), ("M3", 52.8), ("T2-L3", 62.0),
         ("R11", 66.6), ("R12", 86.0)]
HUGE = 1e250


def key(item):
    if item.startswith("T") and "-" in item: return "unlock_" + item
    if item in ("T1", "T2"): return "unlock_" + item
    return "cost_" + item


def bought_at(P, item, tstar, start="audio"):
    B.P = dict(P, max_days=int((tstar + 12) // 24) + 1)
    g = B.build()
    sim = S.Sim(g, start)
    sim.found_enabled = False
    sim.go()
    for x in sim.log:
        if x["company"] != 1:
            continue
        k, tg = x["kind"], str(x["target"])
        if (k == "unlock_line" and tg == item) or (k == "unlock_facility" and tg == item) or (k in ("research", "named") and tg == item):
            return x["t"] / 3600
    return None


def calibrate(P, first=None, start_price=1.0):
    order = SCHED if first is None else SCHED[[i for i, _ in SCHED].index(first):]
    for item, _ in order:
        P[key(item)] = HUGE
    for item, tstar in order:
        lo, hi = math.log10(start_price), 250.0
        best, ta = None, None
        for step in range(24):
            mid = (lo + hi) / 2
            P[key(item)] = 10 ** mid
            ta = bought_at(P, item, tstar)
            if ta is not None and abs(ta - tstar) <= max(0.02, 0.06 * tstar):
                best = mid; break
            if ta is None or ta > tstar: hi = mid
            else: lo = mid
            best = mid
        P[key(item)] = float(f"{10 ** best:.3g}")
        start_price = 10 ** best / 1e3
        print(f"{item:6s} target {tstar:7.2f} h  got {'never' if ta is None else f'{ta:7.2f} h'}  price {P[key(item)]:.3g}", flush=True)
        json.dump(P, open("params_v2.json", "w"), indent=1)
    return P


if __name__ == "__main__":
    P = json.load(open(sys.argv[1])) if len(sys.argv) > 1 else {}
    first = sys.argv[2] if len(sys.argv) > 2 else None
    sp = float(sys.argv[3]) if len(sys.argv) > 3 else 1.0
    calibrate(P, first, sp)
