extends SceneTree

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

func _run() -> void:
	if not "--saina-test" in OS.get_cmdline_user_args():
		quit(1)
		return
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.start_level(0, [], false)
	await process_frame
	var left: Control = game.view.get_node("PuzzleObjectiveRail")
	var right: Control = game.view.get_node("PuzzleToolRail")
	require(is_equal_approx(left.get_global_rect().position.x, 19.0) and is_equal_approx(game.size.x - right.get_global_rect().end.x, 19.0), "Capsule rails stay at viewport sides")
	require(left.get_node("PuzzleStageBadge").position.y < left.get_node("PuzzleMovesBadge").position.y, "Left panel keeps stage and then moves")
	var controls: Array[Button] = [game.hammer_button, game.hand_button, game.tool_button, game.hint_button,
		game.view.get_node("PuzzleMenuFooter"), game.view.get_node("PuzzleHelpFooter")]
	var previous := -1.0
	for i in controls.size():
		var b := controls[i]
		var icon := b.get_node("ToolIcon") as TextureRect
		require(b.text.is_empty() and not b.accessibility_name.is_empty() and not b.tooltip_text.is_empty(), "No painted text, but tool descriptions retained")
		require(is_equal_approx(b.size.x, b.size.y) and icon.texture != null and icon.size.x >= 40, "Every side button is square with a large real icon")
		for c in b.get_children():
			require(not c is Label, "Side button contains no written child caption")
		if i < 4:
			require(b.get_parent() == right and b.position.y > previous, "Hammer then hand then toolbox and hint, on the right")
			previous = b.position.y
	tap(game.hammer_button)
	require(game.hammer_active and game.hammer_button.button_pressed, "Icon-only hammer remains clickable")
	tap(game.hand_button)
	require(game.tool_mode == "swap" and not game.hammer_active, "Second icon still enables free swap")
	tap(game.view.get_node("PuzzleHelpFooter"))
	require(is_instance_valid(game.overlay), "Icon-only help still opens")
	if not failed:
		print("ICON RAILS PASS: edge anchored, large square controls, no painted labels, accessible names and live tool interaction")
	quit(1 if failed else 0)
