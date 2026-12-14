class_name ArtWorld
extends RefCounted
## Machines (200×150 local, floor at y=146), QA/shipping stations (160×150), rooms and buildings,
## drawn with Art's primitives so everything shares one look.
##   stage: how upgraded the thing is (0 = new, 1..3 = milestones). Higher stages add modules,
##          beacons and trim, so upgrades are visible at a glance.
##   t:     time in seconds, for animation. active: running (lights, heat, moving heads).

const MACHINES := ["workbench_solder", "workbench_kit", "workbench_mech", "reflow_toaster", "pnp_desktop", "reflow_oven",
	"smt_line", "assembly_line", "robot_cell", "cnc", "laser_cutter", "etch_tank", "uv_exposure", "plating_line",
	"lamination_press", "laser_drill", "winding_machine", "reel_packer", "screen_printer", "press_kiln", "wet_bench",
	"tube_furnace", "microscope_stepper", "spin_coater", "stepper", "sputter", "fab_bay", "dlp_litho", "probe_station", "implanter"]
const STATIONS := ["qa_bench", "qa_aoi", "qa_xray", "qa_probe", "qa_tester", "ship_cart", "ship_van", "ship_truck"]
const THEMES := ["garage", "bedroom", "workshop", "factory", "homelab", "proto_shop", "pcb_plant", "workbench", "industrial",
	"ceramic_plant", "shed", "garage_fab", "cleanroom", "fab"]

const IND := Color("dfe3ea")       # industrial machine paint
const IND_D := Color("b9bfcb")
const HOBBY := Color("4a505e")


# ============================================================ shared parts
static func _cab(ci: CanvasItem, x: float, y: float, w: float, h: float, paint: Color, accent: Color, stage: int) -> void:
	Art.R(ci, x, y, w, h, paint, 5)
	Art.F(ci, x + 6, y + h - 14, w - 12, 3, Art.dark(paint, 0.2))
	Art.F(ci, x, y + h * 0.18, w, 4, accent)
	if stage >= 3:
		Art.F(ci, x + 2, y + 2, w - 4, 3, Art.GOLD)
	Art.R(ci, x + 6, y + h - 4, 10, 6, Color("23262d"), 2, 1.5)
	Art.R(ci, x + w - 16, y + h - 4, 10, 6, Color("23262d"), 2, 1.5)


static func _screen(ci: CanvasItem, x: float, y: float, w: float, h: float, t: float, active: bool) -> void:
	Art.R(ci, x, y, w, h, Color("1f2229"), 3)
	Art.F(ci, x + 3, y + 3, w - 6, h - 6, Color("123a2a") if active else Color("1a1d24"))
	if active:
		for i in range(3):
			var ww: float = (w - 12) * (0.4 + 0.5 * abs(sin(t * 1.3 + i)))
			Art.F(ci, x + 6, y + 6 + i * (h - 10) / 3.0, ww, 2.5, Art.LED_ON)


static func _bench(ci: CanvasItem, x: float, y: float, w: float, top: Color) -> void:
	## work table whose top is at y, legs to the floor (146)
	Art.R(ci, x + 6, y + 8, 7, 146 - y - 8, Art.dark(top, 0.35), 1, 1.5)
	Art.R(ci, x + w - 13, y + 8, 7, 146 - y - 8, Art.dark(top, 0.35), 1, 1.5)
	Art.F(ci, x + 10, 128, w - 20, 4, Art.dark(top, 0.4))
	Art.R(ci, x, y, w, 10, top, 2)


static func _conveyor(ci: CanvasItem, x: float, y: float, w: float, t: float, active: bool) -> void:
	Art.R(ci, x, y, w, 10, Color("2f333c"), 4)
	var off := fmod(t * 30.0, 12.0) if active else 0.0
	var i := 0.0
	while i < w - 6:
		Art.F(ci, x + 3 + fmod(i + off, w - 8), y + 3, 4, 4, Color("4a505e"))
		i += 12.0
	Art.R(ci, x + 8, y + 10, 5, 146 - y - 10, Art.STEEL_D, 1, 1.5)
	Art.R(ci, x + w - 13, y + 10, 5, 146 - y - 10, Art.STEEL_D, 1, 1.5)


static func _glass(ci: CanvasItem, x: float, y: float, w: float, h: float) -> void:
	Art.F(ci, x, y, w, h, Art.GLASS)
	Art.L(ci, x + w * 0.15, y + h * 0.8, x + w * 0.4, y + h * 0.15, Color(1, 1, 1, 0.35), 3)
	ci.draw_rect(Rect2(x, y, w, h), Art.OUT, false, 2.0)


static func _beacon(ci: CanvasItem, x: float, y: float, t: float, active: bool) -> void:
	Art.R(ci, x - 2, y, 4, 16, Art.STEEL_D, 1, 1)
	var cols := [Color("ff5a4a"), Color("ffd24a"), Color("5aff8a")]
	for i in range(3):
		var on := active and i == 2 or (not active and i == 1 and fmod(t, 1.0) < 0.5)
		Art.R(ci, x - 5, y - 8 - i * 7, 10, 7, cols[i] if on else Art.dark(cols[i], 0.6), 2, 1.5)


static func _glow(ci: CanvasItem, x: float, y: float, w: float, h: float, c: Color, t: float) -> void:
	var a := 0.75 + 0.2 * sin(t * 3.0)
	Art.F(ci, x, y, w, h, Color(c.r, c.g, c.b, a), 3)
	Art.F(ci, x + w * 0.15, y + h * 0.3, w * 0.7, h * 0.4, Color(1, 0.95, 0.7, a * 0.7), 3)


static func _product(ci: CanvasItem, prod: String, x: float, y: float, s: float, xf: Transform2D) -> void:
	if prod != "":
		Art.item(ci, prod, Rect2(x, y, s, s), xf)


