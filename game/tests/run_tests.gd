extends SceneTree
## Headless tests:  godot --headless --path game -s res://tests/run_tests.gd
## Exit code 0 = all passed.

var failures := 0
var checks := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		failures += 1
		print("FAIL: ", what)


func close(a: float, b: float, what: String, rel := 1e-9) -> void:
	var good: bool = abs(a - b) <= rel * max(1e-300, max(abs(a), abs(b))) or (a == 0.0 and b == 0.0)
	ok(good, "%s: got %s expected %s" % [what, a, b])


func _initialize() -> void:
	await process_frame
	var E: Node = root.get_node("Economy")
	var G: Node = root.get_node("GameData")
	E.set_process(false)
	E.new_game()

	test_data(G)
	test_parity(E, G)
	test_first_company(E, G)
	test_purchases(E, G)
	test_supply_chain(E, G)
	test_research(E, G)
	test_founding(E, G)
	test_offline_and_save(E, G)
	test_format()
	test_trace_puzzle()
	test_etch_puzzle(G)
	test_thermal_puzzle(G)
	await test_art(E, G)
	await test_ui(E, G)
	await test_factory_view(E, G)

	print("%d checks, %d failures" % [checks, failures])
	quit(1 if failures > 0 else 0)


# ------------------------------------------------------------ data
func test_data(G: Node) -> void:
	ok(G.specs.size() == 7, "7 specializations")
	ok(G.tiers.size() == 3 and G.n_slots[0] == 3, "3 facilities of 3 lines")
	ok(G.lines.size() == 63, "63 lines")
	ok(G.rt.size() == 12 and G.research_text.size() == 84, "12 research steps for each of 7 specs")
	ok(not G.producible("c_arm64"), "ARM64 is outsourced only")
	ok(G.producer_spec("c_dram") == "memory", "memory makes DRAM")
	ok(G.producer_spec("c_mcu32") == "semis", "semis make 32-bit MCUs")
	var bad := 0
	for key in G.lines:
		var ln: Dictionary = G.lines[key]
		for b in ln["bom"]:
			if not G.items.has(b[0]):
				bad += 1
	ok(bad == 0, "every bill of materials uses known items")
	for sp in G.spec_ids():
		for rid in G.rt:
			var r: Dictionary = G.research(sp, rid)
			ok(str(r["name"]) != "" and str(r["puzzle"]) in ["routing", "etch", "thermal_diffusion", "thermal_oxidation"], "%s %s has a name and a known puzzle" % [sp, rid])


# ------------------------------------------------------------ parity with sim/simulate.py
func _load_state(E: Node, companies: Array) -> void:
	E.from_dict({"version": 2, "companies": companies, "current": 0})


