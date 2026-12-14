extends Control
## The factory as a building cross-section you scroll through (Idle Miner's shafts, as a factory):
##
##   [construction site of the next facility]
##   ┌ sign: facility name, income ─────────────┐
##   │ RECEIVING: parts arriving (own vs bought) │   one block per facility,
##   │ floor 1: machine → workers → │QA lift│    │   newest at the top
##   │ floor 2 ...                  │       │    │
##   │ floor 3 ...                  │       │    │
##   │ ground: Shipping dock    ←    QA station  │
##   └───────────────────────────────────────────┘
##
## Everything is drawn by Art/ArtWorld from the live economy: machine modules and crew grow with
## milestones, managers stand at their stations, crates pile up in front of a bottleneck.
## Tapping a floor or station opens its sheet; the round arrow buys with the current buy mode.

signal open_sheet(kind: Dictionary)
signal quick_buy(kind: Dictionary)

const SIGN_H := 70.0
const RECV_H := 136.0
const FLOOR_H := 236.0
const GROUND_H := 244.0
const BUILD_H := 300.0
const GAP := 28.0

var ci := 0
var t := 0.0
var blocks: Array = []         # {"type": "build"|"fac", "t": tier, "y": top}
var _layout_key := ""
var _redraw_acc := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	resized.connect(func(): _layout_key = ""; refresh_layout())


static func stage_of(lv: int) -> int:
	## 0 below Lv 10, then one step per few milestones: what the art shows
	if lv < 10:
		return 0
	if lv < 50:
		return 1
	if lv < 150:
		return 2
	return 3


func _c() -> Dictionary:
	return Economy.co(clampi(ci, 0, max(0, Economy.companies.size() - 1)))


func shaft_w() -> float:
	return clamp(size.x * 0.17, 96.0, 140.0)


func block_height(kind: String) -> float:
	if kind == "build":
		return BUILD_H
	return SIGN_H + RECV_H + 3.0 * FLOOR_H + GROUND_H


func block_y(tier: int) -> float:
	for b in blocks:
		if b["type"] == "fac" and b["t"] == tier:
			return b["y"]
	return 0.0


func refresh_layout() -> void:
	## Rebuild the block list and tap targets when the factory's shape changes.
	if Economy.companies.is_empty():
		return
	var c := _c()
	var key := "%d|%d|%s|%d" % [ci, c["fac"].size(), str(c["fac"].values().map(func(F): return F["lv"].map(func(l): return l > 0))), int(size.x)]
	if key == _layout_key:
		return
	_layout_key = key
	blocks.clear()
	var y := 0.0
	if Economy.next_facility(c) >= 0:
		blocks.append({"type": "build", "t": Economy.next_facility(c), "y": y})
		y += BUILD_H + GAP
	var tiers: Array = c["fac"].keys()
	tiers.sort()
	tiers.reverse()
	for tt in tiers:
		blocks.append({"type": "fac", "t": tt, "y": y})
		y += block_height("fac") + GAP
	custom_minimum_size.y = y
	_build_targets()


func _flat_button(r: Rect2, cb: Callable, tip := "") -> Button:
	var b := Button.new()
	b.flat = true
	for st in ["normal", "hover", "pressed", "focus", "disabled"]:
		b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	b.position = r.position
	b.size = r.size
	b.tooltip_text = tip
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	b.pressed.connect(cb)
	add_child(b)
	return b