# ============================================================ machines
static func machine(ci: CanvasItem, key: String, rect: Rect2, stage: int, t: float, prod: String, active: bool, parent := Transform2D.IDENTITY, accent := Art.ORANGE) -> void:
	var xf := parent * Art.fit(rect, 200, 150)
	ci.draw_set_transform_matrix(xf)
	var bob := sin(t * 6.0) if active else 0.0
	match key:
		"workbench_solder":
			_bench(ci, 8, 92, 184, Art.WOOD)
			Art.R(ci, 18, 70, 34, 22, Art.YELLOW, 4)
			_screen(ci, 24, 74, 22, 10, t, active)
			Art.L(ci, 52, 84, 92, 60 + bob * 2, Art.OUT, 6)
			Art.L(ci, 52, 84, 92, 60 + bob * 2, Color("3a3e49"), 3)
			Art.L(ci, 92, 60 + bob * 2, 104, 78, Art.SILVER, 3)
			if active:
				for i in range(3):
					var p := fmod(t * 0.8 + i * 0.33, 1.0)
					Art.C(ci, 104 + sin(p * 9 + i) * 4, 76 - p * 40, 3 + p * 5, Color(1, 1, 1, 0.35 * (1 - p)), 0)
			_product(ci, prod, 96, 64, 40, xf)
			Art.R(ci, 150, 58, 34, 34, Color("2f333c"), 4)
			Art.C(ci, 167, 75, 12, Color("1a1c22"), 1.5)
			if stage >= 1:
				Art.L(ci, 140, 92, 132, 50, Art.STEEL_D, 3)
				Art.C(ci, 132, 48, 8, Color(0.6, 0.85, 1, 0.5))
			if stage >= 2:
				Art.R(ci, 60, 80, 24, 12, Art.PCB, 2, 1.5)
		"workbench_kit":
			_bench(ci, 8, 92, 184, Art.WOOD)
			for i in range(4):
				Art.R(ci, 16 + i * 22, 76, 20, 16, Art.PAINT[i * 2 % Art.PAINT.size()], 2, 1.5)
			_product(ci, prod, 108, 54, 40, xf)
			for i in range(1 + stage):
				Art.R(ci, 152, 72 - i * 16, 34, 18, Color("b98a52"), 2, 1.5)
			Art.L(ci, 100, 92, 96, 40, Art.STEEL_D, 3)
			Art.R(ci, 84, 34, 26, 10, Art.WHITE, 4, 1.5)
		"workbench_mech":
			_bench(ci, 8, 92, 184, Color("6b7385"))
			Art.R(ci, 18, 70, 30, 22, Art.STEEL_D, 2)
			Art.R(ci, 22, 62, 22, 10, Art.STEEL, 2)
			_product(ci, prod, 70, 52, 46, xf)
			Art.L(ci, 130, 88, 142, 62 + bob * 3, Art.OUT, 6)
			Art.L(ci, 130, 88, 142, 62 + bob * 3, Art.RED, 4)
			Art.R(ci, 154, 60, 28, 32, Art.YELLOW, 4)
			Art.R(ci, 160, 52, 8, 10, Color("23262d"), 2, 1.5)
			if stage >= 2:
				Art.R(ci, 120, 100, 50, 30, Color("c4453a"), 3)
		"reflow_toaster":
			_bench(ci, 8, 92, 184, Art.WOOD)
			Art.R(ci, 18, 48, 92, 44, Art.SILVER, 6)
			Art.R(ci, 26, 56, 58, 28, Color("2a1a12"), 3)
			if active:
				_glow(ci, 28, 58, 54, 24, Color(1.0, 0.45, 0.15), t)
			for i in range(3):
				Art.C(ci, 96, 60 + i * 10, 3.5, Color("1f2229"), 1)
			Art.R(ci, 120, 64, 34, 28, Color("23262d"), 3)
			Art.F(ci, 124, 70, 26, 8, Color("ff6a3a") if active else Color("552a1a"))
			_product(ci, prod, 156, 62, 30, xf)
			if stage >= 2:
				Art.R(ci, 18, 32, 92, 16, Art.SILVER, 4)
		"pnp_desktop":
			_bench(ci, 8, 96, 184, Color("6b7385"))
			Art.R(ci, 20, 40, 130, 56, Color("2f333c"), 5)
			_glass(ci, 26, 46, 118, 30)
			var hx := 50 + (sin(t * 2.2) * 40 if active else 0.0)
			Art.R(ci, 30, 48, 110, 5, Art.STEEL, 1, 1.5)
			Art.R(ci, hx, 50, 16, 14, accent, 2, 1.5)
			Art.L(ci, hx + 8, 64, hx + 8, 72 + abs(bob) * 3, Art.SILVER, 2)
			for i in range(6):
				Art.R(ci, 30 + i * 18, 80, 14, 12, Art.WHITE, 1, 1.5)
			_product(ci, prod, 154, 58, 36, xf)
			if stage >= 1:
				_beacon(ci, 140, 34, t, active)
		"reflow_oven":
			_cab(ci, 30, 52, 140, 80, IND, accent, stage)
			for i in range(4 + min(stage, 2)):
				var wx := 40 + i * 20
				if wx > 150:
					break
				Art.R(ci, wx, 74, 14, 22, Color("2a1a12"), 2, 1.5)
				if active:
					_glow(ci, wx + 2, 76, 10, 18, Color(1.0, 0.35 + i * 0.08, 0.1), t + i)
			_screen(ci, 128, 60, 34, 14, t, active)
			_conveyor(ci, 4, 100, 30, t, active)
			_conveyor(ci, 166, 100, 30, t, active)
			_product(ci, prod, 168, 74, 26, xf)
		"smt_line":
			_conveyor(ci, 4, 104, 192, t, active)
			var mods: int = 2 + min(stage, 2)
			var mw: float = 184.0 / mods
			for i in range(mods):
				var mx: float = 8 + i * mw
				_cab(ci, mx + 3, 36, mw - 8, 70, IND, accent, stage)
				_glass(ci, mx + 9, 46, mw - 20, 22)
				if i % 2 == 1:
					var hx2: float = mx + 12 + (abs(sin(t * 3 + i)) * (mw - 36) if active else 0.0)
					Art.R(ci, hx2, 48, 10, 10, accent, 2, 1.5)
				else:
					_screen(ci, mx + 12, 76, mw - 26, 12, t + i, active)
			var px := fmod(t * 25.0, 180.0) if active else 150.0
			_product(ci, prod, 8 + px, 84, 20, xf)
			if stage >= 1:
				_beacon(ci, 184, 30, t, active)
		"assembly_line":
			_conveyor(ci, 4, 100, 192, t, active)
			for i in range(2 + min(stage, 2)):
				Art.R(ci, 18 + i * 46, 60, 8, 40, Art.STEEL_D, 1, 1.5)
				Art.R(ci, 10 + i * 46, 56, 24, 8, Art.YELLOW, 2, 1.5)
				Art.L(ci, 22 + i * 46, 64, 30 + i * 46, 80 + bob * 2, Art.OUT, 3)
			for i in range(3):
				var px2 := fmod((t * 22.0 if active else 0.0) + i * 64.0, 190.0)
				_product(ci, prod, 2 + px2, 78, 24, xf)
			Art.R(ci, 4, 18, 192, 8, Color("ffd24a"), 2)
		"robot_cell":
			for i in range(9):
				Art.L(ci, 8 + i * 23, 30, 8 + i * 23, 146, Color(0.95, 0.8, 0.2, 0.55), 2)
			Art.L(ci, 6, 30, 194, 30, Art.YELLOW, 4)
			_conveyor(ci, 100, 104, 96, t, active)
			var a1 := -1.2 + (sin(t * 1.7) * 0.5 if active else 0.0)
			var a2 := 0.9 + (sin(t * 2.3) * 0.6 if active else 0.0)
			var base := Vector2(60, 126)
			var j1 := base + Vector2(cos(a1), sin(a1)) * 46
			var j2 := j1 + Vector2(cos(a1 + a2), sin(a1 + a2)) * 40
			Art.R(ci, 40, 126, 40, 20, Art.STEEL_D, 3)
			Art._limb(ci, base, j1, 12, accent)
			Art._limb(ci, j1, j2, 9, accent)
			Art.C(ci, base.x, base.y, 9, Art.WHITE)
			Art.C(ci, j1.x, j1.y, 7, Art.WHITE)
			Art.C(ci, j2.x, j2.y, 5, Art.OUT, 0)
			_product(ci, prod, 140, 74, 32, xf)
			if stage >= 2:
				_beacon(ci, 188, 26, t, active)
		"cnc":
			_cab(ci, 20, 30, 150, 104, IND, accent, stage)
			_glass(ci, 30, 44, 94, 64)
			var sx := 52 + (sin(t * 1.5) * 30 if active else 0.0)
			Art.R(ci, sx, 46, 18, 30, Art.STEEL_D, 2, 1.5)
			Art.L(ci, sx + 9, 76, sx + 9, 88, Art.SILVER, 3)
			Art.R(ci, 34, 92, 86, 12, Art.STEEL, 1, 1.5)
			_screen(ci, 132, 46, 30, 24, t, active)
			_product(ci, prod, 132, 86, 30, xf)
		"laser_cutter":
			_cab(ci, 12, 66, 176, 66, Color("2f333c"), accent, stage)
			Art.P(ci, Art.pts([12, 66, 30, 40, 170, 40, 188, 66]), Color(0.9, 0.45, 0.2, 0.35))
			var lx := 40 + (sin(t * 2.0) * 50 + 50 if active else 0.0)
			Art.R(ci, 30, 46, 140, 5, Art.STEEL, 1, 1.5)
			Art.R(ci, lx, 44, 12, 14, Art.SILVER, 2, 1.5)
			if active:
				Art.L(ci, lx + 6, 58, lx + 6, 66, Color("ff3b3b"), 3)
				Art.C(ci, lx + 6, 66, 4, Color(1, 0.6, 0.3, 0.8), 0)
			_screen(ci, 150, 80, 30, 14, t, active)
			_product(ci, prod, 30, 92, 30, xf)
		"etch_tank":
			_bench(ci, 8, 100, 184, Color("6b7385"))
			Art.R(ci, 30, 46, 80, 54, Color(0.85, 0.92, 1.0, 0.35), 4)
			Art.F(ci, 33, 62, 74, 36, Color(0.55, 0.38, 0.12, 0.85), 3)
			if active:
				for i in range(5):
					var p := fmod(t * 0.7 + i * 0.2, 1.0)
					Art.C(ci, 40 + i * 14, 96 - p * 32, 2.5, Color(1, 1, 1, 0.5 * (1 - p)), 0)
			Art.L(ci, 70, 30, 70, 70 + bob * 3, Art.STEEL_D, 2)
			Art.R(ci, 58, 64 + bob * 3, 24, 20, Art.COPPER, 1, 1.5)
			Art.R(ci, 124, 70, 28, 30, Color("7a4a24"), 6)
			_product(ci, prod, 154, 66, 32, xf)
		"uv_exposure":
			_bench(ci, 8, 100, 184, Art.WOOD)
			Art.R(ci, 24, 60, 110, 40, Color("2f333c"), 5)
			Art.R(ci, 24, 50, 110, 12, Art.STEEL_D, 3)
			if active:
				Art.F(ci, 30, 64, 98, 30, Color(0.6, 0.35, 1.0, 0.55 + 0.25 * sin(t * 4)), 3)
			_product(ci, prod, 146, 62, 38, xf)
		"plating_line":
			for i in range(3 + min(stage, 1)):
				var tx := 6 + i * 48
				Art.R(ci, tx, 86, 44, 60, Color("4a6a8a") if i % 2 == 0 else Color("6a5a3a"), 3)
				Art.F(ci, tx + 4, 92, 36, 14, Color(0.4, 0.8, 1.0, 0.5) if i % 2 == 0 else Color(0.9, 0.6, 0.2, 0.55), 2)
			Art.R(ci, 4, 22, 192, 8, Art.YELLOW, 2)
			var hx3 := 20 + (fmod(t * 20.0, 150.0) if active else 60.0)
			Art.L(ci, hx3 + 10, 30, hx3 + 10, 70 + bob * 4, Art.OUT, 2)
			Art.R(ci, hx3, 22, 20, 12, Art.STEEL_D, 2, 1.5)
			Art.R(ci, hx3 + 2, 70 + bob * 4, 16, 20, Art.COPPER, 1, 1.5)
			_product(ci, prod, 160, 50, 30, xf)
		"lamination_press":
			Art.R(ci, 40, 20, 12, 126, Art.STEEL_D, 2)
			Art.R(ci, 148, 20, 12, 126, Art.STEEL_D, 2)
			Art.R(ci, 34, 16, 132, 16, accent, 3)
			Art.R(ci, 88, 32, 24, 26 + (bob * 3 + 3 if active else 0.0), Art.SILVER, 2)
			var py := 60 + (bob * 3 + 3 if active else 0.0)
			for i in range(3):
				Art.R(ci, 54, py + i * 20, 92, 10, Art.STEEL, 2, 1.5)
				Art.F(ci, 58, py + i * 20 + 10, 84, 6, Art.COPPER if i < 2 else Art.PCB)
			Art.R(ci, 34, 130, 132, 16, Art.STEEL_D, 3)
			_product(ci, prod, 164, 96, 32, xf)
		"laser_drill":
			_cab(ci, 14, 40, 172, 94, IND, accent, stage)
			_glass(ci, 24, 52, 110, 46)
			var lx2 := 40 + (fmod(t * 60.0, 80.0) if active else 30.0)
			Art.R(ci, 30, 54, 98, 5, Art.STEEL, 1, 1.5)
			Art.R(ci, lx2, 56, 12, 18, Art.SILVER, 2, 1.5)
			if active:
				Art.L(ci, lx2 + 6, 74, lx2 + 6, 92, Color("ff3b3b"), 2)
			Art.R(ci, 30, 90, 98, 6, Art.PCB_BLACK, 1, 1.5)
			_screen(ci, 142, 52, 36, 24, t, active)
			_product(ci, prod, 144, 88, 34, xf)
		"winding_machine":
			_bench(ci, 8, 96, 184, Color("6b7385"))
			Art.R(ci, 24, 56, 70, 40, Art.TEAL, 4)
			var rot := t * 8.0 if active else 0.0
			Art.C(ci, 110, 72, 18, Art.COPPER)
			for i in range(4):
				var an := rot + i * PI / 2
				Art.L(ci, 110, 72, 110 + cos(an) * 16, 72 + sin(an) * 16, Art.dark(Art.COPPER, 0.35), 2)
			Art.C(ci, 160, 60, 14, Color("39404d"))
			Art.C(ci, 160, 60, 9, Art.COPPER, 1.5)
			Art.L(ci, 150, 64, 120, 66, Art.COPPER, 1.5)
			Art.R(ci, 34, 64, 30, 12, Color("12241a"), 2, 1.5)
			_product(ci, prod, 140, 76, 22, xf)
			if stage >= 2:
				Art.R(ci, 20, 30, 50, 24, Art.TEAL, 4)
		"reel_packer":
			_cab(ci, 30, 52, 120, 82, IND, accent, stage)
			var rr := t * 3.0 if active else 0.0
			for c in [[66, 40], [124, 40]]:
				Art.C(ci, c[0], c[1], 22, Art.WHITE)
				Art.C(ci, c[0], c[1], 6, Art.OUT, 0)
				for i in range(3):
					var an := rr + i * TAU / 3
					Art.C(ci, c[0] + cos(an) * 14, c[1] + sin(an) * 14, 3, Art.dark(Art.WHITE, 0.3), 0)
			Art.L(ci, 66, 62, 124, 62, Color("e2d6b4"), 3)
			_screen(ci, 44, 84, 40, 18, t, active)
			_product(ci, prod, 156, 96, 36, xf)
		"screen_printer":
			_cab(ci, 20, 66, 160, 68, IND, accent, stage)
			Art.R(ci, 34, 52, 132, 16, Art.STEEL, 2)
			Art.F(ci, 44, 56, 112, 8, Color(0.6, 0.75, 0.9, 0.6))
			var sq := 48 + (sin(t * 2.5) * 46 + 46 if active else 0.0)
			Art.R(ci, sq, 40, 8, 22, accent, 2, 1.5)
			_screen(ci, 36, 86, 40, 18, t, active)
			_product(ci, prod, 130, 84, 34, xf)
		"press_kiln":
			Art.R(ci, 10, 40, 110, 106, Color("8a4a34"), 30)
			for r in range(5):
				for c in range(4):
					Art.F(ci, 16 + c * 26 + (r % 2) * 12, 56 + r * 16, 22, 2, Art.dark(Color("8a4a34"), 0.35))
			Art.R(ci, 34, 80, 62, 50, Color("2a1a12"), 12)
			if active:
				_glow(ci, 38, 86, 54, 42, Color(1.0, 0.45, 0.1), t)
			Art.R(ci, 130, 50, 56, 96, Art.STEEL_D, 3)
			Art.R(ci, 140, 70 + bob * 3, 36, 20, Art.SILVER, 2)
			_product(ci, prod, 140, 104, 34, xf)
		"wet_bench":
			Art.R(ci, 6, 20, 188, 30, IND, 4)
			Art.F(ci, 12, 26, 176, 18, Color(0.8, 0.9, 1.0, 0.35))
			Art.R(ci, 6, 84, 188, 62, IND, 4)
			for i in range(3):
				Art.R(ci, 20 + i * 58, 70, 44, 16, Color(0.85, 0.92, 1.0, 0.4), 3)
				Art.F(ci, 23 + i * 58, 74, 38, 10, [Color(0.4, 0.7, 1.0, 0.7), Color(0.6, 0.9, 0.7, 0.7), Color(0.7, 0.85, 1.0, 0.6)][i], 2)
				Art.L(ci, 42 + i * 58, 50, 42 + i * 58, 60, Art.SILVER, 3)
			Art.F(ci, 6, 50, 188, 3, accent)
			_product(ci, prod, 150, 98, 34, xf)
		"tube_furnace":
			_bench(ci, 6, 100, 188, Color("6b7385"))
			Art.R(ci, 18, 58, 120, 42, Art.STEEL_D, 6)
			Art.R(ci, 10, 70, 140, 18, Color(0.85, 0.92, 1.0, 0.45), 8)
			if active:
				_glow(ci, 30, 72, 96, 14, Color(1.0, 0.4, 0.1), t)
			Art.R(ci, 56, 74, 40, 8, Art.WHITE, 2, 1.5)
			for i in range(5):
				Art.F(ci, 60 + i * 7, 70, 2, 12, Art.SILICON)
			Art.R(ci, 150, 64, 38, 36, Color("23262d"), 4)
			Art.R(ci, 154, 70, 30, 12, Color("2a0f0a"), 2, 1.5)
			Art.F(ci, 157, 74, 24 if active else 8, 4, Color("ff5a2a"))
			if stage >= 2:
				Art.R(ci, 18, 34, 120, 22, Art.STEEL_D, 6)
				Art.R(ci, 10, 40, 140, 10, Color(0.85, 0.92, 1.0, 0.45), 5)
			_product(ci, prod, 152, 30, 30, xf)
		"microscope_stepper":
			_bench(ci, 6, 104, 188, Color("6b7385"))
			Art.R(ci, 40, 92, 60, 12, Art.WHITE, 3)
			Art.R(ci, 60, 30, 16, 62, Art.WHITE, 4)
			Art.R(ci, 52, 24, 42, 18, Art.WHITE, 5)
			Art.R(ci, 64, 70, 10, 16, Art.STEEL_D, 2, 1.5)
			Art.R(ci, 110, 40, 40, 26, Color("2f333c"), 4)
			if active:
				Art.P(ci, Art.pts([110, 52, 78, 70, 78, 80]), Color(1.0, 0.95, 0.4, 0.5), 0)
			_product(ci, prod, 150, 66, 34, xf)
			if stage >= 1:
				_screen(ci, 156, 30, 32, 24, t, active)
		"spin_coater":
			_bench(ci, 6, 100, 188, Art.WHITE)
			Art.R(ci, 30, 70, 70, 30, Art.STEEL, 5)
			ci.draw_arc(Vector2(65, 70), 26, PI, TAU, 20, Art.OUT, 3, true)
			Art.F(ci, 42, 64, 46, 4, Art.SILICON)
			if active:
				for i in range(3):
					var an := t * 20.0 + i * TAU / 3
					Art.L(ci, 65, 66, 65 + cos(an) * 22, 66 + sin(an) * 3, Color(0.8, 0.5, 1.0, 0.6), 2)
			Art.R(ci, 120, 70, 50, 30, Color("23262d"), 4)
			Art.F(ci, 126, 76, 30, 8, Art.LED_ON if active else Color("1a2a1a"))
			_product(ci, prod, 126, 34, 32, xf)
		"stepper":
			_cab(ci, 20, 20, 120, 114, IND, accent, stage)
			Art.R(ci, 56, 30, 48, 50, IND_D, 4)
			Art.R(ci, 70, 80, 20, 20, Art.STEEL_D, 2)
			_glass(ci, 30, 96, 100, 26)
			if active:
				Art.F(ci, 32, 98, 96, 22, Color(1.0, 0.9, 0.3, 0.35 + 0.2 * sin(t * 5)))
			_screen(ci, 146, 40, 40, 30, t, active)
			Art.R(ci, 146, 76, 40, 58, IND, 4)
			_product(ci, prod, 150, 92, 32, xf)
			if stage >= 1:
				_beacon(ci, 132, 14, t, active)
		"sputter":
			_bench(ci, 6, 104, 188, Color("6b7385"))
			Art.R(ci, 30, 92, 80, 12, Art.STEEL_D, 3)
			Art.P(ci, Art.pts([36, 92, 36, 52, 50, 32, 90, 32, 104, 52, 104, 92]), Color(0.85, 0.92, 1.0, 0.35))
			if active:
				Art.C(ci, 70, 62, 16 + sin(t * 7) * 2, Color(0.7, 0.4, 1.0, 0.55), 0)
				Art.C(ci, 70, 62, 7, Color(0.95, 0.8, 1.0, 0.8), 0)
			Art.R(ci, 64, 24, 12, 10, Art.STEEL_D, 2, 1.5)
			Art.R(ci, 124, 70, 44, 34, Art.STEEL, 4)
			Art.C(ci, 146, 87, 10, Art.STEEL_D, 1.5)
			_product(ci, prod, 130, 32, 32, xf)
		"fab_bay":
			Art.R(ci, 0, 10, 200, 8, Art.STEEL_D, 2)
			var fx := fmod(t * 30.0, 180.0) if active else 80.0
			Art.R(ci, fx, 18, 20, 16, Art.WHITE, 3, 1.5)
			Art.L(ci, fx + 10, 34, fx + 10, 40, Art.OUT, 2)
			for i in range(3 + min(stage, 1)):
				var w: float = 200.0 / (3 + min(stage, 1))
				var bx: float = i * w
				_cab(ci, bx + 4, 40, w - 8, 94, IND, accent, stage)
				_screen(ci, bx + 10, 52, w - 20, 16, t + i, active)
				Art.R(ci, bx + 10, 80, w - 20, 22, IND_D, 3, 1.5)
				Art.C(ci, bx + w / 2.0, 116, 6, Art.LED_ON if active else Art.STEEL_D, 1.5)
			_product(ci, prod, 152, 90, 28, xf)
		"dlp_litho":
			_bench(ci, 6, 104, 188, Art.WOOD)
			Art.R(ci, 40, 30, 60, 28, Color("2f333c"), 5)
			Art.C(ci, 70, 58, 8, Color("1a1c22"), 2)
			if active:
				Art.P(ci, Art.pts([62, 62, 78, 62, 92, 96, 48, 96]), Color(1.0, 0.95, 0.5, 0.4), 0)
			Art.R(ci, 40, 96, 60, 8, Art.SILICON, 2, 1.5)
			Art.R(ci, 64, 58, 12, 4, Art.STEEL_D, 1, 1)
			Art.L(ci, 30, 104, 30, 30, Art.STEEL_D, 4)
			_screen(ci, 120, 66, 44, 30, t, active)
			_product(ci, prod, 152, 30, 32, xf)
		"probe_station":
			_bench(ci, 6, 104, 188, Color("6b7385"))
			Art.R(ci, 30, 86, 90, 18, Art.STEEL_D, 3)
			Art.C(ci, 75, 86, 22, Art.SILVER, 1.5)
			Art.R(ci, 66, 26, 18, 46, Art.WHITE, 4)
			Art.R(ci, 58, 20, 36, 14, Art.WHITE, 4)
			Art.L(ci, 30, 76, 66, 84, Art.SILVER, 3)
			Art.L(ci, 120, 76, 84, 84, Art.SILVER, 3)
			Art.R(ci, 20, 70, 16, 12, Art.STEEL, 2, 1.5)
			Art.R(ci, 114, 70, 16, 12, Art.STEEL, 2, 1.5)
			_screen(ci, 140, 60, 46, 34, t, active)
			_product(ci, prod, 146, 24, 32, xf)
		"implanter":
			_cab(ci, 6, 60, 70, 74, IND, accent, stage)
			Art.R(ci, 70, 78, 70, 18, Art.STEEL, 6)
			if active:
				Art.F(ci, 72, 84, 66, 6, Color(0.4, 1.0, 1.0, 0.5 + 0.3 * sin(t * 6)), 2)
			Art.R(ci, 92, 60, 26, 56, Color("c43a3a"), 6)
			_cab(ci, 136, 52, 58, 82, IND, accent, stage)
			_screen(ci, 144, 62, 42, 22, t, active)
			Art.P(ci, Art.pts([30, 60, 40, 40, 50, 60]), Art.YELLOW, 1.5)
			_product(ci, prod, 146, 92, 32, xf)
		_:
			_cab(ci, 30, 40, 140, 94, IND, accent, stage)
			_screen(ci, 50, 60, 100, 30, t, active)
			_product(ci, prod, 80, 96, 34, xf)
	ci.draw_set_transform_matrix(parent)


