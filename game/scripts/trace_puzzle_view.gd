extends Control
## Interactive trace-routing puzzle drawn as a PCB. Drag from a pad to its partner.
## Traces can't cross: drawing through another trace cuts it.

signal solved
signal closed

const T = preload("res://scripts/ui_theme.gd")
const COLORS := [Color("e8b04a"), Color("4fc3f7"), Color("e5604d"), Color("b388ff"), Color("7ee081"), Color("ff8ac8"), Color("f5f5f5"), Color("ffd54f")]

var n := 5
var pads: Array = []          # [[Vector2i, Vector2i], ...]
var paths: Array = []         # per pair: Array of Vector2i
var pad_owner: Dictionary = {}  # Vector2i -> pair index
var dragging := -1
var done := false
var title := ""
var subtitle := ""
var _board := Rect2()
var _status: Label


func setup(research_name: String, puzzle_type: String, size: int, pairs: int, seed: int) -> void:
	var pz := TracePuzzle.generate(size, pairs, seed)
	n = pz["size"]
	pads = pz["pads"]
	paths = []
	pad_owner = {}
	for k in range(pads.size()):
		paths.append([])
		pad_owner[pads[k][0]] = k
		pad_owner[pads[k][1]] = k
	title = research_name
	subtitle = "%s: connect each pair of matching pads. Traces can't cross." % puzzle_type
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
	top.add_child(_label(subtitle, T.FS_SMALL, T.MUTED))
	_status = _label("", T.FS, T.TEXT)
	top.add_child(_status)
	var bottom := HBoxContainer.new()
	bottom.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bottom.offset_left = 24
	bottom.offset_right = -24
	bottom.offset_top = -100
	bottom.offset_bottom = -24
	bottom.add_theme_constant_override("separation", 12)
	add_child(bottom)
	for d in [["Clear", func(): _clear_all()], ["Later", func(): emit_signal("closed")]]:
		var b := Button.new()
		b.text = d[0]
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(d[1])
		bottom.add_child(b)
	_update_status()


func _label(text: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


# ------------------------------------------------------------ geometry
func _layout() -> void:
	var side: float = min(size.x - 48.0, size.y - 380.0)
	side = max(side, 200.0)
	_board = Rect2(Vector2((size.x - side) / 2.0, 200.0 + (size.y - 380.0 - side) / 2.0), Vector2(side, side))


func _cell_at(p: Vector2) -> Vector2i:
	if not _board.has_point(p):
		return Vector2i(-1, -1)
	var cs := _board.size.x / n
	return Vector2i(int((p.x - _board.position.x) / cs), int((p.y - _board.position.y) / cs))


func _center(c: Vector2i) -> Vector2:
	var cs := _board.size.x / n
	return _board.position + Vector2((c.x + 0.5) * cs, (c.y + 0.5) * cs)


# ------------------------------------------------------------ rules (also used by tests)
func owner_of(c: Vector2i) -> int:
	for k in range(paths.size()):
		if paths[k].has(c):
			return k
	return -1


func is_complete(k: int) -> bool:
	var p: Array = paths[k]
	return p.size() >= 2 and ((p[0] == pads[k][0] and p[p.size() - 1] == pads[k][1]) or (p[0] == pads[k][1] and p[p.size() - 1] == pads[k][0]))


func start_at(c: Vector2i) -> void:
	if done or c.x < 0:
		return
	if pad_owner.has(c):
		var k: int = pad_owner[c]
		paths[k] = [c]
		dragging = k
	else:
		var k := owner_of(c)
		if k >= 0:
			var p: Array = paths[k]
			paths[k] = p.slice(0, p.find(c) + 1)
			dragging = k
	queue_redraw()


func extend_to(c: Vector2i) -> void:
	if dragging < 0 or done or c.x < 0 or c.y < 0 or c.x >= n or c.y >= n:
		return
	var k := dragging
	var p: Array = paths[k]
	var last: Vector2i = p[p.size() - 1]
	if c == last:
		return
	if abs(c.x - last.x) + abs(c.y - last.y) != 1:
		return
	if is_complete(k):
		# moving back along a finished trace shortens it
		if p.has(c):
			paths[k] = p.slice(0, p.find(c) + 1)
			queue_redraw()
		return
	if p.has(c):
		paths[k] = p.slice(0, p.find(c) + 1)
	elif pad_owner.has(c) and pad_owner[c] != k:
		return
	else:
		var other := owner_of(c)
		if other >= 0 and other != k:
			var op: Array = paths[other]
			paths[other] = op.slice(0, op.find(c))
		paths[k].append(c)
	queue_redraw()
	_update_status()
	if is_complete(k):
		dragging = -1
		_check_win()


func release() -> void:
	dragging = -1
	_check_win()


func _check_win() -> void:
	for k in range(pads.size()):
		if not is_complete(k):
			_update_status()
			return
	done = true
	_update_status()
	var tw := create_tween()
	tw.tween_interval(0.6)
	tw.tween_callback(func(): emit_signal("solved"))


func _clear_all() -> void:
	for k in range(paths.size()):
		paths[k] = []
	done = false
	dragging = -1
	_update_status()
	queue_redraw()


func _update_status() -> void:
	if _status == null:
		return
	var c := 0
	for k in range(pads.size()):
		if is_complete(k):
			c += 1
	_status.text = "Routed! Research complete." if done else "%d of %d nets routed" % [c, pads.size()]
	_status.add_theme_color_override("font_color", T.GOOD if done else T.TEXT)


# ------------------------------------------------------------ input and drawing
func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			start_at(_cell_at(event.position))
		else:
			release()
		accept_event()
	elif event is InputEventMouseMotion and dragging >= 0:
		extend_to(_cell_at(event.position))
		accept_event()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_layout()
		queue_redraw()


func _draw() -> void:
	_layout()
	var cs := _board.size.x / n
	draw_rect(_board.grow(14), T.GOOD.darkened(0.55), true)
	draw_rect(_board.grow(14), T.GOOD.darkened(0.2), false, 3.0)
	for y in range(n):
		for x in range(n):
			draw_circle(_center(Vector2i(x, y)), max(2.0, cs * 0.05), T.GOOD.darkened(0.1))
	for k in range(paths.size()):
		var p: Array = paths[k]
		var col: Color = COLORS[k % COLORS.size()]
		for j in range(1, p.size()):
			draw_line(_center(p[j - 1]), _center(p[j]), col, cs * 0.28, true)
			draw_circle(_center(p[j]), cs * 0.14, col)
	for k in range(pads.size()):
		var col: Color = COLORS[k % COLORS.size()]
		for c in pads[k]:
			draw_circle(_center(c), cs * 0.34, T.ACCENT.darkened(0.25))
			draw_circle(_center(c), cs * 0.26, col)
			if is_complete(k):
				draw_arc(_center(c), cs * 0.4, 0, TAU, 32, T.TEXT, 3.0, true)
