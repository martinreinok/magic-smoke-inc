class_name Art
extends RefCounted
## Procedural flat-2D art. One visual language for the whole game:
##   * dark outline (2 units), flat base colour, a lighter strip on top, a darker strip below;
##   * drawn in a fixed local space (items 100×100, machines 200×150) and scaled to fit;
##   * deterministic: the same key and id always give the same picture (variations are seeded).
## Keys come from the data: items[].icon, lines[].machine, facilities[].theme/qa_art/ship_art,
## research[].icon. ArtWorld (art_world.gd) draws machines, rooms and buildings with these primitives.

const OUT := Color("0b0d12")
const COPPER := Color("d08a4a")
const GOLD := Color("e2bd57")
const SILVER := Color("c3c9d4")
const STEEL := Color("8a93a6")
const STEEL_D := Color("5b6375")
const CHIP := Color("2a2d35")
const CHIP_HI := Color("3d414d")
const PCB := Color("2f7d4a")
const PCB_BLUE := Color("2b5aa8")
const PCB_BLACK := Color("2a2438")
const FR4 := Color("c9a66b")
const SILICON := Color("8f9bb8")
const WHITE := Color("e6e9ef")
const BEIGE := Color("d9c9a3")
const WOOD := Color("9c6b43")
const ORANGE := Color("e8873a")
const YELLOW := Color("f2c14e")
const RED := Color("e5604d")
const BLUE := Color("3d7bd9")
const TEAL := Color("38b2ac")
const PURPLE := Color("8a6fd6")
const GREEN := Color("3fb97a")
const GLASS := Color(0.62, 0.85, 1.0, 0.35)
const LED_ON := Color("7dff9a")
const SKIN := [Color("f1c7a1"), Color("d9a47c"), Color("b07a52"), Color("7d5236"), Color("f5d6b8")]
const HAIR := [Color("2b2118"), Color("5a3a22"), Color("c99a4a"), Color("8a8f99"), Color("1c1c20"), Color("a14b2a")]
const PAINT := [RED, ORANGE, YELLOW, GREEN, TEAL, BLUE, PURPLE, Color("e06aa5")]
## colour of each specialization (signs, flags, chips on the map)
const SPEC_COLOR := {"audio": ORANGE, "drones": TEAL, "compute": BLUE, "pcb": GREEN, "passives": Color("c9925a"), "memory": PURPLE, "semis": RED}

const ITEM_ARCHETYPES := ["laminate", "bottle", "spool", "case_alu", "case_plastic", "knobs", "wafer", "gas_bottle", "leadframe",
	"powder", "wire_coil", "battery", "battery_big", "motor", "cf_frame", "camera", "display", "heatsink", "radio", "lidar",
	"gearbox", "chassis", "fan", "pcb", "kit_th", "reel", "chip_to92", "chip_dip", "chip_to220", "chip_qfp", "chip_soc",
	"chip_fbga", "chip_bga", "chip_qfn", "pedal", "synth", "amp_head", "audio_iface", "monitors", "modeller", "console",
	"board", "drone", "gimbal", "controller_box", "robot_arm", "amr", "logic_analyser", "retro_computer", "ipc", "router",
	"server", "workstation", "stencil", "flex_pcb", "mcpcb", "rigidflex", "substrate", "resistor_ww", "toroid",
	"resistor_sip", "film_cap", "ferrite", "polycap", "die", "dimm", "diode_solar", "box"]
const ICONS := ["solder", "scope", "box", "rack", "code", "meter", "moon", "chip", "wave", "robot", "pid", "battery", "camera",
	"frame", "flag", "eye", "shield", "fleet", "book", "terminal", "jig", "fan", "iron", "rivet", "probe", "laser", "sort",
	"toroid", "clock", "furnace", "layers", "diamond", "flask", "trench", "polish"]

static var _sb: Dictionary = {}
static var _icons: Dictionary = {}


# ============================================================ primitives (local units)
static func lite(c: Color, f := 0.22) -> Color:
	return c.lightened(f)


static func dark(c: Color, f := 0.28) -> Color:
	return c.darkened(f)


static func _style(c: Color, rad: float, ow: float) -> StyleBoxFlat:
	var key := "%s|%.1f|%.1f" % [c.to_html(), rad, ow]
	if _sb.has(key):
		return _sb[key]
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(int(round(rad)))
	s.corner_detail = 6
	if ow > 0.0:
		s.border_color = OUT
		s.set_border_width_all(max(1, int(round(ow))))
	s.anti_aliasing = true
	_sb[key] = s
	return s


static func R(ci: CanvasItem, x: float, y: float, w: float, h: float, c: Color, rad := 3.0, ow := 2.0) -> void:
	## Shaded box: outline, base, light top strip, dark bottom strip.
	if w <= 0.0 or h <= 0.0:
		return
	ci.draw_style_box(_style(c, rad, ow), Rect2(x, y, w, h))
	var ins: float = max(ow, rad * 0.6)
	if w > 2.0 * ins + 1.0 and h > 6.0:
		var sh: float = min(h * 0.2, 5.0)
		ci.draw_rect(Rect2(x + ins, y + ow, w - 2.0 * ins, sh), lite(c, 0.18))
		ci.draw_rect(Rect2(x + ins, y + h - ow - sh * 0.8, w - 2.0 * ins, sh * 0.8), dark(c, 0.18))


static func F(ci: CanvasItem, x: float, y: float, w: float, h: float, c: Color, rad := 0.0) -> void:
	## Flat fill, no outline.
	if rad <= 0.0:
		ci.draw_rect(Rect2(x, y, w, h), c)
	else:
		ci.draw_style_box(_style(c, rad, 0.0), Rect2(x, y, w, h))


static func C(ci: CanvasItem, x: float, y: float, r: float, c: Color, ow := 2.0) -> void:
	ci.draw_circle(Vector2(x, y), r, c)
	if ow > 0.0:
		ci.draw_arc(Vector2(x, y), r, 0.0, TAU, 28, OUT, ow, true)


static func P(ci: CanvasItem, pts: PackedVector2Array, c: Color, ow := 2.0) -> void:
	ci.draw_colored_polygon(pts, c)
	if ow > 0.0:
		var loop := pts.duplicate()
		loop.append(pts[0])
		ci.draw_polyline(loop, OUT, ow, true)


static func L(ci: CanvasItem, x1: float, y1: float, x2: float, y2: float, c: Color, w := 2.0) -> void:
	ci.draw_line(Vector2(x1, y1), Vector2(x2, y2), c, w, true)