# ============================================================ QA and shipping stations (160×150)
static func station(ci: CanvasItem, key: String, rect: Rect2, stage: int, t: float, active: bool, parent := Transform2D.IDENTITY, accent := Art.ORANGE) -> void:
	var xf := parent * Art.fit(rect, 160, 150)
	ci.draw_set_transform_matrix(xf)
	var boxes := 1 + stage
	match key:
		"qa_bench":
			_bench(ci, 6, 96, 148, Art.WOOD)
			Art.L(ci, 30, 96, 40, 50, Art.STEEL_D, 3)
			Art.L(ci, 40, 50, 70, 46, Art.STEEL_D, 3)
			Art.C(ci, 76, 56, 14, Color(0.7, 0.9, 1.0, 0.45))
			Art.R(ci, 96, 70, 24, 26, Art.YELLOW, 4)
			Art.R(ci, 100, 74, 16, 8, Color("1a2a1a"), 1, 1)
			_check(ci, 132, 80, active, t)
		"qa_aoi":
			_cab(ci, 14, 44, 100, 90, IND, accent, stage)
			_glass(ci, 22, 56, 84, 34)
			var cx: float = 30 + (abs(sin(t * 2.0)) * 60 if active else 20.0)
			Art.R(ci, cx, 58, 14, 14, Art.STEEL_D, 2, 1.5)
			_screen(ci, 118, 50, 36, 30, t, active)
			_check(ci, 136, 100, active, t)
		"qa_xray":
			_cab(ci, 10, 30, 110, 104, Color("cfd3db"), accent, stage)
			Art.R(ci, 30, 52, 70, 46, Color("1a1d24"), 3)
			if active:
				Art.F(ci, 34, 56, 62, 38, Color(0.4, 0.9, 1.0, 0.25 + 0.15 * sin(t * 3)))
			Art.C(ci, 65, 112, 8, Art.YELLOW, 1.5)
			Art.C(ci, 65, 112, 2.5, Art.OUT, 0)
			_check(ci, 138, 90, active, t)
		"qa_probe":
			_bench(ci, 6, 100, 148, Color("6b7385"))
			Art.R(ci, 20, 86, 60, 14, Art.STEEL_D, 3)
			Art.C(ci, 50, 86, 16, Art.SILVER, 1.5)
			Art.R(ci, 42, 36, 14, 40, Art.WHITE, 4)
			Art.L(ci, 22, 70, 46, 82, Art.SILVER, 2.5)
			_screen(ci, 92, 50, 52, 40, t, active)
			if active:
				for i in range(4):
					for j in range(3):
						Art.F(ci, 98 + i * 11, 56 + j * 10, 8, 7, Art.LED_ON if (i * 3 + j + int(t * 2)) % 7 != 0 else Art.RED)
		"qa_tester":
			_cab(ci, 10, 20, 60, 114, Color("2f333c"), accent, stage)
			for i in range(8):
				Art.C(ci, 24 + (i % 4) * 11, 40 + int(i / 4) * 12, 2.5, Art.LED_ON if active and (i + int(t * 3)) % 3 != 0 else Art.STEEL_D, 0)
			Art.R(ci, 20, 70, 40, 50, Art.STEEL_D, 3)
			_cab(ci, 78, 56, 70, 78, IND, accent, stage)
			_glass(ci, 86, 66, 54, 30)
			_check(ci, 113, 112, active, t)
		"ship_cart":
			for i in range(boxes + 1):
				_parcel(ci, 30 + (i % 2) * 34, 112 - int(i / 2) * 26, 32, 26)
			Art.L(ci, 104, 140, 104, 70, Art.STEEL_D, 4)
			Art.L(ci, 104, 140, 136, 140, Art.STEEL_D, 4)
			Art.C(ci, 108, 140, 6, Color("23262d"))
			Art.C(ci, 130, 140, 6, Color("23262d"))
			_parcel(ci, 108, 110, 26, 26)
		"ship_van":
			var dx := (sin(t * 1.0) * 2.0) if active else 0.0
			Art.R(ci, 8 + dx, 64, 112, 64, Art.WHITE, 8)
			Art.P(ci, Art.pts([120 + dx, 64, 140 + dx, 64, 154 + dx, 96, 154 + dx, 128, 120 + dx, 128]), Art.WHITE)
			Art.P(ci, Art.pts([124 + dx, 70, 138 + dx, 70, 148 + dx, 94, 124 + dx, 94]), Color(0.6, 0.85, 1.0, 0.8))
			Art.F(ci, 8 + dx, 96, 112, 8, accent)
			Art.C(ci, 34 + dx, 132, 12, Color("23262d"))
			Art.C(ci, 34 + dx, 132, 5, Art.SILVER, 1.5)
			Art.C(ci, 130 + dx, 132, 12, Color("23262d"))
			Art.C(ci, 130 + dx, 132, 5, Art.SILVER, 1.5)
			for i in range(min(boxes, 3)):
				_parcel(ci, 12 + i * 30, 30, 26, 24)
		"ship_truck":
			Art.R(ci, 0, 10, 70, 136, Color("4a505e"), 2)
			for i in range(8):
				Art.F(ci, 4, 16 + i * 15, 62, 3, Color("3a3e49"))
			Art.F(ci, 0, 4, 70, 6, Art.YELLOW)
			Art.R(ci, 60, 50, 92, 74, Art.WHITE, 3)
			Art.F(ci, 60, 64, 92, 6, accent)
			Art.C(ci, 120, 130, 11, Color("23262d"))
			Art.C(ci, 140, 130, 11, Color("23262d"))
			for i in range(min(boxes, 4)):
				_parcel(ci, 8 + (i % 2) * 28, 100 - int(i / 2) * 22, 24, 20)
		_:
			Art.R(ci, 20, 60, 120, 74, Art.STEEL, 4)
	ci.draw_set_transform_matrix(parent)


