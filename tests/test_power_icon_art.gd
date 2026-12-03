extends SceneTree

var failed := false

func _initialize() -> void:
	call_deferred("_run")

func require(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		push_error(message)

func _run() -> void:
	if "--saina-test" not in OS.get_cmdline_user_args():
		quit(1)
		return
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.start_level(0, [], false)
	var refs := ["rocket-horizontal", "rocket-vertical", "bomb", "kite", "color-bomb"]
	for kind in range(1, 6):
		var tile := 30 + kind
		game.board.specials[tile] = kind
	game.render_board()
	for kind in range(1, 6):
		var gem: TextureRect = game.gems[30 + kind]
		var folder := "power-v19" if kind == 3 else "power-v20"
		var file := "res://assets/" + folder + "/" + str(refs[kind - 1]) + ".webp"
		require(gem.texture != null and gem.texture.resource_path == file, "Art reaches board: " + file)
		require(is_zero_approx(gem.rotation), "Approved sprites have their own correct board orientation")
		require(gem.get_node_or_null("PowerIdleShine") != null if kind != 3 else gem.get_node_or_null("BombFuse") != null,
			"Non-bomb shimmer or original fuse matches kind")
	var colored: TextureRect = game.gems[35]
	var orb := colored.texture.get_image()
	var orb_bounds := orb.get_used_rect()
	require(colored.get_node_or_null("BombFuse") == null and absi(orb_bounds.size.x - orb_bounds.size.y) <= 8,
		"The glass orb is round and has no animated fuse")
	var kite_bounds := game.gems[34].texture.get_image().get_used_rect() as Rect2i
	var inside := Rect2i(1, 1, 254, 254)
	require(inside.encloses(kite_bounds) and kite_bounds.size.x > kite_bounds.size.y,
		"The tilted larger kite still fits inside its own square")
	var shimmer: Node2D = game.gems[31].get_node("PowerIdleShine")
	var state: Dictionary = game.board.snapshot()
	await create_timer(.22).timeout
	require(shimmer.is_processing() and game.board.snapshot() == state, "Idle animation leaves board unchanged")
	game.board.specials[31] = 0
	game.render_board()
	require(not shimmer.is_processing() and not shimmer.visible, "Ordinary candy doesn't shimmer")
	game.show_power_guide()
	var guide_icons := 0
	var guide_fuse: Node2D
	for node in game.overlay.find_children("*", "TextureRect", true, false):
		if node.texture != null and ("power-v20" in node.texture.resource_path or node.texture.resource_path.ends_with("/power-v19/bomb.webp")):
			guide_icons += 1
			if node.texture.resource_path.ends_with("/bomb.webp"):
				guide_fuse = node.get_node_or_null("BombFuse") as Node2D
				var source: Image = node.texture.get_image()
				var anchor: Vector2 = preload("res://bomb-fuse.gd").STAR
				var pixel := Vector2i((anchor * Vector2(source.get_size())).round())
				var tip := source.get_pixelv(pixel)
				require(source.get_size() == Vector2i(256, 256) and tip.a > .50 and tip.r > .54 and tip.g > .25,
					"The visible ember sits under the live flame at the expected asset anchor")
	require(guide_icons == 5, "Guide renders both separate rocket directions and all other powers")
	require(guide_fuse != null and guide_fuse.is_processing(), "Bomb fuse is live in the reference guide")
	game.go_home()
	game.checkpoint.clear() # Opening selector is hidden when resuming an existing run.
	game.stage_brief(0)
	var picker_lit := false
	for node in game.overlay.find_children("*", "TextureRect", true, false):
		if node.texture != null and node.texture.resource_path.ends_with("/power-v19/bomb.webp"):
			var picker_fuse := node.get_node_or_null("BombFuse") as Node2D
			picker_lit = picker_fuse != null and picker_fuse.is_processing()
	require(picker_lit, "Bomb fuse is live in the starter picker")
	game.go_home()
	await process_frame
	await process_frame
	require(not is_instance_valid(shimmer), "Leaving the board frees the shimmer")
	if not failed:
		print("V20 POWER ICON PASS: graphite rockets, fitted kite, fuse-less round orb and original black bomb with active fuse")
	quit(1 if failed else 0)
