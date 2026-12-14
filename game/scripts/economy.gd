extends Node
## The whole game economy: a group of companies with supply chains. Same model as sim/simulate.py,
## so the balance the simulator checks is the balance the player gets.
##
##   * Each company has its own cash. A facility's flow = min(lines, QA, Shipping) in "baseline value"
##     (€/s with every part bought from outside). Each line's units/s = its share of that flow ÷ the
##     line's baseline profit per unit.
##   * A unit's real profit = sell − conversion − parts. A part costs its outsourcing (buy) price unless
##     your own companies make it: the in-house share s = min(1, group supply ÷ group demand) is
##     charged at the wholesale (sell) price instead.
##   * New companies are founded with the whole group's cash, in proportion to what each one holds.

signal changed
signal toast(title: String, body: String)
signal research_finished(ci: int, rid: String)
signal company_founded(ci: int)
signal facility_opened(ci: int, t: int)

const SAVE_PATH := "user://savegame_v2.json"
const SAVE_VERSION := 2
const AUTOSAVE_SECONDS := 10.0

var companies: Array = []           # Array of company dictionaries (see _new_company)
var current := 0                    # company shown in the UI
var lifetime_earned := 0.0
var seen: Dictionary = {}           # one-time story flags

var online := true
var last_offline: Dictionary = {}
var _ms_table := PackedFloat64Array()
var _fx: Dictionary = {}            # "cid|kind|target" -> multiplier
var _shares: Dictionary = {}        # online(bool) -> {item: share}
var _sd: Dictionary = {}            # online(bool) -> [supply, demand]
var _save_timer := 0.0
var _ready_done := false


func _ready() -> void:
	_build_milestone_table()
	if not load_game():
		new_game()
	_ready_done = true


# ============================================================ setup
func _build_milestone_table() -> void:
	_ms_table.resize(5001)
	var mult := GameData.cf("milestone_mult", 2.0)
	for lv in range(5001):
		var n := 0
		for m in GameData.milestones:
			if lv >= m:
				n += 1
		_ms_table[lv] = pow(mult, n)


func new_game() -> void:
	companies = []
	current = 0
	lifetime_earned = 0.0
	seen = {}
	invalidate()
	emit_signal("changed")


func has_started() -> bool:
	return not companies.is_empty()


func _new_company(cid: int, spec: String, kappa: float, cash: float) -> Dictionary:
	var co := {"cid": cid, "spec": spec, "kappa": kappa, "cash": cash, "earned": 0.0, "fac": {},
		"research_done": {}, "research_active": {}, "named": {}}
	_open_facility(co, 0)
	return co


func _open_facility(co: Dictionary, t: int) -> void:
	var n: int = GameData.n_slots[t]
	var lv: Array = []
	var mgr: Array = []
	for i in range(n):
		lv.append(1 if i == 0 else 0)
		mgr.append(false)
	co["fac"][t] = {"lv": lv, "mgr": mgr, "qa": 1, "ship": 1, "qa_mgr": false, "ship_mgr": false}


func invalidate() -> void:
	_fx.clear()
	_shares.clear()
	_sd.clear()


func co(ci: int = -1) -> Dictionary:
	if companies.is_empty():
		return {}
	return companies[current if ci < 0 else ci]


func company_index(spec: String) -> int:
	for i in range(companies.size()):
		if companies[i]["spec"] == spec:
			return i
	return -1


func owns(spec: String) -> bool:
	return company_index(spec) >= 0


func company_name(c: Dictionary) -> String:
	return "%s Co." % GameData.spec_name(c["spec"])


# ============================================================ multipliers
func effects(c: Dictionary, kind: String, target: String) -> float:
	var key := "%d|%s|%s" % [int(c["cid"]), kind, target]
	if _fx.has(key):
		return _fx[key]
	var m := 1.0
	for rid in c["research_done"]:
		var r: Dictionary = GameData.rt[rid]
		if r["effect_type"] == kind and (r["effect_target"] == target or r["effect_target"] == "ALL"):
			m *= float(r["effect_value"])
	for mid in c["named"]:
		var x: Dictionary = GameData.manager_by_id[mid]
		if x["effect_type"] == kind and (x["effect_target"] == target or x["effect_target"] == "ALL"):
			m *= float(x["effect_value"])
	_fx[key] = m
	return m


