# godot --headless --path . --script res://tests/test_full_board_blast.gd
extends SceneTree

const Board = preload("res://board.gd")

func _initialize() -> void:
	if not (full_extent_and_local_power() and crate_and_frost() and keys_and_trays()):
		quit(1)
		return
	print("FULL BOARD BLAST PASS: all 90 cells, isolated local powers, hole and obstacle rules, keys, frost, gravity, trays")
	quit(0)

func full_extent_and_local_power() -> bool:
	var board := patterned({})
	board.specials[0] = 3
	board.specials[1] = 3
	board.swap_cells(0, 1)
	var before := board.snapshot()
	var whole := board.plan([0, 1], [1, 0])
	if not verify(whole.full_blast and whole.removed.size() == Board.COUNT and whole.creations.is_empty()
			and board.snapshot() == before, "A paired swap near an edge schedules the entire 10×9 board exactly once"):
		return false
	for i in Board.COUNT:
		if not verify(whole.removed.has(i), "The distant corner and every intervening cell are marked"):
			return false
	var goals: Dictionary = {}
	for kind in Board.TYPES:
		goals[str(kind)] = 18
	board.apply_round(whole, goals)
	var falls := board.collapse(whole.removed)
	if not verify(board.won(goals) and falls.size() == 90 and not board.specials.has(3),
			"The full game wave tallies all goals and refills every ordinary slot"):
		return false
	board = patterned({})
	board.specials[44] = 3
	var single := board.plan([44], [44])
	if not verify(not single.full_blast and single.removed.size() == 9
			and single.removed.has(33) and single.removed.has(55) and not single.removed.has(89),
			"A single kind-3 power still covers its own 3×3 square"):
		return false
	board = patterned({})
	board.specials[9] = 3
	board.specials[10] = 3
	var unpaired := board.plan([9, 10], [10, 9])
	return verify(not unpaired.full_blast and not unpaired.removed.has(89),
			"Ordinary swap logic does not form a combination across the horizontal board seam")

func crate_and_frost() -> bool:
	var board := patterned({"holes":[0,80], "bricks":[84], "ice":[7,82], "hard":1})
	var whole := double_power(board, 12, 13)
	if not verify(whole.full_blast and whole.removed.size() == 87
			and not whole.removed.has(0) and not whole.removed.has(80)
			and whole.hits.has(84) and not whole.removed.has(84) and whole.hits.size() == 1,
			"The wave skips holes and deals one hit to a distant uncracked crate"):
		return false
	board.apply_round(whole, {})
	board.collapse(whole.removed)
	if not verify(board.bricks.has(84) and board.cells[84] == -2 and board.obstacles[84].hp == 1
			and board.frost[7] == 1 and board.frost[82] == 0
			and board.cells[0] == -1 and board.cells[80] == -1,
			"Crates survive the first hit; a double frost layer loses only one layer"):
		return false
	whole = double_power(board, 12, 13)
	board.apply_round(whole, {})
	board.collapse(whole.removed)
	return verify(not board.bricks.has(84) and not board.obstacles.has(84) and board.frost[7] == 0,
			"A second actual wave finishes weakened obstacles")

func keys_and_trays() -> bool:
	var board := patterned({"obstacle":{"kind":"lock", "cells":[85,89], "keys":[8,78]}})
	var whole := double_power(board, 22, 23)
	if not verify(whole.full_blast and whole.hits.has(8) and whole.hits.has(78)
			and whole.hits.has(85) and whole.hits.has(89),
			"Keys cleared by the whole wave unlock all gated cells through the normal key pass"):
		return false
	board.apply_round(whole, {})
	board.collapse(whole.removed)
	if not verify(board.obstacle_count("lock") == 0 and not board.bricks.has(89),
			"Unlocked targets clear and refill normally"):
		return false
	board = patterned({"obstacle":{"kind":"lock", "cells":[89], "keys":[]}})
	whole = double_power(board, 22, 23)
	if not verify(whole.full_blast and not whole.hits.has(89) and not whole.removed.has(89),
			"Even the full wave cannot clear a lock without a key hit"):
		return false
	board = patterned({"obstacle":{"kind":"tray", "cells":[74]}})
	whole = double_power(board, 22, 23)
	if not verify(whole.full_blast and not whole.hits.has(74) and not whole.removed.has(74) and whole.removed.has(84),
			"Tray is not directly hit but space below it is cleared"):
		return false
	board.apply_round(whole, {})
	board.collapse(whole.removed)
	if not verify(board.trays.is_empty() and board.cells[84] >= 0, "Tray exits when it reaches the final row by gravity"):
		return false
	board = patterned({"holes":[84], "obstacle":{"kind":"tray", "cells":[74]}})
	whole = double_power(board, 22, 23)
	board.apply_round(whole, {})
	board.collapse(whole.removed)
	return verify(board.trays.has(74) and board.cells[74] == Board.TRAY and board.cells[84] == -1,
			"Tray stays if a hole prevents it from reaching the final row")

func patterned(level: Dictionary) -> Board:
	var board := Board.new()
	board.rng.seed = 187903
	board.create(level)
	for row in Board.ROWS:
		for col in Board.COLS:
			var i := row * Board.COLS + col
			if board.cells[i] >= 0:
				board.cells[i] = (col + row * 2) % Board.TYPES
	board.specials.fill(0)
	return board

func double_power(board: Board, a: int, b: int) -> Dictionary:
	board.specials[a] = 3
	board.specials[b] = 3
	board.swap_cells(a, b)
	return board.plan([a, b], [b, a])

func verify(ok: bool, message: String) -> bool:
	if not ok:
		push_error(message)
	return ok