func test_parity(E: Node, G: Node) -> void:
	var f := FileAccess.open("res://tests/parity_expected.json", FileAccess.READ)
	var data: Dictionary = JSON.parse_string(f.get_as_text())
	for c in data["cases"]:
		_load_state(E, c["companies"])
		var ex: Dictionary = c["expected"]
		var nm: String = c["name"]
		ok(E.companies.size() == c["companies"].size(), nm + ": company count")
		for i in range(E.companies.size()):
			var co: Dictionary = E.companies[i]
			var x: Dictionary = ex["companies"][i]
			close(E.income(co, true), float(x["income_online"]), "%s co%d online income" % [nm, i + 1], 1e-8)
			close(E.income(co, false), float(x["income_offline"]), "%s co%d offline income" % [nm, i + 1], 1e-8)
			close(E.baseline_income(co, true), float(x["baseline_online"]), "%s co%d baseline" % [nm, i + 1], 1e-8)
			close(E.offline_cap_hours(co), float(x["offline_cap"]), "%s co%d offline cap" % [nm, i + 1])
			for t in x["flows"]:
				close(E.flow(co, int(t), true)["flow"], float(x["flows"][t]), "%s co%d T%s flow" % [nm, i + 1, t], 1e-8)
			var pt := int(x["probe_tier"])
			close(E.upgrade_price(co, pt, 1, 1), float(x["upgrade_1"]), nm + " upgrade price", 1e-8)
			close(E.upgrade_price(co, pt, 1, 10), float(x["upgrade_10"]), nm + " upgrade ×10 price", 1e-8)
			close(E.logistics_price(co, pt, "qa", 1), float(x["qa_1"]), nm + " QA price", 1e-8)
			if x["facility_price"] != null:
				close(E.facility_price(co, E.next_facility(co)), float(x["facility_price"]), nm + " facility price")
			close(E.research_price(co, "R1", "puzzle"), float(x["research_R1_puzzle"]), nm + " research puzzle price")
			close(E.research_price(co, "R1", "hired"), float(x["research_R1_hired"]), nm + " research hired price")
		close(E.group_income(true), float(ex["group_online"]), nm + " group online", 1e-8)
		close(E.group_income(false), float(ex["group_offline"]), nm + " group offline", 1e-8)
		var sh: Dictionary = E.shares(true)
		ok(sh.size() == ex["shares_online"].size(), nm + " same parts made in-house")
		for item in ex["shares_online"]:
			close(float(sh.get(item, -1.0)), float(ex["shares_online"][item]), "%s share %s" % [nm, item], 1e-8)
		for n in range(2, 8):
			close(E.found_cost(n), float(ex["found_costs"][n - 2]), "found cost %d" % n)


# ------------------------------------------------------------ start
func test_first_company(E: Node, G: Node) -> void:
	E.new_game()
	ok(not E.has_started(), "new game waits for the first company")
	var split: Array = E.seed_split()
	close(split[0], 1e6, "€1M seed")
	close(split[1] + split[2], split[0], "equipment + working capital = seed")
	ok(E.found_first("audio"), "found first company")
	ok(not E.found_first("memory"), "only one first company")
	var c: Dictionary = E.co()
	close(c["cash"], split[2], "first company starts with the working capital")
	ok(c["fac"].size() == 1 and c["fac"][0]["lv"] == [1, 0, 0], "first company has one line in its first facility")
	ok(E.income(c, true) > 0.0 and E.income(c, false) == 0.0, "manual line earns online only")


# ------------------------------------------------------------ purchases and prices
func test_purchases(E: Node, G: Node) -> void:
	E.new_game()
	E.found_first("audio")
	var c: Dictionary = E.co()
	c["cash"] = 1e7
	var p1: float = E.upgrade_price(c, 0, 1, 1)
	var manual := 0.0
	var g := float(G.tiers[0]["upgrade_growth"])
	for k in range(10):
		manual += p1 * pow(g, k)
	close(E.upgrade_price(c, 0, 1, 10), manual, "×10 price = sum of single prices")
	var nmax: int = E.upgrade_max(c, 0, 1)
	ok(E.upgrade_price(c, 0, 1, nmax) <= c["cash"] and E.upgrade_price(c, 0, 1, nmax + 1) > c["cash"], "Max buys the largest affordable count")
	var cash0: float = c["cash"]
	ok(E.buy_levels(-1, 0, 1, 5), "buy 5 levels")
	ok(c["fac"][0]["lv"][0] == 6, "line is level 6")
	close(cash0 - c["cash"], E._geo_sum(p1, g, 5), "paid the ×5 price")
	ok(not E.unlock_line(-1, 0, 3), "can't skip to line 3")
	ok(E.unlock_line(-1, 0, 2), "install line 2")
	ok(E.hire_line_manager(-1, 0, 1), "hire an operator")
	ok(not E.hire_line_manager(-1, 0, 1), "can't hire the same operator twice")
	ok(E.hire_logistics_manager(-1, 0, "qa") and E.hire_logistics_manager(-1, 0, "ship"), "hire QA and Shipping managers")
	ok(E.income(c, false) > 0.0, "automated stations earn offline")
	c["cash"] = 1e9
	var before: float = c["cash"]
	var price: float = E.unlock_line_price(c, 0, 3)
	ok(E.unlock_line(-1, 0, 3) and c["fac"][0]["mgr"][2], "line 3 comes with its operator once QA and Shipping are managed")
	close(before - c["cash"], price, "bundled unlock price")
	c["cash"] = 0.0
	ok(not E.buy_levels(-1, 0, 1, 1), "no money, no upgrade")
	# facility 2 arrives staffed, line 3 of facility 2 is gated by research R9? (T1-L3 needs R5)
	c["cash"] = 1e30
	ok(E.open_facility(-1), "open facility 2")
	var F: Dictionary = c["fac"][1]
	ok(F["qa_mgr"] and F["ship_mgr"] and F["mgr"][0], "new facility comes staffed")
	ok(E.unlock_line(-1, 1, 2), "install facility 2 line 2")
	ok(E.line_blocker(c, 1, 3) == "R5", "facility 2 line 3 needs R5")
	ok(not E.unlock_line(-1, 1, 3), "gated line refuses without research")
	# milestones double output
	var v9: float = E.line_value(c, 0, 1, 9)
	var v10: float = E.line_value(c, 0, 1, 10)
	close(v10 / v9, 10.0 / 9.0 * G.cf("milestone_mult"), "level 10 milestone doubles output")
	# QA bottleneck
	F = c["fac"][0]
	F["lv"] = [60, 60, 60]
	F["qa"] = 1
	F["ship"] = 300
	E.invalidate()
	var fl: Dictionary = E.flow(c, 0, true)
	ok(fl["limit"] == "qa", "QA is the bottleneck")
	close(fl["flow"], E.qa_cap(c, 0), "flow = QA capacity")


