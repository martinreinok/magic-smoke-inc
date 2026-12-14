#!/usr/bin/env python3
"""Magic Smoke Inc. — economy simulator v2 (groups of companies with supply chains).

Reads the game data (MagicSmoke_GameData.xlsx or an exported game_data.json), plays it with a bot on
the Player_Profile schedule, and reports pacing against Pacing_Targets.

Model:
  * Each company has its own cash. Facilities (tiers) work like Idle Miner mines: lines produce,
    QA moves goods, Shipping sells. A facility's flow = min(production, QA, shipping) in "baseline
    value" (€/s of profit with every part outsourced); each line's units are scaled by that flow.
  * A unit's real profit = sell − conversion − bill of materials. A part costs its outsourcing (buy)
    price unless your own companies make it: then the in-house share s = min(1, supply/demand) is
    charged at the wholesale (sell) price. Supply and demand are summed over the whole group.
  * New companies are founded from any company's cash; cost grows steeply with the company count.

Usage: python sim/simulate.py [game data .xlsx/.json] [--out sim_output] [--start SPEC]
"""
import argparse, csv, json, math, os, random, statistics, sys
from collections import defaultdict

DAY = 86400.0
HERE = os.path.dirname(os.path.abspath(__file__))


def as_bool(v):
    return str(v).strip().upper() in ("TRUE", "1", "YES")


def load(path):
    if path.endswith(".json"):
        return json.load(open(path, encoding="utf-8"))
    sys.path.insert(0, HERE)
    from gamedata import read_workbook
    return read_workbook(path)


# ============================================================================ data access
class Data:
    def __init__(self, g):
        self.g = g
        self.c = g["const"]
        self.f = g["founding"]
        self.tiers = {int(t["tier"]): t for t in g["tiers"]}
        self.slots = {(int(s["tier"]), int(s["slot"])): s for s in g["slots"]}
        self.rt = {r["rid"]: r for r in g["research_template"]}
        self.mgr = {m["manager_id"]: m for m in g["managers"]}
        self.items = {i["item_id"]: i for i in g["items"]}
        self.lines = {(l["spec_id"], int(l["tier"]), int(l["slot"])): l for l in g["lines"]}
        self.specs = [s["spec_id"] for s in g["specs"]]
        self.n_slots = {t: sum(1 for (tt, k) in self.slots if tt == t) for t in self.tiers}
        mm = float(self.c["milestone_mult"])
        ms = sorted(int(x) for x in g["milestones"])
        self.ms_table = [mm ** sum(1 for m in ms if lv >= m) for lv in range(5001)]
        self.milestones = ms
        # which items any line can make
        self.producible = {l["item_id"] for l in g["lines"]}

    def ms(self, lv):
        return self.ms_table[min(lv, 5000)]


def found_cost(F, n):
    """Cost of founding company number n (n >= 2): found_base for the 2nd, ×found_growth for the 3rd,
    then ×found_growth_late for each one after that."""
    if n <= 2:
        return float(F["found_base"])
    return float(F["found_base"]) * float(F["found_growth"]) * float(F.get("found_growth_late", F["found_growth"])) ** (n - 3)


