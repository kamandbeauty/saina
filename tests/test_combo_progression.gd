extends SceneTree

var failed := false
func _initialize() -> void:
	call_deferred("_run")

func require(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		push_error(message)

func inventory(game) -> int:
	var total := 0
	for count in game.progress.power_bank.stock.values():
		total += int(count)
	return total

func button_inside(node: Node, title: String) -> Button:
	if node is Button and node.text.begins_with(title):
		return node
	for c in node.get_children():
		var found := button_inside(c, title)
		if found != null:
			return found
	return null

func tap(target: Control) -> void:
	var pos := target.get_global_rect().get_center()
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.position = pos
	click.global_position = pos
	click.pressed = true
	root.push_input(click, true)
	var release := click.duplicate() as InputEventMouseButton
	release.pressed = false
	root.push_input(release, true)

func _run() -> void:
	if not "--saina-test" in OS.get_cmdline_user_args():
		quit(1)
		return
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	require(inventory(game) == 3, "A new bank has one rocket, one bomb and one kite")
	game.stage_brief(0)
	await process_frame
	require(game.overlay.find_child("StarterPower2", true, false) == null
		and game.overlay.find_child("StarterPower5", true, false) == null, "Vertical rocket and color bomb are not separate selectable entries")
	for i: int in [1, 3, 4]:
		var picker := game.overlay.find_child("StarterPower" + str(i), true, false) as Button
		require(picker != null and not picker.disabled, "Real picker displays all three available categories")
		tap(picker)
		require(picker.button_pressed, "Real pointer selected the requested power")
	require(inventory(game) == 3, "Selecting does not spend the stock")
	var start := button_inside(game.overlay, "شروع مرحله")
	require(start != null, "Find the launch button")
	tap(start)
	require(game.screen == "board" and inventory(game) == 0, "Starting consumes exactly the three actually selected types")
	if game.screen != "board":
		quit(1)
		return
	var planted := {}
	for i in game.board.COUNT:
		if game.board.specials[i] > 0:
			planted[game.board.specials[i]] = i
	require(planted.size() == 3 and (planted.has(1) != planted.has(2)) and planted.has(3) and planted.has(4),
		"Rocket has exactly one direction and selected starters occupy distinct playable cells")
	for cell: int in planted.values():
		require(not game.board.blocked.has(cell) and not game.board.bricks.has(cell) and game.board.cells[cell] >= 0, "Delivery avoids holes and blockers")
	var saved: Dictionary = game.checkpoint.board.duplicate(true)
	var moves: int = game.moves
	game.go_home()
	game.start_level(0, [1, 2, 3, 4, 5], true)
	require(game.board.snapshot() == saved and inventory(game) == 0 and game.moves == moves,
		"Resume preserves rocket direction and neither redeems nor places a second set")
	# Launch an authored pair so this resolves through the actual two-power input path.
	game.progress.level = 6
	game.start_level(6, [], false)
	require(game.board.specials[45] > 0 and game.board.specials[46] > 0, "Authored starters remain available")
	game.rapid = false
	var original: Dictionary = game.board.snapshot()
	moves = game.moves
	var before := inventory(game)
	call_deferred("_swap", game)
	await create_timer(.14).timeout
	require(game.busy and game.board.snapshot() == original and game.moves == moves, "During the orbit, the real board and move counter have not changed")
	var air := game.sugar_layer.get_node_or_null("PowerComboAirOrbit") as Node2D
	require(air != null and not game.gems[45].visible and not game.gems[46].visible, "Only the airborne copies are shown during combo")
	var remaining := 0
	while game.busy and remaining < 1200:
		remaining += 1
		await process_frame
	require(not game.busy and game.moves == moves - 1 and game.board.snapshot() != original, "Then the real combo consumes a single move and resolves")
	require(not is_instance_valid(air), "Airborne overlay is freed")
	require(inventory(game) == before + 1 and game.stage_combo_reward > 0 and game.progress.combo_awarded_through == 6, "Verified power swap grants a next-stage reward")
	require(game.maybe_award_combo_power() == 0 and inventory(game) == before + 1, "The same frontier cannot award twice")
	game.rapid = true
	game.leave_failed(false)
	game.start_level(6, [], false)
	require(game.maybe_award_combo_power() == 0, "Retry does not reset the frontier's combo grant")
	var untouched := inventory(game)
	game.complete_stage()
	require(game.progress.power_bank.streak == 1 and inventory(game) == untouched, "First consecutive clear starts the streak")
	game.start_level(7, [], false)
	game.complete_stage()
	require(game.progress.power_bank.streak == 0 and inventory(game) == untouched + 1, "Second consecutive first clear grants another power")
	game.start_level(6, [], false)
	game.complete_stage()
	require(inventory(game) == untouched + 1, "Replayed stages cannot earn the streak reward")
	if not failed:
		print("COMBO PROGRESSION PASS: real chooser click, placement, exact resume, cinematic before effects, once-per-stage combo bounty, and two-clear rewards")
	quit(1 if failed else 0)

func _swap(game) -> void:
	await game.exchange(45, 46)
