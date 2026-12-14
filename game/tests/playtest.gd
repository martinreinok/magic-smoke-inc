extends SceneTree
## Plays the real game UI like a person would, at accelerated time, and logs what happens.
##   godot --path game --rendering-driver opengl3 -s res://tests/playtest.gd -- <out_dir> <spec> <days>
## The "player" only does what a person can do on screen: tap arrows, open sheets and press their
## buttons, play puzzles through the puzzle views, found companies from the Group page.
## It is a decent but not perfect player: it taps the cheapest green arrow, switches to Max when
## upgrades are cheap, solves puzzles itself, and sometimes slips (etch nicks, furnace guesses).

var out_dir := "user://playtest"
var spec := "audio"
var days := 3
var E: Node
var G: Node
var main: Control
var rng := RandomNumberGenerator.new()

var clock := 0.0                 # game seconds since start
var online_s := 0.0
var log_lines: PackedStringArray = []
var purchases: Array = []        # [clock, kind, price, cash_before]
var waits: Array = []            # lengths of online stretches with nothing affordable
var _wait_start := -1.0
var limits := {"production": 0.0, "qa": 0.0, "shipping": 0.0}
var puzzles: Array = []          # {kind, attempts, seconds}
var milestones := {}
var shots := 0
var offline_total := 0.0


func L(s: String) -> void:
	var line := "[%s] %s" % [fmt_t(clock), s]
	log_lines.append(line)
	print(line)


func fmt_t(s: float) -> String:
	var d := int(s / 86400.0)
	var h := int(fmod(s, 86400.0) / 3600.0)
	var m := int(fmod(s, 3600.0) / 60.0)
	return "d%d %02d:%02d" % [d + 1, h, m]


func shot(name: String) -> void:
	main._dirty = true
	for i in range(6):
		await process_frame
	shots += 1
	root.get_viewport().get_texture().get_image().save_png(out_dir.path_join("%02d_%s.png" % [shots, name]))


func find_button(n: Node, prefix: String) -> Button:
	if n.is_queued_for_deletion():
		return null
	if n is Button and n.visible and not n.disabled and str(n.text).begins_with(prefix):
		return n
	for ch in n.get_children():
		var b := find_button(ch, prefix)
		if b:
			return b
	return null


func press(n: Node, prefix: String) -> bool:
	var b := find_button(n, prefix)
	if b:
		b.emit_signal("pressed")
		return true
	return false


func ui() -> void:
	main._rebuild()
	main._dirty = false


func co() -> Dictionary:
	return E.co()


func buy_log(kind: String, price: float, before: float) -> void:
	purchases.append([clock, kind, price, before])


# ------------------------------------------------------------------ the player's choices
func try_big_things() -> bool:
	var c := co()
	var cash: float = c["cash"]
	var ci: int = E.current
	# move into the next facility
	var nf: int = E.next_facility(c)
	if nf >= 0 and E.facility_price(c, nf) <= cash:
		main.open_sheet({"type": "facility", "t": nf})
		var before := cash
		if press(main.sheet_box, "Move in"):
			buy_log("facility", before - float(c["cash"]), before)
			main.close_sheet()
			milestones["%s facility %d" % [c["spec"], nf + 1]] = clock
			L("%s: moved into %s" % [E.company_name(c), G.facility(c["spec"], nf)["name"]])
			return true
		main.close_sheet()
	# install the next line
	for t in c["fac"]:
		var k: int = E.next_locked_line(c, t)
		if k > 0 and E.line_blocker(c, t, k) == "" and E.unlock_line_price(c, t, k) <= cash:
			main.open_sheet({"type": "line", "t": t, "k": k})
			ui()
			var before2 := cash
			if press(main.sheet_box, "Install"):
				buy_log("line", before2 - float(c["cash"]), before2)
				L("%s: installed %s" % [E.company_name(c), G.item_name(G.line(c["spec"], t, k)["item_id"])])
				main.close_sheet()
				return true
			main.close_sheet()
	# hire people when they cost less than a third of the cash
	for t in c["fac"]:
		var F: Dictionary = c["fac"][t]
		for k in range(1, 4):
			if F["lv"][k - 1] > 0 and not F["mgr"][k - 1] and E.line_manager_price(c, t, k) <= cash / 3.0:
				main.open_sheet({"type": "line", "t": t, "k": k})
				ui()
				var b3 := cash
				if press(main.sheet_box, "Hire operator"):
					buy_log("operator", b3 - float(c["cash"]), b3)
					main.close_sheet()
					return true
				main.close_sheet()
		for which in ["qa", "ship"]:
			if not F[which + "_mgr"] and E.logistics_manager_price(c, t) <= cash / 3.0:
				main.open_sheet({"type": "logi", "t": t})
				ui()
				var b4 := cash
				if press(main.sheet_box, "Hire manager"):
					buy_log("manager", b4 - float(c["cash"]), b4)
					main.close_sheet()
					return true
				main.close_sheet()
	return false


