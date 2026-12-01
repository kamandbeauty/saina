extends SceneTree

const Rewards = preload("res://saina-rewards.gd")
const Sound = preload("res://saina-audio.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, description: String) -> void:
	if not condition:
		failures += 1
		printerr("FAIL: ", description)

func run() -> void:
	var state := {}
	Rewards.synchronize(state, 1000, "2026-12-01")
	check(state.lives == 5 and Rewards.claim(state, "daily") == 50, "new daily state")
	check(Rewards.claim(state, "daily") == 0, "daily reward cannot repeat")
	state.wins = 3
	check(Rewards.claim(state, "mission") == 90, "mission reward")
	check(Rewards.claim(state, "chest") == 120 and state.stock == 1, "chest grants tools")
	Rewards.lose_life(state, 1000)
	Rewards.synchronize(state, 2799, "2026-12-01")
	check(state.lives == 4, "life waits thirty minutes")
	Rewards.synchronize(state, 2800, "2026-12-02")
	check(state.lives == 5 and not state.daily and state.stock == 1, "day rolls over and stock remains")
	var sound := Sound.new()
	root.add_child(sound)
	check(sound.compose().loop_end == 128000, "music loop generates PCM")
	sound.cue("power", {"sound":true,"haptic":false})
	check(sound.bank.has("power"), "power sound generated")
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	check(game.content.chapters.size() == 10 and game.content.projects.size() == 50, "ten rooms and fifty props")
	game.progress.level = 150
	game.progress.coins = 100000
	for old_room in 3:
		for id in game.room_items(old_room):
			game.progress.items[id] = 0
	for room in range(3,10):
		game.pick_room(room)
		check(game.current_room() == room, "sequential room unlock")
		game.story_page(1)
		check(is_instance_valid(game.overlay), "supporting character dialogue")
		game.perform_room_work(room, false)
		game.perform_room_work(room, true)
		check(game.progress.fixed.has(room), "room can be repaired")
		for id in game.room_items(room):
			game.progress.items[id] = 0
		game.go_home()
		check(game.next_item(room) == -1, "room decoration completion")
	game.start_level(2)
	game.progress.events.stock = 1
	game.use_tool_pack()
	check(game.tools_left.row == 2 and game.progress.events.stock == 0, "tool stock converts into usable tools")
	game.go_home()
	game.start_level(2)
	check(game.tools_left.row == 2, "purchased tool survives checkpoint")
	print("EXPANSION TEST: ", failures, " failures")
	quit(0 if failures == 0 else 1)