# ------------------------------------------------------------ supply chain
func test_supply_chain(E: Node, G: Node) -> void:
	E.new_game()
	E.found_first("compute")
	var comp: Dictionary = E.co()
	comp["cash"] = 1e30
	E.open_facility(0)
	E.open_facility(0)
	var ln: Dictionary = G.line("compute", 2, 3)
	var none: float = E.unit_profit(ln, {})
	close(none, float(ln["baseline_profit"]), "unit profit with every part bought = baseline profit")
	var full := {}
	var saved := 0.0
	for b in ln["bom"]:
		full[b[0]] = 1.0
		saved += (float(G.items[b[0]]["buy"]) - float(G.items[b[0]]["sell"])) * float(b[1])
	close(E.unit_profit(ln, full) - none, saved, "own supply saves buy − sell on every part")
	# found memory and make DRAM
	E.companies.append(E._new_company(2, "memory", 1000.0, 1e30))
	var mem: Dictionary = E.companies[1]
	E.open_facility(1)
	E.open_facility(1)
	for c in [comp, mem]:
		for t in c["fac"]:
			var F: Dictionary = c["fac"][t]
			F["lv"] = [40, 40, 40]
			F["mgr"] = [true, true, true]
			F["qa"] = 200
			F["ship"] = 200
			F["qa_mgr"] = true
			F["ship_mgr"] = true
	E.invalidate()
	var sd: Array = E.supply_demand(true)
	var sh: Dictionary = E.shares(true)
	ok(sh.has("c_dram"), "memory company supplies DRAM")
	close(sh["c_dram"], min(1.0, sd[0]["c_dram"] / sd[1]["c_dram"]), "share = supply ÷ demand, at most 1")
	ok(not sh.has("c_arm64"), "nobody can make ARM64")
	var base := 0.0
	for pair in E.line_units(comp, true):
		base += pair[1] * float(pair[0]["baseline_profit"])
	ok(E.income(comp, true) > base, "compute earns more with in-house DRAM")
	var rows: Array = E.sourcing(G.line("compute", 2, 3))
	var arm: Dictionary = {}
	for r in rows:
		if r["item"] == "c_arm64":
			arm = r
	ok(not arm.is_empty() and arm["share"] == 0.0 and arm["cost"] == arm["buy"], "ARM64 is bought at the outsourcing price")
	ok(E.spec_savings("semis") > 0.0, "the founding hint values a semiconductor company")


