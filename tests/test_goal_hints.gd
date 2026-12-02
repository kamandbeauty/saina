# Run with: godot --headless --path . --script res://tests/test_goal_hints.gd
extends SceneTree

const Board = preload("res://board.gd")
const FIXTURE = [
	3, 0, 3, 4, 4, 2, 3,
	0, 2, 2, 3, 0, 1, 0,
	3, 2, 1, 1, 3, 0, 4,
	0, 3, 4, 3, 0, 0, 2,
	3, 3, 2, 0, 3, 4, 1,
	2, 1, 0, 4, 4, 2, 1,
	2, 3, 0, 3, 2, 1, 2,
]

func _initialize() -> void:
	var board := Board.new()
	board.create({})
	board.cells.assign(FIXTURE)
	if not require(board.runs().is_empty() and board.hint() == [11, 12], "Fixture has the expected first legal move"):
		return
	board.frost[13] = 2
	var goals := {"4": 3}
	var before := board.snapshot()
	var move := board.hint_for_goals(goals)
	if not require(move == [12, 19], "Hint prioritizes a move that chips hard frost"):
		return
	if not require(board.snapshot() == before and goals == {"4": 3}, "Preview leaves board, RNG, and goals untouched"):
		return
	board.frost[13] = 0
	move = board.hint_for_goals(goals)
	if not require(move == [33, 40], "Hint seeks the requested candy instead of the first legal move"):
		return
	board.obstacles[13] = {"kind": "tile", "hp": 1}
	if not require(board.hint_for_goals({}) == [12, 19], "Hint prioritizes the last hit on an obstacle"):
		return
	board.obstacles.clear()
	board.specials[48] = 5
	var special_before := board.snapshot()
	move = board.hint_for_goals({"1": 9})
	if not require(move == [40, 47] and board.snapshot() == special_before, "Hint sees a chain that activates the color bomb without consuming it"):
		return
	board.cells.fill(-1)
	board.specials.fill(0)
	if not require(board.hint_for_goals({}).is_empty(), "No legal move returns no hint"):
		return
	print("Goal hint tests passed (7 checks).")
	quit(0)

func require(condition: bool, description: String) -> bool:
	if condition:
		return true
	push_error(description)
	quit(1)
	return false