func offline_cap_hours(c: Dictionary) -> float:
	var h := GameData.cf("offline_cap_base", 2.0)
	for rid in c["research_done"]:
		var r: Dictionary = GameData.rt[rid]
		if r["effect_type"] == "offline_cap_add":
			h += float(r["effect_value"])
	return h


func milestone_mult(lv: int) -> float:
	return _ms_table[min(max(lv, 0), _ms_table.size() - 1)]


func next_milestone(lv: int) -> int:
	for m in GameData.milestones:
		if lv < m:
			return m
	return -1


# ============================================================ rates (baseline value, €/s)
func _tmult(c: Dictionary, t: int) -> float:
	return effects(c, "site_mult", "T%d" % t) * effects(c, "global_mult", "ALL")


func line_value(c: Dictionary, t: int, k: int, lv: int = -1) -> float:
	var L: int = c["fac"][t]["lv"][k - 1] if lv < 0 else lv
	if L <= 0:
		return 0.0
	return float(GameData.slot(t, k)["value_base"]) * float(c["kappa"]) * L * milestone_mult(L) * _tmult(c, t)


func qa_cap(c: Dictionary, t: int, level: int = -1) -> float:
	var T: Dictionary = GameData.tiers[t]
	var L: int = c["fac"][t]["qa"] if level < 0 else level
	return float(T["qa_base_cap"]) * float(c["kappa"]) * pow(float(T["qa_cap_growth"]), L - 1) * effects(c, "qa_mult", "T%d" % t) * _tmult(c, t)


func ship_cap(c: Dictionary, t: int, level: int = -1) -> float:
	var T: Dictionary = GameData.tiers[t]
	var L: int = c["fac"][t]["ship"] if level < 0 else level
	return float(T["ship_base_cap"]) * float(c["kappa"]) * pow(float(T["ship_cap_growth"]), L - 1) * effects(c, "ship_mult", "T%d" % t) * _tmult(c, t)


func _share(managed: bool, is_online: bool) -> float:
	if managed:
		return 1.0
	return GameData.cf("manual_efficiency", 0.7) if is_online else 0.0


func flow(c: Dictionary, t: int, is_online: bool) -> Dictionary:
	## Lines, QA and Shipping rates now (baseline €/s), the flow, the fraction of line output that
	## gets through, and which station limits the facility.
	var F: Dictionary = c["fac"][t]
	var vals: Array = []
	var prod := 0.0
	for k in range(1, F["lv"].size() + 1):
		var v := line_value(c, t, k) * _share(F["mgr"][k - 1], is_online)
		vals.append(v)
		prod += v
	var qa := qa_cap(c, t) * _share(F["qa_mgr"], is_online)
	var sh := ship_cap(c, t) * _share(F["ship_mgr"], is_online)
	var m: float = min(prod, min(qa, sh))
	var limit := "production"
	if m == qa and qa < prod:
		limit = "qa"
	if m == sh and sh < prod and sh <= qa:
		limit = "shipping"
	return {"production": prod, "qa": qa, "shipping": sh, "flow": m, "f": m / prod if prod > 0.0 else 0.0, "vals": vals, "limit": limit}


func baseline_income(c: Dictionary, is_online: bool) -> float:
	var s := 0.0
	for t in c["fac"]:
		s += flow(c, t, is_online)["flow"]
	return s


func line_units(c: Dictionary, is_online: bool) -> Array:
	## [[line row, units per second], ...] for this company.
	var out: Array = []
	for t in c["fac"]:
		var fl := flow(c, t, is_online)
		var vals: Array = fl["vals"]
		for k in range(1, vals.size() + 1):
			if vals[k - 1] > 0.0:
				var ln := GameData.line(c["spec"], t, k)
				out.append([ln, vals[k - 1] * fl["f"] / float(ln["baseline_profit"])])
	return out


