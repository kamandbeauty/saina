extends SceneTree
# Deterministic greedy player uses the production board rules, without UI.
const Board = preload("res://board.gd")
const IntroCampaign = preload("res://intro-campaign.gd")
const EndlessStages = preload("res://endless-stages.gd")

func _initialize() -> void:
	call_deferred("run")

func value(board: Board, step: Dictionary, goals: Dictionary) -> float:
	var result: float = float(step.removed.size()) * .15 + step.creations.size()*4.0 + step.hits.size()*18.0
	if board.sand_goal() > 0:
		result += board._sand_extensions(step.removed).size() * 32.0
	for i: int in step.hits:
		if board.obstacles.get(i, {}).get("kind", "") == "honey":
			result += 17.0
	for i: int in step.removed:
		if board.bricks.has(i):
			result += 9.0
		if board.frost[i] > 0:
			result += 10.0
		if goals.get(str(board.cells[i]), 0) > 0:
			result += 2.0
		for tray: int in board.trays:
			if i % Board.COLS == tray % Board.COLS and i > tray:
				result += 17.0
	return result

func best_move(board: Board, goals: Dictionary) -> Array:
	var best := -1.0
	var choice: Array = []
	for a in Board.COUNT:
		if not board.swappable(a):
			continue
		for b: int in [a+1 if a%Board.COLS < Board.COLS-1 else -1, a+Board.COLS]:
			if not board.swappable(b):
				continue
			if board.cells[a] == board.cells[b] and board.specials[a] == 0 and board.specials[b] == 0:
				continue
			board.swap_cells(a,b)
			var forced: Array = []
			for i in [a,b]:
				if board.specials[i] > 0:
					forced.append(i)
			var step := board.plan(forced,[b,a],goals)
			if board.has_effect(step):
				var rating := value(board,step,goals)
				if rating > best:
					best = rating
					choice = [a,b]
			board.swap_cells(a,b)
	return choice

func resolve(board: Board, step: Dictionary, goals: Dictionary, spread: bool = false) -> void:
	var rounds := 0
	var honey_cleared := false
	while board.has_effect(step) and rounds < Board.MAX_CASCADE:
		for i: int in step.hits:
			honey_cleared = honey_cleared or board.obstacles.get(i, {}).get("kind", "") == "honey"
		board.apply_round(step,goals)
		board.collapse(step.removed)
		step = board.plan([],[],goals)
		rounds += 1
	if board.has_effect(step):
		board.shuffle()
	if spread and rounds > 0 and not honey_cleared:
		board.spread_honey()
	if board.hint().is_empty():
		board.shuffle()

func play(level: Dictionary, seed_value: int) -> bool:
	var board := Board.new()
	board.rng.seed = seed_value
	board.create(level)
	var goals: Dictionary = level.goals.duplicate()
	for key in goals:
		goals[key] = int(goals[key])
	for turn in int(level.moves):
		if board.won(goals):
			return true
		if turn == int(level.moves)-1:
			# One free hammer is available per level, use it for the most valuable cell.
			var best := -1.0
			var target := -1
			for i in Board.COUNT:
				if board.cells[i] == -1:
					continue
				var rating := value(board,board.plan([i],[],goals),goals)
				if rating > best:
					best = rating
					target = i
			if target >= 0:
				resolve(board,board.plan([target],[],goals),goals)
			if board.won(goals):
				return true
		var move := best_move(board,goals)
		if move.is_empty():
			board.shuffle()
			move = best_move(board,goals)
			if move.is_empty():
				return false
		board.swap_cells(move[0],move[1])
		var forced: Array = []
		for i in move:
			if board.specials[i] > 0:
				forced.append(i)
		resolve(board,board.plan(forced,[move[1],move[0]],goals),goals,turn + 1 < int(level.moves))
	return board.won(goals)

func run() -> void:
	var authored: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://puzzle-levels.json"))
	var intro: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://puzzle-intro-v9.json"))
	var levels := IntroCampaign.assemble(authored.levels, intro.levels)
	levels[EndlessStages.SAND_LESSON] = EndlessStages.sand_lesson()
	for i in range(20, levels.size()):
		levels[i] = EndlessStages.with_variation(levels[i], i)
	var unsolved: Array = []
	var total := 0
	var count := 0
	var args := OS.get_cmdline_user_args()
	var obstacles_only := "--obstacles-only" in args
	var start := 1
	var end := IntroCampaign.INTRO_COUNT if "--intro-only" in args else levels.size()
	var attempts := 8
	for arg in args:
		if arg.begins_with("--from="):
			start = maxi(1, int(arg.get_slice("=", 1)))
		elif arg.begins_with("--to="):
			end = maxi(1, int(arg.get_slice("=", 1)))
		elif arg.begins_with("--attempts="):
			attempts = clampi(int(arg.get_slice("=", 1)), 1, 50)
	for index in range(start - 1, end):
		var stage: Dictionary = levels[index] if index < levels.size() else EndlessStages.generated(levels, index)
		if obstacles_only and not stage.has("obstacle"):
			continue
		count += 1
		var wins := 0
		for attempt in attempts:
			if play(stage, (index+1)*1000+attempt):
				wins += 1
		total += wins
		print("Level %02d: %d/%d wins" % [index+1,wins,attempts])
		if wins == 0:
			unsolved.append(index+1)
	print("Total: %d/%d wins. Unsolved: %s" % [total,count*attempts,str(unsolved)])
	quit(0 if unsolved.is_empty() else 1)