func try_research() -> bool:
	var c := co()
	if not c["research_active"].is_empty():
		if c["research_active"]["mode"] == "puzzle":
			return await solve(c["research_active"]["id"])
		return false
	for r in G.research_template:
		var rid: String = r["rid"]
		if E.research_state(c, rid) != "available":
			continue
		var pp: float = E.research_price(c, rid, "puzzle")
		if pp > float(c["cash"]) * 0.4:
			continue
		main.page = "research"
		ui()
		var before: float = c["cash"]
		if E.start_research(E.current, rid, "puzzle"):
			buy_log("research", before - float(c["cash"]), before)
			return await solve(rid)
	return false


func solve(rid: String) -> bool:
	## Play the puzzle through its view, like a person would.
	var c := co()
	var r: Dictionary = G.research(c["spec"], rid)
	main.page = "research"
	ui()
	main.open_research_puzzle(rid)
	await process_frame
	var view: Control = main.overlay.get_child(main.overlay.get_child_count() - 1)
	var kind := str(r["puzzle"])
	var attempts := 0
	var secs := 0.0
	if puzzles.size() < 6 or rng.randf() < 0.1:
		await shot("puzzle_" + kind)
	match kind:
		"etch":
			attempts = 1
			while not view.pz.is_solved():
				for cell in view.pz.exposed:
					if view.pz.ruined:
						break
					if rng.randf() < 0.03:   # a slip onto the resist next door
						var slip: Vector2i = cell + [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)][rng.randi() % 4]
						view.scrape(slip)
					view.scrape(cell)
					secs += 0.6
				if view.pz.ruined:
					attempts += 1
					view.pz.reset()
					view.done = false
		"thermal_oxidation", "thermal_diffusion":
			# start in the middle; follow the hint on temperature first, then on time
			var lo := 0
			var hi: int = view.pz.temps.size() - 1
			var ti := (lo + hi) / 2
			var mi: int = view.pz.times.size() / 2
			var t_lo := 0
			var t_hi: int = view.pz.times.size() - 1
			var named: int = ThermalPuzzle.temp_in_name(str(r["name"]))
			if named > 0 and view.pz.temps.has(named):
				ti = view.pz.temps.find(named)
				lo = ti
				hi = ti
			while attempts < 30:
				attempts += 1
				secs += 8.0
				var res: Dictionary = view.fire_with(ti, mi)
				if res.is_empty() or res["ok"]:
					break
				var low: bool = res["value"] < view.pz.target_um
				if lo < hi:
					if low:
						lo = ti + 1
					else:
						hi = ti - 1
					if lo > hi:
						lo = hi
					ti = clampi((lo + hi) / 2, 0, view.pz.temps.size() - 1)
				else:
					if low:
						t_lo = mi + 1
					else:
						t_hi = mi - 1
					if t_lo > t_hi:
						# out of time steps: nudge temperature and start over on time
						ti = clampi(ti + (1 if low else -1), 0, view.pz.temps.size() - 1)
						lo = ti
						hi = ti
						t_lo = 0
						t_hi = view.pz.times.size() - 1
					mi = clampi((t_lo + t_hi) / 2, 0, view.pz.times.size() - 1)
		_:
			attempts = 1
			secs = 40.0 + rng.randf() * 40.0
			E.complete_research(E.current)
			main._clear_overlay()
	for i in range(30):
		await process_frame
	if not co()["research_done"].has(rid):
		E.complete_research(E.current)
		main._clear_overlay()
	puzzles.append({"kind": kind, "attempts": attempts, "secs": secs, "name": r["name"]})
	advance(secs, true)
	L("solved %s (%s, %d tries, %ds)" % [r["name"], kind, attempts, int(secs)])
	main.page = "factory"
	ui()
	return true


func try_found() -> bool:
	if E.companies.size() >= E.max_companies():
		return false
	var cost: float = E.next_found_cost()
	if E.total_cash() < cost:
		return false
	main.page = "group"
	ui()
	await shot("group_ready_to_found")
	# the Group page lists specializations best-first: take the top one
	var b := find_button(main.content, "Found ")
	if b == null:
		return false
	var label := str(b.text)
	b.emit_signal("pressed")
	await process_frame
	if not press(main.overlay, "Found it"):
		return false
	milestones["company %d" % E.companies.size()] = clock
	L("FOUNDED %s (cost %s)" % [label.substr(6), Fmt.money(cost)])
	main.page = "factory"
	ui()
	await shot("new_company")
	return true