# ------------------------------------------------------------ research
func test_research(E: Node, G: Node) -> void:
	E.new_game()
	E.found_first("memory")
	var c: Dictionary = E.co()
	c["cash"] = 1e9
	ok(E.research_state(c, "R1") == "available", "R1 available")
	ok(E.research_state(c, "R2") == "locked", "R2 locked behind R1")
	ok(E.research_state(c, "R5") == "locked", "R5 needs facility 2")
	var before: float = c["cash"]
	ok(E.start_research(-1, "R1", "hired"), "hire R&D for R1")
	close(before - c["cash"], E.research_price(c, "R1", "puzzle") * G.cf("hire_cost_mult"), "hiring costs hire_cost_mult × the puzzle price")
	ok(not E.start_research(-1, "R4", "puzzle"), "one research at a time")
	E._progress_research(0, E.hired_seconds(c, "R1") + 1.0)
	ok(c["research_done"].has("R1"), "hired research finishes after its time")
	before = c["cash"]
	ok(E.start_research(-1, "R2", "puzzle"), "start R2 as a puzzle")
	close(before - c["cash"], E.research_price(c, "R2", "puzzle"), "puzzle pays the base price")
	E._progress_research(0, 1e9)
	ok(not c["research_done"].has("R2"), "puzzle research doesn't finish by waiting")
	before = c["cash"]
	ok(E.switch_to_hired(-1), "switch to hired")
	close(before - c["cash"], E.research_price(c, "R2", "hired") - E.research_price(c, "R2", "puzzle"), "switching pays the difference")
	E.switch_to_puzzle(-1)
	E.complete_research(-1)
	ok(c["research_done"].has("R2"), "solved puzzle completes research")
	close(E.effects(c, "site_mult", "T0"), float(G.rt["R1"]["effect_value"]), "R1 boosts facility 1")
	# memory's story follows the shed-fab process
	ok("cleav" in str(G.research("memory", "R1")["name"]).to_lower(), "memory starts by cleaving wafers")
	ok(G.research("memory", "R2")["puzzle"] == "thermal_oxidation", "memory R2 is the oxidation furnace")
	ok(G.research("semis", "R1")["puzzle"] == "thermal_diffusion", "semis R1 diffuses junctions")


# ------------------------------------------------------------ founding
func test_founding(E: Node, G: Node) -> void:
	E.new_game()
	E.found_first("audio")
	E.co()["cash"] = 1.0
	ok(E.found_blocker("memory") != "", "can't found without the money")
	ok(not E.found_company("memory"), "founding refuses without money")
	var cost: float = E.next_found_cost()
	close(cost, G.ff("found_base"), "second company costs found_base")
	E.co()["cash"] = cost * 1.5
	ok(E.found_blocker("audio") != "", "one company per specialization")
	ok(E.found_company("memory"), "found memory")
	ok(E.companies.size() == 2 and E.current == 1, "switches to the new company")
	var mem: Dictionary = E.companies[1]
	close(mem["cash"], cost * G.ff("capital_share"), "new company gets working capital")
	close(E.companies[0]["cash"], cost * 0.5, "the group paid the founding cost")
	close(float(mem["kappa"]), G.ff("kappa_first"), "every company runs at the same base scale")
	# group funding is proportional to cash
	var c3: float = E.next_found_cost()
	close(c3, cost * G.ff("found_growth"), "third company costs ×found_growth")
	E.companies[0]["cash"] = c3 * 0.75
	E.companies[1]["cash"] = c3 * 0.25
	ok(E.found_company("semis"), "group funds the third company together")
	close(E.companies[0]["cash"], 0.0, "company 1 paid its share")
	close(E.companies[1]["cash"], 0.0, "company 2 paid its share")
	close(E.found_cost(4), c3 * G.ff("found_growth_late"), "fourth costs ×found_growth_late")
	for sp in G.spec_ids():
		E.co(0)["cash"] = 1e300
		E.found_company(sp)
	ok(E.companies.size() == E.max_companies(), "the group tops out at 7 companies")
	ok(E.found_blocker("audio") != "", "no eighth company")