# ============================================================================ company
class Company:
    def __init__(self, D, cid, spec, kappa, cash):
        self.D, self.cid, self.spec, self.kappa = D, cid, spec, kappa
        self.cash, self.earned = cash, 0.0
        self.fac = {}
        self.research_done, self.research_active, self.named = set(), None, set()
        self._fx = {}
        self.open_facility(0)

    def open_facility(self, t):
        n = self.D.n_slots[t]
        self.fac[t] = dict(lv=[1] + [0] * (n - 1), mgr=[False] * n, qa=1, ship=1, qa_mgr=False, ship_mgr=False)

    # ---- multipliers
    def effects(self, kind, target):
        key = (kind, target, len(self.research_done), len(self.named))
        if key in self._fx and not getattr(self, "_nocache", False):
            return self._fx[key]
        m = 1.0
        for rid in self.research_done:
            r = self.D.rt[rid]
            if r["effect_type"] == kind and r["effect_target"] in (target, "ALL"):
                m *= float(r["effect_value"])
        for mid in self.named:
            x = self.D.mgr[mid]
            if x["effect_type"] == kind and x["effect_target"] in (target, "ALL"):
                m *= float(x["effect_value"])
        if not getattr(self, "_nocache", False):
            self._fx[key] = m
        return m

    def offline_cap(self):
        h = float(self.D.c["offline_cap_base"])
        for rid in self.research_done:
            r = self.D.rt[rid]
            if r["effect_type"] == "offline_cap_add":
                h += float(r["effect_value"])
        return h

    def gmult(self):
        return self.effects("global_mult", "ALL")

    # ---- rates (baseline value, €/s)
    def line_value(self, t, k, lv=None):
        L = self.fac[t]["lv"][k - 1] if lv is None else lv
        if L <= 0:
            return 0.0
        return float(self.D.slots[(t, k)]["value_base"]) * self.kappa * L * self.D.ms(L) * self.effects("site_mult", "T%d" % t) * self.gmult()

    def qa_cap(self, t):
        T, F = self.D.tiers[t], self.fac[t]
        return float(T["qa_base_cap"]) * self.kappa * float(T["qa_cap_growth"]) ** (F["qa"] - 1) * self.effects("qa_mult", "T%d" % t) \
            * self.effects("site_mult", "T%d" % t) * self.gmult()

    def ship_cap(self, t):
        T, F = self.D.tiers[t], self.fac[t]
        return float(T["ship_base_cap"]) * self.kappa * float(T["ship_cap_growth"]) ** (F["ship"] - 1) * self.effects("ship_mult", "T%d" % t) \
            * self.effects("site_mult", "T%d" % t) * self.gmult()

    def share(self, managed, online):
        return 1.0 if managed else (float(self.D.c["manual_efficiency"]) if online else 0.0)

    def flow(self, t, online, soft=False):
        F = self.fac[t]
        vals = [self.line_value(t, k) * self.share(F["mgr"][k - 1], online) for k in range(1, len(F["lv"]) + 1)]
        prod = sum(vals)
        qa = self.qa_cap(t) * self.share(F["qa_mgr"], online)
        sh = self.ship_cap(t) * self.share(F["ship_mgr"], online)
        if soft:
            kk = 6.0
            v3 = [max(x, 1e-300) for x in (prod, qa, sh)]
            m = min(v3)
            flow = m * sum((x / m) ** -kk for x in v3) ** (-1 / kk)
        else:
            flow = min(prod, qa, sh)
        f = flow / prod if prod > 0 else 0.0
        return flow, f, vals

    def baseline_income(self, online, soft=False):
        return sum(self.flow(t, online, soft)[0] for t in self.fac)

    def line_units(self, online):
        """[(line, effective units/s)] for this company."""
        out = []
        for t in self.fac:
            _, f, vals = self.flow(t, online)
            for k, v in enumerate(vals, 1):
                if v > 0:
                    ln = self.D.lines[(self.spec, t, k)]
                    out.append((ln, v * f / float(ln["baseline_profit"])))
        return out


