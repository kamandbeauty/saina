# godot --headless --path . --script res://tests/test_frost_and_sand_board.gd
extends SceneTree

const Board = preload("res://board.gd")

func _initialize() -> void:
	if not (frost_blocks_only_swaps() and frost_fallback_is_legal() and sand_spreads_only_through_removed_cells()
			and sand_hint_supports_goal() and sand_checkpoint_and_win()):
		quit(1)
		return
	print("FROST AND SAND BOARD PASS: thawing, valid hints/fallback, connected removed batches, sand checkpoint validation and full-cover win")
	quit(0)

func frost_blocks_only_swaps() -> bool:
	var board := patterned({"ice":[22], "hard":1})
	board.cells[22] = 4
	board.cells[23] = 4
	board.cells[24] = 0
	board.cells[34] = 4
	if not verify(not board.swappable(22) and board.swappable(24) and board.swappable(34)
			and not board.swappable(-1) and not board.swappable(Board.COUNT), "Hard ice prevents direct endpoints, not surrounding swaps"):
		return false
	board.specials[22] = 3
	var first := board.hint()
	var ranked := board.hint_for_goals({})
	if not verify(legal_hint(board, first) and legal_hint(board, ranked) and not first.has(22) and not ranked.has(22),
			"Both hint paths exclude even an ice-covered power as a swap endpoint"):
		return false
	board.specials[22] = 0
	board.swap_cells(24, 34)
	var matched := board.plan([], [34, 24])
	if not verify(matched.removed.has(22), "A match formed by two thawed endpoints also hits ice on its line"):
		return false
	board.apply_round(matched, {})
	board.collapse(matched.removed)
	if not verify(board.frost[22] == 1 and not board.swappable(22), "The first strike does not unlock two-layer ice"):
		return false
	board.shuffle()
	var hammered := board.plan([22])
	board.apply_round(hammered, {})
	board.collapse(hammered.removed)
	if not verify(board.frost[22] == 0 and board.swappable(22), "A hammer can finish the ice and enable the same board slot"):
		return false

	board = patterned({"ice":[45], "hard":1})
	for i: int in [43, 44, 45, 46]:
		board.cells[i] = 1
	var converted := board.plan([], [45])
	board.apply_round(converted, {})
	return verify(not converted.removed.has(45) and board.specials[45] == 1 and board.frost[45] == 1,
			"A newly created power stays on the cell and the converted match still hits its ice exactly once")

func frost_fallback_is_legal() -> bool:
	var board := Board.new()
	board.rng.seed = 30613
	var holes: Array[int] = []
	for i in Board.COUNT:
		if i not in [44, 45, 46]:
			holes.append(i)
	board.create({"holes":holes, "ice":[44]})
	var hint := board.hint()
	if not verify(hint == [45, 46] and board.frost[44] == 1 and board.specials[45] > 0,
			"When no natural match is possible, reshuffle plants a usable power on the only thawed pair"):
		return false
	board.swap_cells(45, 46)
	var rescued := board.plan([46], [46, 45])
	if not verify(rescued.thawed.has(44) and not rescued.removed.has(44), "The rescue move is actually playable and can break nearby ice"):
		return false
	holes.clear()
	for i in Board.COUNT:
		if i not in [0, 9, 10]:
			holes.append(i)
	board.create({"holes":holes, "ice":[0]})
	return verify(board.hint().is_empty() and board.hint_for_goals({}).is_empty()
			and board.specials[9] == 0 and board.specials[10] == 0,
			"A mathematically isolated board reports no move instead of forging an adjacent pair")

func sand_spreads_only_through_removed_cells() -> bool:
	var board := patterned({"holes":[8], "sand":[89,9,9,8,90,-1,9.25]})
	if not verify(board.sand_goal() == 89 and board.sand_count() == 2 and board.sand.has(9) and board.sand.has(89)
			and not board.sand.has(8) and not board.won({}), "Only valid non-hole authored seeds count; whole ground is the goal"):
		return false
	var before := board.snapshot()
	var wave := board.plan([10,18,19,29,39,41,69])
	if not verify(board.last_sand_spread.is_empty() and board.snapshot() == before,
			"Planning does not mutate or spread the sand"):
		return false
	board.apply_round(wave, {})
	var delta := board.last_sand_spread.duplicate()
	delta.sort()
	if not verify(delta == [18,19,29,39] and board.sand_count() == 6 and not board.sand.has(10)
			and not board.sand.has(41) and not board.sand.has(69),
			"Same-batch propagation follows turns but cannot wrap an edge, skip a gap, or cross untouched cells"):
		return false
	board.collapse(wave.removed)
	board.shuffle()
	if not verify(board.sand_count() == 6 and board.sand.has(39), "Sand is pinned to each slot through fall and shuffle"):
		return false
	wave = board.plan([49,59,69,79,80])
	board.apply_round(wave, {})
	return verify(board.sand.has(49) and board.sand.has(59) and board.sand.has(69) and board.sand.has(79)
			and not board.sand.has(80), "Existing sand plus this wave multiplies the frontier, still without wrapping rows")

