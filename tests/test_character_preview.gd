extends SceneTree

const AvatarModel := preload("res://saina-avatar-model.gd")
const PreviewAsset := "res://assets/character-preview/saina-gbarzu-preview.glb"
const OriginalAsset := "res://assets/saina-3d.glb"

func _initialize() -> void:
	call_deferred("_run")

func _require(ok: bool, message: String) -> bool:
	if not ok:
		push_error(message)
		quit(1)
	return ok

func _run() -> void:
	if not _require("--saina-test" in OS.get_cmdline_user_args(), "Isolate the save before using this test"):
		return
	var candidate := "--saina-gbarzu" in OS.get_cmdline_user_args()
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	var estate = game.estate3d
	var actor: Node3D = estate.avatar.get_child(0)
	var player: AnimationPlayer = estate.avatar_animation
	if not _require(actor.scene_file_path == (PreviewAsset if candidate else OriginalAsset), "The selected avatar is active, with the original retained as the default"):
		return
	if not _require(is_instance_valid(player) and player.has_animation(&"Idle") and player.has_animation(&"Walk"), "Idle and Walk are present"):
		return
	if not _require(player.current_animation == &"Idle", "Starts at rest"):
		return
	if not candidate:
		print("CHARACTER DEFAULT PASS")
		quit()
		return
	var angle := Vector2(estate.view_yaw, estate.view_pitch)
	var initial: Vector3 = estate.walking_position()
	game.progress.fixed[1] = true
	game.progress.visited[1] = true
	game.rapid = false
	game.pick_room(1)
	await create_timer(.62).timeout
	if not _require(estate.is_walking() and player.current_animation == &"Walk" and initial.distance_to(estate.walking_position()) > .3, "The preview animation is driven by actual in-game travel"):
		return
	var deadline := Time.get_ticks_msec() + 20000
	while game.travelling and Time.get_ticks_msec() < deadline:
		await process_frame
	await process_frame
	if not _require(game.current_room() == 1 and not estate.is_walking() and player.current_animation == &"Idle", "Reaches the next room and returns to Idle"):
		return
	if not _require(Vector2(estate.view_yaw, estate.view_pitch).is_equal_approx(angle), "Fixed camera angle is unchanged"):
		return
	print("CHARACTER PREVIEW PASS: selected model, walk, arrival, idle and fixed camera")
	quit()