# ============================================================================ group
class Group:
    def __init__(self, D, start_spec, seed):
        self.D = D
        self.rng = random.Random(seed)
        F = D.f
        k1 = float(F["kappa_first"])
        self.companies = [Company(D, 1, start_spec, k1, float(D.c["start_cash_rel"]) * k1)]
        self._shares = {}

    # ---- supply chain
    def supply_demand(self, online):
        S, Dm = defaultdict(float), defaultdict(float)
        for co in self.companies:
            for ln, u in co.line_units(online):
                S[ln["item_id"]] += u
                for item, q in ln["bom"]:
                    Dm[item] += u * float(q)
        return S, Dm

    def shares(self, online):
        key = online
        if key in self._shares:
            return self._shares[key]
        S, Dm = self.supply_demand(online)
        sh = {i: min(1.0, S[i] / Dm[i]) for i in Dm if Dm[i] > 0 and S.get(i, 0) > 0}
        self._shares[key] = sh
        return sh

    def invalidate(self):
        self._shares = {}

    def part_cost(self, item, sh):
        it = self.D.items[item]
        s = sh.get(item, 0.0)
        return s * float(it["sell"]) + (1 - s) * float(it["buy"])

    def unit_profit(self, ln, sh):
        it = self.D.items[ln["item_id"]]
        return float(it["sell"]) - float(ln["conversion"]) - sum(self.part_cost(i, sh) * float(q) for i, q in ln["bom"])

    def income(self, co, online):
        sh = self.shares(online)
        return sum(u * self.unit_profit(ln, sh) for ln, u in co.line_units(online))

    def group_income(self, online):
        return sum(self.income(co, online) for co in self.companies)

    # ---- founding
    def next_found_cost(self):
        return found_cost(self.D.f, len(self.companies) + 1)

    def total_cash(self):
        return sum(c.cash for c in self.companies)

    def found(self, spec, payer=None):
        """Found a new company, funded by the whole group in proportion to each company's cash."""
        cost = self.next_found_cost()
        total = self.total_cash()
        if spec in [c.spec for c in self.companies] or total < cost or len(self.companies) >= int(self.D.f["max_companies"]):
            return None
        for c in self.companies:
            c.cash -= cost * (c.cash / total)
        # every company runs at the same base scale; part of the founding money arrives as working capital,
        # so a well-funded company races through its first tiers
        co = Company(self.D, len(self.companies) + 1, spec, float(self.D.f["kappa_first"]), cost * float(self.D.f["capital_share"]))
        self.companies.append(co)
        self.invalidate()
        return co

    def best_spec_to_found(self):
        """Bot heuristic: the specialization that would replace the most outsourcing spend."""
        S, Dm = self.supply_demand(True)
        owned = {c.spec for c in self.companies}
        best, best_v = None, -1.0
        for sp in self.D.specs:
            if sp in owned:
                continue
            v = 0.0
            for (s2, t, k), ln in self.D.lines.items():
                if s2 != sp:
                    continue
                it = self.D.items[ln["item_id"]]
                v += Dm.get(ln["item_id"], 0.0) * (float(it["buy"]) - float(it["sell"])) * (1.0, 0.5, 0.25)[t]
            if v > best_v:
                best, best_v = sp, v
        return best