# ============================================================ supply chain
func supply_demand(is_online: bool) -> Array:
	if _sd.has(is_online):
		return _sd[is_online]
	var S := {}
	var Dm := {}
	for c in companies:
		for pair in line_units(c, is_online):
			var ln: Dictionary = pair[0]
			var u: float = pair[1]
			S[ln["item_id"]] = float(S.get(ln["item_id"], 0.0)) + u
			for b in ln["bom"]:
				Dm[b[0]] = float(Dm.get(b[0], 0.0)) + u * float(b[1])
	_sd[is_online] = [S, Dm]
	return _sd[is_online]


func shares(is_online: bool) -> Dictionary:
	if _shares.has(is_online):
		return _shares[is_online]
	var sd := supply_demand(is_online)
	var S: Dictionary = sd[0]
	var Dm: Dictionary = sd[1]
	var sh := {}
	for i in Dm:
		if Dm[i] > 0.0 and float(S.get(i, 0.0)) > 0.0:
			sh[i] = min(1.0, float(S[i]) / Dm[i])
	_shares[is_online] = sh
	return sh


func part_cost(item: String, sh: Dictionary) -> float:
	var it: Dictionary = GameData.items[item]
	var s: float = sh.get(item, 0.0)
	return s * float(it["sell"]) + (1.0 - s) * float(it["buy"])


func unit_profit(ln: Dictionary, sh: Dictionary) -> float:
	var it: Dictionary = GameData.items[ln["item_id"]]
	var p := float(it["sell"]) - float(ln["conversion"])
	for b in ln["bom"]:
		p -= part_cost(b[0], sh) * float(b[1])
	return p


func income(c: Dictionary, is_online: bool) -> float:
	var sh := shares(is_online)
	var s := 0.0
	for pair in line_units(c, is_online):
		s += pair[1] * unit_profit(pair[0], sh)
	return s


func group_income(is_online: bool) -> float:
	var s := 0.0
	for c in companies:
		s += income(c, is_online)
	return s


func total_cash() -> float:
	var s := 0.0
	for c in companies:
		s += float(c["cash"])
	return s


func line_income(c: Dictionary, t: int, k: int, is_online: bool = true) -> float:
	## What this line earns per second right now, with today's parts prices.
	var fl := flow(c, t, is_online)
	var v: float = fl["vals"][k - 1]
	if v <= 0.0:
		return 0.0
	var ln := GameData.line(c["spec"], t, k)
	return v * fl["f"] / float(ln["baseline_profit"]) * unit_profit(ln, shares(is_online))


func line_units_per_s(c: Dictionary, t: int, k: int, is_online: bool = true) -> float:
	var fl := flow(c, t, is_online)
	var v: float = fl["vals"][k - 1]
	if v <= 0.0:
		return 0.0
	return v * fl["f"] / float(GameData.line(c["spec"], t, k)["baseline_profit"])


func sourcing(ln: Dictionary, is_online: bool = true) -> Array:
	## One row per part: {item, qty, share in-house, unit cost now, buy, sell, maker spec}
	var sh := shares(is_online)
	var out: Array = []
	for b in ln["bom"]:
		var it: Dictionary = GameData.items[b[0]]
		out.append({"item": b[0], "qty": float(b[1]), "share": float(sh.get(b[0], 0.0)), "cost": part_cost(b[0], sh),
			"buy": float(it["buy"]), "sell": float(it["sell"]), "maker": GameData.producer_spec(b[0]), "kind": it["kind"]})
	return out


func outsourcing_spend(is_online: bool = true) -> Dictionary:
	## item -> €/s the group still pays outside suppliers for it.
	var sd := supply_demand(is_online)
	var sh := shares(is_online)
	var out := {}
	for i in sd[1]:
		out[i] = sd[1][i] * (1.0 - float(sh.get(i, 0.0))) * float(GameData.items[i]["buy"])
	return out


