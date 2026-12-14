extends SceneTree
## Renders every drawing to PNG sheets for review:
##   godot --path game --rendering-driver opengl3 -s res://tests/art_gallery.gd -- <out_dir>

var out_dir := "user://gallery"


class Sheet extends Control:
	var mode := ""
	var keys: Array = []
	var cell := Vector2(150, 150)
	var cols := 8
	var t := 1.3

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color("12141c"))
		for i in range(keys.size()):
			var r := Rect2(Vector2(i % cols, i / cols) * cell, cell).grow(-6)
			draw_rect(r, Color("1c2030"))
			var k: String = keys[i]
			match mode:
				"items":
					Art.item(self, k, Rect2(r.position + Vector2(10, 4), Vector2(r.size.x - 20, r.size.y - 30)))
				"machines":
					ArtWorld.room(self, "factory", r, t)
					ArtWorld.machine(self, k, r.grow(-4), 3, t, "a_fuzz", true)
				"machines0":
					ArtWorld.machine(self, k, r.grow(-4), 0, t, "", false)
				"stations":
					ArtWorld.room(self, "workshop", r, t)
					ArtWorld.station(self, k, r.grow(-4), 2, t, true)
				"rooms":
					ArtWorld.room(self, k, r, t)
				"icons":
					Art.research_icon(self, k, r.grow(-10), Color("e8b04a"))
				"buildings":
					ArtWorld.building(self, k, "memory", r, t, true)
				"people":
					var roles := ["worker", "operator", "manager", "suit", "scientist", "driver"]
					Art.person(self, r.position + Vector2(r.size.x / 2, r.size.y - 10), r.size.y - 30, roles[i % roles.size()], i, t, i % 2 == 0, ["", "box", "a_fuzz"][i % 3])
			draw_string(ThemeDB.fallback_font, r.position + Vector2(4, r.size.y - 4), k.substr(0, 22), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1, 1, 1, 0.7))


var vp: SubViewport


func _shot(s: Sheet, name: String) -> void:
	var rows := int(ceil(s.keys.size() / float(s.cols)))
	vp.size = Vector2i(int(s.cell.x * s.cols), int(s.cell.y * rows))
	s.size = Vector2(vp.size)
	s.queue_redraw()
	for i in range(6):
		await process_frame
	vp.get_texture().get_image().save_png(out_dir.path_join(name + ".png"))
	print("saved ", name)


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
	DirAccess.make_dir_recursive_absolute(out_dir)
	await process_frame
	var G: Node = root.get_node("GameData")
	root.get_node("Economy").set_process(false)
	vp = SubViewport.new()
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var s := Sheet.new()
	vp.add_child(s)
	s.mode = "items"
	s.keys = G.items.keys()
	s.cols = 11
	s.cell = Vector2(130, 130)
	await _shot(s, "items")
	s.mode = "machines"
	s.keys = ArtWorld.MACHINES
	s.cols = 6
	s.cell = Vector2(240, 190)
	await _shot(s, "machines")
	s.mode = "machines0"
	await _shot(s, "machines_stage0")
	s.mode = "stations"
	s.keys = ArtWorld.STATIONS
	s.cols = 4
	s.cell = Vector2(220, 200)
	await _shot(s, "stations")
	s.mode = "rooms"
	s.keys = ArtWorld.THEMES
	s.cols = 3
	s.cell = Vector2(420, 220)
	await _shot(s, "rooms")
	s.mode = "icons"
	var ic: Array = []
	for k in Art.ICONS:
		ic.append("i:" + k)
	for k in ["m:tube_furnace", "m:sputter", "m:stepper"]:
		ic.append(k)
	s.keys = ic
	s.cols = 10
	s.cell = Vector2(110, 110)
	await _shot(s, "research_icons")
	s.mode = "buildings"
	s.keys = ["garage", "workshop", "factory", "fab"]
	s.cols = 4
	s.cell = Vector2(220, 180)
	await _shot(s, "buildings")
	s.mode = "people"
	s.keys = ["a", "b", "c", "d", "e", "f", "g", "h", "i", "j", "k", "l"]
	s.cols = 12
	s.cell = Vector2(90, 150)
	await _shot(s, "people")
	quit()
