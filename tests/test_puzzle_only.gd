extends SceneTree

var failed := false

func _initialize() -> void:
	call_deferred("_run")

func require(condition: bool, message: String) -> bool:
	if not condition:
		failed = true
		push_error(message)
	return condition

func button_inside(node: Node, prefix: String) -> Button:
	if not is_instance_valid(node):
		return null
	if node is Button and node.text.begins_with(prefix):
		return node
	for child in node.get_children():
		var found := button_inside(child, prefix)
		if found != null:
			return found
	return null

func _run() -> void:
	if not require("--saina-test" in OS.get_cmdline_user_args(), "Run in isolated test mode"):
		quit(1)
		return
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	if not require(game.screen == "home" and not game.has_method("pick_room") and not game.has_method("story_page"), "Launch enters the puzzle menu without estate or story code"):
		quit(1)
		return
	require(game.content.keys() == ["levels"] and game.content.levels.size() == 150, "150 original puzzle levels only")
	require(game.SAVE_PATH == "user://saina-puzzle.cfg", "Separate save file")
	var play := game.view.find_child("PuzzlePlay", true, false) as Button
	if not require(play != null, "Find the actual menu play button"):
		quit(1)
		return
	play.pressed.emit()
	var start := button_inside(game.overlay, "شروع مرحله")
	if not require(start != null, "Play button opens the first puzzle's briefing"):
		quit(1)
		return
	start.pressed.emit()
	if not require(game.screen == "board" and game.active_level == 0 and game.tiles.size() == 90, "Play starts the real match-three board"):
		quit(1)
		return
	var moves_before: int = game.moves
	var hint: Array = game.board.hint()
	if not require(hint.size() == 2, "Authored opener includes a real available move"):
		quit(1)
		return
	await game.exchange(hint[0], hint[1])
	require(game.moves == moves_before - 1 and game.checkpoint.get("moves", -1) == game.moves, "A real match uses one move and saves the round")
	var frontier: Dictionary = game.checkpoint.duplicate(true)
	game.go_home()
	var resume := game.view.find_child("PuzzlePlay", true, false) as Button
	require(resume != null and resume.text.begins_with("ادامه"), "Main menu advertises resume")
	if resume != null:
		resume.pressed.emit()
	require(game.screen == "board" and game.moves == int(frontier.moves) and game.board.snapshot() == frontier.board, "Resume restores the exact board and moves")

	game.complete_stage()
	require(int(game.progress.level) == 1 and game.progress.stars.has(0), "Completing the first board unlocks the next one")
	var next := button_inside(game.overlay, "مرحلهٔ بعد")
	if not require(next != null, "Success routes straight to the next puzzle"):
		quit(1)
		return
	next.pressed.emit()
	var next_start := button_inside(game.overlay, "شروع مرحله")
	if not require(next_start != null, "Next puzzle briefing appears without an estate screen"):
		quit(1)
		return
	next_start.pressed.emit()
	require(game.active_level == 1, "Next stage is playable")
	game.go_home()
	var picker := game.view.find_child("PuzzleLevels", true, false) as Button
	if not require(picker != null, "Find the real stage picker link"):
		quit(1)
		return
	picker.pressed.emit()
	require(button_inside(game.overlay, "ادامهٔ مرحله") != null, "Endless route only offers the current saved stage")
	require(button_inside(game.overlay, "۱  ★") == null and button_inside(game.overlay, "۳  ◇") == null, "There are no past or future stage buttons")
	frontier = game.checkpoint.duplicate(true)
	var route: Control = game.overlay
	game.stage_brief(0)
	await game.enter_stage(0, [], false)
	await game.enter_stage(2, [], false)
	require(game.screen == "home" and game.overlay == route and game.checkpoint == frontier, "Direct clicks on past or future stages cannot start gameplay")
	if not failed:
		print("PUZZLE ONLY PASS: boot, menu, move, resume, next stage, forward-only access, isolated progress")
	quit(1 if failed else 0)