static func _check(ci: CanvasItem, x: float, y: float, active: bool, t: float) -> void:
	Art.C(ci, x, y, 12, Art.GREEN if active else Art.STEEL_D)
	Art.L(ci, x - 6, y, x - 2, y + 5, Art.WHITE, 3)
	Art.L(ci, x - 2, y + 5, x + 6, y - 5, Art.WHITE, 3)


static func _parcel(ci: CanvasItem, x: float, y: float, w: float, h: float) -> void:
	Art.R(ci, x, y, w, h, Color("b98a52"), 2, 1.5)
	Art.F(ci, x + w / 2.0 - 3, y, 6, h, Color("e2cfa6"))


# ============================================================ rooms
const _ROOM := {
	"garage": {"wall": Color("4f545f"), "pat": "blocks", "floor": Color("383c45"), "fpat": "concrete", "props": ["door", "pegboard", "bulb"]},
	"bedroom": {"wall": Color("4b4060"), "pat": "paper", "floor": Color("6b4a33"), "fpat": "wood", "props": ["window", "poster", "shelf"]},
	"workshop": {"wall": Color("6b4038"), "pat": "bricks", "floor": Color("4a4038"), "fpat": "wood", "props": ["tallwin", "pegboard", "lamps"]},
	"factory": {"wall": Color("3e4757"), "pat": "panels", "floor": Color("454b56"), "fpat": "epoxy", "props": ["beams", "lamps", "banner"]},
	"homelab": {"wall": Color("3e5358"), "pat": "paper", "floor": Color("5e4a36"), "fpat": "wood", "props": ["window", "shelf", "bulb"]},
	"proto_shop": {"wall": Color("56606f"), "pat": "panels", "floor": Color("4d5562"), "fpat": "epoxy", "props": ["tallwin", "lamps", "banner"]},
	"pcb_plant": {"wall": Color("34504a"), "pat": "panels", "floor": Color("3f4a48"), "fpat": "epoxy", "props": ["beams", "pipes", "lamps"]},
	"workbench": {"wall": Color("5e4632"), "pat": "planks", "floor": Color("4a3a2c"), "fpat": "wood", "props": ["pegboard", "window", "bulb"]},
	"industrial": {"wall": Color("4f4a44"), "pat": "panels", "floor": Color("46423e"), "fpat": "epoxy", "props": ["beams", "pipes", "lamps"]},
	"ceramic_plant": {"wall": Color("5a463c"), "pat": "bricks", "floor": Color("4a3f3a"), "fpat": "epoxy", "props": ["beams", "pipes", "lamps"]},
	"shed": {"wall": Color("6a5038"), "pat": "planks", "floor": Color("5a4a3a"), "fpat": "wood", "props": ["curtain", "window", "bulb"]},
	"garage_fab": {"wall": Color("4f545f"), "pat": "blocks", "floor": Color("383c45"), "fpat": "concrete", "props": ["curtain", "pegboard", "bulb"]},
	"cleanroom": {"wall": Color("b4bbc7"), "pat": "clean", "floor": Color("9aa1ae"), "fpat": "perf", "props": ["filters", "yellow"]},
	"fab": {"wall": Color("bfc5d0"), "pat": "clean", "floor": Color("a3aab6"), "fpat": "perf", "props": ["filters", "rail", "yellow"]},
}


