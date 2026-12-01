extends SceneTree
const Board = preload("res://board.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, description: String) -> void:
	if not condition:
		failures += 1
		printerr("FAIL: ", description)

func run() -> void:
	var board := Board.new()
	board.create({})
	board.cells.fill(-1)
	for i in [0,1,2,3,4]:
		board.cells[i] = 2
	check(board.plan().creation.kind == 5, "five in a line creates color bomb")
	board.cells.fill(-1)
	board.specials.fill(0)
	board.cells[0] = 0
	board.cells[1] = 2
	board.cells[10] = 2
	board.cells[18] = 3
	board.specials[0] = 5
	var plan := board.plan([0],[0,1])
	check(plan.removed.has(10) and not plan.removed.has(18), "color bomb removes exchanged color")
	board.specials[1] = 5
	plan = board.plan([0,1],[0,1])
	check(plan.removed.has(18), "two color bombs clear board")
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.start_level(0)
	var initial: int = game.moves
	game.select_tool("row")
	await game.choose(0)
	check(game.tools_left.row == 0 and game.moves == initial, "row tool free and used once")
	game.select_tool("column")
	await game.choose(1)
	check(game.tools_left.column == 0 and game.moves == initial, "column tool free and used once")
	# Swap arbitrary nonadjacent cells (choose only live candy).
	var live: Array[int] = []
	for i in Board.COUNT:
		if game.board.cells[i] >= 0:
			live.append(i)
	game.select_tool("swap")
	await game.choose(live.front())
	await game.choose(live.back())
	check(game.tools_left.swap == 0 and game.moves == initial, "free swap consumes tool not move")
	var checkpoint: Dictionary = game.checkpoint.duplicate(true)
	game.go_home()
	game.start_level(0)
	check(game.checkpoint == checkpoint, "new tools persist in checkpoint")
	game.goals = {"0":999}
	game.done = true
	game.moves = 0
	game.progress.coins = 200
	game.show_out_of_moves()
	game.buy_extra_moves()
	check(game.moves == 5 and game.extra_used and game.progress.coins == 100, "buy five moves once")
	game.done = true
	game.moves = 0
	game.buy_extra_moves()
	check(game.moves == 0 and game.progress.coins == 100, "cannot buy twice")
	game.start_level(0,0,false)
	game._process(7.1)
	check(not game.hints.is_empty(), "automatic hint")
	game.goals.clear()
	game.board.bricks.clear()
	game.board.frost.fill(0)
	game.moves = 8
	game.progress.level = 0
	game.progress.coins = 0
	game.complete_stage()
	check(game.progress.coins == 76 and game.progress.stars[0] == 3, "three stars and unused move bonus")
	game.progress.level = 149
	game.go_home()
	game.level_map()
	check(is_instance_valid(game.overlay), "final stage page exists")
	var found := false
	for child in game.overlay.get_children():
		for node in child.get_children():
			if node is Button and node.text == "۱۵۰":
				found = not node.disabled
	check(found, "level 150 unlocked and visible")
	game.rapid = false
	game.enter_stage(8)
	check(game.loading and is_instance_valid(game.overlay), "animated transition blocks input")
	game.handle_back()
	check(game.loading and is_instance_valid(game.overlay), "back does not interrupt stage setup")
	await create_timer(.48).timeout
	check(not game.loading and game.active_level == 8 and game.screen == "board", "transition opens selected level")
	check(game.backdrop.texture == game.texture_asset("pistachio-orchard.webp"), "new orchard backdrop")
	game.rapid = true
	game.start_level(19)
	check(game.backdrop.texture == game.texture_asset("pistachio-orchard.webp"), "orchard persists on later levels")
	print("GAMEPLAY TEST ", "PASS" if failures == 0 else "FAIL", ": ", failures, " failures")
	quit(0 if failures == 0 else 1)
