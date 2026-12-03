extends SceneTree

const Board = preload("res://board.gd")
const EndlessStages = preload("res://endless-stages.gd")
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
	var board := Board.new()
	board.rng.seed = 6041
	var ratings := {}
	for index: int in range(150, 265):
		var data: Dictionary = game.level_data(index)
		require(data == game.level_data(index), "Generated layout is identical on refresh")
		ratings[data.difficulty] = true
		board.create(data)
		require(board.cells.size() == 90 and not board.hint().is_empty() and board.runs().is_empty(), "Endless stage %d opens with playable legal moves" % index)
		for endpoint: int in board.hint():
			require(board.swappable(endpoint), "Hints skip frozen cells")
	require(ratings.has("easy") and ratings.has("hard") and game.level_data(20000).title.ends_with(game.fa(20001)), "Easy and hard stages alternate without a stage cap")
	game.progress.level = 150
	game.start_level(150, [], false)
	game.complete_stage()
	require(game.progress.level == 151, "After the old catalog, winning still unlocks the following numbered stage")
	game.go_home()
	var keep: Dictionary = game.checkpoint.duplicate(true)
	await game.enter_stage(150, [], false)
	await game.enter_stage(152, [], false)
	require(game.screen == "home" and game.checkpoint == keep, "Old and locked future levels cannot be launched")
	game.progress.level = 3
	game.start_level(3, [], false)
	var ice := -1
	var neighbor := -1
	for i in Board.COUNT:
		if game.board.frost[i] <= 0 or game.board.cells[i] < 0:
			continue
		for other: int in [i - 1, i + 1, i - Board.COLS, i + Board.COLS]:
			if Board.adjacent(i, other) and game.board.swappable(other):
				ice = i
				neighbor = other
				break
		if ice >= 0:
			break
	require(ice >= 0 and neighbor >= 0 and game.frosts[ice].visible, "A frozen lock is visible on the real stage")
	var old: Dictionary = game.board.snapshot()
	var moves: int = game.moves
	await game.exchange(ice, neighbor)
	require(game.board.snapshot() == old and game.moves == moves, "A real swipe can't move a frozen endpoint")
	game.toggle_free_swap()
	await game.exchange(neighbor, ice)
	require(game.board.snapshot() == old and game.tools_left.swap == 1, "The hand does not take inventory for a locked swap")
	game.toggle_hammer()
	await game.choose(ice)
	require(game.board.frost[ice] < old.frost[ice] and game.moves == moves, "Hammer can break a layer without an invalid swipe")
	game.progress.level = EndlessStages.SAND_LESSON
	game.start_level(EndlessStages.SAND_LESSON, [], false)
	var before: int = game.board.sand_count()
	require(before == 4 and game.board.sand_goal() == 30, "The authentic tutorial starts four black corners on a compact board")
	var next := -1
	for seed in game.board.sand:
		require(game.sand_layers[seed].visible, "Black sand is shown beneath each seeded candy")
		for neighbor_cell: int in [int(seed) + 1, int(seed) - 1, int(seed) - Board.COLS, int(seed) + Board.COLS]:
			if Board.adjacent(seed, neighbor_cell) and game.board.swappable(neighbor_cell) and not game.board.sand.has(neighbor_cell):
				next = neighbor_cell
				break
		if next >= 0:
			break
	game.toggle_hammer()
	await game.choose(next)
	require(game.board.sand_count() > before and game.sand_layers[next].visible, "Clearing a cell connected to the dark corner spreads the visible sand")
	var snapshot: Dictionary = game.board.snapshot()
	game.go_home()
	game.start_level(EndlessStages.SAND_LESSON, [], true)
	require(game.board.snapshot() == snapshot and game.sand_layers[next].visible, "Sand propagation survives the live resume path")
	if not failed:
		print("ENDLESS PROGRESSION PASS: 115 new playable boards, stable variations, forward-only, real ice lock/hammer and sand spread/save")
	quit(1 if failed else 0)
