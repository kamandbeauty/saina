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
	game.board.rng.seed = 1901
	game.start_level(0, 0, false)
	game.board.specials[43] = 3
	game.board.specials[44] = 3
	game.render_board()
	var original: Dictionary = game.board.snapshot()
	game.board.swap_cells(43, 44)
	var expected: Dictionary = game.board.plan([43,44], [44,43], game.goals)
	game.board.swap_cells(43, 44)
	var moves: int = game.moves
	game.rapid = false
	call_deferred("_swap", game)
	await create_timer(.14).timeout
	require(game.board.snapshot() == original and game.moves == moves and game.busy, "The redesigned combo is visual-only until its release")
	var pulse := false
	for i in 220:
		var fire: Variant = game.sugar_layer.get_node_or_null("PuzzleCellFire")
		if fire != null and not pulse:
			pulse = true
			require(fire.mouse_filter == Control.MOUSE_FILTER_IGNORE, "The fire layer never intercepts input")
			for cell in game.board.COUNT:
				require(fire.has_cell(cell) == expected.removed.has(cell), "Every and only removed cell can burn, including untouched crates")
		if not game.busy:
			break
		await create_timer(.018).timeout
	require(pulse, "A squared fire mask replaces the airborne animation")
	require(game.moves == moves - 1 and game.score >= 870 and game.board.snapshot() != original, "One authentic swap clears the playable board and resolves")
	if not failed:
		print("MEGA BOMB PRESENTATION PASS: held orbit, removed-cell-only fire, boardwide hit, preserved move accounting")
	quit(1 if failed else 0)

func _swap(game) -> void:
	await game.exchange(43, 44)
