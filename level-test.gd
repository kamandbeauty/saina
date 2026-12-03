extends SceneTree
# Deterministic greedy player uses the production board rules, without UI.
const Board = preload("res://board.gd")
const WideGrid = preload("res://wide-grid.gd")

func _initialize() -> void:
	call_deferred("run")

func value(board: Board, step: Dictionary, goals: Dictionary) -> float:
	var result: float = float(step.removed.size()) * .15 + step.creations.size()*4.0 + step.hits.size()*18.0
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
		if board.cells[a] < 0:
			continue
		for b: int in [a+1 if a%Board.COLS < Board.COLS-1 else -1, a+Board.COLS]:
			if b < 0 or b >= Board.COUNT or board.cells[b] < 0:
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

func resolve(board: Board, step: Dictionary, goals: Dictionary) -> void:
	var rounds := 0
	while board.has_effect(step) and rounds < Board.MAX_CASCADE:
		board.apply_round(step,goals)
		board.collapse(step.removed)
		step = board.plan([],[],goals)
		rounds += 1
	if board.has_effect(step) or board.hint().is_empty():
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
		resolve(board,board.plan(forced,[move[1],move[0]],goals),goals)
	return board.won(goals)

func run() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://puzzle-levels.json"))
	var unsolved: Array = []
	var total := 0
	var count := 0
	var obstacles_only := "--obstacles-only" in OS.get_cmdline_user_args()
	for index in data.levels.size():
		if obstacles_only and not data.levels[index].has("obstacle"):
			continue
		count += 1
		var wins := 0
		for attempt in 8:
			if play(WideGrid.expand_level(data.levels[index]), (index+1)*1000+attempt):
				wins += 1
		total += wins
		print("Level %02d: %d/8 wins" % [index+1,wins])
		if wins == 0:
			unsolved.append(index+1)
	print("Total: %d/%d wins. Unsolved: %s" % [total,count*8,str(unsolved)])
	quit(0 if unsolved.is_empty() else 1)