const _HEAVY_PROPS := ["pegboard", "window", "tallwin", "poster", "shelf", "door", "banner"]


static func room(ci: CanvasItem, theme: String, rect: Rect2, t: float, floor_frac := 0.16, light := false) -> void:
	## Back wall and floor for one production floor. Drawn in node coordinates (not normalized):
	## patterns keep their real size, so every room of the same theme looks alike at any width.
	var th: Dictionary = _ROOM.get(theme, _ROOM["factory"])
	var x := rect.position.x
	var y := rect.position.y
	var w := rect.size.x
	var h := rect.size.y
	var fy := y + h * (1.0 - floor_frac)
	var wall: Color = th["wall"]
	ci.draw_rect(Rect2(x, y, w, fy - y), wall)
	match th["pat"]:
		"blocks":
			var bh := 26.0
			var r := 0
			var yy := y
			while yy < fy:
				var off := 0.0 if r % 2 == 0 else 26.0
				var xx := x - off
				while xx < x + w:
					var br := Rect2(xx, yy, 52, bh).intersection(Rect2(x, y, w, fy - y))
					if br.size.x > 1.0:
						ci.draw_rect(br, Art.dark(wall, 0.18), false, 2.0)
					xx += 52.0
				yy += bh
				r += 1
		"bricks":
			var bh2 := 14.0
			var r2 := 0
			var yy2 := y
			while yy2 < fy:
				var xx2 := x - (0.0 if r2 % 2 == 0 else 16.0)
				while xx2 < x + w:
					var br2 := Rect2(xx2 + 1, yy2 + 1, 30, bh2 - 2).intersection(Rect2(x, y, w, fy - y))
					if br2.size.x > 0.0:
						ci.draw_rect(br2, Art.lite(wall, 0.05 * ((r2 * 7 + int(xx2 - x)) % 3)))
					xx2 += 32.0
				yy2 += bh2
				r2 += 1
		"planks":
			var xx3 := x
			while xx3 < x + w:
				ci.draw_line(Vector2(xx3, y), Vector2(xx3, fy), Art.dark(wall, 0.25), 2.0)
				xx3 += 34.0
		"panels":
			var xx4 := x
			while xx4 < x + w:
				ci.draw_rect(Rect2(xx4 + 2, y + 2, min(76.0, x + w - xx4 - 2), fy - y - 4), Art.lite(wall, 0.04))
				ci.draw_line(Vector2(xx4, y), Vector2(xx4, fy), Art.dark(wall, 0.3), 3.0)
				xx4 += 80.0
		"paper":
			var xx5 := x
			while xx5 < x + w:
				ci.draw_line(Vector2(xx5, y), Vector2(xx5, fy), Art.lite(wall, 0.06), 6.0)
				xx5 += 22.0
		"clean":
			var xx6 := x
			while xx6 < x + w:
				ci.draw_rect(Rect2(xx6 + 2, y + 2, min(56.0, x + w - xx6 - 2), fy - y - 4), Art.lite(wall, 0.06))
				if int((xx6 - x) / 60.0) % 3 == 1:
					Art.R(ci, xx6 + 10, y + (fy - y) * 0.3, min(40.0, x + w - xx6 - 12), (fy - y) * 0.3, Color("8fa3bf"), 2, 1.5)
					Art.F(ci, xx6 + 14, y + (fy - y) * 0.3 + 4, min(32.0, x + w - xx6 - 20), (fy - y) * 0.3 - 8, Color("a9bcd6"))
				xx6 += 60.0
	# props on the wall
	var props: Array = th["props"]
	var ph := fy - y
	for p in props:
		if light and p in _HEAVY_PROPS:
			continue
		match p:
			"door":
				var dw: float = min(220.0, w * 0.3)
				ci.draw_rect(Rect2(x + w - dw - 20, y + ph * 0.15, dw, ph * 0.85), Color("8a8f99"))
				var yy7 := y + ph * 0.15
				while yy7 < fy:
					ci.draw_line(Vector2(x + w - dw - 20, yy7), Vector2(x + w - 20, yy7), Color("6b7080"), 3.0)
					yy7 += 16.0
			"pegboard":
				var px := x + w * 0.38
				Art.F(ci, px, y + ph * 0.18, min(120.0, x + w - px), ph * 0.42, Color("b08a5a"), 3)
				for i in range(4):
					Art.L(ci, px + 16 + i * 28, y + ph * 0.25, px + 16 + i * 28, y + ph * 0.42, Art.STEEL, 4)
			"bulb":
				Art.L(ci, x + w * 0.2, y, x + w * 0.2, y + ph * 0.18, Art.OUT, 2)
				ci.draw_circle(Vector2(x + w * 0.2, y + ph * 0.2), 30, Color(1, 0.9, 0.6, 0.08))
				Art.C(ci, x + w * 0.2, y + ph * 0.2, 6, Color("ffe7a0"), 1.5)
			"window", "tallwin":
				var tall: bool = p == "tallwin"
				for k in range(1 if not tall else 3):
					var wx := x + w * (0.08 + k * 0.3)
					var wh := ph * (0.6 if tall else 0.36)
					Art.R(ci, wx, y + ph * 0.12, 70, wh, Color("1d2a44"), 2)
					Art.F(ci, wx + 5, y + ph * 0.12 + 5, 60, wh - 10, Color("26365a"))
					Art.L(ci, wx + 35, y + ph * 0.12, wx + 35, y + ph * 0.12 + wh, Art.OUT, 3)
					Art.C(ci, wx + 50, y + ph * 0.12 + 16, 4, Color("f5f0c8"), 0)
			"poster":
				Art.R(ci, x + w * 0.55, y + ph * 0.15, 54, 70, Color("2b5aa8"), 2)
				Art.C(ci, x + w * 0.55 + 27, y + ph * 0.15 + 30, 12, Art.YELLOW, 1.5)
			"shelf":
				var sx := x + w * 0.72
				Art.F(ci, sx, y + ph * 0.4, 110, 6, Color("8a6a4a"))
				for i in range(4):
					Art.R(ci, sx + 6 + i * 26, y + ph * 0.4 - 22, 18, 22, Art.PAINT[(i * 3) % 8], 2, 1.5)
			"lamps":
				var xx8 := x + 60.0
				while xx8 < x + w:
					Art.L(ci, xx8, y, xx8, y + 14, Art.OUT, 2)
					Art.P(ci, Art.pts([xx8 - 18, y + 26, xx8 - 8, y + 14, xx8 + 8, y + 14, xx8 + 18, y + 26]), Color("3a3e49"), 1.5)
					ci.draw_colored_polygon(Art.pts([xx8 - 18, y + 26, xx8 + 18, y + 26, xx8 + 50, fy, xx8 - 50, fy]), Color(1, 0.95, 0.75, 0.04))
					xx8 += 240.0
			"beams":
				ci.draw_rect(Rect2(x, y, w, 12), Art.dark(wall, 0.35))
				var xx9 := x
				while xx9 < x + w:
					ci.draw_line(Vector2(xx9, y + 12), Vector2(xx9 + 40, y), Art.dark(wall, 0.35), 4.0)
					xx9 += 40.0
			"banner":
				Art.R(ci, x + w * 0.42, y + ph * 0.2, 130, 34, Art.ORANGE, 3)
				Art.F(ci, x + w * 0.42 + 12, y + ph * 0.2 + 14, 106, 6, Color(1, 1, 1, 0.6))
			"pipes":
				Art.L(ci, x, y + ph * 0.12, x + w, y + ph * 0.12, Art.STEEL_D, 10)
				Art.L(ci, x, y + ph * 0.12, x + w, y + ph * 0.12, Art.STEEL, 6)
				Art.L(ci, x, y + ph * 0.2, x + w, y + ph * 0.2, Color("3a6a8a"), 7)
			"curtain":
				var cx := x + w * 0.62
				for i in range(6):
					ci.draw_rect(Rect2(cx + i * 16, y + 4, 14, ph - 8), Color(0.85, 0.92, 1.0, 0.12))
					ci.draw_line(Vector2(cx + i * 16, y + 4), Vector2(cx + i * 16, fy), Color(1, 1, 1, 0.18), 1.5)
			"filters":
				var xx10 := x
				while xx10 < x + w:
					if xx10 + 56 <= x + w:
						Art.R(ci, xx10 + 4, y + 2, 52, 14, Color("eef1f6"), 1, 1.5)
						for i in range(4):
							Art.F(ci, xx10 + 10 + i * 11, y + 6, 6, 6, Color("c9ced8"))
					xx10 += 60.0
			"rail":
				Art.F(ci, x, y + 22, w, 5, Art.STEEL_D)
	# floor
	var fl: Color = th["floor"]
	ci.draw_rect(Rect2(x, fy, w, y + h - fy), fl)
	ci.draw_rect(Rect2(x, fy, w, 4), Art.dark(fl, 0.35))
	match th["fpat"]:
		"wood":
			var yy := fy + 10.0
			while yy < y + h:
				ci.draw_line(Vector2(x, yy), Vector2(x + w, yy), Art.dark(fl, 0.2), 2.0)
				yy += 12.0
		"epoxy":
			ci.draw_rect(Rect2(x, fy + 12, w, 4), Color(0.95, 0.78, 0.2, 0.7))
		"perf":
			var xx := x + 4.0
			while xx < x + w:
				ci.draw_line(Vector2(xx, fy + 6), Vector2(xx, y + h), Art.dark(fl, 0.12), 2.0)
				xx += 10.0
		"concrete":
			ci.draw_circle(Vector2(x + w * 0.3, fy + (y + h - fy) * 0.55), 18, Color(0, 0, 0, 0.12))
	if "yellow" in props:
		ci.draw_rect(Rect2(x, y, w, h), Color(1.0, 0.82, 0.25, 0.14))