# ============================================================================ bot + time
class Sim:
    def __init__(self, g, start_spec="audio", seed=None):
        self.D = Data(g)
        self.g = g
        seed = int(self.D.c["bot_random_seed"]) if seed is None else seed
        self.G = Group(self.D, start_spec, seed)
        self.rng = random.Random(seed)
        self.t, self.online_time = 0.0, 0.0
        self.log, self.marks, self.series, self.samples = [], [], [], []
        self.online = False
        self.delay = float(self.D.c["decision_delay"])
        self.puzzle_share = float(self.D.c["puzzle_share"])
        self.hire_mult = float(self.D.c["hire_cost_mult"])
        self.found_enabled = True
        self.sessions = self._sessions()

    def _sessions(self):
        days = int(self.D.c["max_sim_days"])
        prof = self.g["profile"]
        d1 = sorted((float(r["start"]), float(r["length"])) for r in prof if r["day_type"] == "Day1")
        daily = sorted((float(r["start"]), float(r["length"])) for r in prof if r["day_type"] != "Day1")
        origin = d1[0][0] * 3600
        out = []
        for day in range(days):
            for st, ln in (d1 if day == 0 else daily):
                s = day * DAY + st * 3600 - origin
                out.append((s, s + ln * 60))
        self.daily_online = sum(ln * 60 for _, ln in daily)
        gaps, prev = [], None
        for st, ln in daily + [(daily[0][0] + 24, daily[0][1])]:
            if prev is not None:
                gaps.append(st * 3600 - prev)
            prev = st * 3600 + ln * 60
        self.daily_gaps = gaps
        return out

    def fractions(self, co):
        cap = co.offline_cap() * 3600
        return self.daily_online / DAY, sum(min(gp, cap) for gp in self.daily_gaps) * float(self.D.c["offline_efficiency"]) / DAY

    def eff(self, co, soft=True):
        fon, foff = self.fractions(co)
        return fon * co.baseline_income(True, soft) + foff * co.baseline_income(False, soft)

    # ---- candidates for one company (prices scale with its kappa)
    def candidates(self, co):
        D, k = self.D, co.kappa
        out = []
        for t, F in co.fac.items():
            T = D.tiers[t]
            for i in range(len(F["lv"])):
                slot = D.slots[(t, i + 1)]
                lv = F["lv"][i]
                if lv > 0:
                    out.append(("upgrade", t, i, float(slot["upgrade_base_cost"]) * k * float(T["upgrade_growth"]) ** (lv - 1)))
                    if not F["mgr"][i]:
                        out.append(("bench_mgr", t, i, float(slot["manager_cost"]) * k))
                elif i == F["lv"].index(0):
                    req = slot.get("research_required") or ""
                    if req and req not in co.research_done:
                        continue
                    p = float(slot["unlock_cost"]) * k + (float(slot["manager_cost"]) * k if F["qa_mgr"] and F["ship_mgr"] else 0)
                    out.append(("unlock_line", t, i, p))
            for w in ("qa", "ship"):
                out.append((w, t, None, float(T[w + "_upgrade_cost"]) * k * float(T[w + "_cost_growth"]) ** (F[w] - 1)))
                if not F[w + "_mgr"]:
                    out.append((w + "_mgr", t, None, float(T["logistics_manager_cost"]) * k))
        nt = len(co.fac)
        if nt in D.tiers:
            T = D.tiers[nt]
            p = (float(T["unlock_cost"]) + 2 * float(T["logistics_manager_cost"]) + float(D.slots[(nt, 1)]["manager_cost"])) * k
            out.append(("unlock_facility", nt, None, p))
        if co.research_active is None:
            for rid, r in D.rt.items():
                if rid in co.research_done or int(r["tier"]) not in co.fac:
                    continue
                if r["prerequisite"] and r["prerequisite"] not in co.research_done:
                    continue
                out.append(("research", rid, None, float(r["cost"]) * k))
        for mid, m in D.mgr.items():
            if mid not in co.named and int(m["tier_required"]) in co.fac:
                out.append(("named", mid, None, float(m["cost"]) * k))
        return out

    def apply(self, co, cand, real=True):
        kind, a, b, cost = cand
        if kind == "upgrade": co.fac[a]["lv"][b] += 1
        elif kind == "bench_mgr": co.fac[a]["mgr"][b] = True
        elif kind == "unlock_line":
            F = co.fac[a]; F["lv"][b] = 1
            if F["qa_mgr"] and F["ship_mgr"]: F["mgr"][b] = True
        elif kind in ("qa", "ship"): co.fac[a][kind] += 1
        elif kind in ("qa_mgr", "ship_mgr"): co.fac[a][kind] = True
        elif kind == "unlock_facility":
            co.open_facility(a); F = co.fac[a]; F["qa_mgr"] = F["ship_mgr"] = True; F["mgr"][0] = True
        elif kind == "research":
            if real:
                r = self.D.rt[a]
                extra = cost * (self.hire_mult - 1.0)   # hiring a researcher costs more than doing it yourself
                if (self.online and self.rng.random() < self.puzzle_share) or co.cash < extra:
                    co.research_active = (a, "puzzle", 30.0)   # a puzzle takes ~30 s of play
                else:
                    co.cash -= extra
                    co.research_active = (a, "hired", float(r["hired_time"]) * 60 / co.effects("research_speed", "ALL"))
            else:
                co.research_done.add(a)
        elif kind == "named": co.named.add(a)

    def gain(self, co, cand, base):
        kind, a, b, _ = cand
        if kind == "unlock_facility":
            self.apply(co, cand, False); new = self.eff(co); del co.fac[a]; return new - base
        if kind in ("research", "named"):
            src = self.D.rt[a] if kind == "research" else self.D.mgr[a]
            et, ev = src["effect_type"], float(src["effect_value"])
            if et == "research_speed":
                return 0.05 * base * math.log2(max(ev, 1.0001))
            co._nocache = True
            (co.research_done if kind == "research" else co.named).add(a)
            new = self.eff(co)
            (co.research_done if kind == "research" else co.named).discard(a)
            co._nocache = False
            return new - base
        F = co.fac[a]
        fon, foff = self.fractions(co)
        before = fon * co.flow(a, True, True)[0] + foff * co.flow(a, False, True)[0]
        snap = (F["lv"][b] if b is not None else None, F["mgr"][b] if b is not None else None, F["qa"], F["ship"], F["qa_mgr"], F["ship_mgr"])
        self.apply(co, cand, False)
        after = fon * co.flow(a, True, True)[0] + foff * co.flow(a, False, True)[0]
        if b is not None:
            F["lv"][b], F["mgr"][b] = snap[0], snap[1]
        F["qa"], F["ship"], F["qa_mgr"], F["ship_mgr"] = snap[2], snap[3], snap[4], snap[5]
        return after - before

    def choose(self, co):
        rate = max(self.eff(co, soft=False), 1e-300)
        base = self.eff(co)
        scored = []
        for c in self.candidates(co):
            dg = self.gain(co, c, base)
            if dg <= 0:
                continue
            wait = max(0.0, c[3] - co.cash) / rate
            scored.append((wait + c[3] / dg, wait, c[3] / dg, c))
        if not scored:
            return None
        best = min(scored, key=lambda z: z[0])
        if best[1] <= 0:
            return best[3]
        fillers = [z for z in scored if z[1] <= 0 and z[2] < best[1]]
        return min(fillers, key=lambda z: z[2])[3] if fillers else best[3]

    # ---- time
    def advance(self, dt, online):
        if dt <= 0:
            return
        for co in self.G.companies:
            inc = self.G.income(co, online) * (1.0 if online else float(self.D.c["offline_efficiency"]))
            co.cash += inc * dt
            co.earned += inc * dt
        self.t += dt
        if online:
            self.online_time += dt
        for co in self.G.companies:
            self._progress(co, dt, online)

    def _progress(self, co, dt, online):
        ra = co.research_active
        if not ra:
            return
        rid, mode, rem = ra
        if mode == "hired" or online:
            rem -= dt
        if rem <= 0:
            co.research_done.add(rid); co.research_active = None; co._fx = {}
            self.G.invalidate()
            self.record(co, "research_done", rid, 0)
        else:
            co.research_active = (rid, mode, rem)

    def record(self, co, kind, target, cost, waited=0.0):
        self.log.append(dict(t=self.t, day=self.t / DAY, company=co.cid, spec=co.spec, kind=kind, target=target, cost=cost,
                             waited=waited, online_time=self.online_time, cash=co.cash,
                             income_online=self.G.income(co, True), baseline_online=co.baseline_income(True)))

    def mark(self, name):
        if name not in [m[0] for m in self.marks]:
            self.marks.append((name, self.t))

    def maybe_found(self):
        if not self.found_enabled:
            return
        cost = self.G.next_found_cost()
        if self.G.total_cash() < cost or len(self.G.companies) >= int(self.D.f["max_companies"]):
            return
        spec = self.G.best_spec_to_found()
        if spec is None:
            return
        co = self.G.found(spec)
        if co:
            self.mark("found_%d" % co.cid)
            self.record(co, "found", spec, cost)

    def next_research_dt(self, online):
        best = math.inf
        for co in self.G.companies:
            if co.research_active and (co.research_active[1] == "hired" or online):
                best = min(best, co.research_active[2])
        return best

    def go(self):
        for s, e in self.sessions:
            gap = s - self.t
            if gap > 0:
                # offline: each company is credited up to its own cap; timers run for the whole gap
                caps = {co.cid: co.offline_cap() * 3600 for co in self.G.companies}
                for co in self.G.companies:
                    inc = self.G.income(co, False) * float(self.D.c["offline_efficiency"])
                    cr = min(gap, caps[co.cid])
                    co.cash += inc * cr
                    co.earned += inc * cr
                for co in self.G.companies:
                    self._progress(co, gap, False)
                self.t = s
            self.online = True
            self._sample()
            while self.t < e:
                self.maybe_found()
                picks = []
                for co in self.G.companies:
                    c = self.choose(co)
                    if c:
                        rate = max(self.G.income(co, True), co.baseline_income(True), 1e-300)
                        picks.append((max(0.0, c[3] - co.cash) / rate, co, c))
                if not picks:
                    self.advance(min(e - self.t, self.next_research_dt(True)), True)
                    continue
                wait, co, c = min(picks, key=lambda z: z[0])
                if wait > 0:
                    step = min(wait, e - self.t, self.next_research_dt(True))
                    self.advance(step + 1e-6, True)
                    if co.cash < c[3]:
                        continue
                co.cash -= c[3]
                self.apply(co, c)
                co._fx = {}
                self.G.invalidate()
                tgt = "T%d" % c[1] if c[0] in ("unlock_facility",) else (c[1] if c[2] is None else "T%d-L%d" % (c[1], c[2] + 1))
                self.record(co, c[0], tgt, c[3], waited=wait)
                if c[0] == "unlock_facility" and co.cid == 1:
                    self.mark("tier%d" % c[1])
                self.advance(self.delay, True)
            self.online = False
            self._sample()

    def _sample(self):
        per_fac = {}
        co = self.G.companies[0]
        for t in co.fac:
            per_fac[t] = co.flow(t, False)[0]
        self.samples.append((self.t, per_fac))
        self.series.append((self.t, self.G.group_income(True), sum(c.baseline_income(True) for c in self.G.companies),
                            len(self.G.companies)))