# ------------------------------------------------------------ offline and save
func test_offline_and_save(E: Node, G: Node) -> void:
	E.new_game()
	E.found_first("passives")
	var c: Dictionary = E.co()
	c["cash"] = 1e6
	E.hire_line_manager(-1, 0, 1)
	E.hire_logistics_manager(-1, 0, "qa")
	E.hire_logistics_manager(-1, 0, "ship")
	E.start_research(-1, "R1", "hired")
	var rate: float = E.income(c, false)
	var before: float = c["cash"]
	var rep: Dictionary = E.apply_offline(10.0 * 3600.0)
	close(rep["companies"][0]["credited"], E.offline_cap_hours(c) * 3600.0, "offline credit is capped")
	close(c["cash"] - before, rate * rep["companies"][0]["credited"], "offline gain = offline income × credited time")
	ok(c["research_done"].has("R1"), "hired research keeps running offline")
	var tick_before: float = c["cash"]
	E.online = true
	E.tick(2.0)
	close(c["cash"] - tick_before, E.income(c, true) * 2.0, "tick adds income × time")
	# save round-trip
	c["cash"] = 1e30
	E.open_facility(-1)
	E.co()["cash"] = 1e30
	E.found_company("semis")
	E.start_research(1, "R1", "puzzle")
	var txt := JSON.stringify(E.to_dict())
	var inc: float = E.group_income(true)
	E.new_game()
	E.from_dict(JSON.parse_string(txt))
	ok(E.companies.size() == 2 and E.companies[0]["fac"].size() == 2, "save round-trip keeps companies and facilities")
	ok(E.companies[1]["research_active"].get("id", "") == "R1", "save keeps active research")
	close(E.group_income(true), inc, "same income after loading")


func test_format() -> void:
	ok(Fmt.num(1234.0) == "1.23K", "format 1.23K (got %s)" % Fmt.num(1234.0))
	ok(Fmt.num(1.5e15) == "1.50aa", "format 1.50aa (got %s)" % Fmt.num(1.5e15))
	ok(Fmt.duration(3725) == "1h 02m", "format duration (got %s)" % Fmt.duration(3725))


# ------------------------------------------------------------ puzzles
func test_trace_puzzle() -> void:
	var bad := 0
	for seed in range(200):
		if not TracePuzzle.verify_solution(TracePuzzle.generate(5 + seed % 3, 3 + seed % 3, seed)):
			bad += 1
	ok(bad == 0, "200 trace puzzles all solvable (%d bad)" % bad)
	var view: Control = load("res://scripts/trace_puzzle_view.gd").new()
	root.add_child(view)
	view.size = Vector2(720, 1280)
	view.setup("Test", "Trace routing", 6, 4, 12345)
	var pz: Dictionary = TracePuzzle.generate(6, 4, 12345)
	for seg in pz["solution"]:
		view.start_at(seg[0])
		for j in range(1, seg.size()):
			view.extend_to(seg[j])
		view.release()
	ok(view.done, "playing the generated solution solves the trace puzzle")
	view.queue_free()


func test_etch_puzzle(G: Node) -> void:
	var bad := 0
	for seed in range(200):
		var p := EtchPuzzle.make(6 + seed % 5, 6 + seed % 5, 2 + seed % 4, seed)
		if p.exposed.is_empty():
			bad += 1
		for c in p.exposed:
			if c.x == 0 or c.y == 0 or c.x == p.w - 1 or c.y == p.h - 1:
				bad += 1
	ok(bad == 0, "etch windows exist and keep a resist border")
	var p := EtchPuzzle.make(8, 8, 4, 99, 2)
	var protected := Vector2i(0, 0)
	ok(p.touch(protected) == "nick", "touching resist nicks it")
	ok(p.touch(protected) == "none", "the same nick only counts once")
	p.touch(Vector2i(1, 0))
	ok(p.nicks.size() == 2 and not p.ruined, "two nicks allowed")
	ok(p.touch(Vector2i(2, 0)) == "ruined" and p.ruined, "the third nick ruins the die")
	ok(p.touch(p.exposed.keys()[0]) == "none", "a ruined die can't be etched")
	p.reset()
	var last := ""
	for c in p.exposed:
		last = p.touch(c)
	ok(last == "solved" and p.is_solved(), "clearing every window solves it")
	var view: Control = load("res://scripts/etch_puzzle_view.gd").new()
	root.add_child(view)
	view.size = Vector2(720, 1280)
	view.setup("Etch", "fact", 8, 8, 3, 7, int(G.pf("etch_max_nicks", 2)))
	for c in view.pz.exposed:
		view.scrape(c)
	ok(view.done, "the etch view reports solved")
	view.queue_free()


