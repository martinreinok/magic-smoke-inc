import json, sys, math
sys.path.insert(0, "sim")
import build_data_v2 as B, simulate as S
P = json.load(open("params_v2.json"))
def marks(P, days):
    B.P = dict(P, max_days=days); g = B.build()
    sim, _ = S.run(g, "audio", days=days)
    return {k: v / 3600 for k, v in sim.marks}
def bis(key, mark, target, lo, hi, days):
    for _ in range(18):
        mid = (lo + hi) / 2; P[key] = 10 ** mid
        m = marks(P, days).get(mark)
        print(f"  {key}=1e{mid:.2f} -> {mark}={m}", flush=True)
        if m is not None and abs(m - target) < 0.08 * target: break
        if m is None or m > target: hi = mid
        else: lo = mid
    P[key] = float(f"{10 ** mid:.3g}")
bis("found_base", "found_2", 48, 13, 25, 4)
bis("found_growth", "found_3", 100, 0.5, 6, 6)
json.dump(P, open("params_v2.json", "w"), indent=1)
print(json.dumps({k: P[k] for k in ("found_base", "found_growth")}))