func spec_savings(spec: String, is_online: bool = true) -> float:
	## Rough €/s the group would save if it made every part this specialization can make
	## (the founding screen's hint). Later tiers are weighted down because they take time.
	var sd := supply_demand(is_online)
	var Dm: Dictionary = sd[1]
	var v := 0.0
	for key in GameData.lines:
		var ln: Dictionary = GameData.lines[key]
		if ln["spec_id"] != spec:
			continue
		var it: Dictionary = GameData.items[ln["item_id"]]
		v += float(Dm.get(ln["item_id"], 0.0)) * (float(it["buy"]) - float(it["sell"])) * [1.0, 0.5, 0.25][int(ln["tier"])]
	return v


# ============================================================ prices (scale with the company's κ)
static func _geo_sum(first: float, g: float, n: int) -> float:
	if n <= 0:
		return 0.0
	if abs(g - 1.0) < 1e-12:
		return first * n
	return first * (pow(g, n) - 1.0) / (g - 1.0)


static func _max_n(first: float, g: float, budget: float) -> int:
	if budget < first:
		return 0
	if abs(g - 1.0) < 1e-12:
		return int(budget / first)
	var n := int(floor(log(budget * (g - 1.0) / first + 1.0) / log(g)))
	while n > 0 and _geo_sum(first, g, n) > budget:
		n -= 1
	return n


func _line_first(c: Dictionary, t: int, k: int) -> float:
	var lv: int = c["fac"][t]["lv"][k - 1]
	return float(GameData.slot(t, k)["upgrade_base_cost"]) * float(c["kappa"]) * pow(float(GameData.tiers[t]["upgrade_growth"]), lv - 1)


func upgrade_price(c: Dictionary, t: int, k: int, n: int) -> float:
	return _geo_sum(_line_first(c, t, k), float(GameData.tiers[t]["upgrade_growth"]), n)


func upgrade_max(c: Dictionary, t: int, k: int) -> int:
	return _max_n(_line_first(c, t, k), float(GameData.tiers[t]["upgrade_growth"]), float(c["cash"]))


func _logi_first(c: Dictionary, t: int, which: String) -> float:
	var T: Dictionary = GameData.tiers[t]
	return float(T[which + "_upgrade_cost"]) * float(c["kappa"]) * pow(float(T[which + "_cost_growth"]), int(c["fac"][t][which]) - 1)


func logistics_price(c: Dictionary, t: int, which: String, n: int) -> float:
	return _geo_sum(_logi_first(c, t, which), float(GameData.tiers[t][which + "_cost_growth"]), n)


func logistics_max(c: Dictionary, t: int, which: String) -> int:
	return _max_n(_logi_first(c, t, which), float(GameData.tiers[t][which + "_cost_growth"]), float(c["cash"]))


func line_manager_price(c: Dictionary, t: int, k: int) -> float:
	return float(GameData.slot(t, k)["manager_cost"]) * float(c["kappa"])


func logistics_manager_price(c: Dictionary, t: int) -> float:
	return float(GameData.tiers[t]["logistics_manager_cost"]) * float(c["kappa"])


func next_locked_line(c: Dictionary, t: int) -> int:
	## slot number (1-based) of the next line to install, or -1
	var i: int = c["fac"][t]["lv"].find(0)
	return i + 1 if i >= 0 else -1


func unlock_bundles_manager(c: Dictionary, t: int) -> bool:
	var F: Dictionary = c["fac"][t]
	return F["qa_mgr"] and F["ship_mgr"]


func unlock_line_price(c: Dictionary, t: int, k: int) -> float:
	var p := float(GameData.slot(t, k)["unlock_cost"]) * float(c["kappa"])
	if unlock_bundles_manager(c, t):
		p += line_manager_price(c, t, k)
	return p


