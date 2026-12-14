import json, sys
sys.path.insert(0, "sim")
import build_data_v2 as B, simulate as S
P = json.load(open(sys.argv[1])); P.update(json.loads(sys.argv[2]) if len(sys.argv) > 2 else {})
B.P = P; g = B.build()
spec = sys.argv[3] if len(sys.argv) > 3 else "audio"
sim, res = S.run(g, spec, days=int(P.get("max_days", 12)))
for r in res: print(f"{r[0]:14s} {r[2]:>8g}-{r[3]:<8g} {r[4]:5s} got {('-' if r[5] is None else f'{r[5]:.3g}'):>9s} {'OK' if r[6] else ''}")
print({k: round(v/3600,1) for k, v in sim.marks}); print([(c.spec, len(c.fac)) for c in sim.G.companies])
