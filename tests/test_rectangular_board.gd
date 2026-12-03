# godot --headless --path . --script res://tests/test_rectangular_board.gd
extends SceneTree

const Board = preload("res://board.gd")

func _initialize() -> void:
	if not dimensions_and_matches() or not special_and_lock_geometry() or not falls_and_trays() or not play_seeded_moves():
		quit(1)
		return
	print("RECTANGULAR BOARD PASS: 10×9 bounds, edge matches, powers, obstacles, falls, trays, hints and saves")
	quit(0)

func dimensions_and_matches() -> bool:
	var board := patterned_board()
	if not verify(Board.COLS == 10 and Board.ROWS == 9 and Board.COUNT == 90
			and board.cells.size() == 90 and board.runs().is_empty(), "A clean board has ten columns and nine rows"):
		return false
	if not verify(Board.adjacent(78, 88) and Board.adjacent(88, 89)
			and not Board.adjacent(79, 80) and not Board.adjacent(89, 90)
			and not Board.adjacent(9, 10), "Cell adjacency cannot wrap a row or cross the bottom"):
		return false
	for i: int in [87, 88, 89]:
		board.cells[i] = 4
	if not verify(find_run(board.runs(), 1, [87, 88, 89]), "A horizontal match can end at cell 89"):
		return false
	board = patterned_board()
	for i: int in [69, 79, 89]:
		board.cells[i] = 0
	if not verify(find_run(board.runs(), Board.COLS, [69, 79, 89]), "A vertical match can end on row nine of the last column"):
		return false
	board = patterned_board()
	for i: int in [78, 79, 88, 89]:
		board.cells[i] = 4
	return verify(find_run(board.runs(), 0, [78, 79, 88, 89]), "A bottom-right square is recognized without scanning a nonexistent tenth row")

func special_and_lock_geometry() -> bool:
	var board := patterned_board()
	board.specials[89] = 1
	var removed: Dictionary = board.plan([89]).removed
	if not verify(removed.size() == 10 and removed.has(80) and removed.has(89) and not removed.has(79),
			"Horizontal power clears all ten cells of the bottom row"):
		return false
	board.specials[89] = 2
	removed = board.plan([89]).removed
	if not verify(removed.size() == 9 and removed.has(9) and removed.has(89) and not removed.has(88),
			"Vertical power clears nine cells of the rightmost column"):
		return false
	board.specials[88] = 2
	board.specials[89] = 1
	removed = board.plan([88, 89], [88, 89]).removed
	if not verify(removed.size() == 18 and removed.has(8) and removed.has(80) and not removed.has(9),
			"Combined line powers use rectangular row/column masks"):
		return false
	board.create({"obstacle":{"kind":"lock", "cells":[79], "keys":[89]}})
	var unlock := board.plan([89])
	if not verify(unlock.hits.has(89) and unlock.hits.has(79) and unlock.removed.has(79),
			"A key in the last position can release a lock directly above it"):
		return false
	board.apply_round(unlock, {})
	board.collapse(unlock.removed)
	return verify(not board.bricks.has(79) and not board.obstacles.has(89), "The resolved lock and key are gone")

func falls_and_trays() -> bool:
	var board := Board.new()
	board.rng.seed = 7412
	board.create({"holes":[43], "bricks":[73], "ice":[89], "hard":1})
	var upper: int = board.cells[23]
	var lower: int = board.cells[53]
	var falls := board.collapse({33:true, 63:true, 83:true})
	if not verify(board.cells[33] == upper and board.cells[63] == lower and falls[33].rows == 1
			and falls[63].rows == 1 and falls[83].fresh and board.cells[43] == -1
			and board.cells[73] == -2 and board.frost[89] == 2, "Gravity respects holes/blocks and slot-bound frost across the full board"):
		return false
	var level := {"obstacle":{"kind":"tray", "cells":[69]}}
	board.create(level)
	if not verify(board.cells[69] == Board.TRAY and not board.plan([69]).removed.has(69), "A tray is a distinct, non-matchable piece"):
		return false
	board.collapse({79:true})
	board.shuffle() # Save a stable, genuinely settled board even if the fill matched.
	var saved := board.snapshot()
	var loaded := Board.new()
	if not verify(board.trays.has(79) and loaded.restore(saved, level) and loaded.snapshot() == saved,
			"A tray in the penultimate row survives a 90-cell save round-trip"):
		return false
	loaded.collapse({89:true})
	if not verify(loaded.trays.is_empty() and loaded.cells[89] >= 0, "A tray exits on the actual ninth row"):
		return false
	var legacy := saved.duplicate(true)
	legacy.cells.resize(49)
	legacy.specials.resize(49)
	legacy.frost.resize(49)
	return verify(not loaded.restore(legacy, level), "The engine does not accept a mismatched 49-cell legacy snapshot")

func play_seeded_moves() -> bool:
	for seed_value in [31, 72, 524]:
		var board := Board.new()
		board.rng.seed = seed_value
		var level := {"holes":[0,9,80,89], "bricks":[42,47],
				"ice":[18,34,65,76], "hard":2}
		board.create(level)
		var goals := {"0":10, "2":17}
		for _move in 12:
			if board.hint().is_empty():
				board.shuffle()
			var before := board.snapshot()
			var pair := board.hint_for_goals(goals)
			if not verify(pair.size() == 2 and Board.adjacent(pair[0], pair[1]) and before == board.snapshot(),
					"Seeded hint is legal and does not mutate the board"):
				return false
			var a: int = pair[0]
			var b: int = pair[1]
			board.swap_cells(a, b)
			var forced: Array[int] = []
			for index: int in [a, b]:
				if board.specials[index] > 0:
					forced.append(index)
			var step := board.plan(forced, [b, a], goals)
			if not verify(board.has_effect(step), "Every suggested move can be resolved"):
				return false
			var cascade := 0
			while board.has_effect(step) and cascade < Board.MAX_CASCADE:
				board.apply_round(step, goals)
				board.collapse(step.removed)
				step = board.plan([], [], goals)
				cascade += 1
			if board.has_effect(step):
				board.shuffle()
			if board.hint().is_empty():
				board.shuffle()
			var loaded := Board.new()
			if not verify(loaded.restore(board.snapshot(), level), "Settled rectangular boards remain valid across multiple cascades"):
				return false
	return true

func patterned_board() -> Board:
	var board := Board.new()
	board.create({})
	for row in Board.ROWS:
		for col in Board.COLS:
			board.cells[row * Board.COLS + col] = (col + row * 2) % Board.TYPES
	board.specials.fill(0)
	return board

func find_run(runs: Array[Dictionary], step: int, indices: Array) -> bool:
	for run in runs:
		if int(run.step) == step and run.indices == indices:
			return true
	return false

func verify(ok: bool, message: String) -> bool:
	if not ok:
		push_error(message)
	return ok