func line_blocker(c: Dictionary, t: int, k: int) -> String:
	## Research id that must be finished before this line can be installed, or "".
	var req := str(GameData.slot(t, k).get("research_required", ""))
	if req == "" or c["research_done"].has(req):
		return ""
	return req


func next_facility(c: Dictionary) -> int:
	var nt: int = c["fac"].size()
	return nt if GameData.tiers.has(nt) else -1


func facility_price(c: Dictionary, t: int) -> float:
	## A new facility comes staffed: QA and Shipping managers plus the first line's operator.
	var T: Dictionary = GameData.tiers[t]
	return (float(T["unlock_cost"]) + 2.0 * float(T["logistics_manager_cost"]) + float(GameData.slot(t, 1)["manager_cost"])) * float(c["kappa"])


func research_price(c: Dictionary, rid: String, mode: String) -> float:
	var p := float(GameData.rt[rid]["cost"]) * float(c["kappa"])
	return p * GameData.cf("hire_cost_mult", 2.0) if mode == "hired" else p


func named_price(c: Dictionary, mid: String) -> float:
	return float(GameData.manager_by_id[mid]["cost"]) * float(c["kappa"])


func found_cost(n: int) -> float:
	## Cost of founding company number n (n >= 2).
	var base := GameData.ff("found_base")
	if n <= 2:
		return base
	return base * GameData.ff("found_growth") * pow(GameData.ff("found_growth_late", GameData.ff("found_growth")), n - 3)


func next_found_cost() -> float:
	return found_cost(companies.size() + 1)


func max_companies() -> int:
	return int(GameData.ff("max_companies", 7))


# ============================================================ purchases
func _pay(c: Dictionary, price: float) -> bool:
	if price <= 0.0:
		return true
	if float(c["cash"]) + 1e-9 * price < price:
		return false
	c["cash"] = float(c["cash"]) - price
	return true


func _changed() -> void:
	invalidate()
	emit_signal("changed")


func buy_levels(ci: int, t: int, k: int, n: int) -> bool:
	var c := co(ci)
	var F: Dictionary = c["fac"][t]
	if n <= 0 or F["lv"][k - 1] <= 0 or not _pay(c, upgrade_price(c, t, k, n)):
		return false
	var before: int = F["lv"][k - 1]
	F["lv"][k - 1] = before + n
	if milestone_mult(before + n) > milestone_mult(before):
		var ln := GameData.line(c["spec"], t, k)
		emit_signal("toast", "Milestone! " + GameData.item_name(ln["item_id"]), "Level %d: output ×%s" % [before + n, Fmt.num(milestone_mult(before + n) / milestone_mult(before))])
	_changed()
	return true


func buy_logistics(ci: int, t: int, which: String, n: int) -> bool:
	var c := co(ci)
	if n <= 0 or not _pay(c, logistics_price(c, t, which, n)):
		return false
	c["fac"][t][which] = int(c["fac"][t][which]) + n
	_changed()
	return true


func hire_line_manager(ci: int, t: int, k: int) -> bool:
	var c := co(ci)
	var F: Dictionary = c["fac"][t]
	if F["mgr"][k - 1] or F["lv"][k - 1] <= 0 or not _pay(c, line_manager_price(c, t, k)):
		return false
	F["mgr"][k - 1] = true
	_changed()
	return true


func hire_logistics_manager(ci: int, t: int, which: String) -> bool:
	var c := co(ci)
	var key := which + "_mgr"
	if c["fac"][t][key] or not _pay(c, logistics_manager_price(c, t)):
		return false
	c["fac"][t][key] = true
	_changed()
	return true


func unlock_line(ci: int, t: int, k: int) -> bool:
	var c := co(ci)
	if next_locked_line(c, t) != k or line_blocker(c, t, k) != "":
		return false
	var bundled := unlock_bundles_manager(c, t)
	if not _pay(c, unlock_line_price(c, t, k)):
		return false
	c["fac"][t]["lv"][k - 1] = 1
	if bundled:
		c["fac"][t]["mgr"][k - 1] = true
	var ln := GameData.line(c["spec"], t, k)
	emit_signal("toast", "New line: " + GameData.item_name(ln["item_id"]), str(ln.get("note", "")))
	_changed()
	return true