# ============================================================ buildings (map, 160×120)
static func building(ci: CanvasItem, theme: String, spec: String, rect: Rect2, t: float, active: bool, parent := Transform2D.IDENTITY) -> void:
	var xf := parent * Art.fit(rect, 160, 120)
	ci.draw_set_transform_matrix(xf)
	var sc: Color = Art.SPEC_COLOR.get(spec, Art.ORANGE)
	Art.F(ci, 4, 112, 152, 8, Color(0, 0, 0, 0.25), 4)
	match theme:
		"garage", "bedroom", "homelab", "shed", "workbench", "garage_fab":
			Art.R(ci, 24, 56, 112, 58, Color("c9b79a") if theme != "shed" else Color("8a6a4a"), 2)
			Art.P(ci, Art.pts([16, 60, 80, 20, 144, 60]), Color("8a3a2e"))
			Art.R(ci, 40, 74, 50, 40, Color("8a8f99"), 2)
			for i in range(4):
				Art.L(ci, 40, 82 + i * 8, 90, 82 + i * 8, Color("6b7080"), 2)
			Art.R(ci, 100, 72, 26, 22, Color("ffd98a") if active else Color("26365a"), 2)
		"workshop", "proto_shop":
			Art.R(ci, 14, 40, 132, 74, Color("8a4a3a"), 2)
			Art.F(ci, 14, 40, 132, 8, Color("5a2e26"))
			for i in range(4):
				Art.R(ci, 24 + i * 30, 56, 20, 26, Color("ffd98a") if active else Color("26365a"), 2, 1.5)
			Art.R(ci, 60, 88, 40, 26, Color("5a6070"), 2)
			Art.R(ci, 118, 18, 12, 24, Color("5a2e26"), 1)
		"factory", "industrial", "pcb_plant", "ceramic_plant":
			Art.R(ci, 8, 46, 144, 68, Color("9aa3b5"), 2)
			for i in range(4):
				Art.P(ci, Art.pts([8 + i * 36, 46, 8 + i * 36, 24, 44 + i * 36, 46]), Color("6b7385"))
				Art.F(ci, 10 + i * 36, 30, 4, 14, Color(0.7, 0.85, 1.0, 0.6))
			Art.R(ci, 120, 8, 14, 40, Color("6b7385"), 1)
			if active:
				var p := fmod(t * 0.4, 1.0)
				Art.C(ci, 127 + p * 10, 4 - p * 20, 6 + p * 8, Color(0.85, 0.85, 0.9, 0.5 * (1 - p)), 0)
			Art.R(ci, 20, 80, 50, 34, Color("5a6070"), 2)
		_:
			Art.R(ci, 6, 34, 148, 80, Color("e6e9ef"), 3)
			Art.F(ci, 6, 52, 148, 6, sc)
			for i in range(3):
				Art.R(ci, 20 + i * 44, 16, 16, 22, Color("cfd3db"), 2)
			Art.R(ci, 64, 84, 32, 30, Color("8a93a6"), 2)
	Art.R(ci, 54, 98 if theme in ["garage", "bedroom", "homelab", "shed", "workbench", "garage_fab"] else 60, 52, 14, sc, 3, 1.5)
	ci.draw_set_transform_matrix(parent)
