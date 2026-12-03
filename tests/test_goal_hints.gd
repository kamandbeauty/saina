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

func expanded(index: int) -> int:
	@warning_ignore("integer_division")
	return (index / 7) * Board.COLS + index % 7

func _initialize() -> void:
	var board := Board.new()
	var holes: Array[int] = []
	for row in Board.ROWS:
		for col in Board.COLS:
			if row >= 7 or col >= 7:
				holes.append(row * Board.COLS + col)
	board.create({"holes":holes})
	board.cells.fill(-1)
	for i in FIXTURE.size():
		board.cells[expanded(i)] = FIXTURE[i]
	if not require(board.runs().is_empty() and board.hint() == [expanded(11), expanded(12)], "Fixture has the expected first legal move"):
		return
	board.frost[expanded(13)] = 2
	var goals := {"4": 3}
	var before := board.snapshot()
	var move := board.hint_for_goals(goals)
	if not require(move == [expanded(12), expanded(19)], "Hint prioritizes a move that chips hard frost"):
		return
	if not require(board.snapshot() == before and goals == {"4": 3}, "Preview leaves board, RNG, and goals untouched"):
		return
	board.frost[expanded(13)] = 0
	move = board.hint_for_goals(goals)
	if not require(move == [expanded(33), expanded(40)], "Hint seeks the requested candy instead of the first legal move"):
		return
	board.obstacles[expanded(13)] = {"kind": "tile", "hp": 1}
	if not require(board.hint_for_goals({}) == [expanded(12), expanded(19)], "Hint prioritizes the last hit on an obstacle"):
		return
	board.obstacles.clear()
	board.specials[expanded(48)] = 5
	var special_before := board.snapshot()
	move = board.hint_for_goals({"1": 9})
	if not require(move == [expanded(40), expanded(47)] and board.snapshot() == special_before, "Hint sees a chain that activates the color bomb without consuming it"):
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
