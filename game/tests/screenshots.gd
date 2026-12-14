extends SceneTree
## Renders key screens to PNG for visual review (needs a display; use xvfb-run on Linux).
##   godot --path game --rendering-driver opengl3 -s res://tests/screenshots.gd -- <out_dir>
## Group states come from simulator runs (tests/parity_expected.json), so they look like real play.

var out_dir := "user://screenshots"


func _shot(name: String) -> void:
	for i in range(8):
		await process_frame
	root.get_viewport().get_texture().get_image().save_png(out_dir.path_join(name + ".png"))
	print("saved ", name)


func _state(E: Node, idx: int) -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.open("res://tests/parity_expected.json", FileAccess.READ).get_as_text())
	E.from_dict({"version": 2, "companies": data["cases"][idx]["companies"], "current": 0})


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
	DirAccess.make_dir_recursive_absolute(out_dir)
	DisplayServer.window_set_size(Vector2i(720, 1280))
	await process_frame
	var E: Node = root.get_node("Economy")
	E.set_process(false)
	E.new_game()
	E.last_offline = {}
	var main: Control = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await _shot("01_found_first")
	main.scroll.scroll_vertical = 1400
	await _shot("02_found_first_components")
	main.choose_first("memory")
	await _shot("03_day_one")
	main._clear_overlay()

	# audio, one day in
	_state(E, 1)
	main.scroll.scroll_vertical = 0
	main.page = "factory"
	main._dirty = true
	await _shot("04_audio_factory")
	main.scroll.scroll_vertical = 560
	await _shot("04b_audio_factory_lower")
	main.open_sheet({"type": "line", "t": 1, "k": 1})
	await _shot("04c_line_sheet")
	main.open_sheet({"type": "logi", "t": 1})
	await _shot("04d_logistics_sheet")
	main.close_sheet()
	main.scroll.scroll_vertical = 0
	main.page = "supply"
	main._dirty = true
	await _shot("05_audio_supply")
	main.page = "research"
	main._dirty = true
	await _shot("06_audio_research")

	# semis start, 7 days in, 4 companies
	_state(E, 4)
	main.page = "group"
	main._dirty = true
	await _shot("07_group")
	main.scroll.scroll_vertical = 700
	await _shot("07b_group_lower")
	main.scroll.scroll_vertical = 0
	E.current = 1
	main.page = "factory"
	main._dirty = true
	await _shot("08_second_company")
	main.scroll.scroll_vertical = 1500
	await _shot("08b_second_company_older_facility")
	main.scroll.scroll_vertical = 0
	main.page = "supply"
	main._dirty = true
	await _shot("09_supply_with_own_parts")

	# puzzles
	E.new_game()
	E.found_first("memory")
	E.co()["cash"] = 1e12
	E.start_research(0, "R1", "puzzle")
	main._dirty = true
	main.open_research_puzzle("R1")
	await _shot("10_etch_puzzle")
	var view: Control = main.overlay.get_child(1)
	var n := 0
	for c in view.pz.exposed:
		if n % 2 == 0:
			view.scrape(c)
		n += 1
	view.scrape(Vector2i(0, 0))
	await _shot("11_etch_half_done")
	main._clear_overlay()
	main.open_research_puzzle("R2")
	await _shot("12_furnace_puzzle")
	var tv: Control = main.overlay.get_child(1)
	tv.fire_with(tv.pz.solution.x - 6, tv.pz.solution.y)
	await _shot("13_furnace_fired")
	main._clear_overlay()
	main._show_welcome_back({"away": 9 * 3600.0, "gain": 3.2e12, "companies": [{"name": "Memory Co.", "gain": 2.0e12, "credited": 4 * 3600.0}, {"name": "Audio Electronics Co.", "gain": 1.2e12, "credited": 4 * 3600.0}]})
	await _shot("14_welcome_back")
	main._clear_overlay()
	_state(E, 5)
	E.current = 0
	main.page = "factory"
	main._dirty = true
	DisplayServer.window_set_size(Vector2i(1280, 800))
	await _shot("15_desktop")
	quit()
