extends SceneTree
## Frames of the live factory view for an animated preview:
##   godot --path game --rendering-driver opengl3 -s res://tests/capture_gif.gd -- <out_dir> <case> <scroll>

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var out_dir: String = args[0] if args.size() > 0 else "user://gif"
	var case_i := int(args[1]) if args.size() > 1 else 3
	var sc := int(args[2]) if args.size() > 2 else 0
	DirAccess.make_dir_recursive_absolute(out_dir)
	DisplayServer.window_set_size(Vector2i(720, 1280))
	await process_frame
	var E: Node = root.get_node("Economy")
	E.set_process(false)
	var data: Dictionary = JSON.parse_string(FileAccess.open("res://tests/parity_expected.json", FileAccess.READ).get_as_text())
	E.from_dict({"version": 2, "companies": data["cases"][case_i]["companies"], "current": 0})
	E.last_offline = {}
	var main: Control = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main.page = "factory"
	main._dirty = true
	for i in range(10):
		await process_frame
	main.scroll.scroll_vertical = sc
	for i in range(4):
		await process_frame
	for fr in range(40):
		for k in range(3):
			await process_frame
		root.get_viewport().get_texture().get_image().save_png(out_dir.path_join("f%03d.png" % fr))
	quit()