func _build_targets() -> void:
	for ch in get_children():
		remove_child(ch)
		ch.queue_free()
	var W := size.x
	var FW := W - shaft_w()
	for b in blocks:
		var y: float = b["y"]
		var tt: int = b["t"]
		if b["type"] == "build":
			_flat_button(Rect2(0, y, W, BUILD_H), func(): emit_signal("open_sheet", {"type": "facility", "t": tt}), "Next facility")
			continue
		var ry := y + SIGN_H
		_flat_button(Rect2(0, ry, W, RECV_H), func(): emit_signal("open_sheet", {"type": "receiving", "t": tt}), "Receiving")
		for k in range(1, 4):
			var fy := ry + RECV_H + (k - 1) * FLOOR_H
			_flat_button(Rect2(0, fy, FW, FLOOR_H), func(): emit_signal("open_sheet", {"type": "line", "t": tt, "k": k}), "Line %d" % k)
			var b2 := _flat_button(Rect2(FW - 76, fy + 12, 64, 64), func(): emit_signal("quick_buy", {"type": "line", "t": tt, "k": k}), "Upgrade")
			b2.name = "up_%d_%d" % [tt, k]
		var gy := ry + RECV_H + 3.0 * FLOOR_H
		_flat_button(Rect2(0, gy, W * 0.5, GROUND_H), func(): emit_signal("open_sheet", {"type": "logi", "t": tt}), "Shipping")
		_flat_button(Rect2(W * 0.5, gy, W * 0.5, GROUND_H), func(): emit_signal("open_sheet", {"type": "logi", "t": tt}), "QA")
		_flat_button(Rect2(FW + 4, ry + RECV_H, shaft_w() - 8, 3.0 * FLOOR_H), func(): emit_signal("open_sheet", {"type": "logi", "t": tt}), "QA lift")
		var bs := _flat_button(Rect2(14, gy + 44, 60, 60), func(): emit_signal("quick_buy", {"type": "ship", "t": tt}), "Upgrade Shipping")
		bs.name = "up_ship_%d" % tt
		var bq := _flat_button(Rect2(W - 74, gy + 44, 60, 60), func(): emit_signal("quick_buy", {"type": "qa", "t": tt}), "Upgrade QA")
		bq.name = "up_qa_%d" % tt


func _process(delta: float) -> void:
	t += delta
	_redraw_acc += delta
	if _redraw_acc >= 1.0 / 30.0 and is_visible_in_tree():
		_redraw_acc = 0.0
		refresh_layout()
		queue_redraw()


# ============================================================ drawing
func _visible_rect() -> Rect2:
	var sc := get_parent() as ScrollContainer
	if sc == null:
		sc = get_parent().get_parent() as ScrollContainer if get_parent() else null
	if sc:
		return Rect2(0, sc.scroll_vertical - position.y - 50, size.x, sc.size.y + 100)
	return Rect2(Vector2.ZERO, size)


func _draw() -> void:
	if Economy.companies.is_empty():
		return
	ci = clampi(ci, 0, Economy.companies.size() - 1)
	refresh_layout()
	var vis := _visible_rect()
	var c := _c()
	for b in blocks:
		if b["type"] == "fac" and not c["fac"].has(b["t"]):
			continue
		var h := block_height(b["type"])
		if b["y"] + h < vis.position.y or b["y"] > vis.end.y:
			continue
		if b["type"] == "build":
			_draw_build(c, b["t"], b["y"])
		else:
			_draw_facility(c, b["t"], b["y"], vis)


func _text(x: float, y: float, s: String, sz := 18, col := Color("e9ecf3"), font_w := -1.0) -> void:
	var f := get_theme_default_font()
	draw_string(f, Vector2(x + 1, y + 2), s, HORIZONTAL_ALIGNMENT_LEFT, font_w, sz, Color(0, 0, 0, 0.75))
	draw_string(f, Vector2(x, y), s, HORIZONTAL_ALIGNMENT_LEFT, font_w, sz, col)


func _badge(x: float, y: float, s: String, col: Color, txt := Color("0b0d12")) -> float:
	var f := get_theme_default_font()
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x + 18
	Art.R(self, x, y, w, 28, col, 9)
	draw_string(f, Vector2(x + 9, y + 20), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, txt)
	return w