func open_facility(ci: int) -> bool:
	var c := co(ci)
	var t := next_facility(c)
	if t < 0 or not _pay(c, facility_price(c, t)):
		return false
	_open_facility(c, t)
	var F: Dictionary = c["fac"][t]
	F["qa_mgr"] = true
	F["ship_mgr"] = true
	F["mgr"][0] = true
	var fa := GameData.facility(c["spec"], t)
	emit_signal("toast", "Welcome to the " + str(fa["name"]), str(fa.get("story", "")))
	emit_signal("facility_opened", ci if ci >= 0 else current, t)
	_changed()
	return true


func hire_named(ci: int, mid: String) -> bool:
	var c := co(ci)
	if c["named"].has(mid) or not GameData.manager_by_id.has(mid):
		return false
	var m: Dictionary = GameData.manager_by_id[mid]
	if not c["fac"].has(int(m["tier_required"])) or not _pay(c, named_price(c, mid)):
		return false
	c["named"][mid] = true
	emit_signal("toast", str(m["name"]) + " joined " + company_name(c), str(m.get("personality", "")))
	_changed()
	return true


# ============================================================ founding
func found_first(spec: String) -> bool:
	## The €1M seed: equipment for the first company, the rest is its working capital.
	if has_started() or not GameData.spec_by_id.has(spec):
		return false
	var k := GameData.ff("kappa_first", 1000.0)
	companies = [_new_company(1, spec, k, GameData.cf("start_cash_rel", 10.0) * k)]
	current = 0
	emit_signal("company_founded", 0)
	_changed()
	return true


func seed_split() -> Array:
	## [seed money, equipment, working capital] for the founding screen.
	var seed := GameData.ff("seed_money", 1e6)
	var wc := GameData.cf("start_cash_rel", 10.0) * GameData.ff("kappa_first", 1000.0)
	return [seed, seed - wc, wc]


func found_blocker(spec: String) -> String:
	if not has_started():
		return "no company yet"
	if owns(spec):
		return "You already run this company."
	if companies.size() >= max_companies():
		return "The group is complete."
	if total_cash() + 1e-9 * next_found_cost() < next_found_cost():
		return "The group needs %s." % Fmt.money(next_found_cost())
	return ""


func found_company(spec: String) -> bool:
	## Funded by the whole group, in proportion to each company's cash. Half the money becomes the
	## new company's working capital; the rest buys its equipment.
	if found_blocker(spec) != "":
		return false
	var cost := next_found_cost()
	var total := total_cash()
	for c in companies:
		c["cash"] = float(c["cash"]) - cost * (float(c["cash"]) / total)
	var nc := _new_company(companies.size() + 1, spec, GameData.ff("kappa_first", 1000.0), cost * GameData.ff("capital_share", 0.5))
	companies.append(nc)
	current = companies.size() - 1
	var sp: Dictionary = GameData.spec_by_id[spec]
	emit_signal("toast", "Founded: " + company_name(nc), str(sp.get("blurb", "")))
	emit_signal("company_founded", current)
	_changed()
	return true


# ============================================================ research
func research_state(c: Dictionary, rid: String) -> String:
	## "done", "active", "available", "locked"
	if c["research_done"].has(rid):
		return "done"
	if c["research_active"].get("id", "") == rid:
		return "active"
	var r: Dictionary = GameData.rt[rid]
	if not c["fac"].has(int(r["tier"])):
		return "locked"
	var pre := str(r.get("prerequisite", ""))
	if pre != "" and not c["research_done"].has(pre):
		return "locked"
	return "available"


func hired_seconds(c: Dictionary, rid: String) -> float:
	return float(GameData.rt[rid]["hired_time"]) * 60.0 / effects(c, "research_speed", "ALL")


