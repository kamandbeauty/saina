extends SceneTree

const WideGrid = preload("res://wide-grid.gd")
const Board = preload("res://board.gd")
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
	var old_levels: Array = JSON.parse_string(FileAccess.get_file_as_string("res://puzzle-levels.json")).levels
	var board := Board.new()
	board.rng.seed = 371
	for i in old_levels.size():
		var old: Dictionary = old_levels[i]
		var current: Dictionary = game.level_data(i)
		if i >= 20:
			require(current.goals == old.goals and current.previous_moves >= old.moves, "Stage %d keeps goals and accepts its previous moves budget" % i)
			for index in old.get("holes", []):
				require(current.holes.has(WideGrid.cell(int(index))), "Stage %d preserves its outline" % i)
			for field: String in ["ice", "bricks"]:
				require(current.get(field, []).size() == old.get(field, []).size(), "Stage %d preserves %s count" % [i, field])
		board.create(current)
		require(board.cells.size() == 90 and board.runs().is_empty() and not board.hint().is_empty(), "Stage %d launches on a clean playable 10x9 board" % i)
		require(board.restore(board.snapshot(), current), "Stage %d can reload its own wide checkpoint" % i)

	# Real seven-by-seven checkpoint schema, including an already-cleared crate,
	# a half-broken crate, a saved power, and progress toward a candy target.
	var old: Dictionary = old_levels[0]
	var seed_rng := RandomNumberGenerator.new()
	seed_rng.seed = 1234567
	var checkpoint_board := {"cells": [], "specials": [], "frost": [],
		"blocked": {}, "bricks": {}, "obstacles": {}, "trays": {}, "rng": seed_rng.state}
	for i in 49:
		checkpoint_board.cells.append((i % 7 + 2 * (i / 7)) % Board.TYPES)
		checkpoint_board.specials.append(1 if i == 10 else 0)
		checkpoint_board.frost.append(0)
	var damaged := int(old.bricks[0])
	var gone := int(old.bricks[1])
	for value in old.bricks:
		var old_index := int(value)
		if old_index == gone:
			continue
		checkpoint_board.cells[old_index] = -2
		checkpoint_board.bricks[old_index] = true
		checkpoint_board.obstacles[old_index] = {"kind": "crate", "hp": 1 if old_index == damaged else 2}
	game.content.levels[0] = WideGrid.expand_level(old)
	game.checkpoint = {"level":0, "moves":17, "score":260, "hammer":0,
		"goals":{"0":11, "1":12}, "board":checkpoint_board}
	game.start_level(0, 0, true)
	var migrated: Dictionary = game.board.snapshot()
	for i in 49:
		var destination := WideGrid.cell(i)
		require(migrated.cells[destination] == checkpoint_board.cells[i], "Old gem or blocker %d migrated to the same relative position" % i)
	require(game.moves == 17 and game.score == 260 and game.goals["0"] == 11, "Active stage progress restored")
	require(migrated.specials[WideGrid.cell(10)] == 1, "Saved rocket remains")
	require(migrated.obstacles.get(WideGrid.cell(damaged), {}).get("hp", 0) == 1, "Saved half-broken crate remains")
	require(not migrated.bricks.has(WideGrid.cell(gone)), "Removed crate does not respawn")
	require(game.checkpoint.board.cells.size() == 90, "Next save uses wide schema")
	require(game.tiles.size() == 90 and game.tiles[9].position.x > game.tiles[0].position.x
		and game.tiles[80].position.y > game.tiles[0].position.y, "Gameplay scene draws all 90 positions")
	if not failed:
		print("WIDE MIGRATION PASS: all 150 stages generate and restore; exact 10x9 UI, old in-stage progress, saved powers and crate damage")
	quit(1 if failed else 0)
