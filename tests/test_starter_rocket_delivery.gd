extends SceneTree

const Bank = preload("res://puzzle-reward-bank.gd")
var failed := false

func _initialize() -> void:
	call_deferred("_run")


func require(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		push_error(message)


func tap(target: Control) -> void:
	var pos := target.get_global_rect().get_center()
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.position = pos
	click.global_position = pos
	click.pressed = true
	root.push_input(click, true)
	var release := click.duplicate() as InputEventMouseButton
	release.pressed = false
	root.push_input(release, true)


func start_button(node: Node) -> Button:
	if node is Button and node.text.begins_with("شروع مرحله"):
		return node
	for child in node.get_children():
		var found := start_button(child)
		if found != null:
			return found
	return null


func rocket_seed(game, seed: int) -> Dictionary:
	game.board.rng.seed = seed
	game.board.create(game.level_data(0))
	var rng_state: int = game.board.rng.state
	game.progress.power_bank = Bank.normalize({"schema":2, "stock":{"1":2}})
	var chosen: Dictionary = game.plant_starter_powers([1,2,1])
	require(chosen.size() == 1 and game.progress.power_bank.stock["1"] == 1,
		"Both old directional selections claim only one pooled rocket")
	require(game.board.rng.state == rng_state, "Starter delivery does not consume puzzle RNG")
	return chosen


func _run() -> void:
	if not "--saina-test" in OS.get_cmdline_user_args():
		quit(1)
		return
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	var distribution := {1:0,2:0}
	for seed in range(200):
		var result := rocket_seed(game,seed)
		if not result.is_empty():
			var orientation: int = result.values()[0]
			distribution[orientation] = int(distribution.get(orientation,0)) + 1
	require(distribution[1] > 65 and distribution[2] > 65, "Pooled rocket appears both horizontal and vertical across seeded fresh starts")
	require(rocket_seed(game,193) == rocket_seed(game,193), "Same seeded board deterministically gets the same placement and orientation")
	game.go_home()
	game.progress.power_bank = Bank.normalize({"schema":2,"stock":{"1":1,"3":0,"4":0}})
	game.rapid = false
	game.stage_brief(0)
	await process_frame
	await create_timer(.23).timeout
	for kind in [3,4]:
		var sold_out := game.overlay.find_child("StarterPower" + str(kind),true,false) as Button
		require(sold_out != null and sold_out.disabled,"Starter categories with zero stock are visible but unselectable")
	var rocket := game.overlay.find_child("StarterPower1",true,false) as Button
	require(rocket != null and not rocket.disabled,"Pooled rocket remains selectable")
	var start := start_button(game.overlay)
	if rocket == null or start == null:
		quit(1)
		return
	tap(rocket)
	tap(start)
	var seconds := 0.0
	while is_instance_valid(game) and game.screen != "board" and seconds < 1.5:
		await create_timer(.025).timeout
		seconds += .025
	require(game.screen == "board" and game.busy,"Real launch keeps input locked for the delivery tween")
	var fliers: Array = game.sugar_layer.find_children("StarterDelivery*","TextureRect",true,false)
	require(fliers.size() == 1, "Selected rocket still animates into the live board")
	if not fliers.is_empty():
		var delivery: TextureRect = fliers[0]
		var cell := int(String(delivery.name).trim_prefix("StarterDelivery"))
		require(not game.gems[cell].visible and delivery.position.y < game.tile_center(cell).y - game.GEM_SIZE * .5,
			"Flying spinner starts above the hidden real power")
	await create_timer(.57).timeout
	require(not game.busy and game.sugar_layer.find_children("StarterDelivery*","TextureRect",true,false).is_empty(),
		"Landing frees the delivery decoration and unlocks board input")
	require(game.progress.power_bank.stock["1"] == 0,"Real launch spends only one rocket")
	if not failed:
		print("STARTER ROCKET DELIVERY PASS: pooled launch, disabled empty stock, seeded directions ",distribution,", unchanged puzzle RNG, live delivery tween")
	quit(1 if failed else 0)