func test_thermal_puzzle(G: Node) -> void:
	var f := FileAccess.open("res://tests/parity_expected.json", FileAccess.READ)
	var data: Dictionary = JSON.parse_string(f.get_as_text())
	for r in data["physics"]:
		for v in ["dry", "wet"]:
			close(ThermalPuzzle.oxide_um(G.physics, v, r["temp"], r["minutes"]), float(r[v]), "%s oxide %d °C %d min" % [v, r["temp"], r["minutes"]], 1e-9)
		for d in ["phosphorus", "boron"]:
			close(ThermalPuzzle.diffusion_um(G.physics, d, r["temp"], r["minutes"]), float(r[d]), "%s diffusion %d °C %d min" % [d, r["temp"], r["minutes"]], 1e-9)
	var gate := ThermalPuzzle.oxide_um(G.physics, "dry", 950, 60) * 1000.0
	ok(gate > 15.0 and gate < 30.0, "dry 950 °C for 1 h ≈ 20 nm gate oxide (%.1f nm)" % gate)
	var field := ThermalPuzzle.oxide_um(G.physics, "wet", 1100, 60) * 1000.0
	ok(field > 450.0 and field < 900.0, "wet 1100 °C for 1 h ≈ 0.6 µm field oxide (%.0f nm)" % field)
	ok(ThermalPuzzle.oxide_um(G.physics, "wet", 1100, 60) > ThermalPuzzle.oxide_um(G.physics, "dry", 1100, 60) * 5.0, "steam oxidises much faster than dry oxygen")
	ok(ThermalPuzzle.diffusion_um(G.physics, "phosphorus", 1100, 60) > ThermalPuzzle.diffusion_um(G.physics, "phosphorus", 1000, 60) * 2.0, "100 °C hotter diffuses over twice as deep")
	var bad := 0
	for seed in range(100):
		for kv in [["thermal_oxidation", "dry"], ["thermal_oxidation", "wet"], ["thermal_diffusion", "phosphorus"], ["thermal_diffusion", "boron"]]:
			var p := ThermalPuzzle.make(kv[0], kv[1], G.physics, seed)
			if not p.fire(p.temps[p.solution.x], p.times[p.solution.y])["ok"]:
				bad += 1
			var hot := p.fire(p.temps[p.temps.size() - 1], p.times[p.times.size() - 1])
			if hot["ok"] and abs(hot["value"] - p.target_um) > p.tolerance * p.target_um:
				bad += 1
	ok(bad == 0, "every furnace target is reachable (%d bad)" % bad)
	ok(ThermalPuzzle.temp_in_name("Thermal oxidation (1100 °C)") == 1100 and ThermalPuzzle.temp_in_name("Spin-on dopant") == -1, "recipe temperature read from the research name")
	var hinted := ThermalPuzzle.make("thermal_oxidation", "wet", G.physics, 5, 1100)
	ok(hinted.temps[hinted.solution.x] == 1100, "named recipe temperature is the solution's temperature")
	var p := ThermalPuzzle.make("thermal_oxidation", "dry", G.physics, 3)
	var thin := p.fire(p.temps[0], p.times[0])
	ok(not thin["ok"] and "thin" in thin["hint"], "too little oxide says 'too thin'")
	var view: Control = load("res://scripts/thermal_puzzle_view.gd").new()
	root.add_child(view)
	view.size = Vector2(720, 1280)
	view.setup("Gate oxide", "fact", "thermal_oxidation", "dry", G.physics, 11)
	var r: Dictionary = view.fire_with(view.pz.solution.x, view.pz.solution.y)
	ok(r["ok"] and view.done, "the furnace view accepts the right setting")
	view.queue_free()


