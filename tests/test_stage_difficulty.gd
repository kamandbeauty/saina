# godot --headless --path . --script res://tests/test_stage_difficulty.gd -- --saina-test
extends SceneTree

const Board = preload("res://board.gd")
const Endless = preload("res://endless-stages.gd")

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	if not "--saina-test" in OS.get_cmdline_user_args():
		fail("Pass -- --saina-test to isolate saves.")
		return
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	var previous := ""
	var distinct_bags: Dictionary = {}
	var bag: Array[String] = []
	for i in range(500):
		var stage: Dictionary = game.level_data(i)
		var rating := str(stage.difficulty)
		if not check(Endless.DIFFICULTIES.has(rating) and rating != previous and stage == game.level_data(i),
				"Real stage definitions vary without repetition or reload rerolls (%d)" % (i + 1)):
			return
		bag.append(rating)
		if bag.size() == 5:
			if not check(bag.has("easy"), "Every five-stage group still contains a breather"):
				return
			distinct_bags[str(bag)] = true
			bag.clear()
		previous = rating
	if not check(distinct_bags.size() >= 12 and game.level_data(0).difficulty == "easy",
			"Variation isn't one repeated pattern and the tutorial remains gentle"):
		return
	for i: int in [19, 20, 84, 85, 149, 150, 151, 199, 200, 20000, 20001, 99999]:
		var data: Dictionary = game.level_data(i)
		if not check(data.difficulty != game.level_data(i - 1).difficulty and data == game.level_data(i)
				and int(data.moves) >= 20, "No seam or far future repeat, and budgets remain sensible"):
			return
		var board := Board.new()
		board.rng.seed = 571061 + i
		board.create(data)
		if not check(not board.hint().is_empty() and board.runs().is_empty(), "A representative new stage still opens playable"):
			return

	# Known v13 definitions prior to this patch: the original dark-sand lesson,
	# the last authored stage, and the first generated sand stage. Each now has
	# fewer moves. Construct a frontier save still using its old move allowance.
	for fixture: Array in [[5,34,{"0":10}], [149,29,{"1":21,"3":20,"4":13}], [151,40,{"2":14}]]:
		var index: int = fixture[0]
		var legacy_moves: int = fixture[1]
		var level: Dictionary = game.level_data(index)
		var expected_goals: Dictionary = fixture[2]
		var quotas_match: bool = level.goals.size() == expected_goals.size()
		for key: String in expected_goals:
			quotas_match = quotas_match and int(level.goals.get(key, -1)) == int(expected_goals[key])
		if not check(quotas_match and int(level.moves) < legacy_moves
				and int(level.previous_moves) >= legacy_moves,
				"Original quotas and checkpoint-compatible budget remain intact (%d)" % (index + 1)):
			return
		game.progress.level = index
		game.progress.coins = 702
		game.progress.stars[2] = 3
		game.board.rng.seed = 68773 + index
		game.start_level(index, [], false)
		var old_board: Dictionary = game.board.snapshot()
		game.checkpoint.moves = legacy_moves
		game.checkpoint.score = 726
		game.go_home()
		game.start_level(index, [], true)
		if not check(game.board.snapshot() == old_board and game.moves == legacy_moves and game.score == 726
				and game.progress.level == index and game.progress.coins == 702 and game.progress.stars[2] == 3,
				"Main resumes an existing v13-budget frontier game instead of starting it over"):
			return
	print("STAGE DIFFICULTY PASS: 500 contiguous stages, random-looking weighted bags, high-index seams and active checkpoint preservation")
	quit(0)

func check(ok: bool, message: String) -> bool:
	if not ok:
		fail(message)
	return ok

func fail(message: String) -> void:
	push_error(message)
	quit(1)
