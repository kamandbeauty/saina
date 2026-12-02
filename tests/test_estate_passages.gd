# godot --headless --path . --script res://tests/test_estate_passages.gd -- --saina-test
extends SceneTree

const Estate := preload("res://saina-estate-3d.gd")
const Passages := preload("res://saina-estate-passages.gd")
var failed := false

func _initialize() -> void:
	call_deferred("run")

func expect(condition: bool, label: String) -> void:
	if not condition:
		failed = true
		push_error(label)

func run() -> void:
	if not "--saina-test" in OS.get_cmdline_user_args():
		quit(1)
		return
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	var estate = game.estate3d
	var cells: Array = Estate.CELLS
	var surveyed: Array = Passages.SPEC.data["occupied_cells"]
	expect(cells.size() == surveyed.size(), "Every room has a modeled threshold")
	for a in cells.size():
		expect(estate.room_nodes[a] is MeshInstance3D and estate.room_nodes[a].position.is_equal_approx(estate.district_origin(a)), "Imported architecture exists at room %d" % a)
		expect(cells[a] == Vector2i(int(surveyed[a][0]), int(surveyed[a][1])), "Rendered threshold aligned with room %d" % a)
		for b in cells.size():
			if a == b:
				continue
			var path: Array[Vector3] = estate.build_route(a, b)
			expect(path.size() >= 3 and path[0].is_equal_approx(Passages.room_stop(cells[a])) and path[-1].is_equal_approx(Passages.room_stop(cells[b])), "Two real endpoints %d to %d" % [a, b])
			for i in range(1, path.size()):
				var delta := path[i] - path[i - 1]
				expect((absf(delta.x) < .001) != (absf(delta.z) < .001), "No jump, diagonal or zero-length step")
				# Sample like a walking actor, checking the whole segment not just its vertices.
				var samples := maxi(1, ceili(delta.length() / .12))
				for sample in samples:
					var point := path[i - 1].lerp(path[i], float(sample) / samples)
					for c in cells.size():
						if c in [a,b]:
							continue
						var offset: Vector3 = point - estate.district_origin(c)
						var ext := Passages.ROOM_SIZE * .5 + .16
						expect(absf(offset.x) > ext or absf(offset.z) > ext, "Passage never enters unrelated/locked room %d" % c)
	if failed:
		quit(1)
		return
	await game.pick_room(1)
	expect(game.current_room() == 0 and is_instance_valid(game.overlay), "Locked destination cannot start a walk")
	game.close_dialog(false)
	game.progress.fixed[1] = true
	game.progress.visited[1] = true
	game.restore_overview()
	var start: Vector3 = estate.walking_position()
	var angle := Vector2(estate.view_yaw, estate.view_pitch)
	game.rapid = false
	game.pick_room(1)
	expect(estate.is_walking() and estate.walking_position().is_equal_approx(start), "Beginning the walk does not teleport Saina")
	expect(game.current_room() == 0 and game.travelling, "Destination is not saved before arrival")
	var ignored_zoom: float = game.map_zoom
	game.change_map_zoom(.1)
	expect(is_equal_approx(game.map_zoom, ignored_zoom), "Walking retains camera control")
	var deadline := Time.get_ticks_msec() + 15000
	while game.travelling and Time.get_ticks_msec() < deadline:
		await process_frame
	expect(not game.travelling and game.current_room() == 1 and game.estate3d == estate and estate.zone_plate_room < 0, "Live traversal finishes on the same map")
	expect(Vector2(estate.view_yaw, estate.view_pitch).is_equal_approx(angle), "Camera does not rotate")
	expect(estate.walking_position().is_equal_approx(Passages.room_stop(cells[1]) + Vector3.UP * Estate.AVATAR_FOOT), "Saina stops inside the new room")
	var zoom: float = game.map_zoom
	game.change_map_zoom(-.12)
	expect(game.map_zoom < zoom, "Manual camera is available after arrival")
	if not failed:
		print("ESTATE PASSAGES PASS: 506 routes, 23 thresholds, story lock, live camera and arrival")
	quit(1 if failed else 0)