# ============================================================================ analysis
PHASES = {"gap_0_10m": (0, 600), "gap_10_60m": (600, 3600), "gap_d1_2": (3600, 2 * DAY), "gap_d3_7": (2 * DAY, 7 * DAY)}


def secs_per_10pct(log, lo, hi):
    xs = [x for x in log if lo <= x["t"] < hi and x["kind"] not in ("research_done", "found") and x["company"] == 1]
    if len(xs) < 2:
        return None
    i0, i1 = max(xs[0]["baseline_online"], 1e-300), xs[-1]["baseline_online"]
    steps = math.log(max(i1, 1e-300) / i0) / math.log(1.1)
    dt = xs[-1]["online_time"] - xs[0]["online_time"]
    return dt / steps if steps > 0 else None


def facility_share(sim, t, hours, newest):
    m = dict(sim.marks).get("tier%d" % t)
    if m is None:
        return None
    sample = next((x for x in sim.samples if x[0] >= m + hours * 3600), None)
    if sample is None:
        return None
    inc = sample[1]
    total = sum(inc.values()) or 1e-300
    return inc.get(t, 0) / total if newest else sum(v for k, v in inc.items() if k < t) / total


def supply_stats(sim, at_t):
    """Value-weighted share of producible parts made in-house, and profit uplift vs all-outsourced."""
    G = sim.G
    S, Dm = G.supply_demand(True)
    num = den = 0.0
    for i, d in Dm.items():
        if i not in sim.D.producible:
            continue
        b = float(sim.D.items[i]["buy"])
        den += d * b
        num += min(S.get(i, 0.0), d) * b
    base = sum(c.baseline_income(True) for c in G.companies)
    return (num / den if den else 0.0), (G.group_income(True) / base if base else 1.0)


