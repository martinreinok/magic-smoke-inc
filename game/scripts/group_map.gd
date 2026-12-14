extends Control
## The group as a little industrial town: one lot per specialization, your companies as buildings
## (they grow with their newest facility), trucks carrying parts between them, and the outside
## suppliers' depot for everything you still buy in. Tap a building to open it, a free lot to found.

signal open_company(ci: int)
signal found_spec(spec: String)

var t := 0.0
var _acc := 0.0
var lots: Dictionary = {}       # spec -> Rect2
var depot := Rect2()


func _ready() -> void:
	custom_minimum_size = Vector2(0, 780)
	mouse_filter = Control.MOUSE_FILTER_STOP
	resized.connect(_layout)
	_layout()


func _layout() -> void:
	lots.clear()
	var W := size.x
	var lw := (W - 60.0) / 2.0
	var lh := 168.0
	var specs: Array = GameData.spec_ids()
	for i in range(specs.size()):
		var col := i % 2
		var row := i / 2
		lots[specs[i]] = Rect2(20 + col * (lw + 20), 20 + row * (lh + 26), lw, lh)
	depot = Rect2(20 + lw + 20, 20 + 3 * (lh + 26), lw, lh)


func _process(delta: float) -> void:
	t += delta
	_acc += delta
	if _acc > 1.0 / 30.0 and is_visible_in_tree():
		_acc = 0.0
		queue_redraw()


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		for sp in lots:
			if lots[sp].has_point(e.position):
				var idx := Economy.company_index(sp)
				if idx >= 0:
					emit_signal("open_company", idx)
				else:
					emit_signal("found_spec", sp)
				accept_event()
				return


func _text(x: float, y: float, s: String, sz := 17, col := Color("e9ecf3"), w := -1.0) -> void:
	var f := get_theme_default_font()
	draw_string(f, Vector2(x + 1, y + 2), s, HORIZONTAL_ALIGNMENT_LEFT, w, sz, Color(0, 0, 0, 0.75))
	draw_string(f, Vector2(x, y), s, HORIZONTAL_ALIGNMENT_LEFT, w, sz, col)


func centre(spec: String) -> Vector2:
	var r: Rect2 = lots.get(spec, depot)
	return Vector2(r.get_center().x, r.end.y + 13)