func start_research(ci: int, rid: String, mode: String) -> bool:
	## "puzzle": pay the base price and solve it yourself. "hired": pay hire_cost_mult × and wait;
	## the timer also runs while you're away.
	var c := co(ci)
	if not c["research_active"].is_empty() or research_state(c, rid) != "available":
		return false
	if not _pay(c, research_price(c, rid, mode)):
		return false
	c["research_active"] = {"id": rid, "mode": mode, "remaining": hired_seconds(c, rid)}
	emit_signal("changed")
	return true


func switch_to_hired(ci: int) -> bool:
	## Pay the difference and let R&D finish it.
	var c := co(ci)
	var ra: Dictionary = c["research_active"]
	if ra.is_empty() or ra["mode"] == "hired":
		return false
	var extra := research_price(c, ra["id"], "hired") - research_price(c, ra["id"], "puzzle")
	if not _pay(c, extra):
		return false
	ra["mode"] = "hired"
	emit_signal("changed")
	return true


func switch_to_puzzle(ci: int) -> bool:
	## Do it by hand after all (no refund).
	var c := co(ci)
	var ra: Dictionary = c["research_active"]
	if ra.is_empty():
		return false
	ra["mode"] = "puzzle"
	emit_signal("changed")
	return true


func complete_research(ci: int) -> void:
	var idx := current if ci < 0 else ci
	var c := co(idx)
	if c["research_active"].is_empty():
		return
	var rid: String = c["research_active"]["id"]
	c["research_active"] = {}
	c["research_done"][rid] = true
	var r := GameData.research(c["spec"], rid)
	emit_signal("toast", "Research done: " + str(r["name"]), str(r.get("fact", "")))
	emit_signal("research_finished", idx, rid)
	_changed()


func _progress_research(idx: int, seconds: float) -> void:
	var ra: Dictionary = companies[idx]["research_active"]
	if ra.is_empty() or ra["mode"] != "hired":
		return
	ra["remaining"] = float(ra["remaining"]) - seconds
	if ra["remaining"] <= 0.0:
		complete_research(idx)


# ============================================================ time
func tick(delta: float) -> void:
	if companies.is_empty():
		return
	var incs: Array = []
	for c in companies:
		incs.append(income(c, online))
	for i in range(companies.size()):
		var g: float = incs[i] * delta
		companies[i]["cash"] = float(companies[i]["cash"]) + g
		companies[i]["earned"] = float(companies[i]["earned"]) + g
		lifetime_earned += g
	for i in range(companies.size()):
		_progress_research(i, delta)
	_save_timer += delta
	if _save_timer >= AUTOSAVE_SECONDS:
		_save_timer = 0.0
		save_game()


func _process(delta: float) -> void:
	if _ready_done:
		tick(delta)


func apply_offline(seconds: float) -> Dictionary:
	## Each company earns from its automated stations, up to its own offline cap.
	## Hired research keeps running for the whole time.
	last_offline = {}
	if seconds < 30.0 or companies.is_empty():
		return last_offline
	var total := 0.0
	var per: Array = []
	var incs: Array = []
	for c in companies:
		incs.append(income(c, false) * GameData.cf("offline_efficiency", 1.0))
	for i in range(companies.size()):
		var c: Dictionary = companies[i]
		var cap := offline_cap_hours(c) * 3600.0
		var credited: float = min(seconds, cap)
		var g: float = incs[i] * credited
		c["cash"] = float(c["cash"]) + g
		c["earned"] = float(c["earned"]) + g
		lifetime_earned += g
		total += g
		per.append({"name": company_name(c), "gain": g, "credited": credited, "cap": cap})
	for i in range(companies.size()):
		_progress_research(i, seconds)
	last_offline = {"away": seconds, "gain": total, "companies": per}
	_changed()
	return last_offline


func once(flag: String) -> bool:
	## True the first time it is called for this flag.
	if seen.has(flag):
		return false
	seen[flag] = true
	return true


