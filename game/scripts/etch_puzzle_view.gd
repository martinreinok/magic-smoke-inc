extends Control
## Etch puzzle drawn as a die under the microscope: amber resist, violet oxide in the open windows,
## grey silicon where you've scraped it clean. Drag to scrape; lift your finger to jump over resist.

signal solved
signal closed

const T = preload("res://scripts/ui_theme.gd")
const RESIST := Color("c8892f")
const OXIDE := Color("7a5cc9")
const SILICON := Color("9aa3b5")
const SCRATCH := Color("3a1d10")

var pz: EtchPuzzle
var title := ""
var fact := ""
var done := false
var _board := Rect2()
var _status: Label
var _down := false


func setup(research_name: String, fact_text: String, width: int, height: int, windows: int, seed: int, allowed_nicks: int) -> void:
	pz = EtchPuzzle.make(width, height, windows, seed, allowed_nicks)
	title = research_name
	fact = fact_text
	_build_ui()
	queue_redraw()


func _build_ui() -> void:
	for ch in get_children():
		ch.queue_free()
	mouse_filter = Control.MOUSE_FILTER_STOP
	var top := VBoxContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 24
	top.offset_right = -24
	top.offset_top = 40
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(top)
	top.add_child(_label(title, T.FS_TITLE, T.ACCENT))
	top.add_child(_label("Etch: scrape the violet oxide the mask left open. Don't touch the amber resist — %d nicks and the die is scrap." % (pz.max_nicks + 1), T.FS_SMALL, T.MUTED))
	_status = _label("", T.FS, T.TEXT)
	top.add_child(_status)
	var bottom := VBoxContainer.new()
	bottom.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bottom.offset_left = 24
	bottom.offset_right = -24
	bottom.offset_top = -190
	bottom.offset_bottom = -24
	bottom.add_theme_constant_override("separation", 10)
	add_child(bottom)
	bottom.add_child(_label(fact, T.FS_SMALL, T.SMOKE))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	bottom.add_child(row)
	for d in [["New die", func(): pz.reset(); done = false; _update_status(); queue_redraw()], ["Later", func(): emit_signal("closed")]]:
		var b := Button.new()
		b.text = d[0]
		b.custom_minimum_size.y = 56
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(d[1])
		row.add_child(b)
	_update_status()


func _label(text: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


func _layout() -> void:
	var side: float = max(200.0, min(size.x - 48.0, size.y - 470.0))
	_board = Rect2(Vector2((size.x - side) / 2.0, 230.0 + (size.y - 470.0 - side) / 2.0), Vector2(side, side))


func _cell_at(p: Vector2) -> Vector2i:
	if not _board.has_point(p):
		return Vector2i(-1, -1)
	return Vector2i(int((p.x - _board.position.x) / (_board.size.x / pz.w)), int((p.y - _board.position.y) / (_board.size.y / pz.h)))


func scrape(c: Vector2i) -> String:
	## Also used by the tests.
	var r := pz.touch(c)
	if r != "none":
		_update_status()
		queue_redraw()
	if r == "solved" and not done:
		done = true
		var tw := create_tween()
		tw.tween_interval(0.6)
		tw.tween_callback(func(): emit_signal("solved"))
	return r


func _update_status() -> void:
	if _status == null:
		return
	if pz.ruined:
		_status.text = "Die ruined — the resist is torn. Tap New die."
		_status.add_theme_color_override("font_color", T.BAD)
	elif pz.is_solved():
		_status.text = "Clean windows! Research complete."
		_status.add_theme_color_override("font_color", T.GOOD)
	else:
		_status.text = "%d cells to clear · nicks %d/%d" % [pz.remaining(), pz.nicks.size(), pz.max_nicks]
		_status.add_theme_color_override("font_color", T.TEXT if pz.nicks.is_empty() else T.ACCENT)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_down = event.pressed
		if _down:
			scrape(_cell_at(event.position))
		accept_event()
	elif event is InputEventMouseMotion and _down:
		scrape(_cell_at(event.position))
		accept_event()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_layout()
		queue_redraw()


func _draw() -> void:
	_layout()
	var cw := _board.size.x / pz.w
	var ch := _board.size.y / pz.h
	draw_rect(_board.grow(12), SILICON.darkened(0.6), true)
	for y in range(pz.h):
		for x in range(pz.w):
			var c := Vector2i(x, y)
			var r := Rect2(_board.position + Vector2(x * cw, y * ch), Vector2(cw, ch)).grow(-1.0)
			var col := RESIST
			if pz.exposed.has(c):
				col = SILICON if pz.cleared.has(c) else OXIDE
			draw_rect(r, col, true)
			if pz.nicks.has(c):
				draw_line(r.position + Vector2(cw * 0.2, ch * 0.25), r.end - Vector2(cw * 0.2, ch * 0.3), SCRATCH, max(2.0, cw * 0.1))
	draw_rect(_board.grow(12), T.MUTED, false, 2.0)
