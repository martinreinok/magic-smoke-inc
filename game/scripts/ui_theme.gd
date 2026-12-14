class_name UiTheme
## Clean 2D look: dark workshop background, rounded cards, copper accent.

const BG := Color("12141c")
const CARD := Color("1c2030")
const CARD_HI := Color("252b3e")
const LINE := Color("2e3448")
const ACCENT := Color("e8b04a")     # copper / solder
const GOOD := Color("3fb97a")       # PCB green
const BAD := Color("e5604d")
const TEXT := Color("e9ecf3")
const MUTED := Color("8d93a5")
const SMOKE := Color("c9ccd6")

const FS_SMALL := 18
const FS := 22
const FS_TITLE := 28
const FS_BIG := 40


static func box(color: Color, radius := 14, pad := 16, border := Color(0, 0, 0, 0), bw := 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(radius)
	s.content_margin_left = pad
	s.content_margin_right = pad
	s.content_margin_top = pad * 0.75
	s.content_margin_bottom = pad * 0.75
	if bw > 0:
		s.border_color = border
		s.set_border_width_all(bw)
	return s


static func make() -> Theme:
	var t := Theme.new()
	t.default_font_size = FS
	t.set_color("font_color", "Label", TEXT)
	t.set_stylebox("panel", "PanelContainer", box(CARD))
	# buttons
	t.set_stylebox("normal", "Button", box(CARD_HI, 12, 14, LINE, 2))
	t.set_stylebox("hover", "Button", box(CARD_HI.lightened(0.08), 12, 14, ACCENT, 2))
	t.set_stylebox("pressed", "Button", box(ACCENT.darkened(0.35), 12, 14, ACCENT, 2))
	t.set_stylebox("disabled", "Button", box(CARD.darkened(0.15), 12, 14, LINE, 1))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_color("font_color", "Button", TEXT)
	t.set_color("font_hover_color", "Button", TEXT)
	t.set_color("font_pressed_color", "Button", TEXT)
	t.set_color("font_disabled_color", "Button", MUTED.darkened(0.2))
	# progress bars
	t.set_stylebox("background", "ProgressBar", box(BG, 6, 0))
	t.set_stylebox("fill", "ProgressBar", box(GOOD, 6, 0))
	t.set_font_size("font_size", "ProgressBar", 0)
	# scroll bars thin
	var grab := box(LINE, 4, 0)
	t.set_stylebox("grabber", "VScrollBar", grab)
	t.set_stylebox("grabber_highlight", "VScrollBar", box(MUTED, 4, 0))
	t.set_stylebox("grabber_pressed", "VScrollBar", box(ACCENT, 4, 0))
	t.set_stylebox("scroll", "VScrollBar", StyleBoxEmpty.new())
	return t
