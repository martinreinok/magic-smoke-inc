extends Control
## Main screen. Built in code so it follows the data: every company, facility, line, part and
## research step in game_data.json shows up without editing scenes.

const T = preload("res://scripts/ui_theme.gd")
const ICON = preload("res://scripts/icon.gd")
const PUZZLE_NAMES := {"routing": "Routing puzzle", "etch": "Etch puzzle", "thermal_oxidation": "Furnace: oxidation", "thermal_diffusion": "Furnace: diffusion"}

var page := "factory"
var current_fac := {}                  # company index -> facility tier shown
var buy_mode := 1                      # 1, 10 or -1 (= max)

var _updaters: Array[Callable] = []    # refreshed 5x per second
var _refresh_t := 0.0
var _dirty := true

var cash_label: Label
var income_label: Label
var group_label: Label
var company_label: Label
var chips_box: HBoxContainer
var tabs_box: HBoxContainer
var buy_row: HBoxContainer
var buy_buttons: Dictionary = {}
var scroll: ScrollContainer
var content: VBoxContainer
var nav: HBoxContainer
var nav_buttons: Dictionary = {}
var top_panel: PanelContainer
var toast_box: VBoxContainer
var overlay: Control
var factory_view: Control
var group_map: Control
var sheet_layer: Control
var sheet_panel: PanelContainer
var sheet_title: Label
var sheet_box: VBoxContainer
var sheet_state: Dictionary = {}       # what the bottom sheet shows; survives rebuilds
var _sheet_updaters: Array[Callable] = []
var _into: Control = null              # cards go here instead of the page while building a sheet
var _margin: MarginContainer


func _ready() -> void:
	theme = T.make()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build_shell()
	Economy.changed.connect(func(): _dirty = true)
	Economy.toast.connect(_show_toast)
	Economy.facility_opened.connect(func(ci, t): current_fac[ci] = t; page = "factory"; _dirty = true)
	Economy.company_founded.connect(func(_ci): page = "factory"; _dirty = true)
	get_window().size_changed.connect(_on_window_resized)
	resized.connect(_apply_column_width)
	_on_window_resized()
	if not Economy.has_started():
		page = "found"
	elif not Economy.last_offline.is_empty():
		_show_welcome_back(Economy.last_offline)


func _exit_tree() -> void:
	for n in [factory_view, group_map]:
		if n and is_instance_valid(n) and n.get_parent() == null:
			n.free()


func _on_window_resized() -> void:
	## Portrait (phones): 720x1280 logical canvas. Landscape (desktop, tablets): a logical height of
	## ~900 keeps text readable, and the UI sits in a centred column like a phone.
	var win := get_window()
	var ws := Vector2(win.size)
	if ws.x <= 0 or ws.y <= 0:
		return
	if ws.x > ws.y:
		win.content_scale_size = Vector2i(int(ws.x * 900.0 / ws.y), 900)
	else:
		win.content_scale_size = Vector2i(720, 1280)
	_apply_column_width.call_deferred()


func _apply_column_width() -> void:
	var side: float = max(16.0, (size.x - 760.0) / 2.0)
	_margin.add_theme_constant_override("margin_left", int(side))
	_margin.add_theme_constant_override("margin_right", int(side))
	toast_box.offset_left = side + 8
	toast_box.offset_right = -side - 8
	sheet_panel.offset_left = side
	sheet_panel.offset_right = -side


func _process(delta: float) -> void:
	if _dirty:
		_dirty = false
		_rebuild()
	_refresh_t += delta
	if _refresh_t >= 0.2:
		_refresh_t = 0.0
		_refresh()


# ============================================================ shell
func _build_shell() -> void:
	var bg := ColorRect.new()
	bg.color = T.BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	_margin = MarginContainer.new()
	_margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right"]:
		_margin.add_theme_constant_override("margin_" + side, 16)
	_margin.add_theme_constant_override("margin_top", 20)
	_margin.add_theme_constant_override("margin_bottom", 12)
	add_child(_margin)

	var main := VBoxContainer.new()
	main.add_theme_constant_override("separation", 10)
	_margin.add_child(main)

	top_panel = PanelContainer.new()
	main.add_child(top_panel)
	var top_row := HBoxContainer.new()
	top_panel.add_child(top_row)
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 0)
	top_row.add_child(left)
	company_label = _label("", T.FS_SMALL, T.SMOKE)
	left.add_child(company_label)
	cash_label = _label("€0", T.FS_BIG, T.ACCENT)
	left.add_child(cash_label)
	income_label = _label("", T.FS_SMALL, T.MUTED)
	left.add_child(income_label)
	group_label = _label("", T.FS_SMALL, T.SMOKE)
	group_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	group_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	top_row.add_child(group_label)

	chips_box = HBoxContainer.new()
	chips_box.add_theme_constant_override("separation", 6)
	main.add_child(chips_box)

	tabs_box = HBoxContainer.new()
	tabs_box.add_theme_constant_override("separation", 8)
	main.add_child(tabs_box)

	buy_row = HBoxContainer.new()
	buy_row.add_theme_constant_override("separation", 8)
	main.add_child(buy_row)
	var bl := _label("Buy", T.FS_SMALL, T.MUTED)
	bl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	buy_row.add_child(bl)
	for m in [1, 10, -1]:
		var b := _button("Max" if m == -1 else "×%d" % m, func(): buy_mode = m; _dirty = true)
		b.custom_minimum_size = Vector2(96, 44)
		buy_row.add_child(b)
		buy_buttons[m] = b

	scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	main.add_child(scroll)
	content = VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 12)
	scroll.add_child(content)

	nav = HBoxContainer.new()
	nav.add_theme_constant_override("separation", 6)
	main.add_child(nav)
	for p in [["factory", "Factory"], ["supply", "Supply"], ["research", "Research"], ["group", "Group"], ["team", "Team"]]:
		var b := _button(p[1], func(): page = p[0]; scroll.scroll_vertical = 0; _dirty = true)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size.y = 64
		nav.add_child(b)
		nav_buttons[p[0]] = b

	sheet_layer = Control.new()
	sheet_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	sheet_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(sheet_layer)
	sheet_panel = PanelContainer.new()
	sheet_panel.add_theme_stylebox_override("panel", T.box(T.CARD_HI, 18, 16, T.ACCENT, 2))
	sheet_panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	sheet_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	sheet_panel.offset_bottom = -92
	sheet_panel.visible = false
	sheet_layer.add_child(sheet_panel)
	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", 8)
	sheet_panel.add_child(sv)
	var sh := HBoxContainer.new()
	sv.add_child(sh)
	sheet_title = _label("", T.FS, T.ACCENT, true)
	sh.add_child(sheet_title)
	var close := _button("✕", func(): close_sheet())
	close.custom_minimum_size = Vector2(56, 48)
	sh.add_child(close)
	var ss := ScrollContainer.new()
	ss.custom_minimum_size.y = 420
	ss.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sv.add_child(ss)
	sheet_box = VBoxContainer.new()
	sheet_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sheet_box.add_theme_constant_override("separation", 10)
	ss.add_child(sheet_box)

	toast_box = VBoxContainer.new()
	toast_box.set_anchors_preset(Control.PRESET_TOP_WIDE)
	toast_box.offset_top = 150
	toast_box.offset_left = 24
	toast_box.offset_right = -24
	toast_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast_box.add_theme_constant_override("separation", 8)
	add_child(toast_box)

	overlay = Control.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(overlay)


