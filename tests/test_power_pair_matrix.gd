# godot --headless --path . --script res://tests/test_power_pair_matrix.gd
extends SceneTree

const Board = preload("res://board.gd")

func _initialize() -> void:
	if not (rocket_pairs() and triple_and_mega_pairs() and goal_bursts() and deterministic_targets() and immunity_and_chains()):
		quit(1)
		return
	print("POWER PAIR MATRIX PASS: directed crosses, clipped triple crosses, mega, real deterministic kite goals, immunity and independent chains")
	quit(0)

func rocket_pairs() -> bool:
	for kinds: Array in [[1,1], [1,2], [2,1], [2,2]]:
		var board := patterned({})
		var wave := pair(board, 44, 45, kinds[0], kinds[1])
		var expected := cross_at(45, 0)
		if not verify(wave.combo_kind == "rocket_cross" and wave.combo_target == 45 and wave.combo_cells == expected
				and wave.removed == expected and not wave.removed.has(14) and wave.removed.size() == 18,
				"Every orientation pair clears only the destination's row and column"):
			return false
	var reverse := pair(patterned({}), 45, 44, 2, 1)
	return verify(reverse.combo_cells == cross_at(44, 0) and reverse.combo_target == 44, "Reversing the drag changes which column is the destination")

func triple_and_mega_pairs() -> bool:
	for kinds: Array in [[1,3], [2,3], [3,1], [3,2]]:
		var center := pair(patterned({}), 54, 55, kinds[0], kinds[1])
		if not verify(center.combo_kind == "triple_cross" and center.combo_target == 55 and center.combo_cells == cross_at(55, 1)
				and center.removed == center.combo_cells and center.combo_cells.size() == 48,
				"Bomb and either rocket clear three destination rows and three destination columns"):
			return false
		var edge := pair(patterned({}), 10, 0, kinds[0], kinds[1])
		if not verify(edge.combo_cells == cross_at(0, 1) and edge.removed.size() == 34 and edge.removed == edge.combo_cells,
				"Triple cross clips at the top and left instead of wrapping"):
			return false
	var mega := pair(patterned({}), 0, 1, 3, 3)
	return verify(mega.full_blast and mega.combo_kind == "mega_bomb" and mega.combo_cells.size() == 90
			and mega.combo_cells == mega.removed, "Two bombs still cover every standard slot once")

func goal_bursts() -> bool:
	for kinds: Array in [[3,4], [4,3], [1,4], [4,1], [2,4], [4,2]]:
		var board := patterned({"obstacle":{"kind":"honey", "cells":[78], "hp":1}})
		var wave := pair(board, 1, 2, kinds[0], kinds[1])
		var expected := square_at(78)
		var total := expected.duplicate()
		total[1] = true
		total[2] = true
		if not verify(wave.combo_kind == "kite_bomb" and wave.combo_target == 78 and wave.combo_cells == expected
				and wave.removed == total and wave.hits.has(78) and wave.kite_destinations.is_empty(),
				"Both flavors deliver one 3×3 bomb to the lone live goal without rocket/bomb/kite at the sources"):
			return false
		board.apply_round(wave, {})
		board.collapse(wave.removed)
		if not verify(board.obstacle_count("honey") == 0 and board.specials.count(3) == 0 and board.specials.count(4) == 0,
				"Resolution consumes the sources and clears the actual goal"):
			return false
	var frosted := patterned({"ice":[77], "hard":1})
	var ice_wave := pair(frosted, 1, 2, 4, 3, {"0":0, "1":0})
	if not verify(ice_wave.combo_target == 77 and ice_wave.thawed.has(77) and not ice_wave.removed.has(77), "Ice counts as an active goal even when all candy quotas are completed"):
		return false
	frosted.apply_round(ice_wave, {})
	if not verify(frosted.frost[77] == 0, "The delivered power clears the ice in one impact"):
		return false
	var sand_board := patterned({"sand":[88]})
	var sand_wave := pair(sand_board, 1, 2, 4, 1)
	if not verify(sand_wave.combo_target in [78, 87, 89], "Sand delivery picks a reachable frontier, not a remote uncovered slot"):
		return false
	sand_board.apply_round(sand_wave, {})
	if not verify(sand_board.sand.has(sand_wave.combo_target), "The delivered burst covers the promised sand target"):
		return false
	var tray_board := patterned({"obstacle":{"kind":"tray", "cells":[25]}})
	var tray_wave := pair(tray_board, 1, 2, 4, 1)
	return verify(tray_wave.combo_target in [35,45,55,65,75,85] and not tray_wave.removed.has(25),
			"Tray support is useful to target, but the tray itself is not a blast victim")

