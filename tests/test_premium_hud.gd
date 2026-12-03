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
	game.start_level(0, 0, false)
	await process_frame
	var left: Control = game.view.get_node("PuzzleObjectiveRail")
	var right: Control = game.view.get_node("PuzzleToolRail")
	var step_badge: Control = left.get_node("PuzzleStageBadge")
	var moves: Control = left.get_node("PuzzleMovesBadge")
	require(left.position.x + left.size.x < game.GRID_X, "Stage and objectives are left of the board")
	require(right.position.x > game.GRID_X + game.GRID_WIDTH, "Tools are right of the board")
	require(step_badge.position.y + step_badge.size.y <= moves.position.y, "Moves are directly beneath the left-side level number")
	require(game.moves_label.get_parent() == moves and game.hammer_button.get_parent() == right, "The real HUD labels and controls moved")
	require(is_equal_approx(game.GRID_Y, (game.HEIGHT - game.GRID_HEIGHT) * .5), "The board is vertically centered without a floating banner")
	require(game.gems.size() == 90, "The 10×9 board is unchanged")
	for stage: int in [0, 3, 6, 9, 12]:
		for kind in 5:
			var file: String = game.candy_texture(kind, stage)
			var art: Texture2D = game.texture_asset(file)
			require(art != null and art.resource_path.begins_with("res://assets/candy-v6/"), "Each normal candy uses dedicated premium art")
	for name: String in ["rocket.svg", "bomb.webp", "kite.webp", "color-bomb.svg"]:
		require(game.texture_asset(name) != null, "Power-up %s is available on board" % name)
	if not failed:
		print("PREMIUM HUD PASS: level + moves left, tools right, centered 10×9, every candy theme and power asset present")
	quit(1 if failed else 0)
