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
	# Each effect receives the actual removal set and target chosen by Board,
	# and must not mutate either that board or the level/checkpoint.
	for kind in range(1, 6):
		game.start_level(0, 0, false)
		game.board.specials[15] = kind
		var plan: Dictionary = game.board.plan([15], [], game.goals)
		require(plan.removed.has(15), "Gameplay identified an active booster")
		var before: Dictionary = game.board.snapshot()
		var saved: Dictionary = game.checkpoint.duplicate(true)
		var timings: Dictionary = game.play_boosters(plan.removed, plan.kite_destinations)
		var effects: Array = []
		for child in game.sugar_layer.get_children():
			if child is Node2D:
				effects.append(child.get("kind"))
				require(float(child.get("lifetime")) > 0.0 and float(child.get("lifetime")) <= .65, "Bounded lifetime")
		if kind <= 2:
			require(effects.count("rocket_trail") == 2, "Rocket has two directional exhaust trails")
			for effect in game.sugar_layer.get_children():
				if effect.get("kind") == "rocket_trail":
					var span: Vector2 = effect.span
					require((is_zero_approx(span.y) and not is_zero_approx(span.x)) if kind == 1 else (is_zero_approx(span.x) and not is_zero_approx(span.y)), "Rocket flight follows its real gameplay axis")
		elif kind == 3:
			var fire: Variant = game.sugar_layer.get_node_or_null("PuzzleCellFire")
			require(fire != null, "Bomb uses one masked board fire effect")
			if fire != null:
				for cell in game.board.COUNT:
					require(fire.has_cell(cell) == plan.removed.has(cell), "Single bomb burns only cells removed by this local blast")
		elif kind == 4:
			var target: int = plan.kite_destinations.get(15, -1)
			require(target >= 0 and "kite_trail" in effects and "kite_impact" in effects and is_equal_approx(timings.get(target, 0.0), .43), "Kite flies to actual target before impact")
		else:
			require("spectrum_ring" in effects and effects.count("color_link") > 0 and effects.count("color_link") <= 9, "Rainbow effect links to affected tiles within the render budget")
		require(before == game.board.snapshot() and saved == game.checkpoint, "Effects do not change game/session state")
		await process_frame
	# A real swap between two special tiles enters the normal animation path.
	game.start_level(0, 0, false)
	game.board.specials[15] = 1
	game.board.specials[16] = 3
	game.render_board()
	game.rapid = false
	var before_moves: int = game.moves
	await game.exchange(15, 16)
	require(game.moves == before_moves - 1 and not game.busy, "Animated combined activation resolves one real move")
	if not failed:
		print("POWER FX PASS: rocket row + column, bomb, kite, rainbow, real combo, unchanged board rules")
	quit(1 if failed else 0)