def analyse(sim):
    marks = dict(sim.marks)
    c1 = [x for x in sim.log if x["company"] == 1]
    bigs = [x["t"] for x in c1 if x["kind"] in ("unlock_line", "unlock_facility", "research_done", "named")]
    def mean_gap(lo, hi):
        n = sum(lo <= t < hi for t in bigs)
        return (hi - lo) / 3600 / n if n else None
    res = []
    for tg in sim.g["targets"]:
        cid, lo, hi, typ = tg["check_id"], float(tg["min"]), float(tg["max"]), tg["type"]
        if typ == "milestone":
            v = marks.get(cid); v = None if v is None else v / 3600
        elif typ == "gap_small":
            v = secs_per_10pct(c1, *PHASES[cid])
        elif typ == "gap_big":
            v = mean_gap(0, 2 * DAY) if cid == "big_d1_2" else mean_gap(2 * DAY, 7 * DAY)
        elif typ == "share_new":
            v = facility_share(sim, int(cid[-1]), 3, True)
        elif typ == "share_old":
            v = facility_share(sim, int(cid[-1]), 24, False)
        elif typ == "supply":
            v = sim.final_supply[0]
        elif typ == "uplift":
            v = sim.final_supply[1]
        else:
            v = None
        res.append((cid, tg["description"], lo, hi, tg["unit"], v, v is not None and lo <= v <= hi))
    return res


def run(g, start_spec="audio", days=None):
    if days:
        g = dict(g); g["const"] = dict(g["const"]); g["const"]["max_sim_days"] = days
    sim = Sim(g, start_spec)
    sim.go()
    sim.final_supply = supply_stats(sim, sim.t)
    return sim, analyse(sim)


def fmt_time(h):
    if h is None: return "not reached"
    if h < 1: return f"{h * 60:.0f} min"
    if h < 48: return f"{h:.1f} h"
    return f"{h / 24:.1f} days"


