extends RefCounted
## Original, world-locked texture and lighting pass for the walkable map.
## The close-up paintings are kept separate, with their original lighting.

const GRASS := preload("res://assets/estate-surface/garden.webp")
const STONE := preload("res://assets/estate-surface/limestone.webp")
const TILE := preload("res://assets/estate-surface/terracotta.webp")
const PATIO := preload("res://assets/estate-surface/courtyard.webp")
const WALNUT := preload("res://assets/estate-surface/walnut.webp")
const LIME := preload("res://assets/estate-surface/lime.webp")
const ROAD := preload("res://assets/estate-surface/road.webp")
const POOL := preload("res://assets/estate-surface/howz.webp")
const WEAVE := preload("res://assets/estate-surface/weave.webp")
const GARDEN_AREAS := [0, 9, 16, 19, 22]
const WOOD_ROOMS := [2, 7, 10, 11, 15, 17, 18]
const WORK_ROOMS := [3, 6, 8, 12, 13, 14]
const TILED_AREAS := [1, 5, 6, 20, 21]

static func paint_furniture(root: Node, tint: Color = Color.WHITE) -> void:
	paint(root, -2, tint)

static func paint(root: Node, room: int = -1, tint_override: Color = Color.WHITE) -> void:
	if root is MeshInstance3D and root.mesh != null:
		var mesh: MeshInstance3D = root
		for i in mesh.mesh.get_surface_count():
			var source := mesh.mesh.surface_get_material(i) as StandardMaterial3D
			if source == null:
				continue
			var material := source.duplicate() as StandardMaterial3D
			var key := source.resource_name
			var choice := _pattern(key, room)
			var has_color: bool = (mesh.mesh.surface_get_format(i) & Mesh.ARRAY_FORMAT_COLOR) != 0
			material.vertex_color_use_as_albedo = has_color
			material.vertex_color_is_srgb = true
			if not choice.is_empty():
				var tint: Color = choice[2]
				material.albedo_color = tint
				material.albedo_texture = choice[0]
				material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
				material.uv1_triplanar = true
				material.uv1_world_triplanar = true
				material.uv1_triplanar_sharpness = 10.0
				material.uv1_scale = Vector3.ONE * float(choice[1])
				material.vertex_color_use_as_albedo = has_color and not choice[3]
				material.roughness = .89
			if key in ["wood", "wood_dark", "wood_light"] and room == -2:
				material.uv1_world_triplanar = false
				material.uv1_scale = Vector3(.35, .18, .35)
				material.roughness = .69
			if key in ["gold", "gold_light", "copper"]:
				material.roughness = .38 if key == "gold_light" else .55
				material.metallic = .24
			if key == "water":
				material.roughness = .42
				material.metallic_specular = .62
			material.albedo_color *= tint_override
			material.set_meta(&"estate_base_color", material.albedo_color)
			mesh.set_surface_override_material(i, material)
	for child in root.get_children():
		paint(child, room, tint_override)

static func _pattern(key: String, room: int) -> Array:
	# [image, repeats per world metre, tint, ignore mesh colour]. Inlays retain
	# the artist's vertex colours; only neutral substrates replace that colour.
	if key == "water":
		return [POOL, .44, Color("#74a5a1"), true]
	if key in ["cloth", "carpet"]:
		return [WEAVE, .72, Color("#dfd5d1"), false]
	if room == -2 and key in ["ceramic", "ceramic_blue", "leaf"]:
		return [LIME, .56, Color("#f3ede5"), false]
	if key == "sand":
		return [GRASS, .34, Color("#839d62"), true]
	if key == "floor_tiles":
		if room in WOOD_ROOMS:
			return [WALNUT, .38, Color("#d8bfab"), false]
		if room in GARDEN_AREAS:
			return [PATIO, .31, Color("#d7d6bc"), false]
		if room in WORK_ROOMS:
			return [TILE, .29, Color("#efddce"), false]
		if room == 1:
			return [PATIO, .44, Color("#dfbc9d"), false]
		if room in TILED_AREAS:
			return [PATIO, .38, Color("#e0d5be"), false]
		return [STONE, .33, Color.WHITE, false]
	if key.begins_with("plaster"):
		var finish := TILE if room in [3, 13, 14] else LIME
		return [finish, .28, Color("#ebdbca"), false]
	if key in ["wood", "wood_dark", "wood_light", "roof_warm"]:
		return [WALNUT, .28, Color("#cba789"), false]
	if key in ["stone", "stone_dark", "brick", "brick_dark"]:
		if room == -1:
			return [STONE, .36, Color("#b7a18a"), true]
		return [TILE if key.begins_with("brick") else STONE, .32, Color.WHITE, false]
	return []

static func build_context() -> Node3D:
	var terrain := Node3D.new()
	terrain.name = &"NeighbourhoodTerrain"
	_add_ground(terrain, "Meadow", Vector2(144, 144), Vector3(0, -.105, 0), GRASS, .29, Color("#94ad73"))
	_add_ground(terrain, "SouthLane", Vector2(94, 3.9), Vector3(0, -.091, 18.37), ROAD, .27, Color("#989b95"))
	_add_ground(terrain, "SouthWalk", Vector2(94, .94), Vector3(0, -.080, 16.00), STONE, .39, Color("#f1dfbe"))
	_add_ground(terrain, "OppositeVerge", Vector2(94, .55), Vector3(0, -.079, 20.58), STONE, .40, Color("#c5b290"))
	_add_ground(terrain, "FrontGateLanding", Vector2(3.05, 1.34), Vector3(0, -.066, 15.27), PATIO, .42, Color("#f1dec0"))
	_add_ground(terrain, "WestVerge", Vector2(.9, 26.5), Vector3(-13.45, -.084, 1.50), STONE, .42, Color("#dac7a2"))
	return terrain

static func _add_ground(parent: Node3D, label: String, span: Vector2, at: Vector3,
		texture: Texture2D, repeats: float, tint: Color) -> void:
	var instance := MeshInstance3D.new()
	instance.name = label
	instance.position = at
	var plane := PlaneMesh.new()
	plane.size = span
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.albedo_texture = texture
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	material.roughness = .96
	material.uv1_triplanar = true
	material.uv1_world_triplanar = true
	material.uv1_scale = Vector3.ONE * repeats
	plane.material = material
	instance.mesh = plane
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(instance)
