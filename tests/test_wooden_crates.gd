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
	game.board.rng.seed = 30462
	game.board.shuffle()
	var game_board = game.board
	var level: Dictionary = game.level_data(0)
	var legacy: Dictionary = game_board.snapshot()
	var index: int = int(level.bricks[0])
	legacy.obstacles.erase(index)
	require(game_board.restore(legacy, level) and game_board.obstacles[index].hp == 2, "Legacy blocker migrates without losing the board")
	require(game.gems[index].texture.resource_path.ends_with("/obstacles-v24/crate.webp"), "A full wooden crate appears on the actual board")
	var count: int = game_board.obstacle_count("crate")
	game.rapid = false
	game.hammer = 2
	game.toggle_hammer()
	await game.choose(index)
	require(game_board.bricks.has(index) and game_board.obstacles.get(index, {}).get("hp", 0) == 1, "First hit leaves a half-broken blocker")
	require(game.gems[index].texture.resource_path.ends_with("/obstacles-v24/crate-cracked.webp"), "Half-broken art on board")
	var cracked: Dictionary = game_board.snapshot()
	require(game_board.restore(cracked, level) and game_board.obstacles[index].hp == 1, "Checkpoint preserves the damage")
	game.toggle_hammer()
	await game.choose(index)
	require(not game_board.bricks.has(index) and not game_board.obstacles.has(index), "Second hit shatters the crate and clears its cell")
	require(game_board.obstacle_count("crate") < count, "A removed crate no longer contributes to the goal")
	var cleared: Dictionary = game_board.snapshot()
	require(game_board.restore(cleared, level) and not game_board.bricks.has(index), "Cleared crates never respawn on restore")
	require(is_equal_approx(game.hammer_button.get_parent().size.x, 80.5) and is_equal_approx(game.moves_label.get_parent().get_parent().size.x, 80.5), "Both side rails are exactly half the original 161 px")
	var explicit := {"obstacle":{"kind":"crate", "cells":[24], "hp":1}}
	game_board.create(explicit)
	require(game_board.obstacles[24].hp == 2, "Explicit crates also start with exactly two hits")
	var step: Dictionary = game_board.plan([17, 23, 25], [])
	game_board.apply_round(step, {})
	game_board.collapse(step.removed)
	require(game_board.obstacles.get(24, {}).get("hp", 0) == 1, "Several hits in one removal wave do not bypass the cracked state")
	if not failed:
		print("WOOD CRATES PASS: real play, half-broken art, two hits, goal, legacy and damaged save, 50% rails")
	quit(1 if failed else 0)