func tap_arrow() -> bool:
	## Tap the cheapest green arrow anywhere in the building. Use Max when upgrades are cheap.
	var c := co()
	var cash: float = c["cash"]
	var best := {}
	var best_p := INF
	for t in c["fac"]:
		for k in range(1, 4):
			if c["fac"][t]["lv"][k - 1] > 0:
				var p: float = E.upgrade_price(c, t, k, 1)
				if p < best_p:
					best_p = p
					best = {"type": "line", "t": t, "k": k}
		for which in ["qa", "ship"]:
			var p2: float = E.logistics_price(c, t, which, 1)
			if p2 < best_p:
				best_p = p2
				best = {"type": which, "t": t}
	if best.is_empty() or best_p > cash:
		return false
	main.buy_mode = -1 if best_p < cash * 0.02 else 1
	var before := cash
	main.factory_view.buy_mode = main.buy_mode
	var name := "up_%d_%d" % [best["t"], best["k"]] if best["type"] == "line" else "up_%s_%d" % [best["type"], best["t"]]
	main.factory_view.refresh_layout()
	var node: Node = main.factory_view.get_node_or_null(name)
	if node:
		node.emit_signal("pressed")
	else:
		main.quick_buy(best)
	if float(c["cash"]) < before:
		buy_log("upgrade" if best["type"] == "line" else best["type"], before - float(c["cash"]), before)
		return true
	return false


# ------------------------------------------------------------------ time
func advance(seconds: float, online: bool) -> void:
	var steps := int(seconds)
	for i in range(steps):
		E.online = online
		E.tick(1.0)
		clock += 1.0
		if online:
			online_s += 1.0
			for t in co()["fac"]:
				var f: Dictionary = E.flow(co(), t, true)
				if t == co()["fac"].size() - 1:
					limits[f["limit"]] += 1.0


func session(minutes: float) -> void:
	var end := clock + minutes * 60.0
	var decisions := 0
	while clock < end:
		var acted := false
		if await try_found():
			acted = true
		elif try_big_things():
			acted = true
		elif await try_research():
			acted = true
		elif tap_arrow():
			acted = true
		if acted:
			if _wait_start >= 0.0:
				waits.append(clock - _wait_start)
				_wait_start = -1.0
		elif _wait_start < 0.0:
			_wait_start = clock
		decisions += 1
		if decisions % 25 == 0:
			await process_frame
		advance(2.0 + rng.randf() * 1.5, true)
		for m in [2, 10, 30]:
			if not milestones.has("shot%d" % m) and online_s >= m * 60:
				milestones["shot%d" % m] = clock
				main.page = "factory"
				main.scroll.scroll_vertical = 0
				await shot("after_%dmin" % m)
	if _wait_start >= 0.0:
		waits.append(clock - _wait_start)
		_wait_start = -1.0
	E.save_game()


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
	if args.size() > 1:
		spec = args[1]
	if args.size() > 2:
		days = int(args[2])
	rng.seed = 2026
	DirAccess.make_dir_recursive_absolute(out_dir)
	DisplayServer.window_set_size(Vector2i(720, 1280))
	await process_frame
	E = root.get_node("Economy")
	G = root.get_node("GameData")
	E.set_process(false)
	E.reset_save()
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await shot("start")
	press(main.content, "Found " + E.company_name({"spec": spec}))
	await shot("day_one")
	press(main.overlay, "Let's build")
	L("founded %s with %s" % [E.company_name(co()), Fmt.money(co()["cash"])])
	var sched: Array = []
	for d in range(days):
		for p in G.raw["profile"]:
			if (d == 0 and p["day_type"] == "Day1") or (d > 0 and p["day_type"] == "Daily"):
				sched.append([d * 86400.0 + float(p["start"]) * 3600.0, float(p["length"])])
	var first: float = sched[0][0]
	clock = first
	for i in range(sched.size()):
		var s: Array = sched[i]
		if s[0] > clock:
			var gap: float = s[0] - clock
			var rep: Dictionary = E.apply_offline(gap)
			offline_total += float(rep.get("gain", 0.0))
			clock = s[0]
			if i == 1 or i == sched.size() - 1:
				main._show_welcome_back(rep)
				await shot("welcome_back_%d" % i)
				main._clear_overlay()
			L("back after %s, offline gain %s" % [Fmt.duration(gap), Fmt.money(rep.get("gain", 0.0))])
		await session(s[1])
		L("session %d done: %s, %s while playing" % [i + 1, Fmt.money(E.total_cash()), Fmt.rate(E.group_income(true))])
		if i == 2 or i == sched.size() - 1:
			main.page = "factory"
			main.scroll.scroll_vertical = 0
			await shot("end_session_%d" % (i + 1))
	main.page = "group"
	await shot("group_final")
	main.page = "supply"
	await shot("supply_final")
	main.page = "research"
	await shot("research_final")
	# ---------------- summary
	var f := FileAccess.open(out_dir.path_join("summary.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify({"spec": spec, "days": days, "clock": clock - first, "online_s": online_s, "purchases": purchases,
		"waits": waits, "limits": limits, "puzzles": puzzles, "milestones": milestones, "companies": E.companies.size(),
		"group_income": E.group_income(true), "offline_total": offline_total, "lifetime": E.lifetime_earned, "log": log_lines, "start": first}))
	quit()