static func pts(a: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in range(0, a.size(), 2):
		out.append(Vector2(a[i], a[i + 1]))
	return out


static func fit(rect: Rect2, w: float, h: float) -> Transform2D:
	## local (0,0,w,h) -> rect, keeping proportions, centred
	var s: float = min(rect.size.x / w, rect.size.y / h)
	var off := rect.position + (rect.size - Vector2(w, h) * s) / 2.0
	return Transform2D(0.0, Vector2(s, s), 0.0, off)


static func rng_for(seed: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = seed
	return r


static func shadow(ci: CanvasItem, x: float, y: float, w: float) -> void:
	F(ci, x, y - 2.0, w, 5.0, Color(0, 0, 0, 0.28), 3.0)


# ============================================================ items (100×100)
static func item(ci: CanvasItem, item_id: String, rect: Rect2, parent := Transform2D.IDENTITY) -> void:
	item_key(ci, icon_of(item_id), hash(item_id), rect, parent)


static func icon_of(item_id: String) -> String:
	if _icons.is_empty():
		var gd: Node = (Engine.get_main_loop() as SceneTree).root.get_node_or_null("GameData")
		if gd:
			for k in gd.items:
				_icons[k] = str(gd.items[k].get("icon", "box"))
	return _icons.get(item_id, "box")


static func item_key(ci: CanvasItem, key: String, seed: int, rect: Rect2, parent := Transform2D.IDENTITY) -> void:
	ci.draw_set_transform_matrix(parent * fit(rect, 100, 100))
	var parts := key.split(":")
	var a := parts[0]
	var p := parts[1] if parts.size() > 1 else ""
	var g := rng_for(seed)
	_item(ci, a, p, g)
	ci.draw_set_transform_matrix(parent)


static func _item(ci: CanvasItem, a: String, p: String, g: RandomNumberGenerator) -> void:
	match a:
		# ---------------------------------------------------- materials
		"laminate":
			for i in range(3):
				R(ci, 14 + i * 4, 30 + i * 8, 64, 34, [FR4, Color("b8955c"), FR4][i], 2)
			R(ci, 22, 46, 64, 34, COPPER, 2)
			L(ci, 30, 52, 60, 52, lite(COPPER, 0.4), 3)
		"bottle":
			R(ci, 40, 12, 20, 12, Color("2a2d35"), 2)
			R(ci, 30, 22, 40, 64, Color("7a4a24"), 8)
			R(ci, 34, 42, 32, 24, WHITE, 2)
			L(ci, 38, 50, 62, 50, RED, 3)
			L(ci, 38, 57, 56, 57, STEEL_D, 2)
		"gas_bottle":
			R(ci, 44, 8, 12, 10, STEEL, 2)
			R(ci, 38, 16, 24, 8, STEEL_D, 2)
			R(ci, 32, 22, 36, 70, [BLUE, GREEN, YELLOW, WHITE][g.randi() % 4], 14)
			F(ci, 36, 46, 28, 6, Color(1, 1, 1, 0.4))
		"spool":
			C(ci, 50, 50, 36, Color("39404d"))
			C(ci, 50, 50, 28, SILVER, 1.5)
			for r in [24, 20, 16]:
				ci.draw_arc(Vector2(50, 50), r, 0, TAU, 24, lite(SILVER, 0.3), 2, true)
			C(ci, 50, 50, 9, Color("39404d"))
			C(ci, 50, 50, 4, OUT, 0)
		"case_alu":
			R(ci, 18, 26, 64, 52, SILVER, 5)
			for x in [32, 50, 68]:
				C(ci, x, 42, 4, dark(SILVER, 0.4), 1.5)
			F(ci, 24, 60, 52, 3, dark(SILVER, 0.2))
		"case_plastic":
			R(ci, 16, 34, 68, 40, Color("2f333c"), 12)
			R(ci, 22, 26, 56, 16, Color("3b404b"), 8)
			C(ci, 30, 54, 3, OUT, 0)
			C(ci, 70, 54, 3, OUT, 0)
		"knobs":
			_knob(ci, 32, 40, 13, Color("1f2229"))
			_knob(ci, 64, 36, 10, Color("e6e9ef"))
			R(ci, 22, 64, 16, 14, SILVER, 4)
			C(ci, 30, 71, 4, OUT, 0)
			R(ci, 50, 60, 30, 20, STEEL_D, 4)
			C(ci, 65, 70, 7, SILVER, 2)
		"wafer":
			_wafer(ci, 50, 52, 38, g)
		"leadframe":
			R(ci, 10, 38, 80, 26, COPPER, 1)
			for i in range(6):
				F(ci, 16 + i * 12, 44, 6, 14, Color("1c2030"))
		"powder":
			R(ci, 30, 18, 40, 12, Color("3b404b"), 3)
			R(ci, 26, 28, 48, 60, GLASS, 8)
			F(ci, 30, 52, 40, 32, Color("f1eee6"), 6)
			R(ci, 32, 40, 36, 12, YELLOW, 2)
		"wire_coil":
			for i in range(6):
				ci.draw_arc(Vector2(50, 50), 30 - i * 3, 0, TAU, 28, [COPPER, lite(COPPER, 0.2)][i % 2], 4, true)
			C(ci, 50, 50, 10, Color("39404d"))
		"battery", "battery_big":
			var w := 60 if a == "battery" else 72
			R(ci, 50 - w / 2.0, 30, w, 42, Color("3a6fd0") if a == "battery" else Color("5b6375"), 5)
			R(ci, 50 - w / 2.0 + 6, 40, w - 12, 12, WHITE, 2)
			F(ci, 50 - w / 2.0 + 10, 44, (w - 20) * 0.7, 4, GREEN)
			L(ci, 50 + w / 2.0, 40, 90, 34, RED, 3)
			L(ci, 50 + w / 2.0, 46, 90, 44, OUT, 3)
		"motor":
			R(ci, 26, 30, 48, 46, Color("2f333c"), 8)
			for x in [34, 44, 54, 64]:
				F(ci, x, 36, 4, 34, Color("4a505e"))
			R(ci, 22, 72, 56, 8, RED, 3)
			R(ci, 46, 18, 8, 14, SILVER, 2)
		"cf_frame":
			_xframe(ci, 50, 50, 36, Color("23262d"))
			R(ci, 36, 38, 28, 24, Color("3a3e49"), 4)
			for c in [[14, 14], [86, 14], [14, 86], [86, 86]]:
				C(ci, c[0], c[1], 6, Color("3a3e49"), 1.5)
		"camera":
			R(ci, 28, 30, 44, 40, Color("23262d"), 6)
			C(ci, 50, 50, 14, Color("1a1c22"))
			C(ci, 50, 50, 8, Color("3a6fd0"), 1.5)
			C(ci, 47, 47, 3, Color(1, 1, 1, 0.7), 0)
		"display":
			R(ci, 14, 26, 72, 46, Color("1f2229"), 4)
			F(ci, 18, 30, 64, 38, Color("2b5aa8"))
			F(ci, 22, 34, 30, 6, Color(1, 1, 1, 0.35))
			R(ci, 40, 72, 20, 6, STEEL_D, 2)
		"heatsink":
			R(ci, 18, 62, 64, 14, SILVER, 2)
			for i in range(7):
				R(ci, 20 + i * 9, 22, 6, 42, SILVER, 1, 1.5)
		"radio":
			R(ci, 22, 40, 50, 34, PCB_BLUE, 3)
			R(ci, 30, 46, 22, 20, SILVER, 2)
			L(ci, 64, 40, 80, 14, OUT, 4)
			L(ci, 64, 40, 80, 14, STEEL, 2)
		"lidar":
			R(ci, 30, 24, 40, 56, Color("2f333c"), 8)
			F(ci, 32, 40, 36, 12, Color("c93a3a"))
			F(ci, 34, 43, 32, 3, Color(1, 0.6, 0.6, 0.8))
		"gearbox":
			R(ci, 22, 32, 56, 40, Color("2f333c"), 5)
			_gear(ci, 50, 30, 12, WHITE, 8)
			C(ci, 50, 30, 4, OUT, 0)
		"chassis":
			R(ci, 14, 34, 72, 26, STEEL, 4)
			for x in [26, 74]:
				C(ci, x, 66, 12, Color("23262d"))
				C(ci, x, 66, 5, SILVER, 1.5)
		"fan":
			R(ci, 18, 18, 64, 64, Color("2f333c"), 8)
			C(ci, 50, 50, 26, Color("1a1c22"), 1.5)
			for i in range(5):
				var an := i * TAU / 5.0
				P(ci, pts([50, 50, 50 + cos(an) * 24, 50 + sin(an) * 24, 50 + cos(an + 0.7) * 22, 50 + sin(an + 0.7) * 22]), Color("4a505e"), 1)
			C(ci, 50, 50, 7, STEEL, 1.5)
		# ---------------------------------------------------- components
		"pcb":
			_pcb(ci, int(p) if p != "" else 2, g)
		"kit_th":
			R(ci, 18, 18, 64, 68, Color(0.85, 0.92, 1.0, 0.3), 6)
			L(ci, 18, 28, 82, 28, Color(0.9, 0.2, 0.2, 0.8), 3)
			for i in range(4):
				_resistor(ci, 30 + (i % 2) * 34, 44 + int(i / 2) * 22, g)
		"reel":
			var col := BLUE if p == "hd" else WHITE
			C(ci, 50, 50, 40, col)
			C(ci, 50, 50, 30, dark(col, 0.15), 0)
			for r in [27, 23, 19]:
				ci.draw_arc(Vector2(50, 50), r, 0, TAU, 28, Color("e2d6b4"), 3, true)
			C(ci, 50, 50, 10, col)
			C(ci, 50, 50, 4, OUT, 0)
			for i in range(3):
				var an := i * TAU / 3.0 + 0.5
				C(ci, 50 + cos(an) * 34, 50 + sin(an) * 34, 4, dark(col, 0.3), 0)
		"chip_to92":
			P(ci, pts([32, 56, 32, 30, 40, 22, 60, 22, 68, 30, 68, 56]), CHIP)
			F(ci, 36, 28, 26, 3, CHIP_HI)
			for x in [40, 50, 60]:
				R(ci, x - 2, 56, 4, 26, SILVER, 1, 1.5)
		"chip_dip":
			var n := int(p.trim_suffix("w")) if p != "" else 8
			_dip(ci, n, p.ends_with("w"))
		"chip_to220":
			R(ci, 30, 12, 40, 28, SILVER, 3)
			C(ci, 50, 24, 6, Color("1c2030"))
			R(ci, 28, 36, 44, 34, CHIP, 3)
			for x in [38, 50, 62]:
				R(ci, x - 3, 68, 6, 22, SILVER, 1, 1.5)
		"chip_qfp":
			_qfp(ci, int(p) if p != "" else 48)
		"chip_soc":
			R(ci, 14, 14, 72, 72, PCB, 4)
			R(ci, 24, 24, 52, 52, SILVER, 6)
			F(ci, 30, 30, 40, 4, lite(SILVER, 0.3))
			F(ci, 32, 56, 36, 3, STEEL_D)
			F(ci, 32, 62, 24, 3, STEEL_D)
		"chip_fbga":
			if p == "stack":
				R(ci, 22, 28, 56, 44, PCB, 3)
				R(ci, 28, 22, 44, 36, CHIP, 3)
				R(ci, 32, 18, 36, 30, CHIP_HI, 3)
			else:
				R(ci, 18, 30, 64, 40, PCB, 3)
				R(ci, 24, 34, 52, 32, CHIP, 3)
				F(ci, 30, 40, 22, 3, CHIP_HI)
		"chip_bga":
			R(ci, 12, 12, 76, 76, PCB, 4)
			for i in range(8):
				for j in range(8):
					if i in [0, 7] or j in [0, 7]:
						C(ci, 18 + i * 9.1, 18 + j * 9.1, 2.2, GOLD, 0)
			R(ci, 28, 28, 44, 44, CHIP, 3)
			C(ci, 34, 34, 2.5, CHIP_HI, 0)
		"chip_qfn":
			R(ci, 24, 24, 52, 52, CHIP, 3)
			for i in range(5):
				F(ci, 30 + i * 9, 22, 5, 4, SILVER)
				F(ci, 30 + i * 9, 74, 5, 4, SILVER)
				F(ci, 22, 30 + i * 9, 4, 5, SILVER)
				F(ci, 74, 30 + i * 9, 4, 5, SILVER)
			C(ci, 32, 32, 3, CHIP_HI, 0)
		# ---------------------------------------------------- audio
		"pedal":
			var col: Color = {"fuzz": Color("d9542c"), "od": Color("3fae5a")}.get(p, PAINT[g.randi() % PAINT.size()])
			R(ci, 24, 14, 52, 74, col, 8)
			var nk := 2 if p == "fuzz" else 3
			for i in range(nk):
				_knob(ci, 50 + (i - (nk - 1) / 2.0) * 15, 28, 6, Color("1f2229"))
			C(ci, 50, 44, 3, Color("ff4d4d"), 1)
			C(ci, 50, 72, 9, SILVER)
			C(ci, 50, 72, 4, lite(SILVER, 0.3), 1)
			R(ci, 18, 34, 8, 10, SILVER, 2)
			R(ci, 74, 34, 8, 10, SILVER, 2)
			F(ci, 32, 52, 36, 4, Color(1, 1, 1, 0.5), 2)
		"synth":
			var wide := p == "poly"
			var x0 := 6 if wide else 16
			var w := 88 if wide else 68
			R(ci, x0, 30, w, 46, Color("2f333c") if wide else Color("e8873a"), 5)
			var nkeys := 14 if wide else 9
			var kw := (w - 8.0) / nkeys
			for i in range(nkeys):
				R(ci, x0 + 4 + i * kw, 54, kw, 20, WHITE, 1, 1.0)
			for i in range(nkeys - 1):
				if i % 7 in [0, 1, 3, 4, 5]:
					F(ci, x0 + 4 + (i + 0.65) * kw, 54, kw * 0.7, 11, OUT)
			for i in range(4 if not wide else 6):
				_knob(ci, x0 + 10 + i * 10, 42, 3.5, WHITE)
			if wide:
				R(ci, 66, 36, 22, 12, Color("1a3b2a"), 2)
				F(ci, 69, 40, 14, 2, LED_ON)
		"amp_head":
			R(ci, 8, 28, 84, 50, Color("1f2229"), 6)
			R(ci, 14, 34, 72, 22, Color("c9a86a"), 3)
			for i in range(8):
				L(ci, 18 + i * 9, 36, 18 + i * 9, 54, dark(Color("c9a86a"), 0.2), 1.5)
			R(ci, 14, 60, 72, 12, GOLD, 2)
			for i in range(6):
				_knob(ci, 22 + i * 11, 66, 3.5, Color("1f2229"))
			R(ci, 38, 18, 24, 10, Color("1f2229"), 5)
		"audio_iface":
			P(ci, pts([14, 72, 20, 34, 80, 34, 86, 72]), Color("c9433b"))
			_knob(ci, 36, 50, 9, Color("1f2229"))
			_knob(ci, 64, 50, 9, Color("1f2229"))
			C(ci, 36, 64, 2.5, LED_ON, 0)
			C(ci, 64, 64, 2.5, LED_ON, 0)
		"monitors":
			for x in [10, 54]:
				R(ci, x, 14, 36, 74, Color("2f333c"), 4)
				C(ci, x + 18, 30, 6, Color("1a1c22"))
				C(ci, x + 18, 30, 2.5, SILVER, 0)
				C(ci, x + 18, 62, 14, Color("1a1c22"))
				C(ci, x + 18, 62, 6, Color("d2a24a"), 1.5)
		"modeller":
			R(ci, 8, 30, 84, 48, Color("2f333c"), 6)
			R(ci, 30, 36, 40, 16, Color("1a3b5a"), 2)
			F(ci, 34, 41, 20, 3, Color("8ad0ff"))
			for i in range(3):
				C(ci, 24 + i * 26, 66, 6, SILVER)
		"console":
			P(ci, pts([4, 80, 10, 30, 90, 30, 96, 80]), Color("2f333c"))
			R(ci, 66, 34, 22, 14, Color("1a3b5a"), 2)
			for i in range(7):
				var x := 14 + i * 8
				F(ci, x, 52, 2, 22, Color("12141c"))
				R(ci, x - 2.5, 56 + ((i * 37) % 13), 7, 5, [WHITE, RED, YELLOW][i % 3], 1, 1)
				_knob(ci, x + 1, 40, 2.5, WHITE)
			for i in range(3):
				F(ci, 72 + i * 6, 54, 2, 22, Color("12141c"))
		# ---------------------------------------------------- drones & robotics
		"board":
			_board(ci, p, g)
		"drone":
			var body: Color = {"racer": Color("23262d"), "mapper": WHITE, "delivery": YELLOW}.get(p, STEEL)
			_xframe(ci, 50, 50, 34, Color("23262d") if p == "racer" else STEEL_D)
			for c in [[16, 16], [84, 16], [16, 84], [84, 84]]:
				C(ci, c[0], c[1], 15, Color(0.8, 0.9, 1.0, 0.22), 1.5)
				C(ci, c[0], c[1], 5, Color("3a3e49"))
			R(ci, 36, 36, 28, 28, body, 6)
			if p == "racer":
				R(ci, 44, 30, 12, 8, Color("3a6fd0"), 2)
			if p == "mapper":
				C(ci, 50, 50, 6, Color("1a1c22"))
			if p == "delivery":
				R(ci, 40, 58, 20, 16, Color("b98a52"), 2)
				L(ci, 40, 66, 60, 66, Color("8a6034"), 2)
		"gimbal":
			R(ci, 42, 56, 16, 36, Color("2f333c"), 6)
			L(ci, 50, 56, 50, 40, OUT, 5)
			R(ci, 28, 30, 44, 10, Color("3a3e49"), 4)
			R(ci, 66, 22, 8, 26, Color("3a3e49"), 3)
			R(ci, 34, 12, 30, 22, Color("23262d"), 4)
			C(ci, 49, 23, 6, Color("3a6fd0"), 1.5)
		"controller_box":
			R(ci, 18, 18, 64, 64, Color("cfd3db"), 4)
			R(ci, 24, 24, 52, 20, Color("2b5aa8"), 2)
			for i in range(4):
				C(ci, 30 + i * 13, 56, 3, [LED_ON, YELLOW, LED_ON, RED][i], 1)
			for i in range(5):
				R(ci, 24 + i * 11, 68, 8, 8, GREEN, 1, 1.5)
		"robot_arm":
			R(ci, 22, 78, 40, 12, STEEL_D, 3)
			R(ci, 30, 66, 24, 14, WHITE, 4)
			_limb(ci, Vector2(42, 68), Vector2(46, 36), 9, WHITE)
			_limb(ci, Vector2(46, 36), Vector2(76, 30), 7, WHITE)
			C(ci, 46, 36, 7, ORANGE)
			C(ci, 42, 68, 7, ORANGE)
			L(ci, 76, 30, 86, 22, OUT, 4)
			L(ci, 76, 30, 86, 38, OUT, 4)
		"amr":
			R(ci, 12, 40, 76, 30, Color("3a3e49"), 6)
			for i in range(5):
				P(ci, pts([16 + i * 15, 64, 22 + i * 15, 46, 28 + i * 15, 46, 22 + i * 15, 64]), YELLOW, 0)
			R(ci, 40, 28, 20, 14, Color("2f333c"), 4)
			F(ci, 42, 33, 16, 3, Color("ff5a5a"))
			C(ci, 24, 72, 7, Color("1a1c22"))
			C(ci, 76, 72, 7, Color("1a1c22"))
		# ---------------------------------------------------- computers
		"logic_analyser":
			R(ci, 30, 14, 40, 30, Color("2f333c"), 6)
			C(ci, 38, 26, 2.5, LED_ON, 0)
			for i in range(6):
				var col: Color = PAINT[i]
				L(ci, 40 + i * 4, 44, 18 + i * 13, 78, col, 2.5)
				R(ci, 14 + i * 13, 78, 8, 12, col, 2, 1.5)
		"retro_computer":
			P(ci, pts([6, 76, 12, 38, 88, 38, 94, 76]), BEIGE)
			for row in range(4):
				for i in range(11 - row):
					R(ci, 16 + row * 3 + i * 6.4, 42 + row * 7.5, 5.5, 6, Color("5a4f45"), 1, 1)
			R(ci, 30, 70, 40, 4, Color("5a4f45"), 1, 1)
			for i in range(4):
				F(ci, 70 + i * 4, 32, 3, 4, PAINT[i])
		"ipc":
			R(ci, 14, 26, 72, 52, SILVER, 4)
			for i in range(9):
				F(ci, 18 + i * 7.5, 26, 4, 14, dark(SILVER, 0.25))
			for i in range(4):
				R(ci, 22 + i * 14, 56, 10, 8, Color("1f2229"), 1, 1.5)
			C(ci, 76, 46, 3, LED_ON, 1)
		"router":
			R(ci, 10, 50, 80, 24, Color("2f333c"), 6)
			for x in [24, 50, 76]:
				R(ci, x - 3, 14, 6, 38, Color("1f2229"), 3)
			for i in range(6):
				C(ci, 22 + i * 10, 62, 2, LED_ON if i != 4 else YELLOW, 0)
		"server":
			for u in range(3):
				R(ci, 8, 20 + u * 22, 84, 20, Color("3a3e49"), 2)
				for i in range(6):
					R(ci, 12 + i * 10, 24 + u * 22, 8, 12, Color("23262d"), 1, 1)
				C(ci, 82, 30 + u * 22, 2.5, [LED_ON, Color("5ab0ff"), LED_ON][u], 0)
		"workstation":
			R(ci, 28, 10, 44, 80, Color("2a2d35"), 5)
			R(ci, 34, 18, 26, 54, Color(0.4, 0.75, 1.0, 0.25), 3)
			C(ci, 47, 34, 7, Color(0.5, 0.85, 1.0, 0.5), 1)
			C(ci, 47, 56, 7, Color(0.5, 0.85, 1.0, 0.5), 1)
			C(ci, 66, 18, 2.5, LED_ON, 0)
			for i in range(5):
				F(ci, 64, 28 + i * 6, 5, 2, Color("4a505e"))
		# ---------------------------------------------------- PCB
		"stencil":
			R(ci, 8, 14, 84, 72, Color("9aa0ad"), 3)
			R(ci, 18, 24, 64, 52, SILVER, 1)
			for i in range(6):
				for j in range(4):
					if (i + j) % 3 != 0:
						F(ci, 24 + i * 9.5, 30 + j * 11, 5, 3, Color("2a2d35"))
		"flex_pcb":
			var pl := PackedVector2Array()
			for i in range(11):
				pl.append(Vector2(12 + i * 7.6, 50 + sin(i * 0.7) * 14))
			ci.draw_polyline(pl, OUT, 18, true)
			ci.draw_polyline(pl, Color("d9922c"), 14, true)
			ci.draw_polyline(pl, lite(Color("d9922c"), 0.3), 3, true)
			R(ci, 78, 40, 16, 22, GOLD, 2)
		"mcpcb":
			C(ci, 50, 50, 38, Color("e6e9ef"))
			for i in range(6):
				var an := i * TAU / 6.0
				R(ci, 46 + cos(an) * 22, 46 + sin(an) * 22, 8, 8, YELLOW, 1, 1.5)
			R(ci, 46, 46, 8, 8, YELLOW, 1, 1.5)
		"rigidflex":
			R(ci, 6, 30, 34, 40, PCB, 3)
			R(ci, 60, 30, 34, 40, PCB, 3)
			F(ci, 40, 44, 20, 12, Color("d9922c"))
			R(ci, 12, 38, 14, 14, CHIP, 2)
			R(ci, 70, 40, 16, 10, CHIP, 2)
		"substrate":
			R(ci, 18, 18, 64, 64, Color("6b5a2a"), 3)
			R(ci, 26, 26, 48, 48, GOLD, 2, 1.5)
			for i in range(6):
				for j in range(6):
					C(ci, 31 + i * 7.6, 31 + j * 7.6, 1.6, dark(GOLD, 0.35), 0)
		# ---------------------------------------------------- passives
		"resistor_ww":
			L(ci, 6, 50, 94, 50, SILVER, 3)
			R(ci, 22, 34, 56, 32, WHITE, 3)
			F(ci, 30, 44, 40, 4, Color("8a8f99"))
			F(ci, 30, 52, 26, 3, Color("8a8f99"))
		"toroid":
			ci.draw_arc(Vector2(50, 46), 22, 0, TAU, 32, OUT, 20, true)
			ci.draw_arc(Vector2(50, 46), 22, 0, TAU, 32, Color("3a3e49"), 16, true)
			for i in range(16):
				var an := i * TAU / 16.0
				L(ci, 50 + cos(an) * 13, 46 + sin(an) * 13, 50 + cos(an) * 31, 46 + sin(an) * 31, COPPER, 2.5)
			L(ci, 40, 66, 36, 92, COPPER, 2.5)
			L(ci, 60, 66, 64, 92, COPPER, 2.5)
		"resistor_sip":
			R(ci, 12, 30, 76, 26, Color("2a2d35"), 3)
			F(ci, 18, 38, 30, 3, Color("8a8f99"))
			for i in range(9):
				R(ci, 16 + i * 8.2, 56, 3, 22, SILVER, 0.5, 1)
		"film_cap":
			R(ci, 22, 22, 56, 44, [YELLOW, RED, Color("3a6fd0")][g.randi() % 3], 4)
			F(ci, 28, 32, 30, 3, Color(0, 0, 0, 0.35))
			L(ci, 38, 66, 38, 90, SILVER, 3)
			L(ci, 62, 66, 62, 90, SILVER, 3)
		"ferrite":
			R(ci, 6, 40, 88, 22, WHITE, 1, 1.5)
			for i in range(5):
				R(ci, 12 + i * 17, 44, 10, 14, Color("4a4e58"), 1, 1.5)
				F(ci, 12 + i * 17, 44, 2, 14, SILVER)
				F(ci, 20 + i * 17, 44, 2, 14, SILVER)
		"polycap":
			R(ci, 30, 16, 40, 66, SILVER, 6)
			F(ci, 32, 26, 36, 48, Color("6a4ab0"), 4)
			F(ci, 34, 30, 6, 40, Color(1, 1, 1, 0.3))
			L(ci, 42, 82, 42, 94, SILVER, 3)
			L(ci, 58, 82, 58, 94, SILVER, 3)
		# ---------------------------------------------------- memory & semis
		"die":
			R(ci, 16, 16, 68, 68, SILICON, 2)
			F(ci, 20, 20, 60, 6, lite(SILICON, 0.25))
			match p:
				"dots":
					for i in range(4):
						for j in range(4):
							C(ci, 30 + i * 13, 32 + j * 12, 4, SILVER, 1)
				"cells":
					for i in range(5):
						for j in range(4):
							R(ci, 24 + i * 11, 28 + j * 12, 8, 8, Color("5b4a9a"), 1, 1)
					for j in range(4):
						L(ci, 22, 36 + j * 12, 78, 36 + j * 12, SILVER, 1.5)
				"photo":
					for i in range(3):
						for j in range(3):
							P(ci, pts([36 + i * 14, 28 + j * 15, 42 + i * 14, 34 + j * 15, 36 + i * 14, 40 + j * 15, 30 + i * 14, 34 + j * 15]), Color("6a4ab0"), 1)
			for i in range(6):
				F(ci, 20 + i * 11, 78, 6, 3, GOLD)
		"dimm":
			R(ci, 4, 30, 92, 40, PCB, 2)
			for i in range(8):
				R(ci, 8 + i * 11, 36, 9, 18, CHIP, 1, 1.5)
			for i in range(22):
				F(ci, 6 + i * 4, 62, 2.5, 7, GOLD)
			F(ci, 44, 62, 4, 8, Color("12141c"))
		"diode_solar":
			R(ci, 10, 10, 54, 54, Color("23408a"), 2)
			for i in range(4):
				L(ci, 12 + i * 14, 10, 12 + i * 14, 64, Color(1, 1, 1, 0.35), 1)
			L(ci, 10, 30, 64, 30, SILVER, 2)
			L(ci, 10, 46, 64, 46, SILVER, 2)
			L(ci, 54, 80, 96, 80, SILVER, 2.5)
			R(ci, 64, 72, 22, 16, Color(1.0, 0.55, 0.3, 0.7), 6, 1.5)
			F(ci, 78, 72, 3, 16, OUT)
		_:
			R(ci, 22, 30, 56, 46, Color("b98a52"), 3)
			L(ci, 22, 44, 78, 44, dark(Color("b98a52"), 0.3), 2)
			F(ci, 46, 30, 8, 46, Color("e2cfa6"))


# ---------------------------------------------------- item helpers
static func _knob(ci: CanvasItem, x: float, y: float, r: float, c: Color) -> void:
	C(ci, x, y, r, c, 1.5)
	L(ci, x, y, x + r * 0.5, y - r * 0.8, lite(c, 0.6) if c.get_luminance() < 0.5 else OUT, max(1.0, r * 0.25))


static func _gear(ci: CanvasItem, x: float, y: float, r: float, c: Color, teeth: int) -> void:
	var pl := PackedVector2Array()
	for i in range(teeth * 2):
		var an := i * PI / teeth
		var rr := r if i % 2 == 0 else r * 0.78
		pl.append(Vector2(x + cos(an) * rr, y + sin(an) * rr))
	P(ci, pl, c, 1.5)


static func _limb(ci: CanvasItem, a: Vector2, b: Vector2, w: float, c: Color) -> void:
	ci.draw_line(a, b, OUT, w + 4.0, true)
	ci.draw_line(a, b, c, w, true)


static func _xframe(ci: CanvasItem, x: float, y: float, r: float, c: Color) -> void:
	_limb(ci, Vector2(x - r, y - r), Vector2(x + r, y + r), 8, c)
	_limb(ci, Vector2(x + r, y - r), Vector2(x - r, y + r), 8, c)


static func _wafer(ci: CanvasItem, x: float, y: float, r: float, g: RandomNumberGenerator) -> void:
	C(ci, x, y, r, SILICON)
	ci.draw_circle(Vector2(x - r * 0.2, y - r * 0.25), r * 0.55, Color(1, 1, 1, 0.12))
	var s := r * 0.22
	for i in range(-4, 4):
		for j in range(-4, 4):
			var cx := x + (i + 0.5) * s
			var cy := y + (j + 0.5) * s
			if Vector2(cx - x, cy - y).length() < r - s * 0.8:
				ci.draw_rect(Rect2(cx - s * 0.42, cy - s * 0.42, s * 0.84, s * 0.84), Color(0.35, 0.3, 0.6, 0.35))
	F(ci, x - r * 0.3, y + r - 3, r * 0.6, 3, Color("12141c"))


static func _resistor(ci: CanvasItem, x: float, y: float, g: RandomNumberGenerator) -> void:
	L(ci, x - 14, y, x + 14, y, SILVER, 2)
	R(ci, x - 9, y - 5, 18, 10, BEIGE, 4, 1.5)
	for i in range(3):
		F(ci, x - 6 + i * 4, y - 4, 2, 8, PAINT[g.randi() % PAINT.size()])


static func _dip(ci: CanvasItem, n: int, wide: bool) -> void:
	var per: int = clamp(n / 2, 2, 14)
	var w := 84.0 if per > 9 else 30.0 + per * 6.0
	var h := 44.0 if wide else 34.0
	var x0 := 50.0 - w / 2.0
	var y0 := 50.0 - h / 2.0
	var step := (w - 8.0) / per
	for i in range(per):
		R(ci, x0 + 4 + i * step + step * 0.25, y0 - 8, step * 0.5, 10, SILVER, 1, 1.2)
		R(ci, x0 + 4 + i * step + step * 0.25, y0 + h - 2, step * 0.5, 10, SILVER, 1, 1.2)
	R(ci, x0, y0, w, h, CHIP, 3)
	ci.draw_arc(Vector2(x0, 50), 5, -PI / 2, PI / 2, 10, OUT, 2, true)
	C(ci, x0 + 8, y0 + h - 8, 2, CHIP_HI, 0)
	F(ci, x0 + 14, 46, w * 0.5, 3, CHIP_HI)


static func _qfp(ci: CanvasItem, n: int) -> void:
	var per: int = clamp(n / 4, 4, 16)
	var step := 44.0 / per
	for i in range(per):
		var o := 28.0 + i * step + step * 0.3
		F(ci, o, 18, step * 0.45, 10, SILVER)
		F(ci, o, 72, step * 0.45, 10, SILVER)
		F(ci, 18, o, 10, step * 0.45, SILVER)
		F(ci, 72, o, 10, step * 0.45, SILVER)
	R(ci, 26, 26, 48, 48, CHIP, 3)
	C(ci, 33, 33, 3, CHIP_HI, 0)
	F(ci, 34, 52, 32, 3, CHIP_HI)


static func _pcb(ci: CanvasItem, layers: int, g: RandomNumberGenerator) -> void:
	var col := FR4
	if layers >= 10:
		col = PCB_BLACK
	elif layers >= 6:
		col = PCB_BLUE
	elif layers >= 2:
		col = PCB
	R(ci, 10, 20, 80, 60, col, 3)
	var tc := COPPER if layers == 1 else lite(col, 0.22)
	for i in range(5):
		var y := 28.0 + i * 10.0
		var x1 := 16.0 + g.randf() * 10.0
		var x2 := 56.0 + g.randf() * 26.0
		L(ci, x1, y, x2 - 8.0, y, tc, 2)
		L(ci, x2 - 8.0, y, x2, y + 5.0, tc, 2)
		C(ci, x1, y, 2.5, GOLD if layers > 1 else COPPER, 0)
	for c in [[15, 25], [85, 25], [15, 75], [85, 75]]:
		C(ci, c[0], c[1], 3, Color("12141c"), 1)
	if layers >= 6:
		R(ci, 58, 50, 20, 20, CHIP, 2, 1.5)
	if layers >= 10:
		for i in range(4):
			for j in range(4):
				C(ci, 26 + i * 6, 56 + j * 5, 1.6, GOLD, 0)


static func _board(ci: CanvasItem, kind: String, g: RandomNumberGenerator) -> void:
	match kind:
		"fc", "esc":
			R(ci, 20, 20, 60, 60, Color("23262d") if kind == "fc" else PCB_BLUE, 4)
			for c in [[27, 27], [73, 27], [27, 73], [73, 73]]:
				C(ci, c[0], c[1], 4, GOLD, 1)
			if kind == "fc":
				R(ci, 38, 38, 24, 24, CHIP, 2, 1.5)
				C(ci, 42, 42, 1.5, CHIP_HI, 0)
			else:
				for i in range(4):
					for j in range(2):
						R(ci, 34 + i * 9, 38 + j * 14, 6, 10, CHIP, 1, 1)
		"dev":
			R(ci, 6, 34, 88, 32, PCB_BLUE, 3)
			for i in range(14):
				F(ci, 10 + i * 6, 36, 3, 4, GOLD)
				F(ci, 10 + i * 6, 60, 3, 4, GOLD)
			R(ci, 40, 42, 20, 16, CHIP, 2, 1.5)
			R(ci, 6, 44, 10, 12, SILVER, 1, 1.5)
		"sbc":
			R(ci, 8, 22, 84, 56, PCB, 4)
			R(ci, 30, 34, 24, 24, SILVER, 2)
			R(ci, 60, 34, 16, 14, CHIP, 2, 1.5)
			R(ci, 78, 28, 16, 14, SILVER, 1)
			R(ci, 78, 46, 16, 14, SILVER, 1)
			R(ci, 78, 62, 16, 12, Color("cfd3db"), 1)
			for i in range(10):
				F(ci, 14 + i * 5, 24, 3, 4, GOLD)
		"laptop":
			P(ci, pts([6, 28, 70, 28, 70, 46, 94, 46, 94, 76, 6, 76]), Color("1f2a24"))
			R(ci, 18, 36, 22, 22, SILVER, 2)
			R(ci, 46, 36, 14, 14, CHIP, 1, 1.5)
			for i in range(4):
				R(ci, 46 + i * 10, 56, 8, 14, CHIP, 1, 1)
			C(ci, 84, 60, 6, GOLD, 1)
		_:
			_pcb(ci, 2, g)


# ============================================================ people
static func person(ci: CanvasItem, foot: Vector2, h: float, role: String, seed: int, t: float, walking := false, carry := "", parent := Transform2D.IDENTITY) -> void:
	## role: worker, operator, manager, suit (cleanroom), scientist, driver. Local units: 100 tall.
	var g := rng_for(seed)
	var skin: Color = SKIN[g.randi() % SKIN.size()]
	var hair: Color = HAIR[g.randi() % HAIR.size()]
	var s := h / 100.0
	var xf := parent * Transform2D(0.0, Vector2(s, s), 0.0, foot - Vector2(50, 100) * s)
	ci.draw_set_transform_matrix(xf)
	var shirt: Color = {"worker": Color("3d7bd9"), "operator": Color("e8873a"), "manager": WHITE, "suit": Color("f2f4f8"), "scientist": WHITE, "driver": Color("3fae5a")}.get(role, BLUE)
	var pants: Color = Color("2f3a52") if role != "suit" else Color("f2f4f8")
	var sw := sin(t * 8.0) * (9.0 if walking else 0.0)
	R(ci, 38 + sw * 0.4, 66, 10, 32, pants, 4, 1.5)
	R(ci, 52 - sw * 0.4, 66, 10, 32, pants, 4, 1.5)
	R(ci, 32, 34, 36, 38, shirt, 10, 2)
	if role == "manager":
		P(ci, pts([48, 36, 52, 36, 54, 52, 50, 56, 46, 52]), RED, 1)
	if role == "operator" or role == "worker":
		F(ci, 36, 50, 28, 3, YELLOW if role == "operator" else Color(1, 1, 1, 0.5))
	if role == "scientist":
		F(ci, 49, 36, 2, 34, Color("c3c9d4"))
	var arm_y := 42.0 if carry == "" else 38.0
	R(ci, 26, arm_y, 9, 24, shirt, 4, 1.5)
	R(ci, 65, arm_y, 9, 24, shirt, 4, 1.5)
	if role == "suit":
		C(ci, 50, 22, 15, Color("f2f4f8"))
		R(ci, 40, 16, 20, 10, Color("3a6fd0"), 4, 1.5)
		F(ci, 43, 18, 6, 3, Color(1, 1, 1, 0.5))
	else:
		C(ci, 50, 22, 13, skin)
		ci.draw_arc(Vector2(50, 21), 13, PI, TAU, 14, hair, 7, true)
		C(ci, 45, 23, 1.6, OUT, 0)
		C(ci, 55, 23, 1.6, OUT, 0)
		if role == "operator" or role == "driver":
			P(ci, pts([35, 16, 40, 6, 60, 6, 65, 16]), YELLOW if role == "operator" else Color("3fae5a"), 1.5)
		if role == "manager":
			R(ci, 66, 46, 14, 18, Color("b98a52"), 2, 1.5)
	if carry == "box":
		R(ci, 28, 44, 44, 22, Color("b98a52"), 3, 1.5)
		F(ci, 47, 44, 6, 22, Color("e2cfa6"))
	elif carry != "":
		item(ci, carry, Rect2(26, 38, 48, 34), xf)
	ci.draw_set_transform_matrix(parent)


# ============================================================ research icons (100×100 badge)
static func research_icon(ci: CanvasItem, key: String, rect: Rect2, accent: Color, parent := Transform2D.IDENTITY) -> void:
	var xf := parent * fit(rect, 100, 100)
	ci.draw_set_transform_matrix(xf)
	C(ci, 50, 50, 46, Color("1c2030"), 2.5)
	ci.draw_arc(Vector2(50, 50), 42, 0, TAU, 40, accent, 3, true)
	if key.begins_with("m:"):
		ArtWorld.machine(ci, key.substr(2), Rect2(14, 22, 72, 56), 0, 0.0, "", false, xf)
	else:
		ci.draw_set_transform_matrix(xf * Transform2D(0.0, Vector2(0.62, 0.62), 0.0, Vector2(19, 19)))
		_icon(ci, key.substr(2) if key.begins_with("i:") else key, accent)
	ci.draw_set_transform_matrix(parent)


static func _icon(ci: CanvasItem, k: String, acc: Color) -> void:
	match k:
		"solder", "iron":
			L(ci, 18, 82, 62, 38, OUT, 14)
			L(ci, 18, 82, 62, 38, Color("3a3e49"), 10)
			L(ci, 62, 38, 84, 16, SILVER, 5)
			C(ci, 84, 16, 3, acc, 0)
			for i in range(3):
				L(ci, 72 + i * 6, 30 - i * 3, 76 + i * 6, 18 - i * 3, Color(1, 1, 1, 0.4), 2)
		"scope", "wave":
			R(ci, 10, 22, 80, 56, Color("2f333c"), 6)
			R(ci, 16, 28, 50, 44, Color("12241a"), 3)
			var pl := PackedVector2Array()
			for i in range(21):
				pl.append(Vector2(18 + i * 2.3, 50 + sin(i * 0.9) * 14))
			ci.draw_polyline(pl, LED_ON, 2.5, true)
			_knob(ci, 78, 40, 6, Color("1f2229"))
			_knob(ci, 78, 60, 6, Color("1f2229"))
		"box":
			_item(ci, "box", "", rng_for(1))
		"rack":
			_item(ci, "server", "", rng_for(1))
		"code", "terminal":
			R(ci, 8, 18, 84, 64, Color("1f2229"), 6)
			F(ci, 8, 18, 84, 10, Color("3a3e49"), 6)
			for i in range(3):
				C(ci, 16 + i * 8, 23, 2, [RED, YELLOW, GREEN][i], 0)
			L(ci, 18, 44, 28, 52, acc, 3)
			L(ci, 28, 52, 18, 60, acc, 3)
			for i in range(3):
				L(ci, 36, 42 + i * 10, 36 + [34, 22, 28][i], 42 + i * 10, Color("8d93a5"), 3)
		"meter":
			R(ci, 22, 10, 56, 80, YELLOW, 8)
			R(ci, 30, 18, 40, 24, Color("1a2a1a"), 2)
			F(ci, 34, 26, 24, 6, LED_ON)
			_knob(ci, 50, 60, 12, Color("2a2d35"))
		"moon":
			C(ci, 50, 50, 34, YELLOW, 2)
			C(ci, 64, 40, 30, Color("1c2030"), 0)
			for s in [[20, 24], [80, 70], [30, 80]]:
				C(ci, s[0], s[1], 2.5, WHITE, 0)
		"chip":
			_qfp(ci, 48)
		"robot":
			R(ci, 26, 30, 48, 40, SILVER, 8)
			C(ci, 40, 48, 6, acc, 1.5)
			C(ci, 60, 48, 6, acc, 1.5)
			L(ci, 50, 30, 50, 16, OUT, 3)
			C(ci, 50, 14, 4, RED, 1.5)
			R(ci, 38, 70, 24, 14, STEEL_D, 3)
		"pid":
			L(ci, 10, 80, 90, 80, Color("8d93a5"), 2)
			var pl := PackedVector2Array()
			for i in range(31):
				var x := i / 30.0
				pl.append(Vector2(10 + x * 80, 80 - 50 * (1 - exp(-5 * x) * cos(12 * x))))
			ci.draw_polyline(pl, acc, 3, true)
			L(ci, 10, 30, 90, 30, Color(1, 1, 1, 0.3), 1.5)
		"battery":
			_item(ci, "battery", "", rng_for(1))
		"camera":
			_item(ci, "camera", "", rng_for(1))
		"frame":
			_xframe(ci, 50, 50, 32, Color("23262d"))
		"flag":
			L(ci, 26, 12, 26, 90, SILVER, 4)
			for i in range(4):
				for j in range(3):
					F(ci, 28 + i * 12, 14 + j * 12, 12, 12, WHITE if (i + j) % 2 == 0 else OUT)
		"eye":
			P(ci, pts([8, 50, 30, 28, 70, 28, 92, 50, 70, 72, 30, 72]), WHITE)
			C(ci, 50, 50, 16, acc)
			C(ci, 50, 50, 7, OUT, 0)
		"shield":
			P(ci, pts([50, 10, 84, 22, 80, 60, 50, 90, 20, 60, 16, 22]), acc)
			L(ci, 34, 50, 46, 62, WHITE, 5)
			L(ci, 46, 62, 68, 38, WHITE, 5)
		"fleet":
			for c in [[30, 34], [70, 34], [50, 68]]:
				_xframe(ci, c[0], c[1], 12, STEEL_D)
				R(ci, c[0] - 6, c[1] - 6, 12, 12, acc, 3, 1.5)
		"book":
			R(ci, 18, 14, 64, 74, acc, 4)
			F(ci, 26, 14, 4, 74, dark(acc, 0.3))
			R(ci, 36, 28, 38, 12, WHITE, 2, 1.5)
		"jig":
			R(ci, 10, 60, 80, 20, WOOD, 3)
			for i in range(5):
				R(ci, 18 + i * 14, 30, 6, 32, SILVER, 2, 1.5)
		"fan":
			_item(ci, "fan", "", rng_for(1))
		"rivet":
			R(ci, 10, 34, 80, 32, PCB, 3)
			for i in range(4):
				C(ci, 22 + i * 19, 50, 6, COPPER)
				C(ci, 22 + i * 19, 50, 2.5, OUT, 0)
		"probe":
			R(ci, 10, 60, 80, 24, PCB, 3)
			L(ci, 30, 14, 40, 58, SILVER, 4)
			L(ci, 72, 14, 62, 58, SILVER, 4)
			C(ci, 40, 60, 3, acc, 0)
			C(ci, 62, 60, 3, acc, 0)
		"laser":
			R(ci, 30, 8, 40, 30, STEEL_D, 4)
			L(ci, 50, 38, 50, 70, Color("ff3b3b"), 4)
			L(ci, 50, 38, 50, 70, Color(1, 0.8, 0.8), 1.5)
			R(ci, 12, 70, 76, 14, PCB, 2)
			C(ci, 50, 70, 5, Color(1, 0.6, 0.3, 0.7), 0)
		"sort":
			for i in range(4):
				R(ci, 12 + i * 20, 70 - i * 14, 16, 14 + i * 14, acc.darkened(i * 0.1), 2)
		"toroid":
			_item(ci, "toroid", "", rng_for(1))
		"clock":
			C(ci, 50, 50, 36, WHITE)
			L(ci, 50, 50, 50, 26, OUT, 4)
			L(ci, 50, 50, 66, 58, OUT, 3)
			C(ci, 50, 50, 3, acc, 0)
		"furnace":
			R(ci, 8, 28, 84, 44, STEEL_D, 6)
			F(ci, 16, 40, 68, 20, Color("ff7a2a"), 4)
			F(ci, 24, 46, 52, 8, Color("ffd27a"), 3)
		"layers":
			for i in range(4):
				P(ci, pts([50, 18 + i * 14, 88, 34 + i * 14, 50, 50 + i * 14, 12, 34 + i * 14]), [COPPER, PCB, SILICON, acc][i], 1.5)
		"diamond":
			P(ci, pts([30, 30, 70, 30, 84, 44, 50, 86, 16, 44]), Color(0.75, 0.9, 1.0, 0.9))
			L(ci, 16, 44, 84, 44, Color(1, 1, 1, 0.6), 1.5)
			L(ci, 50, 86, 40, 44, Color(1, 1, 1, 0.4), 1.5)
			L(ci, 50, 86, 60, 44, Color(1, 1, 1, 0.4), 1.5)
		"flask":
			P(ci, pts([42, 10, 58, 10, 58, 36, 82, 84, 18, 84, 42, 36]), Color(0.8, 0.9, 1.0, 0.4))
			P(ci, pts([30, 64, 70, 64, 82, 84, 18, 84]), acc, 0)
			C(ci, 44, 74, 3, Color(1, 1, 1, 0.6), 0)
		"trench":
			R(ci, 10, 30, 80, 50, SILICON, 2)
			for i in range(4):
				F(ci, 18 + i * 19, 30, 8, 40, Color("3a2f6a"))
		"polish":
			R(ci, 10, 64, 80, 16, SILICON, 3)
			C(ci, 50, 44, 24, Color("3a3e49"))
			C(ci, 50, 44, 18, STEEL, 1.5)
			ci.draw_arc(Vector2(50, 44), 30, -0.5, 1.2, 12, acc, 3, true)
		_:
			C(ci, 50, 50, 20, acc)
