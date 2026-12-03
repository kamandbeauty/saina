extends SceneTree

const Board = preload("res://board.gd")
const IntroCampaign = preload("res://intro-campaign.gd")
var failed := false

func _initialize() -> void:
	call_deferred("_run")

func require(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		push_error(message)

func _safe_miss(game, level: Dictionary) -> Array[int]:
	var snapshot: Dictionary = game.board.snapshot()
	for a in Board.COUNT:
		if game.board.cells[a] < 0:
			continue
		for b: int in [a + 1, a + Board.COLS]:
			if not Board.adjacent(a, b) or game.board.cells[b] < 0:
				continue
			var sim := Board.new()
			if not sim.restore(snapshot, level):
				return []
			sim.swap_cells(a, b)
			var forced: Array = []
			for i in [a, b]:
				if sim.specials[i] > 0:
					forced.append(i)
			var goals: Dictionary = game.goals.duplicate()
			var step := sim.plan(forced, [b, a], goals)
			if not sim.has_effect(step):
				continue
			var cleared := false
			var round := 0
			while sim.has_effect(step) and round < Board.MAX_CASCADE:
				for i in step.hits:
					if sim.obstacles.get(i, {}).get("kind", "") == "honey":
						cleared = true
				sim.apply_round(step, goals)
				sim.collapse(step.removed)
				step = sim.plan([], [], goals)
				round += 1
			if not cleared:
				return [a,b]
	return []

func _run() -> void:
	if not "--saina-test" in OS.get_cmdline_user_args():
		quit(1)
		return
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	var combo_stages := 0
	for stage in 20:
		var data: Dictionary = game.level_data(stage)
		require(not IntroCampaign.chapter_title(data).is_empty() and not str(data.get("intro","")).is_empty(), "Each redesigned stage has a chapter and Persian coaching")
		if data.get("starter_powers", {}).size() >= 2:
			combo_stages += 1
	require(combo_stages >= 5 and game.level_data(20).get("layout_revision", 0) == 0, "Combo practice is spaced through twenty stages only")
	game.progress.level = 7
	game.progress.coins = 520
	game.progress.stars[2] = 3
	game.board.rng.seed = 4201
	game.start_level(7, 0, false)
	var level: Dictionary = game.level_data(7)
	var before_count: int = game.board.obstacle_count("honey")
	require(before_count > 0 and game.honey_layers.size() == Board.COUNT, "Honey is shown on the actual first honey stage")
	var old_moves: int = game.moves
	var suggested := _safe_miss(game, level)
	if suggested.size() != 2:
		require(false, "Find a genuine move that misses all honey")
		quit(1)
		return
	await game.exchange(suggested[0], suggested[1])
	require(game.moves == old_moves - 1 and game.board.obstacle_count("honey") == before_count + 1, "A real normal move that misses honey spreads exactly one cell")
	var snapshot: Dictionary = game.board.snapshot()
	require(snapshot == game.checkpoint.board, "Spread is saved with the board")
	var next_moves: int = game.moves
	game.go_home()
	game.start_level(7, 0, true)
	require(game.board.snapshot() == snapshot and game.moves == next_moves, "Honey, powers and move count survive resume")
	var honey_cell := -1
	for key in game.board.obstacles:
		if game.board.obstacles[key].kind == "honey":
			honey_cell = int(key)
			break
	require(honey_cell >= 0 and game.honey_layers[honey_cell].visible, "Restored honey is visibly drawn")
	game.toggle_hammer()
	await game.choose(honey_cell)
	require(game.moves == next_moves and game.board.obstacle_count("honey") < before_count + 1, "Hammer can clear honey, never spreads it nor consumes a move")
	# Older active checkpoints cannot be resumed on changed maps; keep meta-progress.
	game.checkpoint.erase("layout_revision")
	game.checkpoint.score = 1234
	game.start_level(7, 0, true)
	require(game.moves == int(level.moves) and game.score == 0, "Different map revision restarts only the current stage")
	require(int(game.progress.level) == 7 and int(game.progress.coins) == 520 and game.progress.stars[2] == 3, "Updating retains unlocks, stars and coins")
	if not failed:
		print("INTRO CAMPAIGN PASS: 20 authored levels, three chapters, real honey turn, continuation, hammer, and old save safely upgraded")
	quit(1 if failed else 0)