func _up_button(x: float, y: float, r: float, afford: bool, price: float) -> void:
	Art.C(self, x, y, r + 3, Color(0, 0, 0, 0.35), 0)
	Art.C(self, x, y, r, Color("3fb97a") if afford else Color("4a505e"), 2.5)
	Art.P(self, Art.pts([x - r * 0.42, y + r * 0.1, x, y - r * 0.45, x + r * 0.42, y + r * 0.1]), Color("f4f6fa"), 0)
	draw_rect(Rect2(x - r * 0.16, y + r * 0.05, r * 0.32, r * 0.38), Color("f4f6fa"))
	var f := get_theme_default_font()
	var s := Fmt.money(price)
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
	_text(x - w / 2.0, y + r + 18, s, 15, Color("e8b04a") if afford else Color("8d93a5"))


func _draw_build(c: Dictionary, nt: int, y: float) -> void:
	var W := size.x
	var fa := GameData.facility(c["spec"], nt)
	ArtWorld.room(self, str(fa.get("theme", "factory")), Rect2(0, y, W, BUILD_H), t, 0.14)
	draw_rect(Rect2(0, y, W, BUILD_H), Color(0.05, 0.06, 0.09, 0.62))
	for i in range(int(W / 40.0) + 1):
		Art.P(self, Art.pts([i * 40, y, i * 40 + 20, y, i * 40, y + 20]), Art.YELLOW, 0)
	draw_rect(Rect2(0, y, W, 20), Color(0.95, 0.78, 0.2, 0.25))
	for i in range(4):
		var sx := W * 0.55 + i * 50.0
		draw_line(Vector2(sx, y + 40), Vector2(sx, y + BUILD_H), Color("8a93a6"), 4)
		draw_line(Vector2(sx, y + 60 + i * 30), Vector2(sx + 50, y + 100 + i * 30), Color("8a93a6"), 3)
	var price := Economy.facility_price(c, nt)
	var cash: float = c["cash"]
	_text(24, y + 70, "Next: " + str(fa["name"]), 28, Color("e8b04a"))
	_text(24, y + 104, str(fa.get("story", "")).substr(0, 60) + ("…" if str(fa.get("story", "")).length() > 60 else ""), 16, Color("c9ccd6"))
	Art.R(self, 24, y + 140, W * 0.5, 22, Color("252b3e"), 8)
	Art.F(self, 27, y + 143, (W * 0.5 - 6) * clamp(cash / price, 0.0, 1.0), 16, Color("3fb97a"), 6)
	_text(24, y + 200, "Move in: " + Fmt.money(price), 22, Color("3fb97a") if cash >= price else Color("e9ecf3"))
	_text(24, y + 232, "Tap to see what comes with it", 15, Color("8d93a5"))
	ArtWorld.machine(self, str(GameData.line(c["spec"], nt, 1)["machine"]), Rect2(W * 0.56, y + 90, W * 0.4, BUILD_H - 100), 0, 0.0, "", false)
	draw_rect(Rect2(W * 0.56, y + 90, W * 0.4, BUILD_H - 100), Color(0.07, 0.08, 0.12, 0.45))


