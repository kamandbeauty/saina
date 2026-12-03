# godot --headless --path . --script res://tests/test_idle_hint.gd -- --saina-test
extends SceneTree

const Board = preload("res://board.gd")

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	if not "--saina-test" in OS.get_cmdline_user_args():
		fail("Pass -- --saina-test to keep progress isolated.")
		return
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false) # Use the real process/input handlers with a deterministic clock.
	game.start_level(0, 0, false)
	await process_frame
	var baseline: Array[Dictionary] = []
	for i in Board.COUNT:
		baseline.append(pose(game, i))
	var board_before: Dictionary = game.board.snapshot()
	var before_goals: Dictionary = game.goals.duplicate()
	var before_moves: int = game.moves
	var expected: Array[int] = game.board.hint_for_goals(before_goals)
	if not verify(game.hints.is_empty() and expected.size() == 2, "Stage one starts without an immediate hint"):
		return
	game._process(4.999)
	if not verify(game.hints.is_empty(), "No animation before five seconds"):
		return
	game._process(.0011)
	var pair: Array[int] = game.hints.duplicate()
	if not verify(pair == expected and Board.adjacent(pair[0], pair[1]), "At the threshold the real best neighboring pair is chosen"):
		return
	var visual_tween: Tween = game.hint_tween
	visual_tween.pause()
	visual_tween.custom_step(.22)
	var a: int = pair[0]
	var b: int = pair[1]
	var a_motion: Vector2 = game.gems[a].position - baseline[a].position
	var b_motion: Vector2 = game.gems[b].position - baseline[b].position
	var axis: Vector2 = (game.tiles[b].position - game.tiles[a].position).normalized()
	if not verify(a_motion.dot(axis) > 2.0 and b_motion.dot(axis) < -2.0 and a_motion.length() < game.STEP * .2
			and b_motion.length() < game.STEP * .2 and game.gems[a].scale.x > baseline[a].scale.x
			and game.gems[b].scale.x > baseline[b].scale.x
			and (game.gems[a].rotation - baseline[a].rotation) * (game.gems[b].rotation - baseline[b].rotation) < 0.0,
			"The two gems only nudge slightly toward each other, with opposite tilts"):
		return
	for i in Board.COUNT:
		if i not in pair and not verify(same_pose(game, i, baseline[i]), "No other gem changes position, scale or tilt"):
			return
		if not verify(game.tiles[i].get_theme_stylebox("normal") == baseline[i].style, "No hint tint is applied to any cell"):
			return
	visual_tween.custom_step(.22)
	if not verify(same_pose(game, a, baseline[a]) and same_pose(game, b, baseline[b]), "Beat one springs back"):
		return
	visual_tween.custom_step(.22)
	if not verify(not same_pose(game, a, baseline[a]) and not same_pose(game, b, baseline[b]), "Exactly one repeat uses the same pair"):
		return
	visual_tween.custom_step(.225)
	if not verify(game.hints.is_empty() and same_pose(game, a, baseline[a]) and same_pose(game, b, baseline[b])
			and game.board.snapshot() == board_before and game.moves == before_moves and game.goals == before_goals,
			"Hints end at rest without spending a move or altering the board or goals"):
		return

	game._process(4.99)
	if not verify(game.hints.is_empty(), "Repeats wait another idle interval"):
		return
	game._process(.011)
	if not verify(game.hints == expected, "A later idle interval animates the best pair again"):
		return
	var motion := InputEventMouseMotion.new()
	motion.position = Vector2(2, 2)
	motion.relative = Vector2(1, 0)
	root.push_input(motion, true)
	if not verify(game.hints.is_empty() and game.hint_tween == null and game.idle_time == 0.0,
			"Real pointer motion resets the clock and cancels animation"):
		return

	game._process(5.0)
	var touch := InputEventScreenTouch.new()
	touch.index = 3
	touch.position = Vector2(3, 3)
	touch.pressed = true
	root.push_input(touch, true)
	game._process(9.0)
	if not verify(game.hints.is_empty() and game.hint_screen_touches.has(3), "Touch starts cancel the hint and a held finger prevents new ones"):
		return
	touch.pressed = false
	root.push_input(touch, true)
	game._process(4.99)
	if not verify(game.hints.is_empty(), "A touch release starts a new five-second window"):
		return
	game._process(.011)
	if not verify(game.hints == expected, "Hint returns after releasing touch and waiting"):
		return

	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = game.tiles[a].get_global_rect().get_center()
	root.push_input(press, true)
	if not verify(game.hints.is_empty() and game.down_cell == a, "Pressing a real board cell cancels the hint but retains normal click state"):
		return
	press.pressed = false
	root.push_input(press, true)
	var selected_style: StyleBox = game.tiles[a].get_theme_stylebox("normal")
	game._process(5.0)
	if not verify(game.selected == a and game.hints == expected and game.moves == before_moves
			and game.tiles[a].get_theme_stylebox("normal") == selected_style,
			"The normal tile selection is retained while an idle hint animates"):
		return
	game.hint_button.pressed.emit()
	if not verify(game.selected == -1 and game.hints == expected, "The manual button runs the same animation"):
		return
	game.help()
	game._process(10.0)
	if not verify(is_instance_valid(game.overlay) and game.hints.is_empty(), "A modal cancels and suppresses hints"):
		return
	game.close_dialog(false)
	game._process(5.0)
	if not verify(game.hints == expected, "Closing a modal restarts the full idle window"):
		return

	game.start_level(0, 0, false)
	if not verify(game.hints.is_empty() and game.hint_tween == null and game.idle_time == 0.0, "Restart cancels old hints immediately"):
		return
	game._process(5.0)
	if not verify(game.hints.size() == 2, "Restarted board can produce a new valid hint"):
		return
	game.go_home()
	if not verify(game.hints.is_empty() and game.hint_tween == null, "Leaving the board discards the old animation"):
		return
	print("IDLE HINT PASS: 5s, synchronized two-beat tilt, no tint or gameplay mutation, later cadence, real input and lifecycle")
	quit(0)

func pose(game: Control, i: int) -> Dictionary:
	return {
		"position":game.gems[i].position,
		"rotation":game.gems[i].rotation,
		"scale":game.gems[i].scale,
		"style":game.tiles[i].get_theme_stylebox("normal"),
	}

func same_pose(game: Control, i: int, expected: Dictionary) -> bool:
	var gem: TextureRect = game.gems[i]
	return gem.position.is_equal_approx(expected.position) and gem.scale.is_equal_approx(expected.scale) and is_equal_approx(gem.rotation, expected.rotation)

func verify(ok: bool, description: String) -> bool:
	if not ok:
		fail(description)
	return ok

func fail(description: String) -> void:
	push_error(description)
	quit(1)