def report(sim, res, outdir, title):
    os.makedirs(outdir, exist_ok=True)
    with open(os.path.join(outdir, "purchases.csv"), "w", newline="") as f:
        w = csv.DictWriter(f, fieldnames=list(sim.log[0].keys()))
        w.writeheader()
        for x in sim.log:
            w.writerow({k: (f"{v:.6g}" if isinstance(v, float) else v) for k, v in x.items()})
    try:
        import matplotlib
        matplotlib.use("Agg")
        import matplotlib.pyplot as plt
        fig, ax = plt.subplots(figsize=(11, 5))
        ts = [s[0] / DAY for s in sim.series]
        ax.semilogy(ts, [max(s[1], 1e-3) for s in sim.series], lw=1.5, label="Group income with own supply (€/s)")
        ax.semilogy(ts, [max(s[2], 1e-3) for s in sim.series], lw=1.0, ls="--", label="Same group, every part outsourced (€/s)")
        for n, t in sim.marks:
            ax.axvline(t / DAY, color="gray", ls=":", lw=0.9)
            ax.text(t / DAY, 0.02, n.replace("found_", "company ").replace("tier", "facility "), rotation=90, fontsize=7,
                    transform=ax.get_xaxis_transform(), va="bottom", ha="right")
        ax.set_xlabel("Days since first launch"); ax.set_ylabel("€ per second (log)")
        ax.set_title(title); ax.legend(loc="upper left"); ax.grid(alpha=.3)
        fig.tight_layout(); fig.savefig(os.path.join(outdir, "income_over_time.png"), dpi=130); plt.close(fig)
    except ImportError:
        pass
    L = [f"# Economy simulation report — {title}", "", "## Pacing checks", "", "| Check | Target | Simulated | Pass |", "| --- | --- | --- | --- |"]
    for cid, desc, lo, hi, unit, v, ok in res:
        if unit == "h": tg, val = f"{fmt_time(lo)} – {fmt_time(hi)}", fmt_time(v)
        elif unit == "share": tg, val = f"{lo:.0%} – {hi:.0%}", "n/a" if v is None else f"{v:.1%}"
        elif unit == "x": tg, val = f"×{lo:g} – ×{hi:g}", "n/a" if v is None else f"×{v:.2f}"
        else: tg, val = f"{lo:g}–{hi:g} {unit}", "n/a" if v is None else f"{v:.0f} {unit}"
        L.append(f"| {desc} | {tg} | {val} | {'yes' if ok else '**no**'} |")
    L += ["", f"**{sum(r[6] for r in res)} of {len(res)} checks pass.**", "", "## Companies founded", "",
          "| # | Specialization | Founded | Facilities | Income now (€/s) |", "| --- | --- | --- | --- | --- |"]
    marks = dict(sim.marks)
    for co in sim.G.companies:
        when = "start" if co.cid == 1 else fmt_time(marks.get("found_%d" % co.cid, 0) / 3600)
        L.append(f"| {co.cid} | {co.spec} | {when} | {len(co.fac)} | {sim.G.income(co, True):.3g} |")
    L += ["", f"In-house share of producible parts: {sim.final_supply[0]:.1%}. Profit uplift from own supply: ×{sim.final_supply[1]:.2f}.", ""]
    open(os.path.join(outdir, "report.md"), "w", encoding="utf-8").write("\n".join(L) + "\n")
    return "\n".join(L)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("data", nargs="?", default=os.path.join(HERE, "..", "MagicSmoke_GameData.xlsx"))
    ap.add_argument("--out", default=os.path.join(HERE, "..", "sim_output"))
    ap.add_argument("--start", default="audio", help="specialization of the first company")
    ap.add_argument("--all", action="store_true", help="simulate every starting specialization")
    a = ap.parse_args()
    g = load(a.data)
    starts = [s["spec_id"] for s in g["specs"]] if a.all else [a.start]
    summary = []
    for sp in starts:
        sim, res = run(g, sp)
        out = a.out if len(starts) == 1 else os.path.join(a.out, sp)
        txt = report(sim, res, out, f"start as {sp}")
        summary.append((sp, sum(r[6] for r in res), len(res)))
        if len(starts) == 1:
            print(txt)
    if len(starts) > 1:
        for sp, ok, n in summary:
            print(f"{sp:10s} {ok}/{n} checks pass")


if __name__ == "__main__":
    main()
