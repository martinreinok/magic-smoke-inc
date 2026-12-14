extends Control
## Tube-furnace puzzle: set temperature and time, fire, read the result off the ellipsometer
## (oxide) or the stained bevel (junction). Hit the target within the tolerance.

signal solved
signal closed

const T = preload("res://scripts/ui_theme.gd")

var pz: ThermalPuzzle
var title := ""
var fact := ""
var done := false
var temp_slider: HSlider
var time_slider: HSlider
var temp_label: Label
var time_label: Label
var result_label: Label
var history: VBoxContainer
var _last := -1.0
var _bar := Rect2()


func setup(research_name: String, fact_text: String, puzzle_kind: String, variant: String, physics: Dictionary, seed: int, hint_temp: int = -1) -> void:
	pz = ThermalPuzzle.make(puzzle_kind, variant, physics, seed, hint_temp)
	title = research_name
	fact = fact_text
	_build_ui()


func _label(text: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


func _build_ui() -> void:
	for ch in get_children():
		ch.queue_free()
	mouse_filter = Control.MOUSE_FILTER_STOP
	var m := MarginContainer.new()
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	for s in ["left", "right"]:
		m.add_theme_constant_override("margin_" + s, 24)
	m.add_theme_constant_override("margin_top", 40)
	m.add_theme_constant_override("margin_bottom", 24)
	add_child(m)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	m.add_child(v)
	v.add_child(_label(title, T.FS_TITLE, T.ACCENT))
	var how := "Oxygen and steam turn silicon into glass. Hotter grows it exponentially faster; time helps less and less as it thickens." if pz.kind == "thermal_oxidation" \
		else "Dopant atoms creep into the silicon. Depth grows with the square root of time, and much faster when hotter."
	v.add_child(_label(how, T.FS_SMALL, T.MUTED))
	v.add_child(_label("Goal: " + pz.goal_text() + "  (±%d%%)" % int(round(pz.tolerance * 100)), T.FS, T.TEXT))

	temp_label = _label("", T.FS, T.ACCENT)
	v.add_child(temp_label)
	temp_slider = HSlider.new()
	temp_slider.min_value = 0
	temp_slider.max_value = pz.temps.size() - 1
	temp_slider.step = 1
	temp_slider.value = pz.temps.size() / 2
	temp_slider.custom_minimum_size.y = 48
	temp_slider.value_changed.connect(func(_x): _update_labels())
	v.add_child(temp_slider)
	time_label = _label("", T.FS, T.ACCENT)
	v.add_child(time_label)
	time_slider = HSlider.new()
	time_slider.min_value = 0
	time_slider.max_value = pz.times.size() - 1
	time_slider.step = 1
	time_slider.value = pz.times.size() / 2
	time_slider.custom_minimum_size.y = 48
	time_slider.value_changed.connect(func(_x): _update_labels())
	v.add_child(time_slider)

	var gauge := Control.new()
	gauge.custom_minimum_size.y = 90
	gauge.draw.connect(func(): _draw_gauge(gauge))
	v.add_child(gauge)
	result_label = _label("Load the boat and fire the furnace.", T.FS, T.TEXT)
	v.add_child(result_label)
	var fire := Button.new()
	fire.text = "Fire the furnace"
	fire.custom_minimum_size.y = 64
	fire.pressed.connect(func():
		var r := fire_with(int(temp_slider.value), int(time_slider.value))
		gauge.queue_redraw()
		return r)
	v.add_child(fire)
	history = VBoxContainer.new()
	v.add_child(history)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(spacer)
	v.add_child(_label(fact, T.FS_SMALL, T.SMOKE))
	var later := Button.new()
	later.text = "Later"
	later.custom_minimum_size.y = 56
	later.pressed.connect(func(): emit_signal("closed"))
	v.add_child(later)
	_update_labels()


func _update_labels() -> void:
	temp_label.text = "Temperature: %d °C" % int(pz.temps[int(temp_slider.value)])
	var mins: int = pz.times[int(time_slider.value)]
	time_label.text = "Time: %s" % ("%d min" % mins if mins < 60 else ("%d h" % (mins / 60) if mins % 60 == 0 else "%d h %d min" % [mins / 60, mins % 60]))


func fire_with(ti: int, mi: int) -> Dictionary:
	## Also used by the tests: fire at dial positions (temperature index, time index).
	if done:
		return {}
	var r := pz.fire(pz.temps[ti], pz.times[mi])
	_last = r["value"]
	result_label.text = "Measured %s: %s. %s" % [pz.measure_word(), ThermalPuzzle.length_text(r["value"]), r["hint"]]
	result_label.add_theme_color_override("font_color", T.GOOD if r["ok"] else T.TEXT)
	var h := _label("#%d  %d °C · %d min → %s" % [pz.attempts, pz.temps[ti], pz.times[mi], ThermalPuzzle.length_text(r["value"])], T.FS_SMALL, T.MUTED)
	history.add_child(h)
	while history.get_child_count() > 4:
		history.get_child(0).free()
	if r["ok"]:
		done = true
		var tw := create_tween()
		tw.tween_interval(0.8)
		tw.tween_callback(func(): emit_signal("solved"))
	return r


func _draw_gauge(g: Control) -> void:
	## Log-scale bar: the green band is the target window, the marker is your last run.
	var w := g.size.x
	var r := Rect2(Vector2(0, 30), Vector2(w, 26))
	g.draw_rect(r, T.CARD, true)
	var lo := log(pz.target_um / 20.0)
	var hi := log(pz.target_um * 20.0)
	var xf := func(v: float) -> float: return clamp((log(max(v, 1e-9)) - lo) / (hi - lo), 0.0, 1.0) * w
	var a: float = xf.call(pz.target_um * (1.0 - pz.tolerance))
	var b: float = xf.call(pz.target_um * (1.0 + pz.tolerance))
	g.draw_rect(Rect2(Vector2(a, 30), Vector2(max(3.0, b - a), 26)), T.GOOD, true)
	if _last > 0.0:
		var x: float = xf.call(_last)
		g.draw_rect(Rect2(Vector2(x - 3, 20), Vector2(6, 46)), T.ACCENT, true)
	g.draw_string(get_theme_default_font(), Vector2(0, 86), "thinner", HORIZONTAL_ALIGNMENT_LEFT, -1, T.FS_SMALL, T.MUTED)
	g.draw_string(get_theme_default_font(), Vector2(w - 80, 86), "thicker", HORIZONTAL_ALIGNMENT_RIGHT, 80, T.FS_SMALL, T.MUTED)
