extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	var estate = game.estate3d
	var first: Vector3 = estate.district_origin(0) + Vector3(-1, 0, 1) * estate.ROOM_SIZE * .5
	var last: Vector3 = estate.district_origin(0) + Vector3(1, 0, -1) * estate.ROOM_SIZE * .5
	var projected_span: float = (estate.screen_point(last).x - estate.screen_point(first).x) / float(estate.surface.size.x)
	if not is_equal_approx(projected_span, estate.SCREEN_WIDTHS_PER_ROOM):
		push_error("Normal camera zoom must frame the district with space at both sides.")
		quit(1)
		return
	var yaw: float = estate.view_yaw
	var pitch: float = estate.view_pitch
	var before: float = estate.overview_zoom
	var drag := InputEventScreenDrag.new()
	drag.index = 1
	game.map_touches = {0: Vector2(50, 50), 1: Vector2(150, 50)}
	drag.position = game.mansion_scene.get_global_transform() * Vector2(200, 66)
	game.handle_map_input(drag)
	if not (estate.overview_zoom > before and is_equal_approx(estate.view_yaw, yaw) and is_equal_approx(estate.view_pitch, pitch)):
		push_error("Pinch must zoom in without changing the estate camera angles.")
		quit(1)
		return
	var focus: Vector3 = estate.focus
	game.map_touches = {1: Vector2(200, 66)}
	drag.position = game.mansion_scene.get_global_transform() * Vector2(230, 90)
	game.handle_map_input(drag)
	if estate.focus.is_equal_approx(focus):
		push_error("One-finger panning must remain active.")
		quit(1)
		return
	print("ESTATE CAMERA PASS")
	quit()