# ------------------------------------------------------------ art
class ArtProbe extends Control:
	var jobs: Array = []
	var done := 0
	func _draw() -> void:
		done = 0
		for j in jobs:
			var r := Rect2(0, 0, 200, 150)
			match j[0]:
				"item": Art.item(self, j[1], r)
				"machine":
					for st in range(4):
						ArtWorld.machine(self, j[1], r, st, 1.0, "a_fuzz", st % 2 == 0)
				"station":
					for st in range(4):
						ArtWorld.station(self, j[1], r, st, 1.0, true)
				"room": ArtWorld.room(self, j[1], Rect2(0, 0, 720, 236), 1.0, 0.12, j[1].length() % 2 == 0)
				"building": ArtWorld.building(self, j[1], "memory", r, 1.0, true)
				"research": Art.research_icon(self, j[1], r, Color.ORANGE)
				"person": Art.person(self, Vector2(50, 140), 100, j[1], 3, 1.0, true, "a_fuzz")
			done += 1


func test_art(E: Node, G: Node) -> void:
	var bad: Array = []
	for id in G.items:
		if not str(G.items[id].get("icon", "")).split(":")[0] in Art.ITEM_ARCHETYPES:
			bad.append(id)
	for key in G.lines:
		if not str(G.lines[key].get("machine", "")) in ArtWorld.MACHINES:
			bad.append(key)
	for key in G.facilities:
		var fa: Dictionary = G.facilities[key]
		if not str(fa.get("theme", "")) in ArtWorld.THEMES or not str(fa.get("qa_art", "")) in ArtWorld.STATIONS or not str(fa.get("ship_art", "")) in ArtWorld.STATIONS:
			bad.append(key)
	for key in G.research_text:
		var ic := str(G.research_text[key].get("icon", ""))
		if not ((ic.begins_with("m:") and ic.substr(2) in ArtWorld.MACHINES) or (ic.begins_with("i:") and ic.substr(2) in Art.ICONS)):
			bad.append(key)
	ok(bad.is_empty(), "every item, line, facility and research step has a known drawing: %s" % str(bad))
	# every drawing runs to the end without a script error
	var probe := ArtProbe.new()
	for id in G.items:
		probe.jobs.append(["item", id])
	for m in ArtWorld.MACHINES:
		probe.jobs.append(["machine", m])
	for st in ArtWorld.STATIONS:
		probe.jobs.append(["station", st])
	for th in ArtWorld.THEMES:
		probe.jobs.append(["room", th])
		probe.jobs.append(["building", th])
	for k in Art.ICONS:
		probe.jobs.append(["research", "i:" + k])
	probe.jobs.append(["research", "m:tube_furnace"])
	for role in ["worker", "operator", "manager", "suit", "scientist", "driver"]:
		probe.jobs.append(["person", role])
	probe.size = Vector2(720, 300)
	root.add_child(probe)
	probe.queue_redraw()
	await process_frame
	await process_frame
	ok(probe.done == probe.jobs.size(), "all %d drawings complete (%d)" % [probe.jobs.size(), probe.done])
	probe.queue_free()
	ok(Art.icon_of("c_arm64") == "chip_soc" and Art.icon_of("nope") == "box", "icon lookup with a fallback")


