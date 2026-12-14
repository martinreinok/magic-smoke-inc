extends SceneTree
## Four candidate visual loops, drawn from a real simulator state, for side-by-side comparison.
##   godot --path game --rendering-driver opengl3 -s res://tests/proto_layouts.gd -- <out_dir>
## A: building cross-section (each line a floor, QA lift, shipping dock, receiving on the roof)
## B: horizontal factory hall (scroll sideways along one conveyor)
## C: snake-conveyor diorama (one room, belts zig-zag through the lines)
## D: group map (companies as buildings, trucks carrying parts between them)

var out_dir := "user://proto"
const W := 720.0
const H := 1280.0
const TOP := 150.0
const BOT := 1170.0


class Proto extends Control:
	var mode := "A"
	var t := 0.0
	var E: Node
	var G: Node
	var ci_idx := 0
	var fac := 1

	func stage(lv: int) -> int:
		return 0 if lv < 10 else (1 if lv < 50 else (2 if lv < 150 else 3))

	func _draw() -> void:
		draw_rect(Rect2(0, 0, W, H), Color("12141c"))
		var c: Dictionary = E.companies[ci_idx]
		match mode:
			"A": _a(c)
			"B": _b(c)
			"C": _c(c)
			"D": _d()
		_hud(c)

	# ------------------------------------------------ shared HUD (same in every prototype)
	func _hud(c: Dictionary) -> void:
		draw_rect(Rect2(0, 0, W, TOP), Color("1c2030"))
		var f := ThemeDB.fallback_font
		draw_string(f, Vector2(24, 44), E.company_name(c), HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("c9ccd6"))
		draw_string(f, Vector2(24, 92), Fmt.money(c["cash"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 44, Color("e8b04a"))
		draw_string(f, Vector2(24, 128), Fmt.rate(E.income(c, true)), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color("8d93a5"))
		draw_string(f, Vector2(470, 60), "Prototype " + mode, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color("3fb97a"))
		draw_rect(Rect2(0, BOT, W, H - BOT), Color("1c2030"))
		var tabs := ["Factory", "Supply", "Research", "Group", "Team"]
		for i in range(5):
			draw_string(f, Vector2(18 + i * 142, 1232), tabs[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("e8b04a") if (i == 0 and mode != "D") or (i == 3 and mode == "D") else Color("e9ecf3"))

	func _badge(x: float, y: float, text: String, col: Color) -> void:
		var f := ThemeDB.fallback_font
		var w := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x + 20
		Art.R(self, x, y, w, 30, col, 10)
		draw_string(f, Vector2(x + 10, y + 22), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("0b0d12"))

	func _up_button(x: float, y: float, afford: bool) -> void:
		Art.C(self, x, y, 24, Color("3fb97a") if afford else Color("4a505e"), 2.5)
		Art.P(self, Art.pts([x - 10, y + 5, x, y - 9, x + 10, y + 5]), Color("e9ecf3"), 0)
		draw_rect(Rect2(x - 4, y + 3, 8, 9), Color("e9ecf3"))

	func _label(x: float, y: float, text: String, size := 18, col := Color("e9ecf3")) -> void:
		var f := ThemeDB.fallback_font
		draw_string(f, Vector2(x + 1, y + 1), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(0, 0, 0, 0.7))
		draw_string(f, Vector2(x, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)

	func _theme() -> String:
		return str(G.facility(E.companies[ci_idx]["spec"], fac).get("theme", "factory"))

	func _fa() -> Dictionary:
		return G.facility(E.companies[ci_idx]["spec"], fac)

	# ------------------------------------------------ A: building cross-section
	func _a(c: Dictionary) -> void:
		var F: Dictionary = c["fac"][fac]
		var fl: Dictionary = E.flow(c, fac, true)
		var accent: Color = Art.SPEC_COLOR[c["spec"]]
		# roof: receiving dock with incoming parts
		var y := TOP
		draw_rect(Rect2(0, y, W, 130), Color("20304a"))
		for i in range(6):
			Art.C(self, 60 + i * 120, y + 20 + (i % 2) * 14, 2, Color(1, 1, 1, 0.5), 0)
		Art.R(self, 0, y + 96, W, 34, Color("3a3e49"), 0)
		_label(20, y + 32, "RECEIVING", 18, Color("8d93a5"))
		var parts: Array = E.sourcing(G.line(c["spec"], fac, 1)) + E.sourcing(G.line(c["spec"], fac, 2))
		var shown := {}
		var px := 20.0
		for r in parts:
			if shown.has(r["item"]) or px > 560:
				continue
			shown[r["item"]] = true
			Art.R(self, px, y + 48, 54, 50, Color("b98a52"), 3)
			Art.item(self, r["item"], Rect2(px + 4, y + 50, 46, 44))
			var own: float = r["share"]
			draw_rect(Rect2(px, y + 100, 54, 6), Color("4a505e"))
			draw_rect(Rect2(px, y + 100, 54 * own, 6), Color("3fb97a"))
			px += 62
		var tx := 600.0 + sin(t * 0.6) * 20
		Art.R(self, tx, y + 54, 100, 42, Color("cfd3db"), 4)
		Art.C(self, tx + 22, y + 98, 9, Color("23262d"))
		Art.C(self, tx + 80, y + 98, 9, Color("23262d"))
		y += 130
		# floors: one per line
		var fh := 232.0
		for k in range(1, 4):
			var r := Rect2(0, y, 590, fh)
			ArtWorld.room(self, _theme(), r, t, 0.12)
			var lv: int = F["lv"][k - 1]
			var ln: Dictionary = G.line(c["spec"], fac, k)
			if lv > 0:
				ArtWorld.machine(self, str(ln["machine"]), Rect2(10, y + 22, 300, 200), stage(lv), t + k, ln["item_id"], true, Transform2D.IDENTITY, accent)
				var n := 1 + stage(lv)
				for j in range(n):
					var p := fmod(t * 0.25 + j / float(n), 1.0)
					var walk_x := 330 + p * 230
					Art.person(self, Vector2(walk_x, y + fh - 26), 86, "worker", k * 10 + j, t, true, ln["item_id"])
				if F["mgr"][k - 1]:
					Art.person(self, Vector2(300, y + fh - 26), 92, "manager", k, t, false)
				_badge(14, y + 10, "Lv %d" % lv, Color("e8b04a"))
				_label(110, y + 32, G.item_name(ln["item_id"]), 18)
				_label(380, y + 60, Fmt.rate(E.line_income(c, fac, k)), 20, Color("3fb97a"))
				_up_button(540, y + 40, E.upgrade_price(c, fac, k, 1) <= c["cash"])
			else:
				draw_rect(r, Color(0, 0, 0, 0.55))
				_label(180, y + fh / 2, "Install line %d" % k, 24, Color("e8b04a"))
			draw_rect(Rect2(0, y + fh - 4, 590, 4), Color("0b0d12"))
			y += fh
		# QA lift shaft on the right
		var shaft_top := TOP + 130
		draw_rect(Rect2(590, shaft_top, 130, y - shaft_top), Color("2a2e38"))
		for xx in [600, 708]:
			draw_rect(Rect2(xx, shaft_top, 6, y - shaft_top + 200), Color("4a505e"))
		var cab_y := shaft_top + (sin(t * 0.8) * 0.5 + 0.5) * (y - shaft_top - 60) + 40
		Art.R(self, 608, cab_y, 100, 80, Color("e8b04a"), 4)
		for j in range(2):
			Art.R(self, 620 + j * 40, cab_y + 36, 34, 34, Color("b98a52"), 3)
		_label(606, shaft_top + 26, "QA lift", 18, Color("e8b04a"))
		# ground floor: QA station + shipping
		ArtWorld.room(self, _theme(), Rect2(0, y, W, BOT - y), t, 0.14)
		ArtWorld.station(self, str(_fa().get("qa_art", "qa_bench")), Rect2(470, y + 10, 240, 210), stage(F["qa"]), t, true, Transform2D.IDENTITY, accent)
		ArtWorld.station(self, str(_fa().get("ship_art", "ship_van")), Rect2(10, y + 10, 260, 210), stage(F["ship"]), t, true, Transform2D.IDENTITY, accent)
		Art.person(self, Vector2(330 + sin(t) * 40, BOT - 30), 86, "driver", 3, t, true, "box")
		_badge(470, y + 8, "QA Lv %d" % F["qa"], Color("e9ecf3"))
		_badge(14, y + 8, "Ship Lv %d" % F["ship"], Color("e9ecf3"))
		if fl["limit"] != "production":
			_badge(250, y + 60, "Bottleneck: " + ("QA" if fl["limit"] == "qa" else "Shipping"), Color("e5604d"))

	# ------------------------------------------------ B: horizontal hall
	func _b(c: Dictionary) -> void:
		var F: Dictionary = c["fac"][fac]
		var accent: Color = Art.SPEC_COLOR[c["spec"]]
		var scroll := 260.0
		var hy := TOP + 60
		var hh := 560.0
		ArtWorld.room(self, _theme(), Rect2(0, hy, W, hh), t, 0.14)
		draw_set_transform(Vector2(-scroll, 0))
		var floor_y := hy + hh * 0.86
		# one conveyor through everything
		var total := 1900.0
		draw_rect(Rect2(0, floor_y - 60, total, 14), Color("2f333c"))
		for i in range(int(total / 40)):
			var bx := fmod(i * 40 + t * 60, total)
			draw_rect(Rect2(bx, floor_y - 57, 16, 8), Color("4a505e"))
		Art.R(self, 20, floor_y - 260, 200, 200, Color("3a3e49"), 4)
		_label(40, floor_y - 230, "Receiving", 20, Color("8d93a5"))
		for k in range(1, 4):
			var x := 260 + (k - 1) * 380
			var lv: int = F["lv"][k - 1]
			var ln: Dictionary = G.line(c["spec"], fac, k)
			if lv > 0:
				ArtWorld.machine(self, str(ln["machine"]), Rect2(x, floor_y - 300, 340, 260), stage(lv), t + k, ln["item_id"], true, Transform2D.IDENTITY, accent)
				_badge(x, floor_y - 340, "Lv %d  %s" % [lv, G.item_name(ln["item_id"])], Color("e8b04a"))
				Art.person(self, Vector2(x + 300, floor_y), 100, "operator" if F["mgr"][k - 1] else "worker", k, t, false)
		for i in range(10):
			var px := fmod(t * 60 + i * 190, total)
			Art.item(self, G.line(c["spec"], fac, 1 + i % 3)["item_id"], Rect2(px, floor_y - 92, 34, 34))
		ArtWorld.station(self, str(_fa().get("qa_art")), Rect2(1400, floor_y - 280, 260, 240), stage(F["qa"]), t, true)
		ArtWorld.station(self, str(_fa().get("ship_art")), Rect2(1680, floor_y - 280, 260, 240), stage(F["ship"]), t, true)
		draw_set_transform(Vector2.ZERO)
		# minimap
		var my := hy + hh + 20
		Art.R(self, 20, my, W - 40, 60, Color("1c2030"), 8)
		draw_rect(Rect2(20 + scroll / total * (W - 40), my + 6, 720.0 / total * (W - 40), 48), Color(0.9, 0.7, 0.3, 0.35))
		_label(30, my + 38, "Receiving  ·  Line 1  ·  Line 2  ·  Line 3  ·  QA  ·  Shipping", 18, Color("8d93a5"))
		# selected machine sheet
		var sy := my + 80
		Art.R(self, 20, sy, W - 40, BOT - sy - 20, Color("252b3e"), 14)
		var ln2: Dictionary = G.line(c["spec"], fac, 1)
		Art.item(self, ln2["item_id"], Rect2(40, sy + 20, 90, 90))
		_label(150, sy + 50, G.item_name(ln2["item_id"]) + "  ·  Lv %d" % F["lv"][0], 22)
		_label(150, sy + 84, Fmt.rate(E.line_income(c, fac, 1)), 20, Color("3fb97a"))
		Art.R(self, 40, sy + 130, W - 80, 64, Color("3fb97a"), 10)
		_label(60, sy + 172, "Upgrade +1   " + Fmt.money(E.upgrade_price(c, fac, 1, 1)), 24, Color("0b0d12"))

	# ------------------------------------------------ C: snake conveyor diorama
	func _c(c: Dictionary) -> void:
		var F: Dictionary = c["fac"][fac]
		var accent: Color = Art.SPEC_COLOR[c["spec"]]
		ArtWorld.room(self, _theme(), Rect2(0, TOP, W, BOT - TOP), t, 0.03)
		var rows := [TOP + 250, TOP + 520, TOP + 790]
		# belts: row k runs left->right (odd) or right->left, connected at the ends
		for k in range(3):
			var by: float = rows[k]
			draw_rect(Rect2(40, by, 640, 16), Color("2f333c"))
			for i in range(20):
				var dir := 1.0 if k % 2 == 0 else -1.0
				var bx := 40 + fmod(i * 32 + dir * t * 50 + 6400, 640)
				draw_rect(Rect2(bx, by + 4, 14, 8), Color("4a505e"))
			if k < 2:
				var ex := 664.0 if k % 2 == 0 else 40.0
				draw_rect(Rect2(ex, by, 16, rows[k + 1] - by + 16), Color("2f333c"))
			var lv: int = F["lv"][k]
			var ln: Dictionary = G.line(c["spec"], fac, k + 1)
			var mx := 60.0 if k % 2 == 0 else 330.0
			if lv > 0:
				ArtWorld.machine(self, str(ln["machine"]), Rect2(mx, by - 200, 300, 200), stage(lv), t + k, ln["item_id"], true, Transform2D.IDENTITY, accent)
				_badge(mx, by - 236, "Lv %d" % lv, Color("e8b04a"))
				for i in range(4):
					var dir2 := 1.0 if k % 2 == 0 else -1.0
					var px := 40 + fmod(i * 160 + dir2 * t * 50 + 6400, 620)
					Art.item(self, ln["item_id"], Rect2(px, by - 30, 32, 32))
		Art.R(self, 40, TOP + 12, 200, 60, Color("3a3e49"), 6)
		_label(56, TOP + 50, "Parts in ↓", 20, Color("8d93a5"))
		ArtWorld.station(self, str(_fa().get("qa_art")), Rect2(60, BOT - 200, 220, 190), stage(F["qa"]), t, true)
		ArtWorld.station(self, str(_fa().get("ship_art")), Rect2(420, BOT - 200, 260, 190), stage(F["ship"]), t, true)

	# ------------------------------------------------ D: group map
	func _d() -> void:
		draw_rect(Rect2(0, TOP, W, BOT - TOP), Color("2c3a2e"))
		for i in range(4):
			draw_rect(Rect2(0, TOP + 140 + i * 230, W, 34), Color("3a3e49"))
			for j in range(12):
				draw_rect(Rect2(j * 64 + 10, TOP + 155 + i * 230, 30, 4), Color("e8d27a"))
		draw_rect(Rect2(340, TOP, 40, BOT - TOP), Color("3a3e49"))
		var lots := [Vector2(30, TOP + 10), Vector2(400, TOP + 10), Vector2(30, TOP + 240), Vector2(400, TOP + 240), Vector2(30, TOP + 470), Vector2(400, TOP + 470), Vector2(30, TOP + 700)]
		var specs: Array = G.spec_ids()
		var pos := {}
		for i in range(7):
			var sp: String = specs[i]
			var p: Vector2 = lots[i]
			pos[sp] = p + Vector2(140, 130)
			var idx: int = E.company_index(sp)
			if idx >= 0:
				var co: Dictionary = E.companies[idx]
				var tier: int = co["fac"].size() - 1
				ArtWorld.building(self, str(G.facility(sp, tier)["theme"]), sp, Rect2(p.x, p.y, 290, 130), t, true)
				_label(p.x + 10, p.y + 22, G.spec_name(sp), 18)
			else:
				Art.R(self, p.x + 40, p.y + 40, 210, 80, Color(0.2, 0.25, 0.2), 6)
				_label(p.x + 56, p.y + 76, "For sale: " + G.spec_name(sp).split(" ")[0], 18, Color("8d93a5"))
		Art.R(self, 420, TOP + 720, 270, 150, Color("2b4a6a"), 8)
		_label(440, TOP + 760, "Outside suppliers", 20, Color("c9ccd6"))
		_label(440, TOP + 790, "(everything you don't make)", 16, Color("8d93a5"))
		var sh: Dictionary = E.shares(true)
		var n := 0
		for item in sh:
			var maker: String = G.producer_spec(item)
			for co in E.companies:
				if co["spec"] == maker:
					continue
				var a: Vector2 = pos[maker]
				var b: Vector2 = pos[co["spec"]]
				var p2 := fmod(t * 0.15 + n * 0.37, 1.0)
				var q := a.lerp(b, p2)
				Art.R(self, q.x - 22, q.y - 14, 44, 28, Art.SPEC_COLOR[maker], 4)
				Art.item(self, item, Rect2(q.x - 14, q.y - 12, 26, 24))
				n += 1
				break
		for i in range(3):
			var q2 := Vector2(560, TOP + 720).lerp(pos[E.companies[0]["spec"]], fmod(t * 0.12 + i * 0.33, 1.0))
			Art.R(self, q2.x - 22, q2.y - 14, 44, 28, Color("8a93a6"), 4)


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
	DirAccess.make_dir_recursive_absolute(out_dir)
	await process_frame
	var E: Node = root.get_node("Economy")
	var G: Node = root.get_node("GameData")
	E.set_process(false)
	var data: Dictionary = JSON.parse_string(FileAccess.open("res://tests/parity_expected.json", FileAccess.READ).get_as_text())
	var vp := SubViewport.new()
	vp.size = Vector2i(int(W), int(H))
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var p := Proto.new()
	p.E = E
	p.G = G
	p.size = Vector2(W, H)
	vp.add_child(p)
	for job in [["A", 3, 0, 1], ["B", 3, 0, 1], ["C", 3, 0, 1], ["D", 4, 0, 1], ["A", 2, 0, 0], ["A", 4, 1, 2]]:
		E.from_dict({"version": 2, "companies": data["cases"][job[1]]["companies"], "current": 0})
		p.mode = job[0]
		p.ci_idx = job[2]
		p.fac = min(job[3], E.companies[job[2]]["fac"].size() - 1)
		for fr in range(12):
			p.t = 2.0 + fr * 0.25
			p.queue_redraw()
			await process_frame
			await process_frame
			vp.get_texture().get_image().save_png(out_dir.path_join("%s_%d_%02d.png" % [job[0], job[1], fr]))
		print("saved ", job)
	quit()