# ============================================================ helpers
func _label(text: String, size := T.FS, color := T.TEXT, wrap := false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


func _button(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size.y = 56
	b.pressed.connect(cb)
	return b


func _card(highlight := false, parent: Control = null) -> VBoxContainer:
	var p := PanelContainer.new()
	if highlight:
		p.add_theme_stylebox_override("panel", T.box(T.CARD, 14, 16, T.ACCENT, 2))
	((_into if _into != null else content) if parent == null else parent).add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	p.add_child(v)
	return v


func _hbox(parent: Control, sep := 8) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", sep)
	parent.add_child(h)
	return h


func _badge(text: String, color: Color) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", T.box(color.darkened(0.6), 8, 8))
	p.add_child(_label(text, T.FS_SMALL, color))
	return p


func _bar(parent: Control) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.custom_minimum_size.y = 10
	bar.show_percentage = false
	bar.max_value = 1.0
	parent.add_child(bar)
	return bar


func _ups() -> Array[Callable]:
	return _sheet_updaters if _into != null else _updaters


func _co() -> Dictionary:
	return Economy.co()


func _fac() -> int:
	var c := _co()
	var t: int = current_fac.get(Economy.current, c["fac"].size() - 1)
	if not c["fac"].has(t):
		t = c["fac"].size() - 1
	return t


func _n(max_fn: Callable, price_fn: Callable) -> Array:
	## [levels, price, affordable] for the current buy mode.
	var n: int = buy_mode
	if buy_mode == -1:
		n = max(1, max_fn.call())
	var price: float = price_fn.call(n)
	return [n, price, price <= float(_co()["cash"]) * (1.0 + 1e-9)]


func effect_text(kind: String, target: String, value: float) -> String:
	var where := "every facility" if target == "ALL" else "facility %d" % (int(target.substr(1)) + 1)
	match kind:
		"site_mult": return "%s output ×%s" % [where.capitalize() if target != "ALL" else "Every facility", Fmt.num(value)]
		"qa_mult": return "QA capacity ×%s (%s)" % [Fmt.num(value), where]
		"ship_mult": return "Shipping capacity ×%s (%s)" % [Fmt.num(value), where]
		"global_mult": return "All this company's output ×%s" % Fmt.num(value)
		"offline_cap_add": return "+%s h of offline earnings" % Fmt.num(value)
		"research_speed": return "Hired research ×%s faster" % Fmt.num(value)
	return kind


func _pct(s: float) -> String:
	return "<1%" if s < 0.01 else "%d%%" % int(round(s * 100.0))


func _qty(q: float) -> String:
	return ("%d" % int(q)) if q == floor(q) else ("%.1f" % q)


# ============================================================ rebuild / refresh
func _rebuild() -> void:
	_updaters.clear()
	for ch in content.get_children():
		if ch == factory_view or ch == group_map:
			content.remove_child(ch)
		else:
			ch.queue_free()
	var started := Economy.has_started()
	if not started:
		page = "found"
	top_panel.visible = started
	nav.visible = started
	for k in nav_buttons:
		nav_buttons[k].add_theme_color_override("font_color", T.ACCENT if k == page else T.TEXT)
	for m in buy_buttons:
		buy_buttons[m].add_theme_color_override("font_color", T.ACCENT if m == buy_mode else T.TEXT)
	buy_row.visible = page == "factory"
	_build_chips()
	_build_tabs()
	match page:
		"found": _build_founding_screen()
		"factory": _build_factory()
		"supply": _build_supply()
		"research": _build_research()
		"group": _build_group()
		"team": _build_team()
	_build_sheet()
	_refresh()


func _refresh() -> void:
	if Economy.has_started():
		var c := _co()
		company_label.text = Economy.company_name(c)
		cash_label.text = Fmt.money(c["cash"])
		income_label.text = "%s while playing · %s away" % [Fmt.rate(Economy.income(c, true)), Fmt.rate(Economy.income(c, false))]
		group_label.text = "Group %d/%d\n%s\n%s" % [Economy.companies.size(), Economy.max_companies(), Fmt.money(Economy.total_cash()), Fmt.rate(Economy.group_income(true))] if Economy.companies.size() > 1 else "Company 1 of %d" % Economy.max_companies()
	for u in _updaters:
		u.call()
	if sheet_panel.visible:
		for u in _sheet_updaters:
			u.call()
	if factory_view:
		factory_view.buy_mode = buy_mode


func _build_chips() -> void:
	for ch in chips_box.get_children():
		ch.queue_free()
	chips_box.visible = Economy.companies.size() > 1 and page != "found"
	for i in range(Economy.companies.size()):
		var c: Dictionary = Economy.companies[i]
		var b := _button(GameData.spec_name(c["spec"]).split(" ")[0], func(): Economy.current = i; _dirty = true)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size.y = 44
		b.add_theme_font_size_override("font_size", T.FS_SMALL)
		b.clip_text = true
		if i == Economy.current:
			b.add_theme_stylebox_override("normal", T.box(T.CARD_HI, 12, 8, T.ACCENT, 2))
			b.add_theme_color_override("font_color", T.ACCENT)
		chips_box.add_child(b)


func _build_tabs() -> void:
	for ch in tabs_box.get_children():
		ch.queue_free()
	tabs_box.visible = page == "factory" and Economy.has_started()
	if not tabs_box.visible:
		return
	var c := _co()
	for t in range(GameData.tier_count()):
		if not c["fac"].has(t):
			continue
		var b := _button(str(GameData.facility(c["spec"], t)["name"]), func(): current_fac[Economy.current] = t; jump_to_facility(t))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size.y = 50
		b.clip_text = true
		tabs_box.add_child(b)


# ============================================================ founding screen (new game)
func choose_first(spec: String) -> void:
	if Economy.found_first(spec):
		page = "factory"
		_dirty = true
		var c := _co()
		var fa := GameData.facility(spec, 0)
		var ln := GameData.line(spec, 0, 1)
		_modal("%s, day one" % Economy.company_name(c), "%s\n\nYour first line makes %s. %s\n\nUpgrade it, keep QA and Shipping ahead, and hire people so it runs while you sleep. Parts you can't make yet are bought in. Later, found more companies and make them yourself." % [
			str(fa.get("story", "")), GameData.item_name(ln["item_id"]), str(ln.get("note", ""))], [["Let's build", Callable()]])


func _build_founding_screen() -> void:
	var split: Array = Economy.seed_split()
	var c := _card(true)
	c.add_child(_label("Magic Smoke Inc.", T.FS_BIG, T.ACCENT))
	c.add_child(_label("You have %s and an idea. Pick what your first company makes. Everything it can't make itself, it buys in — specialised parts cost a lot. Grow rich enough and you can found the companies that make them." % Fmt.money(split[0]), T.FS, T.TEXT, true))
	c.add_child(_label("Equipment %s · working capital %s" % [Fmt.money(split[1]), Fmt.money(split[2])], T.FS_SMALL, T.MUTED, true))
	for kind in ["End products", "Components"]:
		content.add_child(_label(kind, T.FS, T.MUTED))
		for sp in GameData.specs:
			if sp["kind"] != kind:
				continue
			var sid: String = sp["spec_id"]
			var card := _card()
			var pics := _hbox(card, 10)
			var bld := ICON.make("building", str(GameData.facility(sid, 0)["theme"]), 96, sid)
			bld.custom_minimum_size = Vector2(128, 96)
			pics.add_child(bld)
			for tt in range(GameData.tier_count()):
				pics.add_child(ICON.make("item", GameData.line(sid, tt, 3 if tt > 0 else 1)["item_id"], 80))
			card.add_child(_label(str(sp["name"]), T.FS_TITLE, T.TEXT))
			card.add_child(_label(str(sp["blurb"]), T.FS_SMALL, T.SMOKE, true))
			card.add_child(_label(str(sp["note"]), T.FS_SMALL, T.MUTED, true))
			card.add_child(_label("Equipment: " + str(sp["equipment"]), T.FS_SMALL, T.MUTED, true))
			var path: Array = []
			for t in range(GameData.tier_count()):
				path.append(str(GameData.facility(sid, t)["name"]))
			card.add_child(_label("Path: " + " → ".join(path), T.FS_SMALL, T.GOOD, true))
			card.add_child(_button("Found %s" % Economy.company_name({"spec": sid}), func(): choose_first(sid)))


# ============================================================ factory page
func _build_factory() -> void:
	if factory_view == null:
		factory_view = load("res://scripts/factory_view.gd").new()
		factory_view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		factory_view.open_sheet.connect(open_sheet)
		factory_view.quick_buy.connect(quick_buy)
	content.add_child(factory_view)
	factory_view.ci = Economy.current
	factory_view.buy_mode = buy_mode
	factory_view._layout_key = ""
	factory_view.refresh_layout.call_deferred()


func jump_to_facility(t: int) -> void:
	if factory_view and page == "factory":
		factory_view.refresh_layout()
		scroll.scroll_vertical = int(factory_view.block_y(t))


func open_sheet(kind: Dictionary) -> void:
	if kind.get("type", "") == "receiving":
		page = "supply"
		scroll.scroll_vertical = 0
		_dirty = true
		return
	sheet_state = kind
	_build_sheet()


func close_sheet() -> void:
	sheet_state = {}
	_build_sheet()


func quick_buy(kind: Dictionary) -> void:
	## The round arrow on a floor or station: buy with the current ×1 / ×10 / Max.
	var c := _co()
	var ci: int = Economy.current
	var t: int = kind["t"]
	match kind["type"]:
		"line":
			var k: int = kind["k"]
			if c["fac"][t]["lv"][k - 1] <= 0:
				open_sheet({"type": "line", "t": t, "k": k})
				return
			var r := _n(func(): return Economy.upgrade_max(c, t, k), func(n): return Economy.upgrade_price(c, t, k, n))
			if r[2]:
				Economy.buy_levels(ci, t, k, r[0])
		"qa", "ship":
			var which: String = kind["type"]
			var r2 := _n(func(): return Economy.logistics_max(c, t, which), func(n): return Economy.logistics_price(c, t, which, n))
			if r2[2]:
				Economy.buy_logistics(ci, t, which, r2[0])


func _build_sheet() -> void:
	_sheet_updaters.clear()
	for ch in sheet_box.get_children():
		ch.queue_free()
	var show := not sheet_state.is_empty() and page == "factory" and Economy.has_started()
	sheet_panel.visible = show
	if not show:
		return
	var c := _co()
	var ci: int = Economy.current
	var t: int = sheet_state["t"]
	_into = sheet_box
	match sheet_state["type"]:
		"line":
			var k: int = sheet_state["k"]
			if not c["fac"].has(t):
				sheet_state = {}
			else:
				sheet_title.text = "%s · line %d" % [str(GameData.facility(c["spec"], t)["name"]), k]
				if c["fac"][t]["lv"][k - 1] > 0:
					_line_card(ci, t, k)
				elif Economy.next_locked_line(c, t) == k:
					_locked_line_card(ci, t, k)
				else:
					var cc := _card()
					cc.add_child(_label("Install line %d first." % (k - 1), T.FS, T.MUTED, true))
					_parts_row(cc, GameData.line(c["spec"], t, k))
		"logi":
			if c["fac"].has(t):
				sheet_title.text = "%s · QA and Shipping" % str(GameData.facility(c["spec"], t)["name"])
				var fl_l := _label("", T.FS_SMALL, T.TEXT, true)
				sheet_box.add_child(fl_l)
				_ups().append(func():
					var f: Dictionary = Economy.flow(c, t, true)
					fl_l.text = "Lines %s → QA %s → Shipping %s. Bottleneck: %s." % [Fmt.rate(f["production"]), Fmt.rate(f["qa"]), Fmt.rate(f["shipping"]), {"production": "the lines", "qa": "QA", "shipping": "Shipping"}[f["limit"]]])
				var logi := HBoxContainer.new()
				logi.add_theme_constant_override("separation", 12)
				sheet_box.add_child(logi)
				_logistics_card(logi, ci, t, "qa", "QA", "Tests every unit")
				_logistics_card(logi, ci, t, "ship", "Shipping", "Sells to customers")
		"facility":
			if Economy.next_facility(c) == t:
				sheet_title.text = "Next facility"
				_next_facility_card(ci, t)
			else:
				sheet_state = {}
	_into = null
	if sheet_state.is_empty():
		sheet_panel.visible = false
	for u in _sheet_updaters:
		u.call()


func _parts_row(parent: Control, ln: Dictionary) -> void:
	## Each part as a picture with its quantity and where it comes from.
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 10)
	flow.add_theme_constant_override("v_separation", 8)
	parent.add_child(flow)
	for r in Economy.sourcing(ln):
		var v := VBoxContainer.new()
		v.custom_minimum_size.x = 92
		v.add_theme_constant_override("separation", 2)
		var ic := ICON.make("item", r["item"], 56)
		ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(ic)
		var tag := "bought"
		var col := T.MUTED
		if r["kind"] != "material" and r["maker"] == "":
			tag = "outsourced only"
			col = T.BAD
		elif r["share"] >= 0.999:
			tag = "own"
			col = T.GOOD
		elif r["share"] > 0.0:
			tag = "%s own" % _pct(r["share"])
			col = T.GOOD
		var l := _label("%s×  %s" % [_qty(r["qty"]), tag], 15, col)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
		v.tooltip_text = GameData.item_name(r["item"])
		flow.add_child(v)


func _logistics_card(parent: Control, ci: int, t: int, which: String, title: String, sub: String) -> void:
	var c := Economy.co(ci)
	var p := PanelContainer.new()
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	p.add_child(v)
	v.add_child(_label(title, T.FS, T.TEXT))
	var info := _label("", T.FS_SMALL, T.MUTED, true)
	v.add_child(info)
	var up := _button("", func():
		var r := _n(func(): return Economy.logistics_max(c, t, which), func(n): return Economy.logistics_price(c, t, which, n))
		Economy.buy_logistics(ci, t, which, r[0]))
	v.add_child(up)
	if c["fac"][t][which + "_mgr"]:
		v.add_child(_badge("Automated", T.GOOD))
	else:
		var mb := _button("Hire manager\n%s" % Fmt.money(Economy.logistics_manager_price(c, t)), func(): Economy.hire_logistics_manager(ci, t, which))
		v.add_child(mb)
		_ups().append(func(): mb.disabled = c["cash"] < Economy.logistics_manager_price(c, t))
	_ups().append(func():
		var cap: float = Economy.qa_cap(c, t) if which == "qa" else Economy.ship_cap(c, t)
		info.text = "%s · Lv %d\n%s" % [sub, c["fac"][t][which], Fmt.rate(cap)]
		var r := _n(func(): return Economy.logistics_max(c, t, which), func(n): return Economy.logistics_price(c, t, which, n))
		up.text = "Upgrade +%d\n%s" % [r[0], Fmt.money(r[1])]
		up.disabled = not r[2])


func _parts_text(ln: Dictionary) -> String:
	var parts: Array = []
	for r in Economy.sourcing(ln):
		var tag := ""
		if r["kind"] == "material":
			tag = "bought"
		elif r["maker"] == "":
			tag = "outsourced only"
		elif r["share"] >= 0.999:
			tag = "own"
		elif r["share"] > 0.0:
			tag = "%s own" % _pct(r["share"])
		else:
			tag = "bought"
		parts.append("%s× %s (%s)" % [_qty(r["qty"]), GameData.item_name(r["item"]), tag])
	return "Parts: " + ", ".join(parts)


func _line_card(ci: int, t: int, k: int) -> void:
	var c := Economy.co(ci)
	var ln := GameData.line(c["spec"], t, k)
	var it: Dictionary = GameData.items[ln["item_id"]]
	var card := _card()
	var top := _hbox(card, 12)
	top.add_child(ICON.make("item", ln["item_id"], 72))
	var names := VBoxContainer.new()
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(names)
	names.add_child(_label(str(it["name"]), T.FS, T.TEXT, true))
	var sub := _label("", T.FS_SMALL, T.MUTED)
	names.add_child(sub)
	var out := _label("", T.FS, T.GOOD)
	out.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	top.add_child(out)
	_parts_row(card, ln)
	var bar := _bar(card)
	var ms := _label("", T.FS_SMALL, T.MUTED)
	card.add_child(ms)
	var btns := _hbox(card)
	var up := _button("", func():
		var r := _n(func(): return Economy.upgrade_max(c, t, k), func(n): return Economy.upgrade_price(c, t, k, n))
		Economy.buy_levels(ci, t, k, r[0]))
	up.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btns.add_child(up)
	var managed: bool = c["fac"][t]["mgr"][k - 1]
	var mb: Button = null
	if managed:
		btns.add_child(_badge("Operator", T.GOOD))
	else:
		mb = _button("Hire operator\n%s" % Fmt.money(Economy.line_manager_price(c, t, k)), func(): Economy.hire_line_manager(ci, t, k))
		btns.add_child(mb)
	_ups().append(func():
		var lv: int = c["fac"][t]["lv"][k - 1]
		var u: float = Economy.line_units_per_s(c, t, k)
		sub.text = "Lv %d · %s/s · sells %s%s" % [lv, Fmt.num(u), Fmt.money(float(it["sell"])), "" if managed else " · manual"]
		out.text = Fmt.rate(Economy.line_income(c, t, k))
		var nm := Economy.next_milestone(lv)
		var prev := 0
		for m in GameData.milestones:
			if m <= lv:
				prev = m
		if nm > 0:
			bar.max_value = nm - prev
			bar.value = lv - prev
			ms.text = "Output ×%s at Lv %d" % [Fmt.num(GameData.cf("milestone_mult", 2.0)), nm]
		else:
			bar.max_value = 1
			bar.value = 1
			ms.text = "All milestones reached"
		var r := _n(func(): return Economy.upgrade_max(c, t, k), func(n): return Economy.upgrade_price(c, t, k, n))
		up.text = "Upgrade +%d   %s" % [r[0], Fmt.money(r[1])]
		up.disabled = not r[2]
		if mb:
			mb.disabled = c["cash"] < Economy.line_manager_price(c, t, k))


func _locked_line_card(ci: int, t: int, k: int) -> void:
	var c := Economy.co(ci)
	var ln := GameData.line(c["spec"], t, k)
	var card := _card(true)
	card.add_child(_label("Next line: " + GameData.item_name(ln["item_id"]), T.FS, T.ACCENT, true))
	card.add_child(_label(str(ln.get("note", "")), T.FS_SMALL, T.MUTED, true))
	var mh := ICON.make("machine", str(ln["machine"]), 120, "", Art.SPEC_COLOR.get(c["spec"], Art.ORANGE))
	mh.custom_minimum_size = Vector2(200, 150)
	card.add_child(mh)
	_parts_row(card, ln)
	var blocker := Economy.line_blocker(c, t, k)
	if blocker != "":
		card.add_child(_label("Needs research: " + str(GameData.research(c["spec"], blocker)["name"]), T.FS_SMALL, T.BAD, true))
		card.add_child(_button("Go to Research", func(): page = "research"; _dirty = true))
		return
	var bundled := Economy.unlock_bundles_manager(c, t)
	var b := _button("", func(): Economy.unlock_line(ci, t, k))
	card.add_child(b)
	_ups().append(func():
		var p := Economy.unlock_line_price(c, t, k)
		b.text = "Install%s   %s" % [" + operator" if bundled else "", Fmt.money(p)]
		b.disabled = c["cash"] < p)


func _next_facility_card(ci: int, nf: int) -> void:
	var c := Economy.co(ci)
	var fa := GameData.facility(c["spec"], nf)
	var card := _card(true)
	card.add_child(_label("Next: " + str(fa["name"]), T.FS_TITLE, T.ACCENT))
	card.add_child(_label(str(fa.get("story", "")), T.FS_SMALL, T.MUTED, true))
	card.add_child(_label("Comes staffed: QA, Shipping and the first line's operator.", T.FS_SMALL, T.MUTED, true))
	var b := _button("", func(): Economy.open_facility(ci))
	card.add_child(b)
	var bar := _bar(card)
	_ups().append(func():
		var p := Economy.facility_price(c, nf)
		b.text = "Move in   %s" % Fmt.money(p)
		b.disabled = c["cash"] < p
		bar.value = clamp(c["cash"] / p, 0.0, 1.0))


# ============================================================ supply page
func _build_supply() -> void:
	var c := _co()
	var head := _card()
	head.add_child(_label("Supply chain", T.FS_TITLE, T.ACCENT))
	head.add_child(_label("Every part your lines use. Parts your own companies make are charged at the wholesale price instead of the outside price; if they make less than the group needs, the rest is still bought in.", T.FS_SMALL, T.MUTED, true))
	var bill := _label("", T.FS, T.TEXT, true)
	head.add_child(bill)

	# parts this company uses
	var used := {}
	for t in c["fac"]:
		for k in range(1, c["fac"][t]["lv"].size() + 1):
			if c["fac"][t]["lv"][k - 1] > 0:
				var ln := GameData.line(c["spec"], t, k)
				var u := Economy.line_units_per_s(c, t, k)
				for b in ln["bom"]:
					used[b[0]] = float(used.get(b[0], 0.0)) + u * float(b[1])
	var rows: Array = used.keys()
	rows.sort_custom(func(a, b): return used[a] * float(GameData.items[a]["buy"]) > used[b] * float(GameData.items[b]["buy"]))
	var sh: Dictionary = Economy.shares(true)
	var parts := _card()
	parts.add_child(_label("Parts used by " + Economy.company_name(c), T.FS, T.TEXT))
	var spend := 0.0
	for item in rows:
		var it: Dictionary = GameData.items[item]
		var s: float = sh.get(item, 0.0)
		var cost: float = Economy.part_cost(item, sh)
		spend += used[item] * (1.0 - s) * float(it["buy"])
		var maker := GameData.producer_spec(item)
		var how := ""
		if it["kind"] == "material":
			how = "Material — bought from outside (%s, a future expansion)" % str(it.get("family", ""))
		elif maker == "":
			how = "Too specialised to make: always outsourced"
		elif s > 0.0:
			how = "%s from %s" % [_pct(s), Economy.company_name({"spec": maker})]
		elif Economy.owns(maker):
			how = "%s doesn't make it yet" % Economy.company_name({"spec": maker})
		else:
			how = "Found %s to make it" % Economy.company_name({"spec": maker})
		var row := _hbox(parts)
		row.add_child(ICON.make("item", item, 56))
		var nm := _label("%s\n%s" % [str(it["name"]), how], T.FS_SMALL, T.TEXT, true)
		row.add_child(nm)
		var price := _label("%s/s\n%s each%s" % [Fmt.num(used[item]), Fmt.money(cost), "" if s <= 0.0 else " (was %s)" % Fmt.money(float(it["buy"]))], T.FS_SMALL, T.GOOD if s > 0.0 else T.MUTED)
		price.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(price)
	if rows.is_empty():
		parts.add_child(_label("No lines running yet.", T.FS_SMALL, T.MUTED))
	bill.text = "Still bought from outside: %s" % Fmt.rate(spend)

	# what this company sells into the group
	var sd: Array = Economy.supply_demand(true)
	var sells := _card()
	sells.add_child(_label("Made here for the group", T.FS, T.TEXT))
	var any := false
	for t in c["fac"]:
		for k in range(1, c["fac"][t]["lv"].size() + 1):
			var ln := GameData.line(c["spec"], t, k)
			var item: String = ln["item_id"]
			if c["fac"][t]["lv"][k - 1] <= 0 or GameData.items[item]["kind"] != "component":
				continue
			any = true
			var need: float = sd[1].get(item, 0.0)
			var have: float = sd[0].get(item, 0.0)
			var txt := "%s: %s/s made, group uses %s/s" % [GameData.item_name(item), Fmt.num(have), Fmt.num(need)]
			if need <= 0.0:
				txt += " — sold outside until a sister company needs it"
			sells.add_child(_label(txt, T.FS_SMALL, T.GOOD if need > 0.0 else T.MUTED, true))
	if not any:
		sells.add_child(_label("This company makes finished products. Component makers (PCB, passives, memory, semiconductors) supply the others.", T.FS_SMALL, T.MUTED, true))


# ============================================================ research page
func _build_research() -> void:
	var c := _co()
	var head := _card()
	head.add_child(_label("Research", T.FS_TITLE, T.ACCENT))
	head.add_child(_label("Each step is a real technique. Solve its puzzle yourself for the base price, or hire R&D: it costs %s× and takes time, but runs while you're away." % Fmt.num(GameData.cf("hire_cost_mult", 2.0)), T.FS_SMALL, T.MUTED, true))
	if not c["research_active"].is_empty():
		_active_research_card()
	var groups := {"available": [], "locked": [], "done": []}
	for r in GameData.research_template:
		var st := Economy.research_state(c, r["rid"])
		if groups.has(st):
			groups[st].append(r["rid"])
	if not groups["available"].is_empty():
		content.add_child(_label("Ready to research", T.FS, T.MUTED))
		for rid in groups["available"]:
			_research_card(rid)
	if not groups["locked"].is_empty():
		content.add_child(_label("Coming up", T.FS, T.MUTED))
		for rid in groups["locked"].slice(0, 4):
			_research_card(rid)
	if not groups["done"].is_empty():
		var d := _card()
		d.add_child(_label("Learned (%d)" % groups["done"].size(), T.FS, T.GOOD))
		for rid in groups["done"]:
			var r := GameData.research(c["spec"], rid)
			d.add_child(_label(str(r["name"]), T.FS_SMALL, T.TEXT, true))
			d.add_child(_label(str(r["fact"]), T.FS_SMALL, T.MUTED, true))


func _active_research_card() -> void:
	var c := _co()
	var ci: int = Economy.current
	var rid: String = c["research_active"]["id"]
	var r := GameData.research(c["spec"], rid)
	var card := _card(true)
	card.add_child(_label("In progress: " + str(r["name"]), T.FS, T.ACCENT, true))
	card.add_child(_badge(PUZZLE_NAMES.get(r["puzzle"], "Puzzle"), T.SMOKE))
	if c["research_active"]["mode"] == "hired":
		var bar := _bar(card)
		var left := _label("", T.FS_SMALL, T.MUTED)
		card.add_child(left)
		var total := Economy.hired_seconds(c, rid)
		_ups().append(func():
			if c["research_active"].is_empty():
				return
			var rem: float = c["research_active"]["remaining"]
			bar.max_value = total
			bar.value = total - rem
			left.text = "R&D is on it: %s left" % Fmt.duration(rem))
		card.add_child(_button("Solve it myself now (no refund)", func(): Economy.switch_to_puzzle(ci); open_research_puzzle(rid)))
	else:
		card.add_child(_button("Solve the puzzle", func(): open_research_puzzle(rid)))
		var extra := Economy.research_price(c, rid, "hired") - Economy.research_price(c, rid, "puzzle")
		var hb := _button("Hire R&D instead · %s · +%s" % [Fmt.duration(Economy.hired_seconds(c, rid)), Fmt.money(extra)], func(): Economy.switch_to_hired(ci))
		card.add_child(hb)
		_ups().append(func(): hb.disabled = c["cash"] < extra)


func _research_card(rid: String) -> void:
	var c := _co()
	var ci: int = Economy.current
	var r := GameData.research(c["spec"], rid)
	var state := Economy.research_state(c, rid)
	var card := _card()
	var h := _hbox(card)
	h.add_child(ICON.make("research", str(r.get("icon", "")), 64, "", Art.SPEC_COLOR.get(c["spec"], T.ACCENT)))
	var name_l := _label(str(r["name"]), T.FS, T.TEXT, true)
	h.add_child(name_l)
	h.add_child(_badge(PUZZLE_NAMES.get(r["puzzle"], "Puzzle"), T.SMOKE))
	var eff := effect_text(str(r["effect_type"]), str(r["effect_target"]), float(r["effect_value"]))
	if str(r.get("gates", "")) != "":
		var parts := str(r["gates"]).split("-")
		var gt := int(parts[0].substr(1))
		var gk := int(parts[1].substr(1))
		eff += " · unlocks " + GameData.item_name(GameData.line(c["spec"], gt, gk)["item_id"])
	card.add_child(_label(eff, T.FS_SMALL, T.GOOD, true))
	match state:
		"active":
			card.add_child(_badge("In progress", T.ACCENT))
		"locked":
			var pre := str(r.get("prerequisite", ""))
			var why := "Opens at the " + str(GameData.facility(c["spec"], int(r["tier"]))["name"])
			if c["fac"].has(int(r["tier"])) and pre != "":
				why = "Needs " + str(GameData.research(c["spec"], pre)["name"])
			card.add_child(_label(why, T.FS_SMALL, T.MUTED, true))
		"available":
			var pp := Economy.research_price(c, rid, "puzzle")
			var hp := Economy.research_price(c, rid, "hired")
			var btns := _hbox(card)
			var pz := _button("Solve it\n%s" % Fmt.money(pp), func():
				if Economy.start_research(ci, rid, "puzzle"):
					open_research_puzzle(rid))
			pz.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			btns.add_child(pz)
			var hd := _button("Hire R&D · %s\n%s" % [Fmt.duration(Economy.hired_seconds(c, rid)), Fmt.money(hp)], func(): Economy.start_research(ci, rid, "hired"))
			hd.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			btns.add_child(hd)
			var note := _label("", T.FS_SMALL, T.MUTED)
			card.add_child(note)
			_ups().append(func():
				var busy: bool = not c["research_active"].is_empty()
				pz.disabled = busy or c["cash"] < pp
				hd.disabled = busy or c["cash"] < hp
				note.text = "Finish the current research first." if busy else "")


# ============================================================ group page
func _build_group() -> void:
	if group_map == null:
		group_map = load("res://scripts/group_map.gd").new()
		group_map.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		group_map.open_company.connect(func(i): Economy.current = i; page = "factory"; scroll.scroll_vertical = 0; _dirty = true)
		group_map.found_spec.connect(func(sp):
			var why := Economy.found_blocker(sp)
			if why == "":
				_confirm_found(sp)
			else:
				_show_toast(GameData.spec_name(sp), why))
	content.add_child(group_map)
	var head := _card()
	head.add_child(_label("Your group", T.FS_TITLE, T.ACCENT))
	var stats := _label("", T.FS_SMALL, T.TEXT, true)
	head.add_child(stats)
	_ups().append(func():
		stats.text = "%d of %d companies · cash %s · income %s while playing, %s away\nEarned all time: %s" % [
			Economy.companies.size(), Economy.max_companies(), Fmt.money(Economy.total_cash()), Fmt.rate(Economy.group_income(true)),
			Fmt.rate(Economy.group_income(false)), Fmt.money(Economy.lifetime_earned)])
	for i in range(Economy.companies.size()):
		var c: Dictionary = Economy.companies[i]
		var card := _card(i == Economy.current)
		var h := _hbox(card)
		h.add_child(ICON.make("building", str(GameData.facility(c["spec"], c["fac"].size() - 1)["theme"]), 72, c["spec"]))
		h.add_child(_label(Economy.company_name(c), T.FS, T.ACCENT if i == Economy.current else T.TEXT, true))
		if i != Economy.current:
			var go := _button("Open", func(): Economy.current = i; page = "factory"; _dirty = true)
			go.custom_minimum_size.x = 120
			h.add_child(go)
		var info := _label("", T.FS_SMALL, T.MUTED, true)
		card.add_child(info)
		_ups().append(func():
			info.text = "%s · %s · %s · %d research" % [str(GameData.facility(c["spec"], c["fac"].size() - 1)["name"]), Fmt.money(c["cash"]),
				Fmt.rate(Economy.income(c, true)), c["research_done"].size()])

	if Economy.companies.size() >= Economy.max_companies():
		var done := _card(true)
		done.add_child(_label("The group is complete — every electronics specialization is yours.", T.FS, T.GOOD, true))
		done.add_child(_label("Plastics, metals, chemicals, textiles and mining are bought in for now. They arrive in future expansions.", T.FS_SMALL, T.MUTED, true))
		return
	var fc := _card(true)
	fc.add_child(_label("Found company %d" % (Economy.companies.size() + 1), T.FS_TITLE, T.ACCENT))
	fc.add_child(_label("Every company chips in, in proportion to its cash. Half the money becomes the new company's working capital; the rest buys its equipment.", T.FS_SMALL, T.MUTED, true))
	var cost_l := _label("", T.FS, T.TEXT)
	fc.add_child(cost_l)
	var bar := _bar(fc)
	_ups().append(func():
		var cost: float = Economy.next_found_cost()
		cost_l.text = "%s of %s" % [Fmt.money(Economy.total_cash()), Fmt.money(cost)]
		bar.value = clamp(Economy.total_cash() / cost, 0.0, 1.0))
	var specs: Array = []
	for sp in GameData.specs:
		if not Economy.owns(sp["spec_id"]):
			specs.append(sp)
	specs.sort_custom(func(a, b): return Economy.spec_savings(a["spec_id"]) > Economy.spec_savings(b["spec_id"]))
	for sp in specs:
		var sid: String = sp["spec_id"]
		var card := _card()
		card.add_child(_label(str(sp["name"]) + "  ·  " + str(sp["kind"]), T.FS, T.TEXT, true))
		card.add_child(_label(str(sp["blurb"]), T.FS_SMALL, T.SMOKE, true))
		var sv := Economy.spec_savings(sid)
		if sv > 0.0:
			card.add_child(_label("Would cut your outside parts bill by up to %s as it grows." % Fmt.rate(sv), T.FS_SMALL, T.GOOD, true))
		else:
			card.add_child(_label("Your companies don't buy anything it makes yet: it would earn on its own.", T.FS_SMALL, T.MUTED, true))
		var b := _button("Found " + Economy.company_name({"spec": sid}), func(): _confirm_found(sid))
		card.add_child(b)
		_ups().append(func(): b.disabled = Economy.found_blocker(sid) != "")


func _confirm_found(spec: String) -> void:
	var cost: float = Economy.next_found_cost()
	_modal("Found %s?" % Economy.company_name({"spec": spec}), "It costs %s, paid by all your companies in proportion to their cash. It starts with %s of working capital in its %s." % [
		Fmt.money(cost), Fmt.money(cost * GameData.ff("capital_share", 0.5)), str(GameData.facility(spec, 0)["name"])],
		[["Not yet", Callable()], ["Found it", func(): Economy.found_company(spec)]])


# ============================================================ team page
func _build_team() -> void:
	var c := _co()
	var ci: int = Economy.current
	var head := _card()
	head.add_child(_label("Team", T.FS_TITLE, T.ACCENT))
	head.add_child(_label("Named specialists give this company permanent boosts. Each company hires its own.", T.FS_SMALL, T.MUTED, true))
	for m in GameData.managers:
		var mid: String = m["manager_id"]
		var has: bool = c["named"].has(mid)
		var mc := _card(has)
		mc.add_child(_label(str(m["name"]), T.FS, T.ACCENT if has else T.TEXT))
		mc.add_child(_label(effect_text(str(m["effect_type"]), str(m["effect_target"]), float(m["effect_value"])), T.FS_SMALL, T.GOOD, true))
		mc.add_child(_label(str(m.get("personality", "")), T.FS_SMALL, T.MUTED, true))
		if has:
			mc.add_child(_badge("On the team", T.GOOD))
		elif not c["fac"].has(int(m["tier_required"])):
			mc.add_child(_label("Joins once you run the " + str(GameData.facility(c["spec"], int(m["tier_required"]))["name"]), T.FS_SMALL, T.MUTED, true))
		else:
			var price := Economy.named_price(c, mid)
			var b := _button("Hire   %s" % Fmt.money(price), func(): Economy.hire_named(ci, mid))
			mc.add_child(b)
			_ups().append(func(): b.disabled = c["cash"] < price)
	var s := _card()
	s.add_child(_label("Settings", T.FS, T.TEXT))
	s.add_child(_button("Save now", func(): Economy.save_game(); _show_toast("Saved", "")))
	s.add_child(_button("Reset game", func(): _modal("Reset everything?", "This deletes your save. It can't be undone.", [["Cancel", Callable()], ["Reset", func(): Economy.reset_save(); current_fac = {}; page = "found"; _dirty = true]])))
	s.add_child(_label("Version %s · data v%s" % [ProjectSettings.get_setting("application/config/version", "?"), str(GameData.raw.get("format_version", "?"))], T.FS_SMALL, T.MUTED))


# ============================================================ overlays
func _clear_overlay() -> void:
	for ch in overlay.get_children():
		ch.queue_free()
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _modal(title: String, body: String, buttons: Array) -> void:
	_clear_overlay()
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(560, 0)
	p.add_theme_stylebox_override("panel", T.box(T.CARD, 18, 24, T.ACCENT, 2))
	center.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	p.add_child(v)
	v.add_child(_label(title, T.FS_TITLE, T.ACCENT, true))
	var body_l := _label(body, T.FS, T.TEXT, true)
	body_l.custom_minimum_size.x = 500
	v.add_child(body_l)
	var h := _hbox(v, 12)
	for bdef in buttons:
		var cb: Callable = bdef[1]
		var b := _button(bdef[0], func():
			_clear_overlay()
			if cb.is_valid():
				cb.call())
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(b)


func _show_welcome_back(rep: Dictionary) -> void:
	var lines: Array = ["You were away for %s." % Fmt.duration(rep["away"])]
	var capped := false
	for x in rep["companies"]:
		lines.append("%s earned %s" % [x["name"], Fmt.money(x["gain"])])
		if rep["away"] > x["credited"] + 1.0:
			capped = true
	if capped:
		lines.append("\nEach company only counts time up to its offline cap. Research raises it.")
	if rep["gain"] <= 0.0:
		lines.append("\nTip: hire operators and managers so lines keep running while you're away.")
	_modal("Welcome back", "\n".join(lines), [["Collect", Callable()]])


func _show_toast(title: String, body: String) -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", T.box(T.CARD_HI, 14, 16, T.ACCENT, 2))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v := VBoxContainer.new()
	p.add_child(v)
	v.add_child(_label(title, T.FS, T.ACCENT, true))
	if body != "":
		v.add_child(_label(body, T.FS_SMALL, T.TEXT, true))
	toast_box.add_child(p)
	while toast_box.get_child_count() > 3:
		var old := toast_box.get_child(0)
		toast_box.remove_child(old)
		old.queue_free()
	var tw := create_tween()
	tw.tween_interval(5.0)
	tw.tween_property(p, "modulate:a", 0.0, 0.6)
	tw.tween_callback(p.queue_free)


func open_research_puzzle(rid: String) -> void:
	## Opens the right puzzle for this company's version of the research step.
	var c := _co()
	var ci: int = Economy.current
	var r := GameData.research(c["spec"], rid)
	var tier := int(r["tier"])
	var seed := hash(str(c["spec"]) + rid) + int(c["cid"]) * 7919 + int(Time.get_ticks_msec() / 60000)
	_clear_overlay()
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = T.BG
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(dim)
	var view: Control
	match str(r["puzzle"]):
		"etch":
			view = load("res://scripts/etch_puzzle_view.gd").new()
			overlay.add_child(view)
			view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			var n := 7 + 2 * tier
			view.setup(str(r["name"]), str(r["fact"]), n, n, 3 + tier, seed, int(GameData.pf("etch_max_nicks", 2)))
		"thermal_oxidation", "thermal_diffusion":
			view = load("res://scripts/thermal_puzzle_view.gd").new()
			overlay.add_child(view)
			view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			view.setup(str(r["name"]), str(r["fact"]), str(r["puzzle"]), str(r["variant"]), GameData.physics, seed, ThermalPuzzle.temp_in_name(str(r["name"])))
		_:
			view = load("res://scripts/trace_puzzle_view.gd").new()
			overlay.add_child(view)
			view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			view.setup(str(r["name"]), "Routing", 5 + tier, 3 + tier + (rid.length() % 2), seed)
	view.solved.connect(func():
		Economy.complete_research(ci)
		_clear_overlay())
	view.closed.connect(func(): _clear_overlay(); _dirty = true)
