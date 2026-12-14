extends Control
## A small static picture in the UI: an item, a research badge, a machine, a building or a room.
## Redraws only when told to, so lists of icons cost nothing per frame.

var mode := "item"       # item | research | machine | building | station
var key := ""
var spec := ""
var accent := Color("e8b04a")
var stage := 0
var animate := false
var _t := 0.0


static func make(m: String, k: String, px: float, sp := "", acc := Color("e8b04a")) -> Control:
	var c: Control = load("res://scripts/icon.gd").new()
	c.mode = m
	c.key = k
	c.spec = sp
	c.accent = acc
	c.custom_minimum_size = Vector2(px, px)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


func _process(delta: float) -> void:
	if animate and is_visible_in_tree():
		_t += delta
		queue_redraw()


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	match mode:
		"item":
			Art.item(self, key, r)
		"research":
			Art.research_icon(self, key, r, accent)
		"machine":
			ArtWorld.machine(self, key, r, stage, _t, "", animate, Transform2D.IDENTITY, accent)
		"station":
			ArtWorld.station(self, key, r, stage, _t, animate, Transform2D.IDENTITY, accent)
		"building":
			ArtWorld.building(self, key, spec, r, _t, true)