func _draw_facility(c: Dictionary, tt: int, y: float, vis: Rect2) -> void:
	var W := size.x
	var SW := shaft_w()
	var FW := W - SW
	var fa := GameData.facility(c["spec"], tt)
	var theme := str(fa.get("theme", "factory"))
	var F: Dictionary = c["fac"][tt]
	var fl: Dictionary = Economy.flow(c, tt, true)
	var accent: Color = Art.SPEC_COLOR.get(c["spec"], Art.ORANGE)
	var cash: float = c["cash"]
	var speed: float = clamp(fl["f"], 0.15, 1.0)
	# ---------------- sign
	Art.R(self, 0, y, W, SIGN_H, Color("252b3e"), 10)
	Art.F(self, 0, y + SIGN_H - 6, W, 6, accent)
	_text(18, y + 32, str(fa["name"]), 26, Color("e8b04a"))
	_text(18, y + 56, "Facility %d · %s" % [tt + 1, Fmt.rate(_fac_income(c, tt))], 16, Color("c9ccd6"))
	if fl["limit"] != "production":
		_badge(W - 220, y + 20, "Bottleneck: " + ("QA" if fl["limit"] == "qa" else "Shipping"), Color("e5604d"), Color("f4f6fa"))
	# ---------------- receiving (roof)
	var ry := y + SIGN_H
	draw_rect(Rect2(0, ry, W, RECV_H), Color("1d2a44"))
	for i in range(7):
		Art.C(self, 40 + i * 104, ry + 18 + (i % 3) * 10, 1.8, Color(1, 1, 1, 0.55), 0)
	Art.R(self, 0, ry + RECV_H - 30, W, 30, Color("3a3e49"), 0)
	_text(16, ry + 26, "RECEIVING", 16, Color("8d93a5"))
	var parts := _facility_parts(c, tt)
	var px := 16.0
	var own_makers := {}
	for r in parts:
		if px > FW - 60:
			break
		Art.R(self, px, ry + 38, 56, 54, Color("b98a52"), 3)
		Art.item(self, r["item"], Rect2(px + 4, ry + 40, 48, 48))
		Art.F(self, px, ry + 94, 56, 6, Color("4a505e"))
		Art.F(self, px, ry + 94, 56 * float(r["share"]), 6, Color("3fb97a"))
		if r["share"] > 0.0:
			own_makers[r["maker"]] = true
		px += 64
	var trucks: Array = ["outside"] + own_makers.keys()
	for i in range(min(trucks.size(), 3)):
		var col: Color = Color("aab1bf") if trucks[i] == "outside" else Art.SPEC_COLOR.get(trucks[i], Art.ORANGE)
		var tx := W - 130 - i * 116 + sin(t * 0.7 + i * 1.7) * 14
		if tx < px:
			continue
		Art.R(self, tx, ry + 64, 76, 34, col, 4)
		Art.R(self, tx + 76, ry + 72, 26, 26, Art.dark(col, 0.1), 4)
		Art.F(self, tx + 82, ry + 76, 14, 10, Color(0.7, 0.88, 1, 0.9))
		Art.C(self, tx + 18, ry + 100, 7, Color("23262d"), 1.5)
		Art.C(self, tx + 86, ry + 100, 7, Color("23262d"), 1.5)
	# ---------------- QA lift shaft
	var sy := ry + RECV_H
	var gy := sy + 3.0 * FLOOR_H
	draw_rect(Rect2(FW, sy, SW, 3.0 * FLOOR_H + GROUND_H * 0.4), Color("262a34"))
	for xx in [FW + 8, W - 14]:
		draw_rect(Rect2(xx, sy, 6, 3.0 * FLOOR_H + GROUND_H * 0.4), Color("4a505e"))
	var span := 3.0 * FLOOR_H - 40.0
	var ph := fmod(t * 0.35 * speed, 2.0)
	var cy := sy + 20 + (ph if ph < 1.0 else 2.0 - ph) * span
	var qa_full: bool = fl["limit"] == "qa"
	Art.L(self, FW + SW / 2.0, sy, FW + SW / 2.0, cy, Color("12141c"), 3)
	Art.R(self, FW + 14, cy, SW - 28, 74, Color("e5604d") if qa_full else Color("e8b04a"), 4)
	Art.R(self, FW + 22, cy + 34, (SW - 44) * 0.5, 32, Color("b98a52"), 2, 1.5)
	Art.R(self, FW + 22 + (SW - 44) * 0.5, cy + 34, (SW - 44) * 0.5, 32, Color("b98a52"), 2, 1.5)
	_text(FW + 14, sy + 24, "QA lift", 16, Color("e8b04a"))
	# ---------------- floors
	var nxt := Economy.next_locked_line(c, tt)
	for k in range(1, 4):
		var fy := sy + (k - 1) * FLOOR_H
		if fy + FLOOR_H < vis.position.y or fy > vis.end.y:
			continue
		var r := Rect2(0, fy, FW, FLOOR_H)
		ArtWorld.room(self, theme, r, t, 0.12, true)
		var lv: int = F["lv"][k - 1]
		var ln := GameData.line(c["spec"], tt, k)
		var mw: float = min(FW * 0.56, 330.0)
		if lv > 0:
			var st := stage_of(lv)
			ArtWorld.machine(self, str(ln["machine"]), Rect2(6, fy + 30, mw, mw * 0.75 if mw * 0.75 < FLOOR_H - 40 else FLOOR_H - 40), st, t + k * 1.3, ln["item_id"], true, Transform2D.IDENTITY, accent)
			var managed: bool = F["mgr"][k - 1]
			var crew := 1 + st
			var walk_from := mw - 6.0
			var walk_to := FW - 24.0
			for j in range(crew):
				var p := fmod(t * 0.22 * speed + j / float(crew), 1.0)
				Art.person(self, Vector2(walk_from + p * (walk_to - walk_from), fy + FLOOR_H - 26), 84, "worker", hash(str(c["spec"])) + k * 31 + j, t, true, ln["item_id"])
			if managed:
				Art.person(self, Vector2(mw - 24, fy + FLOOR_H - 26), 90, "operator", k * 7 + tt, t, false)
			if qa_full:
				for q in range(3):
					Art.R(self, FW - 40 - q * 30, fy + FLOOR_H - 50, 28, 24, Color("b98a52"), 2, 1.5)
			var bw := _badge(12, fy + 10, "Lv %d" % lv, Color("e8b04a"))
			_text(20 + bw, fy + 31, GameData.item_name(ln["item_id"]), 17, Color("e9ecf3"), FW - bw - 120)
			var nm := Economy.next_milestone(lv)
			if nm > 0:
				var prev := 0
				for m in GameData.milestones:
					if m <= lv:
						prev = m
				Art.F(self, 12, fy + 44, 110, 6, Color(0, 0, 0, 0.45), 3)
				Art.F(self, 12, fy + 44, 110 * float(lv - prev) / float(nm - prev), 6, Color("e8b04a"), 3)
			if not managed:
				_badge(12, fy + 56, "manual 70%", Color("4a505e"), Color("e9ecf3"))
			var inc := Economy.line_income(c, tt, k)
			var s := Fmt.rate(inc)
			var f := get_theme_default_font()
			_text(FW - 96 - f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x, fy + 52, s, 20, Color("3fb97a"))
			var price := _buy_price(c, {"type": "line", "t": tt, "k": k})
			_up_button(FW - 44, fy + 44, 26, price <= cash, price)
		else:
			draw_rect(r, Color(0.04, 0.05, 0.08, 0.66))
			ArtWorld.machine(self, str(ln["machine"]), Rect2(6, fy + 30, mw, FLOOR_H - 50), 0, 0.0, "", false)
			draw_rect(Rect2(6, fy + 30, mw, FLOOR_H - 50), Color(0.04, 0.05, 0.08, 0.5))
			_text(mw + 10, fy + 60, "Line %d" % k, 18, Color("8d93a5"))
			_text(mw + 10, fy + 88, GameData.item_name(ln["item_id"]), 18, Color("e9ecf3"), FW - mw - 20)
			if k == nxt:
				var blocker := Economy.line_blocker(c, tt, k)
				if blocker != "":
					_text(mw + 10, fy + 124, "Needs research", 17, Color("e5604d"))
				else:
					var p2 := Economy.unlock_line_price(c, tt, k)
					_text(mw + 10, fy + 124, "Install " + Fmt.money(p2), 20, Color("3fb97a") if cash >= p2 else Color("e8b04a"))
			else:
				_text(mw + 10, fy + 124, "Later", 17, Color("8d93a5"))
		draw_rect(Rect2(0, fy + FLOOR_H - 3, FW, 3), Color("0b0d12"))
	# ---------------- ground: shipping (left) and QA (right)
	ArtWorld.room(self, theme, Rect2(0, gy, W, GROUND_H), t, 0.14)
	var qa_on: bool = F["qa_mgr"]
	var sh_on: bool = F["ship_mgr"]
	var stw: float = min(W * 0.42, 300.0)
	ArtWorld.station(self, str(fa.get("ship_art", "ship_cart")), Rect2(8, gy + 24, stw, GROUND_H - 30), stage_of(F["ship"]), t, true, Transform2D.IDENTITY, accent)
	ArtWorld.station(self, str(fa.get("qa_art", "qa_bench")), Rect2(W - stw - 8, gy + 24, stw, GROUND_H - 30), stage_of(F["qa"]), t, true, Transform2D.IDENTITY, accent)
	var mid := W * 0.5
	var p3 := fmod(t * 0.3 * speed, 1.0)
	Art.person(self, Vector2(mid + 80 - p3 * 160, gy + GROUND_H - 24), 84, "driver" if sh_on else "worker", 77 + tt, t, true, "box")
	if qa_on:
		Art.person(self, Vector2(W - stw - 20, gy + GROUND_H - 24), 90, "manager", 11 + tt, t, false)
	if sh_on:
		Art.person(self, Vector2(stw + 20, gy + GROUND_H - 24), 90, "manager", 13 + tt, t, false)
	if fl["limit"] == "shipping":
		for q in range(4):
			Art.R(self, mid - 60 + (q % 2) * 32, gy + GROUND_H - 60 - int(q / 2) * 26, 30, 24, Color("b98a52"), 2, 1.5)
	var sw1 := _badge(14, gy + 10, "Shipping Lv %d" % F["ship"], Color("e9ecf3"))
	var qtxt := "QA Lv %d" % F["qa"]
	var qw := get_theme_default_font().get_string_size(qtxt, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x + 18
	_badge(W - qw - 14, gy + 10, qtxt, Color("e9ecf3"))
	if not sh_on:
		_badge(22 + sw1, gy + 10, "manual", Color("4a505e"), Color("e9ecf3"))
	if not qa_on:
		_badge(W - qw - 100, gy + 10, "manual", Color("4a505e"), Color("e9ecf3"))
	var ps := _buy_price(c, {"type": "ship", "t": tt})
	var pq := _buy_price(c, {"type": "qa", "t": tt})
	_up_button(44, gy + 74, 26, ps <= cash, ps)
	_up_button(W - 44, gy + 74, 26, pq <= cash, pq)


func _fac_income(c: Dictionary, tt: int) -> float:
	var s := 0.0
	for k in range(1, 4):
		s += Economy.line_income(c, tt, k)
	return s


func _facility_parts(c: Dictionary, tt: int) -> Array:
	var seen := {}
	var out: Array = []
	for k in range(1, 4):
		if c["fac"][tt]["lv"][k - 1] <= 0:
			continue
		for r in Economy.sourcing(GameData.line(c["spec"], tt, k)):
			if not seen.has(r["item"]):
				seen[r["item"]] = true
				out.append(r)
	return out


var buy_mode := 1


func _buy_price(c: Dictionary, kind: Dictionary) -> float:
	var tt: int = kind["t"]
	var n := buy_mode
	match kind["type"]:
		"line":
			if buy_mode == -1:
				n = max(1, Economy.upgrade_max(c, tt, kind["k"]))
			return Economy.upgrade_price(c, tt, kind["k"], n)
		_:
			var which: String = "qa" if kind["type"] == "qa" else "ship"
			if buy_mode == -1:
				n = max(1, Economy.logistics_max(c, tt, which))
			return Economy.logistics_price(c, tt, which, n)
