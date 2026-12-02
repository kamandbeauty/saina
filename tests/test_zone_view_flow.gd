# Run with: godot --headless --path . --script res://tests/test_zone_view_flow.gd -- --saina-test
extends SceneTree

const Plate = preload("res://saina-zone-plates.gd")

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	if not "--saina-test" in OS.get_cmdline_user_args():
		fail("Pass -- --saina-test to isolate save data.")
		return
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	var estate = game.estate3d
	if not check(estate.zone_plate_room == -1 and estate.ground.visible and estate.neighbourhood.visible, "Home opens directly on the seamless map"):
		return
	game.toggle_zone_art()
	if not check(estate.zone_plate_room == 0 and estate.zone_plate.texture != null and not estate.ground.visible, "Close-up opens interactive courtyard art"):
		return
	var courtyard_prop: Node3D = estate.add_prop(0, 0, 85)
	var reception_prop: Node3D = estate.add_prop(1, 0, 85)
	if not check(courtyard_prop.visible and not reception_prop.visible and estate.avatar.visible, "Only the active area's props and live avatar render"):
		return
	var angle := Vector2(estate.view_yaw, estate.view_pitch)
	var before: Vector2 = estate.zone_plate.size
	var twist_zoom := InputEventScreenDrag.new()
	twist_zoom.index = 1
	game.map_touches = {0: Vector2(50, 50), 1: Vector2(150, 50)}
	twist_zoom.position = game.mansion_scene.get_global_transform() * Vector2(200, 65)
	game.handle_map_input(twist_zoom)
	if not check(estate.zone_plate.size.x > before.x and Vector2(estate.view_yaw, estate.view_pitch).is_equal_approx(angle), "Pinch zoom resizes art without rotating the scene"):
		return
	var old_center: Vector2 = estate.zone_plate.position
	var drag := InputEventScreenDrag.new()
	drag.index = 1
	game.map_touches = {1: Vector2(200, 65)}
	drag.position = game.mansion_scene.get_global_transform() * Vector2(230, 95)
	game.handle_map_input(drag)
	if not check(not estate.zone_plate.position.is_equal_approx(old_center), "One-finger panning moves the art"):
		return
	var floor_pos: Vector2 = estate.zone_plate.position + estate.zone_plate.size * Plate.anchor_for(0)
	var world_floor: Vector2 = estate.screen_point(estate.district_origin(0)) * estate.size / Vector2(estate.surface.size)
	if not check(floor_pos.is_equal_approx(world_floor), "Projected plate stays pinned to the live floor"):
		return
	game.restore_overview()
	if not check(estate.zone_plate_room == -1 and not estate.zone_plate.visible and estate.ground.visible and reception_prop.visible, "Overview restores world geometry and props"):
		return
	for child in game.mansion_scene.get_children():
		if not check(not child is Button, "The estate map has no floating room markers"):
			return
	await game.pick_room(1)
	if not check(game.current_room() == 0 and is_instance_valid(game.overlay), "Locked reception still uses the existing lock dialog"):
		return
	game.close_dialog(false)
	game.progress.fixed[1] = true
	game.progress.visited[1] = true
	var owned_index: int = game.room_items(1)[0]
	game.progress.items[owned_index] = 0
	# Persisted purchases load on home construction, not while walking.
	await game.go_home()
	estate = game.estate3d
	await game.pick_room(1)
	await process_frame
	if not check(game.estate3d == estate and game.current_room() == 1 and estate.zone_plate_room == -1, "Room selection keeps exploration on one map"):
		return
	game.toggle_zone_art()
	if not check(estate.zone_plate_room == 1 and estate.zone_plate.texture != null, "Unlocked reception still has its separate close-up art"):
		return
	var purchased: Node3D = game.prop_nodes.get(owned_index)
	var avatar_offset: Vector3 = estate.avatar.position - estate.district_origin(1)
	if not check(is_instance_valid(purchased) and purchased.visible and avatar_offset.length() < 1.2, "Saved reception furniture and avatar use the reception's own coordinates"):
		return
	if not check(not estate.zone_condition.is_equal_approx(Color.WHITE), "Uncleared room keeps distinct renovation appearance"):
		return
	game.progress.cleared[1] = true
	await game.go_home()
	if not check(game.estate3d.zone_plate_room == 1 and game.estate3d.zone_condition.is_equal_approx(Color.WHITE), "Room art brightens after clearing without leaving the room"):
		return
	print("ZONE VIEW FLOW PASS")
	quit()

func check(ok: bool, description: String) -> bool:
	if not ok:
		fail(description)
	return ok

func fail(description: String) -> void:
	push_error(description)
	quit(1)