func sand_hint_supports_goal() -> bool:
	var board := patterned({"sand":[21]})
	board.cells[22] = 4
	board.cells[23] = 4
	board.cells[24] = 0
	board.cells[34] = 4
	board.specials[70] = 1 # Tempting, but its distant line would not coat new slots.
	var before := board.snapshot()
	var pair := board.hint_for_goals({})
	if not verify(legal_hint(board, pair) and before == board.snapshot(), "A sand hint is legal and only previews its effects"):
		return false
	board.swap_cells(pair[0], pair[1])
	var forced: Array[int] = []
	for index in pair:
		if board.specials[index] > 0:
			forced.append(index)
	var wave := board.plan(forced, [pair[1], pair[0]])
	board.apply_round(wave, {})
	return verify(not board.last_sand_spread.is_empty(), "A sand hint favors a match that extends coverage over an unrelated power")

func sand_checkpoint_and_win() -> bool:
	var level := {"holes":[8], "sand":[9]}
	var board := patterned(level)
	var wave := board.plan([19,29,39])
	board.apply_round(wave, {})
	board.collapse(wave.removed)
	board.shuffle()
	var file := ConfigFile.new()
	file.set_value("puzzle", "board", board.snapshot())
	var from_save := ConfigFile.new()
	if not verify(from_save.parse(file.encode_to_text()) == OK, "The sand checkpoint uses normal ConfigFile storage"):
		return false
	var saved: Dictionary = from_save.get_value("puzzle", "board")
	var loaded := Board.new()
	if not verify(loaded.restore(saved, level) and loaded.snapshot() == board.snapshot()
			and loaded.last_sand_spread.is_empty(), "Connected sand persists, while transient spread animation is not replayed"):
		return false
	if not verify(not loaded.restore(saved, {"holes":[8], "sand":[19]}) and not loaded.restore(saved, {"holes":[8]}),
			"An old or different objective cannot inherit another level's sand layer"):
		return false
	for index: Variant in [8, 41, Board.COUNT, "9"]:
		var corrupt := saved.duplicate(true)
		corrupt.sand[index] = true
		if not verify(not loaded.restore(corrupt, level), "Reject sand on holes, isolated cells, and invalid index types or bounds"):
			return false
	var corrupt := saved.duplicate(true)
	corrupt.sand.erase(9)
	if not verify(not loaded.restore(corrupt, level), "An origin must remain present in a saved layer"):
		return false
	corrupt = saved.duplicate(true)
	corrupt.sand[19] = 1
	if not verify(not loaded.restore(corrupt, level), "Reject malformed coverage markers"):
		return false

	var holes: Array[int] = []
	for i in Board.COUNT:
		if i not in [0,1,2,10,11,12]:
			holes.append(i)
	board = patterned({"holes":holes, "bricks":[2], "sand":[0]})
	wave = board.plan([1,2,10,11,12])
	board.apply_round(wave, {})
	if not verify(wave.hits.has(2) and not wave.removed.has(2) and not board.sand.has(2) and not board.won({}),
			"A first crate hit does not spread sand until the slot is actually removed"):
		return false
	board.collapse(wave.removed)
	board.shuffle()
	wave = board.plan([2])
	board.apply_round(wave, {})
	board.collapse(wave.removed)
	if not verify(board.sand_count() == board.sand_goal() and board.sand.has(2) and board.won({}),
			"Clearing the last uncovered crate makes full coverage and completes the objective"):
		return false

	board.create({})
	return verify(board.sand_goal() == 0 and board.sand_count() == 0 and not board.snapshot().has("sand"),
			"Normal levels keep the original checkpoint shape and no sand win gate")

func patterned(level: Dictionary) -> Board:
	var board := Board.new()
	board.rng.seed = 29041
	board.create(level)
	for row in Board.ROWS:
		for col in Board.COLS:
			var i := row * Board.COLS + col
			if board.cells[i] >= 0:
				board.cells[i] = (col + row * 2) % Board.TYPES
	board.specials.fill(0)
	return board

func legal_hint(board: Board, pair: Array[int]) -> bool:
	return pair.size() == 2 and Board.adjacent(pair[0], pair[1]) and board.swappable(pair[0]) and board.swappable(pair[1])

func verify(ok: bool, message: String) -> bool:
	if not ok:
		push_error(message)
	return ok