func test_factory_view(E: Node, G: Node) -> void:
	E.new_game()
	var main: Control = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.choose_first("audio")
	main._clear_overlay()
	E.co()["cash"] = 1e12
	E.open_facility(-1)
	main.page = "factory"
	main._dirty = true
	await process_frame
	await process_frame
	var fv: Control = main.factory_view
	ok(fv != null and fv.get_parent() == main.content, "factory page shows the building view")
	fv.refresh_layout()
	ok(fv.blocks.size() == 3 and fv.blocks[0]["type"] == "build" and fv.blocks[1]["t"] == 1 and fv.blocks[2]["t"] == 0, "next facility on top, then newest to oldest")
	ok(fv.custom_minimum_size.y > 2000.0, "the building scrolls")
	ok(fv.has_node("up_1_1") and fv.has_node("up_qa_0") and fv.has_node("up_ship_1"), "tap targets for lines, QA and shipping")
	var lv0: int = E.co()["fac"][1]["lv"][0]
	main.buy_mode = 10
	main.quick_buy({"type": "line", "t": 1, "k": 1})
	ok(E.co()["fac"][1]["lv"][0] == lv0 + 10, "the round arrow buys ×10")
	var q0: int = E.co()["fac"][0]["qa"]
	main.buy_mode = 1
	(fv.get_node("up_qa_0") as Button).emit_signal("pressed")
	ok(E.co()["fac"][0]["qa"] == q0 + 1, "tapping QA's arrow upgrades QA")
	fv.emit_signal("open_sheet", {"type": "line", "t": 1, "k": 1})
	await process_frame
	ok(main.sheet_panel.visible and main.sheet_box.get_child_count() > 0, "tapping a floor opens its sheet")
	main._dirty = true
	await process_frame
	await process_frame
	ok(main.sheet_panel.visible, "the sheet stays open after a purchase")
	main.open_sheet({"type": "line", "t": 1, "k": 3})
	await process_frame
	ok(main.sheet_panel.visible, "a locked line opens its install sheet")
	main.open_sheet({"type": "logi", "t": 0})
	await process_frame
	ok(main.sheet_panel.visible, "QA and Shipping sheet opens")
	main.open_sheet({"type": "facility", "t": 2})
	await process_frame
	ok(main.sheet_panel.visible, "next facility sheet opens")
	main.close_sheet()
	ok(not main.sheet_panel.visible, "sheet closes")
	main.open_sheet({"type": "receiving", "t": 1})
	await process_frame
	ok(main.page == "supply", "tapping Receiving opens the supply chain")
	E.co(0)["cash"] = 1e300
	E.found_company("semis")
	main.page = "group"
	main._dirty = true
	await process_frame
	await process_frame
	ok(main.group_map != null and main.group_map.get_parent() == main.content, "group page shows the map")
	var got := []
	main.group_map.open_company.connect(func(i): got.append(i))
	var lot: Rect2 = main.group_map.lots["audio"]
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = true
	ev.position = lot.get_center()
	main.group_map._gui_input(ev)
	ok(got.size() >= 1 and got[0] == E.company_index("audio"), "tapping a building opens that company")
	main.page = "factory"
	main._dirty = true
	await process_frame
	ok(main.factory_view.ci == E.current, "switching company switches the building")
	main.queue_free()
	await process_frame


# ------------------------------------------------------------ UI smoke test
func test_ui(E: Node, G: Node) -> void:
	E.new_game()
	var main: Control = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	ok(main.page == "found", "a new game opens the founding screen")
	for i in range(8):
		main._show_toast("burst %d" % i, "")
	ok(main.toast_box.get_child_count() <= 3, "a burst of toasts in one frame keeps the newest three")
	main.choose_first("memory")
	await process_frame
	await process_frame
	ok(E.has_started() and E.co()["spec"] == "memory", "choosing a specialization founds the company")
	for p in ["factory", "supply", "research", "group", "team"]:
		main.page = p
		main._dirty = true
		await process_frame
		await process_frame
		ok(main.content.get_child_count() > 0, "page %s builds" % p)
	E.co()["cash"] = 1e300
	E.open_facility(-1)
	E.found_company("semis")
	main.page = "group"
	main._dirty = true
	await process_frame
	await process_frame
	ok(main.content.get_child_count() > 2, "group page lists companies")
	for rid in ["R1", "R2", "R3"]:
		main.open_research_puzzle(rid)
		await process_frame
		ok(main.overlay.get_child_count() > 0, "puzzle for %s opens" % rid)
		main._clear_overlay()
	main.queue_free()
	await process_frame
