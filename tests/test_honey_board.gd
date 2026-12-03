# godot --headless --path . --script res://tests/test_honey_board.gd
extends SceneTree

const Board = preload("res://board.gd")
const Obstacles = preload("res://obstacles.gd")

func _initialize() -> void:
	if not (overlay_and_matches() and spread_rules() and restore_rules() and authored_starters()):
		quit(1)
		return
	print("HONEY BOARD PASS: nonblocking anchored overlay, own-cell matches and powers, deterministic one-cell spreading, cap, checkpoint integrity and starters")
	quit(0)

func overlay_and_matches() -> bool:
	var board := patterned({"obstacle":{"kind":"honey", "cells":[45], "hp":1}})
	if not verify(board.cells[45] >= 0 and not board.bricks.has(45) and not board.blocked.has(45)
			and not board.won({}) and Obstacles.art("honey") == "obstacle-honey.svg" and Obstacles.NAMES.honey == "عسل",
			"Honey is a playable overlay, a required target, and has localized assets"):
		return false
	var candy_above: int = board.cells[35]
	board.collapse({55:true})
	if not verify(board.cells[45] == candy_above and board.obstacles[45].kind == "honey",
			"Candy falls through and honey stays pinned to its own slot"):
		return false
	board = patterned({"obstacle":{"kind":"honey", "cells":[45], "hp":1}})
	for index: int in [34, 35, 36]:
		board.cells[index] = 3
	var above := board.plan()
	if not verify(above.removed.size() >= 3 and not above.hits.has(45), "Matching next to honey does not clear it"):
		return false
	board = patterned({"obstacle":{"kind":"honey", "cells":[45], "hp":1}})
	for index: int in [43, 44, 45, 46]:
		board.cells[index] = 1
	var converted := board.plan([], [45])
	if not verify(converted.hits.has(45) and not converted.removed.has(45)
			and converted.creations[0].index == 45, "Four-match conversion still hits honey underneath the new power"):
		return false
	board.apply_round(converted, {})
	if not verify(board.specials[45] == 1 and not board.obstacles.has(45) and board.won({})
			and board.spread_honey() == -1, "The last honey clears even on conversion and cannot respawn"):
		return false
	board = patterned({"obstacle":{"kind":"honey", "cells":[42, 48], "hp":1}})
	board.specials[44] = 1
	var beam := board.plan([44])
	if not verify(beam.hits.has(42) and beam.hits.has(48), "A power hits each honey directly under its lane"):
		return false
	board.apply_round(beam, {})
	board.collapse(beam.removed)
	return verify(board.obstacle_count("honey") == 0 and board.won({}), "Cleared honey does not return on a real fall")

func spread_rules() -> bool:
	var blocked_edges := patterned({"holes":[8], "bricks":[19], "obstacle":{"kind":"honey", "cells":[9]}})
	var seed_before: int = blocked_edges.rng.state
	if not verify(blocked_edges.spread_honey() == -1 and blocked_edges.rng.state == seed_before,
			"Cannot wrap past an edge or spread through a hole or crate"):
		return false
	var boxed := patterned({"holes":[45], "bricks":[54], "obstacle":{"kind":"honey", "cells":[44]}})
	boxed.obstacles[34] = {"kind":"tile", "hp":1}
	boxed.trays[43] = true
	boxed.cells[43] = Board.TRAY
	if not verify(boxed.spread_honey() == -1, "Cannot overwrite other obstacles or trays"):
		return false
	var a := patterned({"obstacle":{"kind":"honey", "cells":[44]}})
	var b := patterned({"obstacle":{"kind":"honey", "cells":[44]}})
	var seen: Array[int] = [44]
	var original_candies: Array[int] = a.cells.duplicate()
	for i in Board.MAX_HONEY_GROWTH:
		var grown := a.spread_honey()
		if not verify(grown >= 0 and grown == b.spread_honey() and not seen.has(grown) and a.cells == original_candies
				and a.obstacle_count("honey") == 2 + i
				and seen.any(func(cell: int): return Board.adjacent(cell, grown)),
				"Each call grows one adjacent slot, reproducibly with the same RNG seed and no candy change"):
			return false
		seen.append(grown)
	seed_before = a.rng.state
	return verify(a.spread_honey() == -1 and a.rng.state == seed_before and a.obstacle_count("honey") == 5,
			"One seed can grow at most to five live cells")

