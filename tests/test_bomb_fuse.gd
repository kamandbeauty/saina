extends SceneTree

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
	game.start_level(0, 0, false)
	var index := 15
	game.board.specials[index] = 3
	game.render_board()
	var gem: TextureRect = game.gems[index]
	var fuse := gem.get_node_or_null("BombFuse") as Node2D
	if fuse == null:
		require(false, "A bomb on the board gets a fuse")
		quit(1)
		return
	require(fuse.visible and fuse.is_processing() and fuse.get_parent() == gem, "The lit fuse moves with the visible bomb")
	var clock: float = fuse.get("_clock")
	await create_timer(.14).timeout
	require(float(fuse.get("_clock")) > clock, "Fuse advances without moving any gem")
	var plan: Dictionary = game.board.plan([index], [], game.goals)
	var before: Dictionary = game.board.snapshot()
	game.play_boosters(plan.removed, plan.kite_destinations)
	require(not fuse.visible and not fuse.is_processing() and before == game.board.snapshot(), "Only the visual fuse stops when the bomb fires")
	game.board.specials[index] = 0
	game.render_board()
	require(not fuse.visible and not fuse.is_processing(), "Reused non-bomb tiles never glow")
	game.board.specials[index] = 3
	game.render_board()
	game.go_home()
	await process_frame
	await process_frame
	require(not is_instance_valid(fuse), "Leaving the board frees its fuse animation")
	if not failed:
		print("BOMB FUSE PASS: active idle flicker, attached to gem, stops on detonation/removal and screen exit")
	quit(1 if failed else 0)
