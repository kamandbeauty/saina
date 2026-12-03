extends SceneTree

var failed := false

func _initialize() -> void:
	call_deferred("_run")

func require(condition: bool, detail: String) -> void:
	if not condition:
		failed = true
		push_error(detail)

func press_named(node: Node, name: String) -> void:
	var target := node.find_child(name, true, false) as Button
	require(target != null and not target.disabled, "Enabled button missing: " + name)
	if target != null and not target.disabled:
		target.pressed.emit()

func named_button(node: Node, prefix: String) -> Button:
	if node is Button and node.text.begins_with(prefix):
		return node
	for child in node.get_children():
		var found := named_button(child, prefix)
		if found != null:
			return found
	return null

func press_text(node: Node, prefix: String) -> void:
	var action := named_button(node, prefix)
	require(action != null and not action.disabled, "Enabled action missing: " + prefix)
	if action != null and not action.disabled:
		action.pressed.emit()

func _run() -> void:
	if "--saina-test" not in OS.get_cmdline_user_args():
		quit(1)
		return
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	require(game.progress.diamonds == 1, "One offline welcome diamond")
	press_named(game.view, "PuzzleMarket")
	require(is_instance_valid(game.overlay) and named_button(game.overlay, "بازگشت به منو") != null, "Market opens via the actual homepage")
	press_text(game.overlay, "بازگشت به منو")
	require(not is_instance_valid(game.overlay) and game.progress.diamonds == 1, "Market makes no real purchase or balance change")
	press_named(game.view, "PuzzlePlay")
	press_text(game.overlay, "شروع مرحله")
	game.moves = 7
	game.complete_stage()
	require(game.progress.level == 1 and game.progress.coins == 370 and game.collected_stars() == 3,
		"Winning with seven moves pays 300+70 coins and three gold stars")
	press_text(game.overlay, "مرحلهٔ بعد")
	press_text(game.overlay, "شروع مرحله")
	game.moves = 0
	game.done = true
	game.save_checkpoint()
	game.show_out_of_moves()
	press_text(game.overlay, "۵ حرکت اضافه")
	require(game.progress.coins == 280 and game.moves == 5 and game.extra_price == 120,
		"Mansion price curve and five-move refill")
	require(game.checkpoint.moves == 5 and game.checkpoint.extra_purchases == 1, "Refill is checkpointed")
	game.buy_extra_moves()
	require(game.progress.coins == 280, "Cannot double-spend a refill")
	game.go_home()
	press_named(game.view, "PuzzlePlay")
	require(game.moves == 5 and game.extra_price == 120, "Same board, refill and next price on resume")
	game.moves = 0
	game.done = true
	game.save_checkpoint()
	game.show_out_of_moves()
	press_named(game.overlay, "PuzzleFailureSkip")
	press_text(game.overlay, "نه، همین مرحله")
	require(game.progress.level == 1 and game.progress.diamonds == 1
		and game.overlay.find_child("PuzzleFailureSkip", true, false) != null, "Cancel safely returns to failed board")
	var lives: int = game.progress.events.lives
	press_named(game.overlay, "PuzzleFailureSkip")
	press_text(game.overlay, "رد کردن با")
	require(game.progress.level == 2 and game.progress.diamonds == 0 and game.progress.coins == 280
		and game.collected_stars() == 3 and not game.progress.scores.has(1) and not game.progress.stars.has(1)
		and game.progress.events.lives == lives and game.checkpoint.is_empty(),
		"One diamond advances only current stage; no awards, lost lives, or old checkpoint")
	game.spend_diamond_to_skip(1, true)
	require(game.progress.level == 2 and game.progress.diamonds == 0, "A stale button cannot advance or debit")
	game.go_home()
	press_named(game.view, "PuzzleLevels")
	require(game.overlay.find_child("PuzzleRouteSkip", true, false).disabled, "No diamond disables skip")
	game.progress.diamonds = 1
	game.puzzle_levels()
	press_named(game.overlay, "PuzzleRouteSkip")
	press_text(game.overlay, "رد کردن با")
	require(game.progress.level == 3 and game.progress.diamonds == 0, "Route skip uses the same confirmation and balance")

	var legacy := ConfigFile.new()
	legacy.set_value("game", "level", 4)
	legacy.set_value("game", "coins", 25)
	legacy.set_value("game", "stars", {0:2})
	require(legacy.save(game.SAVE_PATH) == OK, "Isolated fixture saved")
	game.load_progress()
	require(game.progress.level == 4 and game.progress.coins == 25 and game.collected_stars() == 2
		and game.progress.diamonds == 1, "Legacy save keeps coins, stars, stage and gets welcome diamond")
	game.progress.diamonds = 0
	game.test_mode = false
	game.save_progress()
	game.test_mode = true
	game.progress.diamonds = 99
	game.load_progress()
	require(game.progress.diamonds == 0, "A spent diamond stays spent across restart")
	for suffix in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(game.SAVE_PATH + suffix))
	if not failed:
		print("PUZZLE MARKET PASS: menu and confirmation, rewards, refill and resume, both skip flows, legacy save")
	quit(1 if failed else 0)