func _draw() -> void:
	var W := size.x
	var H := size.y
	Art.F(self, 0, 0, W, H, Color("2a372c"), 14)
	for sp in lots:
		var r: Rect2 = lots[sp]
		draw_rect(Rect2(0, r.end.y + 2, W, 22), Color("3a3e49"))
		for j in range(int(W / 60.0)):
			draw_rect(Rect2(j * 60 + 14, r.end.y + 12, 26, 3), Color("e8d27a"))
	draw_rect(Rect2(W / 2.0 - 12, 0, 24, H), Color("3a3e49"))
	# lots
	for sp in lots:
		var r: Rect2 = lots[sp]
		var idx := Economy.company_index(sp)
		var sc: Color = Art.SPEC_COLOR.get(sp, Art.ORANGE)
		if idx >= 0:
			var co: Dictionary = Economy.companies[idx]
			var tier: int = co["fac"].size() - 1
			Art.F(self, r.position.x, r.position.y, r.size.x, r.size.y, Color("33453a"), 10)
			ArtWorld.building(self, str(GameData.facility(sp, tier)["theme"]), sp, Rect2(r.position.x + 10, r.position.y + 30, r.size.x - 20, r.size.y - 34), t, true)
			_text(r.position.x + 10, r.position.y + 22, GameData.spec_name(sp), 16, sc, r.size.x - 20)
			_text(r.position.x + 10, r.end.y - 8, Fmt.rate(Economy.income(co, true)), 15, Color("3fb97a"))
			if idx == Economy.current:
				draw_rect(r, Color("e8b04a"), false, 3.0)
		else:
			Art.F(self, r.position.x, r.position.y, r.size.x, r.size.y, Color(0.16, 0.2, 0.17), 10)
			for i in range(5):
				draw_line(r.position + Vector2(10 + i * r.size.x / 5.0, r.size.y - 10), r.position + Vector2(30 + i * r.size.x / 5.0, 40), Color(1, 1, 1, 0.05), 6)
			Art.L(self, r.position.x + 40, r.end.y - 20, r.position.x + 40, r.position.y + 70, Color("8a6a4a"), 5)
			Art.R(self, r.position.x + 14, r.position.y + 38, r.size.x - 28, 50, Color("e9e4d4"), 4)
			Art.F(self, r.position.x + 14, r.position.y + 38, 8, 50, sc)
			_text(r.position.x + 28, r.position.y + 60, "FOR SALE", 15, Color("3a3e49"))
			_text(r.position.x + 28, r.position.y + 80, GameData.spec_name(sp), 14, Color("3a3e49"), r.size.x - 44)
			var blocked := Economy.found_blocker(sp)
			_text(r.position.x + 14, r.end.y - 12, "Tap to found" if blocked == "" else Fmt.money(Economy.next_found_cost()), 15, Color("3fb97a") if blocked == "" else Color("8d93a5"))
	# outside suppliers
	Art.F(self, depot.position.x, depot.position.y, depot.size.x, depot.size.y, Color("2b3e55"), 10)
	for i in range(3):
		Art.R(self, depot.position.x + 16 + i * 52, depot.position.y + 60, 46, 44, [Color("c94a3a"), Color("3a6fd0"), Color("e8b04a")][i], 2)
		for j in range(3):
			Art.F(self, depot.position.x + 20 + i * 52 + j * 14, depot.position.y + 64, 3, 36, Color(0, 0, 0, 0.25))
	_text(depot.position.x + 12, depot.position.y + 26, "Outside suppliers", 16, Color("c9ccd6"))
	_text(depot.position.x + 12, depot.end.y - 12, "Bought parts & materials", 14, Color("8d93a5"))
	# trucks: in-house parts flow maker -> user; bought parts flow depot -> user
	var sh: Dictionary = Economy.shares(true)
	var n := 0
	for co in Economy.companies:
		var used := {}
		for t2 in co["fac"]:
			for k in range(1, 4):
				if co["fac"][t2]["lv"][k - 1] > 0:
					for b in GameData.line(co["spec"], t2, k)["bom"]:
						used[b[0]] = true
		var own := 0
		for item in used:
			var maker := GameData.producer_spec(item)
			if sh.get(item, 0.0) > 0.0 and maker != co["spec"] and own < 2:
				_truck(centre(maker), centre(co["spec"]), fmod(t * 0.12 + n * 0.29, 1.0), Art.SPEC_COLOR.get(maker, Art.ORANGE), item)
				own += 1
				n += 1
		_truck(centre(""), centre(co["spec"]), fmod(t * 0.1 + n * 0.41, 1.0), Color("aab1bf"), "")
		n += 1


func _truck(a: Vector2, b: Vector2, p: float, col: Color, item: String) -> void:
	## Drive along the roads: across to the avenue, along it, then across to the lot.
	var mid_x := size.x / 2.0
	var path := [a, Vector2(mid_x, a.y), Vector2(mid_x, b.y), b]
	var lens: Array = []
	var total := 0.0
	for i in range(3):
		var l: float = path[i].distance_to(path[i + 1])
		lens.append(l)
		total += l
	if total <= 1.0:
		return
	var d := p * total
	var q: Vector2 = path[0]
	for i in range(3):
		if d <= lens[i]:
			q = path[i].lerp(path[i + 1], d / max(lens[i], 0.001))
			break
		d -= lens[i]
	Art.R(self, q.x - 20, q.y - 13, 40, 24, col, 4)
	if item != "":
		Art.item(self, item, Rect2(q.x - 13, q.y - 12, 24, 22))
	Art.C(self, q.x - 12, q.y + 12, 4, Color("23262d"), 1)
	Art.C(self, q.x + 12, q.y + 12, 4, Color("23262d"), 1)
