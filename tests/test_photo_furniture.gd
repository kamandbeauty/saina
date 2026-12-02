extends SceneTree
const Furniture = preload("res://saina-photo-furniture.gd")

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	for i: int in [8, 11, 12, 85]:
		var node: Node3D = game.estate3d.add_prop(1, i % 5, i, .24)
		var plate := node.get_node_or_null("FurniturePlate") as Sprite3D
		var shadow := node.get_node_or_null("ContactShadow") as Sprite3D
		if plate == null or plate.texture == null or shadow == null:
			fail("Photo plate and floor shadow must load for model %d" % i)
			return
		var bounds := plate.get_item_rect()
		if absf((bounds.end.y - Furniture.ALPHA_MARGIN) * plate.pixel_size) > .005 or bounds.size.y * plate.pixel_size < .65 or shadow.axis != Vector3.AXIS_Y or plate.modulate == Color.WHITE:
			fail("Plate must be anchored at its feet and respect style tint: %d (%s)" % [i, bounds])
			return
		var matching_item := -1
		for j in game.content.projects.size():
			if game.prop_3d_index(j) == i:
				matching_item = j
				break
		if matching_item == -1 or game.prop_texture(matching_item) != Furniture.relative_path(i):
			fail("The catalog must show its matching photo plate: %d" % i)
			return
		var preview = game.prop_preview_3d(game.view, Rect2(0, 0, 150, 120), matching_item, Color.WHITE)
		if not preview is TextureRect or preview.texture == null:
			fail("The style picker must use the same art as the estate: %d" % i)
			return
	var fallback: Node3D = game.estate3d.add_prop(0, 0, 0)
	if fallback == null or fallback.has_node("FurniturePlate"):
		fail("Models outside the pilot must retain the original 3D asset.")
		return
	print("PHOTO FURNITURE PASS: 4 room plates, shadows, style picker, catalog and 3D fallback")
	quit()

func fail(reason: String) -> void:
	push_error(reason)
	quit(1)
