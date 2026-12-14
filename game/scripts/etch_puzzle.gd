class_name EtchPuzzle
extends RefCounted
## "Scrape the exposed oxide" puzzle. The photomask leaves windows where the oxide is exposed;
## everywhere else is protected by resist. Drag a finger over the windows to etch them clear.
## Touching resist nicks it: more than `max_nicks` nicks and the die is ruined (start again).
## Like the real thing (HF dip or a scribe), you clear exactly what the mask opened.

var w := 8
var h := 8
var exposed: Dictionary = {}      # Vector2i -> true (cells the mask opened)
var cleared: Dictionary = {}      # Vector2i -> true
var nicks: Dictionary = {}        # Vector2i -> true (resist cells you scratched)
var max_nicks := 2
var ruined := false


static func make(width: int, height: int, windows: int, seed: int, allowed_nicks: int = 2) -> EtchPuzzle:
	## Windows are rectangles (contact openings, gate stripes, pads). Every puzzle has at least one
	## window and keeps resist around the edge, like a real die.
	var p := EtchPuzzle.new()
	p.w = width
	p.h = height
	p.max_nicks = allowed_nicks
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var tries := 0
	while p.exposed.size() < 3 or tries < windows:
		tries += 1
		if tries > 200:
			break
		var rw := rng.randi_range(1, max(1, width / 3))
		var rh := rng.randi_range(1, max(1, height / 3))
		if rng.randi() % 3 == 0:          # long thin stripe (a gate or a word line)
			if rng.randi() % 2 == 0:
				rw = rng.randi_range(max(2, width / 2), width - 2)
				rh = 1
			else:
				rh = rng.randi_range(max(2, height / 2), height - 2)
				rw = 1
		var x0 := rng.randi_range(1, max(1, width - 1 - rw))
		var y0 := rng.randi_range(1, max(1, height - 1 - rh))
		for y in range(y0, min(y0 + rh, height - 1)):
			for x in range(x0, min(x0 + rw, width - 1)):
				p.exposed[Vector2i(x, y)] = true
	return p


func in_bounds(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < w and c.y < h


func touch(c: Vector2i) -> String:
	## Scrape one cell. Returns "clear", "nick", "ruined", "solved" or "none".
	if ruined or not in_bounds(c) or is_solved():
		return "none"
	if exposed.has(c):
		if cleared.has(c):
			return "none"
		cleared[c] = true
		return "solved" if is_solved() else "clear"
	if nicks.has(c):
		return "none"
	nicks[c] = true
	if nicks.size() > max_nicks:
		ruined = true
		return "ruined"
	return "nick"


func is_solved() -> bool:
	return not ruined and cleared.size() == exposed.size()


func remaining() -> int:
	return exposed.size() - cleared.size()


func reset() -> void:
	cleared.clear()
	nicks.clear()
	ruined = false
