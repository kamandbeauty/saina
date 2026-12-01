extends SceneTree

const Board = preload("res://board.gd")
const Store = preload("res://save-store.gd")

func _initialize() -> void:
	call_deferred("run")

func require_that(ok: bool, description: String) -> void:
	if not ok:
		printerr("FAIL: ", description)
		quit(1)
		assert(ok, description)

func run() -> void:
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.start_level(2)
	var move: Array = game.board.hint()
	await game.exchange(move[0], move[1])
	var expected: Dictionary = game.checkpoint.duplicate(true)
	game.go_home()
	game.start_level(2)
	require_that(expected == game.checkpoint, "resume preserves board, RNG, goals, moves, score")
	var board := Board.new()
	board.create({})
	board.cells.fill(-1)
	for index in [0,1,2,3]:
		board.cells[index] = 0
	for index in [35,36,37,38]:
		board.cells[index] = 1
	var plan: Dictionary = board.plan()
	require_that(plan.creations.size() == 2, "independent matches create two specials")
	for creation in plan.creations:
		require_that(not plan.removed.has(creation.index), "special survives removal")
	board.cells.fill(-1)
	for index in [1,7,8,9,15]:
		board.cells[index] = 2
	require_that(board.plan().creations.size() == 1 and board.plan().creation.kind == 3, "cross makes single bomb")
	var path := "user://core-test-save.cfg"
	for suffix in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(path + suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path + suffix))
	var cfg := ConfigFile.new()
	cfg.set_value("game", "level", 1)
	cfg.set_value("game", "coins", 60)
	cfg.set_value("session", "checkpoint", expected)
	require_that(Store.write(path, cfg) == OK, "first atomic save")
	cfg.set_value("game", "level", 2)
	require_that(Store.write(path, cfg) == OK, "second atomic save")
	require_that(Store.read(path).get_value("game", "level") == 2, "latest save")
	var corrupt := FileAccess.open(path, FileAccess.WRITE)
	corrupt.store_string("invalid save")
	corrupt.close()
	var recovered := Store.read(path)
	require_that(recovered.get_value("game", "level") == 1, "recover backup")
	require_that(recovered.get_value("session", "checkpoint") == expected, "backup retains checkpoint")
	for suffix in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(path + suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path + suffix))
	print("PASS: core checkpoint, multiple specials, intersecting matches, atomic save, backup recovery")
	quit()