func deterministic_targets() -> bool:
	var board := patterned({})
	board.specials[0] = 1
	board.specials[1] = 4
	var targets: Dictionary = {}
	for seed_value in [105, 227, 341, 401, 599, 670, 786, 808, 939, 1002, 1150, 1460]:
		board.rng.seed = seed_value
		var before := board.snapshot()
		board.swap_cells(0, 1)
		var wave := board.plan([0,1], [1,0], {"3":3})
		var again := board.plan([0,1], [1,0], {"3":3})
		board.swap_cells(0, 1)
		var hit: int = wave.combo_target
		if not verify(wave == again and before == board.snapshot() and hit > 1 and board.cells[hit] == 3,
				"The same preflight picks the same active candy, undo restores everything, and RNG is not advanced"):
			return false
		targets[hit] = true
	if not verify(targets.size() >= 4, "Different committed board seeds do not funnel every flight to one cell"):
		return false
	var no_goal := pair(patterned({}), 0, 1, 1, 4, {"3":0})
	if not verify(no_goal.combo_target > 1 and no_goal.combo_cells.has(no_goal.combo_target), "With no goals, use a playable fallback away from the sources"):
		return false
	var holes: Array[int] = []
	for i in range(2, Board.COUNT):
		holes.append(i)
	var last := pair(patterned({"holes":holes}), 0, 1, 1, 4)
	return verify(last.combo_target == 1 and last.combo_cells.size() == 2, "If no other target exists, the live destination is the fallback")

func immunity_and_chains() -> bool:
	var board := patterned({"holes":[35], "bricks":[34,46], "obstacle":{"kind":"tray", "cells":[55]}})
	var masked := pair(board, 44, 45, 1, 2)
	if not verify(not masked.combo_cells.has(35) and not masked.combo_cells.has(55)
			and not masked.hits.has(34) and masked.hits.has(46) and masked.removed.has(46),
			"Direct footprint excludes holes and trays; only in-footprint crates are shattered"):
		return false
	var key_board := patterned({"obstacle":{"kind":"lock", "cells":[78], "keys":[35]}})
	var unlocked := pair(key_board, 1, 2, 4, 3)
	if not verify(unlocked.combo_target == 35 and unlocked.hits.has(35) and unlocked.hits.has(78)
			and not unlocked.combo_cells.has(78), "Target the live key rather than the immune lock; normal key mechanics still run"):
		return false
	var chain_board := patterned({})
	chain_board.specials[75] = 3
	var chained := pair(chain_board, 44, 45, 1, 2)
	if not verify(chained.removed.has(84) and not chained.combo_cells.has(84) and chained.combo_cells == cross_at(45, 0),
			"An unrelated booster inside the footprint still chains beyond the direct effect"):
		return false
	var color_pair := pair(patterned({}), 44, 45, 5, 5)
	return verify(color_pair.combo_kind.is_empty() and color_pair.combo_target == -1 and color_pair.combo_cells.is_empty()
			and color_pair.removed.size() == Board.COUNT, "Unrelated color bomb pairing keeps its old mechanics and has no new named effect")

func patterned(level: Dictionary) -> Board:
	var board := Board.new()
	board.rng.seed = 90321
	board.create(level)
	for row in Board.ROWS:
		for col in Board.COLS:
			var i := row * Board.COLS + col
			if board.cells[i] >= 0:
				board.cells[i] = (col + row * 2) % Board.TYPES
	board.specials.fill(0)
	return board

func pair(board: Board, a: int, b: int, kind_a: int, kind_b: int, goals: Dictionary = {}) -> Dictionary:
	board.specials[a] = kind_a
	board.specials[b] = kind_b
	board.swap_cells(a, b)
	return board.plan([a, b], [b, a], goals)

func cross_at(center: int, radius: int) -> Dictionary:
	var cells: Dictionary = {}
	@warning_ignore("integer_division")
	var row: int = center / Board.COLS
	var col: int = center % Board.COLS
	for y in range(maxi(0, row - radius), mini(Board.ROWS - 1, row + radius) + 1):
		for x in Board.COLS:
			cells[y * Board.COLS + x] = true
	for x in range(maxi(0, col - radius), mini(Board.COLS - 1, col + radius) + 1):
		for y in Board.ROWS:
			cells[y * Board.COLS + x] = true
	return cells

func square_at(center: int) -> Dictionary:
	var cells: Dictionary = {}
	@warning_ignore("integer_division")
	var row: int = center / Board.COLS
	var col: int = center % Board.COLS
	for y in range(maxi(0, row - 1), mini(Board.ROWS - 1, row + 1) + 1):
		for x in range(maxi(0, col - 1), mini(Board.COLS - 1, col + 1) + 1):
			cells[y * Board.COLS + x] = true
	return cells

func verify(ok: bool, message: String) -> bool:
	if not ok:
		push_error(message)
	return ok