# ============================================================ save / load
func to_dict() -> Dictionary:
	var cos: Array = []
	for c in companies:
		var fac := {}
		for t in c["fac"]:
			fac[str(t)] = c["fac"][t].duplicate(true)
		cos.append({"cid": c["cid"], "spec": c["spec"], "kappa": c["kappa"], "cash": c["cash"], "earned": c["earned"],
			"fac": fac, "research_done": c["research_done"].keys(), "research_active": c["research_active"], "named": c["named"].keys()})
	return {"version": SAVE_VERSION, "saved_at": Time.get_unix_time_from_system(), "current": current,
		"lifetime_earned": lifetime_earned, "seen": seen.keys(), "companies": cos}


func from_dict(d: Dictionary) -> void:
	companies = []
	for s in d.get("companies", []):
		if not GameData.spec_by_id.has(str(s.get("spec", ""))):
			continue
		var c := {"cid": companies.size() + 1, "spec": str(s["spec"]), "kappa": float(s.get("kappa", GameData.ff("kappa_first", 1000.0))),
			"cash": float(s.get("cash", 0.0)), "earned": float(s.get("earned", 0.0)), "fac": {},
			"research_done": {}, "research_active": {}, "named": {}}
		var fac: Dictionary = s.get("fac", {})
		for key in fac:
			var t := int(key)
			if not GameData.tiers.has(t):
				continue
			var f: Dictionary = fac[key]
			var n: int = GameData.n_slots[t]
			var lv: Array = []
			var mgr: Array = []
			for i in range(n):
				lv.append(int(f["lv"][i]) if i < f["lv"].size() else 0)
				mgr.append(bool(f["mgr"][i]) if i < f["mgr"].size() else false)
			c["fac"][t] = {"lv": lv, "mgr": mgr, "qa": int(f.get("qa", 1)), "ship": int(f.get("ship", 1)),
				"qa_mgr": bool(f.get("qa_mgr", false)), "ship_mgr": bool(f.get("ship_mgr", false))}
		if c["fac"].is_empty():
			_open_facility(c, 0)
		for r in s.get("research_done", []):
			if GameData.rt.has(str(r)):
				c["research_done"][str(r)] = true
		var ra: Variant = s.get("research_active", {})
		if typeof(ra) == TYPE_DICTIONARY and GameData.rt.has(str(ra.get("id", ""))):
			c["research_active"] = {"id": str(ra["id"]), "mode": str(ra.get("mode", "puzzle")), "remaining": float(ra.get("remaining", 0.0))}
		for m in s.get("named", []):
			if GameData.manager_by_id.has(str(m)):
				c["named"][str(m)] = true
		companies.append(c)
	current = clampi(int(d.get("current", 0)), 0, max(0, companies.size() - 1))
	lifetime_earned = float(d.get("lifetime_earned", 0.0))
	seen = {}
	for e in d.get("seen", []):
		seen[str(e)] = true
	invalidate()


func save_game() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(to_dict()))


func load_game() -> bool:
	if not FileAccess.file_exists(SAVE_PATH):
		return false
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	var parsed: Variant = JSON.parse_string(f.get_as_text()) if f else null
	if typeof(parsed) != TYPE_DICTIONARY or int(parsed.get("version", 0)) != SAVE_VERSION:
		return false
	from_dict(parsed)
	var away := Time.get_unix_time_from_system() - float(parsed.get("saved_at", Time.get_unix_time_from_system()))
	apply_offline(away)
	return true


func reset_save() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	new_game()


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT:
			if _ready_done and has_started():
				save_game()
		NOTIFICATION_APPLICATION_RESUMED:
			if _ready_done and FileAccess.file_exists(SAVE_PATH):
				var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
				var parsed: Variant = JSON.parse_string(f.get_as_text()) if f else null
				if typeof(parsed) == TYPE_DICTIONARY:
					apply_offline(Time.get_unix_time_from_system() - float(parsed.get("saved_at", 0.0)))
