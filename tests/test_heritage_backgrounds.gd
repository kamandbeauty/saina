extends SceneTree

var failed := false
func _initialize() -> void:
	call_deferred("_run")

func require(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		push_error(message)

func _run() -> void:
	if not "--saina-test" in OS.get_cmdline_user_args():
		quit(1)
		return
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	var file_names := ["persepolis.webp", "pasargadae.webp", "naqsh-e-rostam.webp"]
	for stage: int in [0, 6, 7, 13, 14, 19, 20, 149, 150]:
		game.start_level(stage, 0, false)
		await process_frame
		var art: TextureRect = game.backdrop
		var chapter := 0 if stage < 7 else (1 if stage < 14 else (2 if stage < 20 else stage % 3))
		require(art.texture.resource_path == "res://assets/iran-heritage/" + file_names[chapter], "Stage %d selects its own stable history backdrop" % stage)
		require(art.texture.get_width() >= 1280 and art.texture.get_height() >= 576, "Backdrop is high resolution")
		require(art.size.is_equal_approx(game.size) and art.stretch_mode == TextureRect.STRETCH_KEEP_ASPECT_COVERED, "Backdrop fills without stretching")
		require(art.mouse_filter == Control.MOUSE_FILTER_IGNORE and game.tiles.size() == 90, "Backdrop cannot intercept play")
		require(game.view.get_child(0) == art, "Background stays behind the game board")
	game.go_home()
	await process_frame
	require(game.backdrop == null and game.screen == "home", "Board backgrounds do not interfere with the puzzle menu")
	if not failed:
		print("HERITAGE PASS: 3 distinct chapter backgrounds, full coverage, unchanged logic and menu")
	quit(1 if failed else 0)
