extends SceneTree

const Planner = preload("res://puzzle-sfx-plan.gd")
const Foley = preload("res://puzzle-foley.gd")
var failed := false
var heard: Array[String] = []
var takes: Array[String] = []

func _initialize() -> void:
	call_deferred("_run")

func require(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		push_error(message)

func _by_kind(arr: Array) -> Dictionary:
	var by_kind := {}
	for e: Dictionary in arr:
		by_kind[e.kind] = e
	return by_kind

func _run() -> void:
	if "--saina-test" not in OS.get_cmdline_user_args():
		quit(1)
		return
	var effects := _by_kind(Planner.events({"combo_kind":"kite_bomb", "combo_sources":[10,11], "combo_target":4},
		{10:4,11:1}, {6:false,7:true}, {2:2,3:1}, {2:.12,3:.15,4:.075,6:.16,7:.19}, [5,8,9], 3))
	require(not effects.has("rocket") and is_equal_approx(effects.bomb.time,.075), "Kite flight plays the landing bomb, not source effects")
	require(effects.has("wood-crack") and effects.has("wood-shatter") and effects.has("ice-crack") and effects.has("ice-shatter"),
		"Each material and damage outcome routes to its own cue")
	require(is_equal_approx(effects["wood-crack"].time,.16) and is_equal_approx(effects["ice-shatter"].time,.15),
		"Sounds follow matching animation impact times")
	require(effects["candy-break"].count == 3 and effects["candy-break"].pitch > 1.0,
		"Combined candy snap is capped to one, with a cascade pitch lift")
	var full := _by_kind(Planner.events({"full_blast":true}, {0:3,15:1}, {89:true}, {10:1}, {0:.16, 10:.18,89:.25}, [1,2], 1))
	require(full.size() == 3 and full.has("mega-bomb") and not full.has("candy-break") and not full.has("rocket"),
		"Full-board mix foregrounds the large bomb instead of stacking every tile")
	var rockets := _by_kind(Planner.events({"combo_kind":"triple_cross","combo_sources":[10,11]}, {10:3,11:1}, {}, {}, {}, [12], 1))
	require(rockets.has("rocket") and not rockets.has("bomb") and rockets.rocket.time == .095,
		"Triple cross plays its sweeps, not the consumed bomb")

	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.foley = Foley.new()
	game.add_child(game.foley)
	game.foley.started.connect(func(kind: String, path: String):
		heard.append(kind)
		takes.append(path))
	game.progress.options.sound = false
	game.play_round_foley({"kind":"rocket","gain":0.0,"pitch":1.0})
	require(heard.is_empty(), "Master sound setting also silences sampled cues")
	game.progress.options.sound = true
	game.play_round_foley({"kind":"candy-break","gain":0.0,"pitch":1.0})
	game.play_round_foley({"kind":"candy-break","gain":0.0,"pitch":1.0})
	require(takes.size() == 2 and takes.front() != takes.back() and game.foley.players.size() == Foley.VOICES,
		"Candy repeats alternate genuine recordings on a bounded voice pool")
	game.foley.stop_all()
	for voice: AudioStreamPlayer in game.foley.players:
		require(not voice.playing,"Mute stops current tails")

	game.board.rng.seed = 2257
	game.start_level(0, [], false)
	game.rapid = false
	game.board.frost[45] = 2
	game.board.frost[44] = 1
	heard.clear()
	takes.clear()
	game.busy = true
	await game.resolve(game.board.plan([44,45], [], game.goals))
	require("ice-crack" in heard and "ice-shatter" in heard,"Real board resolution plays both actual ice strikes")
	game.board.rng.seed = 718
	game.start_level(0, [], false)
	game.rapid = false
	game.board.specials.fill(0)
	game.board.specials[43] = 3
	game.board.specials[44] = 3
	heard.clear()
	takes.clear()
	await game.exchange(43,44)
	require("mega-bomb" in heard,"The actual bomb pair reaches the new mixer")
	game.foley.stop_all()
	game.queue_free()
	await process_frame
	await create_timer(.14).timeout
	if not failed:
		print("PUZZLE FOLEY PASS: material states, synced impact, bounded mix, variation, mute, real ice and mega blast")
	quit(1 if failed else 0)