func restore_rules() -> bool:
	var level := {"holes":[4, 14, 24, 34, 44, 54, 64, 74, 84], "obstacle":{"kind":"honey", "cells":[3]}}
	var board := patterned(level)
	var grown := board.spread_honey()
	var config := ConfigFile.new()
	config.set_value("puzzle", "board", board.snapshot())
	var cold := ConfigFile.new()
	if not verify(grown >= 0 and cold.parse(config.encode_to_text()) == OK, "A seeded spread survives ConfigFile serialization"):
		return false
	var snapshot: Dictionary = cold.get_value("puzzle", "board")
	var loaded := Board.new()
	if not verify(loaded.restore(snapshot, level) and loaded.snapshot() == board.snapshot()
			and loaded.spread_honey() == board.spread_honey(), "Dynamic honey and its RNG resume exactly"):
		return false
	var incompatible := level.duplicate(true)
	incompatible.obstacle.cells = [2]
	if not verify(not loaded.restore(snapshot, incompatible), "Reject a similar layout with different authored honey origins"):
		return false
	for key in [-1, Board.COUNT, 4, 5, "3"]:
		var corrupt := snapshot.duplicate(true)
		corrupt.obstacles[key] = {"kind":"honey", "hp":1}
		if not verify(not loaded.restore(corrupt, level), "Reject honey outside the grid, on a hole, across an immutable wall, or with a non-int key"):
			return false
	for hp in [-1, 0, 2, "1", false]:
		var corrupt := snapshot.duplicate(true)
		corrupt.obstacles[grown].hp = hp
		if not verify(not loaded.restore(corrupt, level), "Reject malformed or non-single-layer honey health"):
			return false
	var corrupt := snapshot.duplicate(true)
	for key: int in [0, 1, 2, 3, 10, 11, 12, 13]:
		corrupt.obstacles[key] = {"kind":"honey", "hp":1}
	if not verify(not loaded.restore(corrupt, level), "Reject a snapshot above the spread cap"):
		return false

	var old_crate := {"holes":[34, 43, 54], "bricks":[45], "obstacle":{"kind":"honey", "cells":[44]}}
	board = patterned(old_crate)
	for _hit in 2:
		var step := board.plan([45])
		board.apply_round(step, {})
		board.collapse(step.removed)
		board.shuffle()
	if not verify(board.spread_honey() == 45 and loaded.restore(board.snapshot(), old_crate),
			"A freed crate slot may become honey and survive reload"):
		return false
	var clear := board.plan([44,45])
	board.apply_round(clear, {})
	board.collapse(clear.removed)
	board.shuffle()
	if not verify(loaded.restore(board.snapshot(), old_crate) and loaded.spread_honey() == -1,
			"Reloading an extinct honey layout never revives it"):
		return false
	var legacy := patterned({})
	return verify(not legacy.snapshot().has("honey_seeds") and loaded.restore(legacy.snapshot(), {}),
			"Non-honey checkpoints retain their original format")

func authored_starters() -> bool:
	var board := Board.new()
	board.rng.seed = 4182
	board.create({"holes":[31], "starter_powers":{"31":3, "32":2.0, "33":6, "34":2.3, "x":4, "-1":5, "90":1}})
	if not verify(board.specials[31] == 0 and board.specials[32] == 2 and board.specials[33] == 0
			and board.specials[34] == 0 and board.specials[0] == 0 and board.runs().is_empty(),
			"Valid playable starter powers are planted once after the clean board is generated"):
		return false
	board.specials[32] = 0
	board.shuffle()
	return verify(board.specials[32] == 0, "Reshuffling does not re-grant consumed starter powers")

func patterned(level: Dictionary) -> Board:
	var board := Board.new()
	board.rng.seed = 120148
	board.create(level)
	for row in Board.ROWS:
		for col in Board.COLS:
			var i := row * Board.COLS + col
			if board.cells[i] >= 0:
				board.cells[i] = (col + row * 2) % Board.TYPES
	board.specials.fill(0)
	# Playable fixtures are made legal even if the pure pattern has no swap.
	var legal_power := 5 if board.cells[5] >= 0 else 0
	board.specials[legal_power] = 1
	return board

func verify(ok: bool, message: String) -> bool:
	if not ok:
		push_error(message)
	return ok
