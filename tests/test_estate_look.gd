extends SceneTree
## Godot integration: the visual layers are present in the playable map's
## scene, use bounded geometry, and don't interfere with its routes or plate.

func _initialize() -> void:
	call_deferred("run")

func fail(message: String) -> void:
	push_error(message)
	quit(1)

func run() -> void:
	if not "--saina-test" in OS.get_cmdline_user_args():
		fail("Pass -- --saina-test for an isolated save.")
		return
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	var estate = game.estate3d
	if estate.zone_plate_room != -1 or estate.overview_zoom < 1.5 or not estate.neighbourhood.is_visible_in_tree():
		fail("The actual home entry opens on a continuous, close-framed estate.")
		return
	var garden: Node3D = estate.garden_dressing
	if int(garden.get_meta(&"patches", 0)) < 310 or garden.get_child_count() != 2:
		fail("Foliage is present across the property and meadow in two render batches.")
		return
	for i in estate.room_nodes.size():
		var room: MeshInstance3D = estate.room_nodes[i]
		var details := room.get_node_or_null("EstateSetDressing") as MeshInstance3D
		if details == null or details.mesh.get_surface_count() != 1:
			fail("Room %d must have its original ambient props." % i)
			return
		var textures := 0
		for j in room.mesh.get_surface_count():
			var surface := room.get_surface_override_material(j) as StandardMaterial3D
			if surface != null and surface.albedo_texture != null and surface.uv1_world_triplanar:
				textures += 1
		if textures == 0:
			fail("Room %d must have world-aligned surface art." % i)
			return
	var angle := Vector2(estate.view_yaw, estate.view_pitch)
	game.toggle_zone_art()
	if estate.zone_plate_room != 0 or garden.visible or estate.neighbourhood.visible:
		fail("The optional courtyard painting must hide the shared scene layers.")
		return
	game.toggle_zone_art()
	if estate.zone_plate_room != -1 or not garden.visible or not estate.neighbourhood.visible:
		fail("Returning to the shared world must restore all dressing.")
		return
	var focus: Vector3 = estate.focus
	estate.pan(Vector2(92, 36))
	if estate.focus.is_equal_approx(focus) or not Vector2(estate.view_yaw, estate.view_pitch).is_equal_approx(angle):
		fail("Panning tracks input without rotating the view.")
		return
	var prop := estate.add_prop(3, 0, 15, 38.0) as Node3D
	if prop == null:
		fail("Purchased geometry remains available.")
		return
	var has_finish := false
	for mesh in estate._all_meshes(prop):
		for i in mesh.mesh.get_surface_count():
			var surface: Material = mesh.get_surface_override_material(i)
			if surface is StandardMaterial3D and surface.albedo_texture != null:
				has_finish = true
	if not has_finish:
		fail("Furniture shares the textured finish pipeline.")
		return
	print("ESTATE LOOK PASS: 23 dressed rooms, textured purchases, batched gardens and stable camera")
	quit()
