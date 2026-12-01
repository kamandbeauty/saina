extends SceneTree
const Board = preload("res://board.gd")

var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, note: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ", note)

func hit(board: Board, index: int) -> void:
	var step := board.plan([index])
	board.apply_round(step, {})
	board.collapse(step.removed)
	if not board.runs().is_empty() or board.hint().is_empty():
		board.shuffle()

func run() -> void:
	var board := Board.new()
	for kind in ["crate","tile","jam","rug","chocolate"]:
		var taps: int = {"crate":2,"tile":1,"jam":1,"rug":2,"chocolate":3}[kind]
		var level := {"obstacle":{"kind":kind,"cells":[24],"hp":taps}}
		board.create(level)
		check(board.obstacle_count(kind) == 1, kind+" initialized")
		var struck := 23 if kind in ["crate","jam"] else 24
		for i in taps:
			hit(board, struck)
			check(board.obstacle_count(kind) == (0 if i == taps-1 else 1), kind+" requires correct number of hits")
		check(board.won({}), kind+" fulfills objective")
	var locks := {"obstacle":{"kind":"lock","cells":[24],"keys":[16,18]}}
	board.create(locks)
	hit(board, 24)
	check(board.bricks.has(24), "hammer cannot bypass lock")
	hit(board, 16)
	check(board.bricks.has(24) and board.obstacle_count("key")==1, "one key isn't enough")
	var locked_state := board.snapshot()
	check(board.restore(locked_state,locks), "partial lock state saved and restored")
	hit(board, 18)
	check(not board.bricks.has(24) and board.won({}), "last key opens lock")
	var tray := {"obstacle":{"kind":"tray","cells":[17]}}
	board.create(tray)
	hit(board, 17)
	check(board.trays.has(17), "tray is not destructible")
	hit(board, 24)
	check(board.trays.has(24), "tray falls into cleared slot")
	var tray_state := board.snapshot()
	check(board.restore(tray_state,tray), "falling tray persists")
	for i in [31,38,45]:
		hit(board, i)
	check(board.trays.is_empty() and board.won({}), "tray delivered on bottom row")
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	for i in range(36, 50, 2):
		game.start_level(i)
		check(game.target_strip.get_child_count() >= 3, "obstacle appears in objectives")
		check(not game.board.obstacles.is_empty() or not game.board.trays.is_empty(), "stage has obstacle")
		var state: Dictionary = game.checkpoint.duplicate(true)
		game.go_home()
		game.start_level(i)
		check(game.checkpoint == state, "stage resumes with obstacle state")
	print("OBSTACLE TEST ", "PASS" if failures == 0 else "FAIL", ": ", failures, " failures")
	quit(0 if failures == 0 else 1)
