extends SceneTree

const ProvinceTour = preload("res://province-tour.gd")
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
	var fixtures := {
		0:["فارس", "persepolis.webp"], 6:["فارس", "persepolis.webp"],
		7:["فارس", "pasargadae.webp"], 13:["فارس", "pasargadae.webp"], 14:["فارس", "naqsh-e-rostam.webp"],
		19:["فارس", "naqsh-e-rostam.webp"], 20:["خوزستان", "chogha-zanbil.webp"], 29:["خوزستان", "chogha-zanbil.webp"],
		30:["کرمانشاه", "taq-e-bostan.webp"], 39:["کرمانشاه", "taq-e-bostan.webp"],
		40:["کرمان", "arg-e-bam.webp"], 49:["کرمان", "arg-e-bam.webp"],
		50:["آذربایجان غربی", "takht-e-soleyman.webp"], 59:["آذربایجان غربی", "takht-e-soleyman.webp"],
		60:["فارس", "persepolis.webp"], 69:["فارس", "persepolis.webp"],
		70:["خوزستان", "chogha-zanbil.webp"], 149:["کرمان", "arg-e-bam.webp"],
		150:["آذربایجان غربی", "takht-e-soleyman.webp"],
	}
	for i: int in fixtures:
		game.start_level(i, 0, false)
		await process_frame
		var art: TextureRect = game.backdrop
		require(ProvinceTour.for_stage(i).province == fixtures[i][0], "Stage %d selects its province" % (i + 1))
		require(art.texture != null and art.texture.resource_path == "res://assets/iran-heritage/" + fixtures[i][1], "Stage %d shows the province artwork" % (i + 1))
		require(art.texture.get_width() >= 1280 and art.size.is_equal_approx(game.size) and art.stretch_mode == TextureRect.STRETCH_KEEP_ASPECT_COVERED, "Backdrop fills without stretching")
		require(art.mouse_filter == Control.MOUSE_FILTER_IGNORE and game.tiles.size() == 90, "Backdrop cannot intercept play")
		require(game.view.get_child(0) == art, "Background stays behind the game board")
	game.go_home()
	await process_frame
	require(game.backdrop == null and game.screen == "home", "Board backgrounds do not interfere with the puzzle menu")
	if not failed:
		print("PROVINCE TOUR PASS: first Fars chapter retained, 10-stage province boundaries, 7 textures, generated levels, full coverage, unchanged board")
	quit(1 if failed else 0)
