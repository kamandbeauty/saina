extends SceneTree

var failed := false

func _initialize() -> void:
	call_deferred("_run")

func require(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		push_error(message)

func _run() -> void:
	if "--saina-test" not in OS.get_cmdline_user_args():
		quit(1)
		return
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	for companion in [1, 3]:
		game.board.rng.seed = 6110 + companion
		game.start_level(0, [], false)
		game.rapid = false
		# Isolate one goal tile a long way from both powers. Include other active
		# candy goals with zero remaining, which must not be eligible destinations.
		var a := 41
		var b := 42
		var target := 26
		game.board.bricks.clear()
		game.board.obstacles.clear()
		game.board.blocked.clear()
		game.board.trays.clear()
		game.board.frost.fill(0)
		game.board.specials.fill(0)
		for i: int in game.board.COUNT:
			game.board.cells[i] = (i % 10 + 3 * (i / 10)) % 4
		game.board.cells[target] = 4
		game.goals = {"4":3, "0":0}
		game.board.specials[a] = 4
		game.board.specials[b] = companion
		game.render_board()
		var before: Dictionary = game.board.snapshot()
		var previous_moves: int = game.moves
		game.board.swap_cells(a, b)
		var expected: Dictionary = game.board.plan([a, b], [b, a], game.goals)
		game.board.swap_cells(a, b)
		require(expected.get("combo_kind", "") == "kite_bomb" and expected.get("combo_target", -1) == target,
			"The provisional landing is the only outstanding goal")
		game.exchange(a, b)
		await create_timer(.14).timeout
		require(game.busy and game.board.snapshot() == before and game.moves == previous_moves
			and not game.gems[a].visible and not game.gems[b].visible,
			"Both powers are lifted while the board, RNG and move count stay unchanged")
		var observed_fire := false
		for i in 320:
			var fire = game.sugar_layer.get_node_or_null("PuzzleCellFire")
			if fire != null and not observed_fire:
				observed_fire = true
				require(fire.has_cell(target) and not fire.has_cell(a) and not fire.has_cell(b),
					"The fire starts at the planned target, never at the two old cells")
				for cell: int in game.board.COUNT:
					require(fire.has_cell(cell) == (expected.combo_cells.has(cell) and expected.removed.has(cell)),
						"Fire follows the exact actual blast-removal footprint")
			if not game.busy:
				break
			await create_timer(.025).timeout
		require(observed_fire and not game.busy and game.moves == previous_moves - 1 and game.gems[a].visible and game.gems[b].visible,
			"One real swap and one landing detonation; both source slots later refill")
		require(game.goals.get("4") <= 2, "Landing clears the chosen quest candy")
	for radius in [0, 1]:
		game.board.rng.seed = 7104 + radius
		game.start_level(0, [], false)
		game.rapid = false
		game.board.specials.fill(0)
		game.board.specials[44] = 2 if radius == 0 else 3
		game.board.specials[45] = 1
		game.render_board()
		var moves_before: int = game.moves
		game.exchange(44, 45)
		var launched := false
		for i in 320:
			var cross = game.sugar_layer.get_node_or_null("RocketComboCross")
			if cross != null and not launched:
				launched = true
				require(cross.clip_contents and cross.get_child_count() == (4 if radius == 0 else 12),
					"Each requested lane launches two opposed rockets, clipped to the board")
				require(game.sugar_layer.get_node_or_null("PuzzleCellFire") == null,
					"The pair does not replay a separate bomb at the source")
			if not game.busy:
				break
			await create_timer(.025).timeout
		require(launched and not game.busy and game.moves == moves_before - 1, "The cross uses one actual swap")
	if not failed:
		print("COMBO LANDING PASS: actual swaps, clipped rocket crosses, visual flights, exact landed cell mask, accounting, refill")
	quit(1 if failed else 0)
