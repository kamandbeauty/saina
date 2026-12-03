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
	var moves: int = game.moves
	game.rapid = false
	call_deferred("_swap", game)
	await create_timer(.14).timeout
	require(game.board.snapshot() == original and game.moves == moves and game.busy, "The redesigned combo is visual-only until its release")
	var pulse := false
	var local_flashes := 0
	for i in 220:
		for entry: Node in game.sugar_layer.get_children():
			if entry is Node2D:
				if entry.get("kind") == "mega_bomb_wave":
					pulse = true
					require(entry.get("radius") >= 315.0 and entry.has_node("TurbulentFire"), "The full blast has a material flame large enough for the board")
				if entry.get("kind") == "bomb_bloom":
					local_flashes += 1
		if not game.busy:
			break
		await create_timer(.018).timeout
	require(pulse and local_flashes == 0, "One primary large flame wave, not two overlaid ordinary explosions")
	require(game.moves == moves - 1 and game.score >= 870 and game.board.snapshot() != original, "One authentic swap clears the playable board and resolves")
	if not failed:
		print("MEGA BOMB PRESENTATION PASS: held orbit, one global fire effect, boardwide hit, preserved move accounting")
	quit(1 if failed else 0)

func _swap(game) -> void:
	await game.exchange(43, 44)
