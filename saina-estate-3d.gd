extends Control

# Three-dimensional home screen for the estate.
#
# The project runs on the GL Compatibility renderer, which cannot draw 3D over
# 2D. saina-avatar.gd already solves that by rendering into a SubViewport and
# showing it through a TextureRect; this controller follows the same pattern for
# the whole mansion: ground, 23 districts, purchased props, lanterns and the
# walking Saina. This script is therefore a Control that owns its own 3D world;
# all UI stays plain Control nodes stacked on top, so menus and dialogue code
# keep working untouched.
#
# Coordinates: the estate generator lays districts on a 4.6 unit grid in the
# X/Z plane, floor at y = 0. `district_cell()` converts the old 2D CELLS table
# into that grid so save data, routes and room ids keep their meaning.

const GROUND := preload("res://assets/3d/estate-ground.glb")
const DISTRICTS := preload("res://assets/3d/estate-districts.glb")
const PROPS := preload("res://assets/3d/estate-props.glb")
const PhotoFurniture := preload("res://saina-photo-furniture.gd")
const ZonePlates := preload("res://saina-zone-plates.gd")
const Passages := preload("res://saina-estate-passages.gd")
const Condition := preload("res://saina-estate-condition.gd")
const EstateLook := preload("res://saina-estate-look.gd")
const SetDressing := preload("res://saina-set-dressing.gd")
const GardenDressing := preload("res://saina-garden-dressing.gd")
const PROP_INFO := preload("res://assets/3d/estate-props.json")
const AvatarModel := preload("res://saina-avatar-model.gd")

const CELL := Passages.CELL            # world distance between district origins
const ROOM_SIZE := Passages.ROOM_SIZE
const SPACE_SCALE := Passages.SPACE_SCALE
const FLOOR_SCALE := Vector3(SPACE_SCALE, 1.0, SPACE_SCALE)
const SCREEN_WIDTHS_PER_ROOM := .92
const WALL_HEIGHT := 2.4
const DETAIL_WIDTHS_PER_ROOM := 2.9
const PLATE_MAX_ZOOM := 3.4
const ORTHO_SIZE := 33.0     # fallback vertical span before the estate is measured
const FRAME_MARGIN := 1.06   # breathing room around the whole estate
const ESTATE_HALF := Vector2(5 * CELL * .5 + SPACE_SCALE, 6 * CELL * .5 + SPACE_SCALE)
const ESTATE_AMBIENT := .37
const ESTATE_SUN := .73
const ESTATE_FILL := .28
const ESTATE_TOP := 5.2      # highest finial on a domed district
const FOCUS_HEIGHT := 0.72
const WALK_SPEED := 3.15
const WALK_MAX_SPEED := 5.2 * SPACE_SCALE

# Same layout as saina-estate.gd CELLS (Vector2i list, 23 districts).
const CELLS := [Vector2i(2,4),Vector2i(2,2),Vector2i(1,1),Vector2i(3,1),Vector2i(0,1),Vector2i(4,3),Vector2i(3,2),Vector2i(1,2),Vector2i(0,0),Vector2i(4,4),Vector2i(1,0),Vector2i(3,0),Vector2i(4,0),Vector2i(0,3),Vector2i(4,1),Vector2i(0,2),Vector2i(0,4),Vector2i(1,3),Vector2i(2,0),Vector2i(3,4),Vector2i(2,5),Vector2i(4,5),Vector2i(2,3)]

const ROOFED := [1, 2, 3, 4, 5, 6, 7, 8, 10, 11, 12, 13, 14, 15, 17, 18]

var surface: SubViewport
var viewport_image: TextureRect
var zone_backdrop: ColorRect
var zone_plate: TextureRect
var zone_plate_room := -1
var zone_art_size := Vector2.ZERO
var zone_condition := Color.WHITE
var estate_environment: Environment
var room_light_amounts: Dictionary = {}
var camera: Camera3D
var stage: Node3D
var sun: DirectionalLight3D
var fill: DirectionalLight3D
var rim: DirectionalLight3D
var ground: Node3D
var neighbourhood: Node3D
var garden_dressing: Node3D
var districts: Node3D
var prop_layer: Node3D
var lanterns: Node3D
var avatar: Node3D
var avatar_shadow: Sprite3D
var avatar_animation: AnimationPlayer
var avatar_heading := .38
var walk_speed := 0.0
var walking := false
var route_points: Array[Vector3] = []
var route_index := 0
var route_done: Callable
var passages := Passages.new()
# 30 degrees of yaw keeps both wings readable; a 45 degree elevation lets the eye
# look into the rooms instead of bouncing off the 2.4 m back walls, and it needs
# less vertical room on a 900x500 window than a steeper view.
var view_yaw := ZonePlates.YAW
var view_pitch := ZonePlates.PITCH
var distance := 30.0 * SPACE_SCALE
var overview_zoom := 1.0
var base_ortho := ORTHO_SIZE  # vertical world size that frames the estate at 1x
var frame_bias := 1.3         # screen-up shift of the estate centre, in world units
var _wake_time := 0.0
var _wake_timer := false
var focus := Vector3(0, FOCUS_HEIGHT, 0)
var room_nodes: Array[Node3D] = []
var world_ready := false
var selected_room := -1
var time_of_day := .5
var preview_mode := false
var preview_pivot: Node3D
var preview_spin := 0.0
var preview_library: Node3D
var preview_aim := Vector3.ZERO
var preview_extent := 1.0

func _ready() -> void:
	# main.gd positions this node with place(); anchoring the root to full rect
	# would override that and stretch the estate over the menus.
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	if preview_mode:
		_build_preview()
		return
	surface = SubViewport.new()
	surface.size = Vector2i(1280, 760)
	surface.transparent_bg = true
	surface.own_world_3d = true
	surface.msaa_3d = Viewport.MSAA_2X
	# Render on demand: the estate is static most of the time, and a 1280x760 MSAA
	# viewport at 60 fps is exactly the kind of cost that drains a phone battery.
	surface.render_target_update_mode = SubViewport.UPDATE_ONCE
	if DisplayServer.get_name() == "headless":
		surface.size = Vector2i(640, 380)
	add_child(surface)
	_setup_zone_plate()
	viewport_image = TextureRect.new()
	viewport_image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	viewport_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	viewport_image.stretch_mode = TextureRect.STRETCH_SCALE
	viewport_image.texture = surface.get_texture()
	add_child(viewport_image)
	viewport_image.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	stage = Node3D.new()
	stage.name = "EstateStage"
	surface.add_child(stage)
	_build_environment()
	_build_camera()

	ground = GROUND.instantiate()
	ground.scale = FLOOR_SCALE
	stage.add_child(ground)
	EstateLook.paint(ground)
	neighbourhood = EstateLook.build_context()
	neighbourhood.scale = FLOOR_SCALE
	stage.add_child(neighbourhood)
	districts = DISTRICTS.instantiate()
	stage.add_child(districts)
	prop_layer = Node3D.new()
	prop_layer.name = "Props"
	stage.add_child(prop_layer)
	lanterns = Node3D.new()
	lanterns.name = "Lanterns"
	stage.add_child(lanterns)
	_build_lanterns()

	# One shared copy of the prop library; every purchase clones a node from it.
	# Parked off the estate (not just hidden) because its meshes would still cost
	# draw-call setup on every frame at the origin.
	var library := PROPS.instantiate()
	library.visible = false
	library.position = Vector3(0, -80, 0)
	stage.add_child(library)
	set_meta("prop_library", library)

	_place_districts()
	garden_dressing = GardenDressing.new()
	stage.add_child(garden_dressing)
	garden_dressing.populate(CELLS, EstateLook.GARDEN_AREAS, view_yaw)
	_build_avatar()
	world_ready = true
	base_ortho = framing_size()
	apply_camera()

# ------------------------------------------------------------------ preview
func _build_preview() -> void:
	preview_aim = Vector3.ZERO
	surface = SubViewport.new()
	surface.size = Vector2i(maxi(96, int(size.x)), maxi(96, int(size.y)))
	surface.transparent_bg = true
	surface.own_world_3d = true
	surface.msaa_3d = Viewport.MSAA_2X
	surface.render_target_update_mode = SubViewport.UPDATE_ALWAYS  # live turntable
	add_child(surface)
	viewport_image = TextureRect.new()
	viewport_image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	viewport_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	viewport_image.stretch_mode = TextureRect.STRETCH_SCALE
	viewport_image.texture = surface.get_texture()
	add_child(viewport_image)
	viewport_image.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stage = Node3D.new()
	surface.add_child(stage)
	# A flat studio tone, not a sky: the preview sits inside a cream dialogue
	# card, and a sky dome behind a 1 m vase reads as a bug.
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#f3e6cd")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#fff0d4")
	env.ambient_light_energy = 1.05
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = .5
	world.environment = env
	stage.add_child(world)
	var key := DirectionalLight3D.new()
	key.light_color = Color("#fff0d2")
	key.light_energy = 1.5
	key.rotation_degrees = Vector3(-48, -40, 0)
	key.shadow_enabled = true
	stage.add_child(key)
	var bounce := DirectionalLight3D.new()
	bounce.light_color = Color("#a8d8ff")
	bounce.light_energy = .5
	bounce.rotation_degrees = Vector3(-20, 145, 0)
	stage.add_child(bounce)
	preview_pivot = Node3D.new()
	stage.add_child(preview_pivot)
	preview_library = PROPS.instantiate()
	preview_library.visible = false
	preview_library.position = Vector3(0, -80, 0)
	stage.add_child(preview_library)
	camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 1.9
	camera.current = true
	stage.add_child(camera)
	_apply_preview_camera()

func show_prop(index: int, tint: Color = Color.WHITE) -> void:
	if preview_pivot == null:
		return
	for child in preview_pivot.get_children():
		child.queue_free()
	if index < 0 or preview_library == null:
		return
	var source := _find_prop(preview_library, index)
	if source == null:
		return
	var node := source.duplicate()
	preview_pivot.add_child(node)
	EstateLook.paint_furniture(node, tint)
	_fit_preview(node)

func _fit_preview(node: Node3D) -> void:
	# A rug is 3 cm tall and a canopy is 2.5 m: one fixed camera size would show
	# either a postage stamp or a slice. Centre the prop on the pivot and frame its
	# real bounds, so the turntable always fills the little card window.
	var bounds := _prop_bounds(node)
	preview_extent = maxf(maxf(bounds.size.x, bounds.size.y), bounds.size.z)
	node.position = -bounds.get_center()
	_apply_preview_camera()

func _apply_preview_camera() -> void:
	if camera == null:
		return
	var extent := maxf(preview_extent, .3)
	var aspect := 1.0
	if surface != null:
		aspect = float(surface.size.x) / maxf(float(surface.size.y), 1.0)
	# size is the vertical span, so a narrow window needs a bigger one for width
	camera.size = maxf(extent * 1.3, extent * 1.3 / maxf(aspect, .2))
	camera.position = preview_aim + Vector3(2.5, 2.2, 3.3).normalized() * (extent * 2.0 + 3.0)
	camera.look_at(preview_aim, Vector3.UP)

func _prop_bounds(node: Node) -> AABB:
	var bounds := AABB()
	var found := false
	for mesh in _all_meshes(node):
		var box: AABB = mesh.transform * mesh.get_aabb()
		bounds = box if not found else bounds.merge(box)
		found = true
	return bounds

func _find_prop(root: Node, index: int) -> Node3D:
	for child in root.get_children():
		if child is Node3D and child.name.begins_with("prop_%03d" % index):
			return child
		var nested := _find_prop(child, index)
		if nested != null:
			return nested
	return null

func _process_preview(delta: float) -> void:
	preview_spin += delta * .55
	if preview_pivot != null:
		preview_pivot.rotation.y = preview_spin

# ------------------------------------------------------------------ setup
func _build_environment() -> void:
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var pan := ProceduralSkyMaterial.new()
	pan.sky_top_color = Color("#3f7fb4")
	pan.sky_horizon_color = Color("#f6d9a8")
	pan.ground_horizon_color = Color("#e9c690")
	pan.ground_bottom_color = Color("#8b7a5f")
	pan.sun_angle_max = 22.0
	pan.sun_curve = .12
	sky.sky_material = pan
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#f0e5d7")
	env.ambient_light_energy = ESTATE_AMBIENT
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	# SSAO is desktop-only and unsupported on Compatibility; keep it off and let
	# the directional shadow do the grounding work.
	env.ssao_enabled = false
	env.glow_enabled = false
	env.glow_intensity = .38
	env.glow_bloom = .06
	env.glow_hdr_threshold = 1.0
	env.fog_enabled = true
	env.fog_light_color = Color("#f3dcb2")
	env.fog_density = .00055
	env.fog_sky_affect = .25
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.09
	env.adjustment_contrast = 1.07
	world.environment = env
	estate_environment = env
	stage.add_child(world)

	sun = DirectionalLight3D.new()
	sun.light_color = Color("#ffe8ca")
	sun.light_energy = ESTATE_SUN
	sun.rotation_degrees = Vector3(-52, -38, 0)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = distance + 36.0
	sun.directional_shadow_blend_splits = true
	stage.add_child(sun)
	fill = DirectionalLight3D.new()
	fill.light_color = Color("#c8deed")
	fill.light_energy = ESTATE_FILL
	fill.rotation_degrees = Vector3(-18, 132, 0)
	stage.add_child(fill)
	rim = DirectionalLight3D.new()
	rim.light_color = Color("#ffc98a")
	rim.light_energy = .12
	rim.rotation_degrees = Vector3(-30, 155, 0)
	stage.add_child(rim)

func _build_camera() -> void:
	camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = ORTHO_SIZE
	camera.near = .1
	camera.far = 220.0
	camera.current = true
	stage.add_child(camera)

func _build_avatar() -> void:
	avatar = Node3D.new()
	avatar.name = "Saina"
	stage.add_child(avatar)
	var model := AvatarModel.scene().instantiate()
	if AvatarModel.preview_requested() and model.scene_file_path == AvatarModel.PREVIEW_PATH:
		avatar.rotation.y = avatar_heading
	else:
		model.rotation.y = avatar_heading
	avatar.add_child(model)
	avatar_shadow = PhotoFurniture.make_shadow(10)
	avatar_shadow.scale *= .72
	avatar.add_child(avatar_shadow)
	avatar_animation = model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if is_instance_valid(avatar_animation):
		for name in [&"Walk", &"Idle"]:
			if avatar_animation.has_animation(name):
				avatar_animation.get_animation(name).loop_mode = Animation.LOOP_LINEAR
		avatar_animation.play(&"Idle")
	place_home_avatar(0)

func place_home_avatar(room: int) -> void:
	if is_instance_valid(avatar) and room >= 0 and room < CELLS.size() and not walking:
		avatar.position = Passages.room_stop(CELLS[room]) + Vector3.UP * AVATAR_FOOT
		refresh_render()

# ------------------------------------------------------------------ districts
func _place_districts() -> void:
	room_nodes.clear()
	var by_prefix: Dictionary = {}
	for node: Node3D in districts.get_children():
		# The importer keeps the authoring name (e.g. district_01_hall),
		# rather than naming the node after the mesh resource (district_01).
		by_prefix[String(node.name).left(11)] = node
	for index in CELLS.size():
		var room: Node3D = by_prefix.get("district_%02d" % index)
		if room != null:
			room.position = district_origin(index)
			room.scale = FLOOR_SCALE
			EstateLook.paint(room, index)
			var furnishing := SetDressing.build(index, [], FLOOR_SCALE)
			if furnishing != null:
				furnishing.scale = Vector3.ONE / FLOOR_SCALE
				room.add_child(furnishing)
			Condition.add_memories(room, index, FLOOR_SCALE)
		else:
			push_error("Estate district %02d is missing its imported geometry" % index)
		room_nodes.append(room)

func set_renovation(room: int, fixed: bool, cleared: bool) -> void:
	var shell := room_nodes[room] as MeshInstance3D
	if shell == null:
		return
	Condition.apply(shell, room, fixed, float(room_light_amounts.get(room, 0.0)))
	var clutter := shell.get_node_or_null("WeatheredFurnishings") as Node3D
	if clutter == null and not cleared:
		clutter = Condition.clean_up_object(room)
		clutter.scale = Vector3.ONE / FLOOR_SCALE
		shell.add_child(clutter)
	if clutter != null:
		clutter.visible = not cleared
	refresh_render()


func renovation_point(room: int, repair: bool) -> Vector3:
	var root := room_nodes[room] as Node3D
	if not repair:
		var clutter := root.get_node_or_null("WeatheredFurnishings") as Node3D
		if clutter != null:
			return clutter.global_position + Vector3.UP * .14
	if room == 1:
		return district_origin(room) + Vector3(-.50, 1.15, -1.86) * FLOOR_SCALE
	return district_center(room) + Vector3.UP * .25


func show_room_work(room: int, repair: bool) -> void:
	var model: Node3D
	if repair:
		var original := DISTRICTS.instantiate()
		model = original.get_child(room).duplicate() as Node3D
		original.free()
		model.scale = FLOOR_SCALE
		EstateLook.paint(model, room)
		Condition.apply(model, room, true, 0.0)
	else:
		model = Condition.clean_up_object(room, true)
	model.position = Vector3.ZERO
	preview_pivot.add_child(model)
	_fit_preview(model)
	surface.render_target_update_mode = SubViewport.UPDATE_ONCE


func district_origin(index: int) -> Vector3:
	return Passages.room_origin(CELLS[index])

func district_center(index: int) -> Vector3:
	return district_origin(index) + Vector3(0, FOCUS_HEIGHT, 0)

func screen_point(world: Vector3) -> Vector2:
	# Return render-surface pixels. Callers painting over the texture apply its
	# scale. A point behind the camera should never produce a visible hotspot.
	if camera == null or surface == null:
		return Vector2(-9999, -9999)
	if camera.is_position_behind(world):
		return Vector2(-9999, -9999)
	return camera.unproject_position(world)

# ------------------------------------------------------------------ props
func prop_source(index: int) -> Node3D:
	var library: Node3D = get_meta("prop_library")
	if library == null or index < 0:
		return null
	for child in library.get_children():
		if child.name.begins_with("prop_%03d" % index):
			return child
	return null

func add_prop(room: int, slot: int, prop_index: int, tint := 0.0) -> Node3D:
	var plate := PhotoFurniture.supports(prop_index)
	var source := prop_source(prop_index) if not plate else null
	if source == null and not plate:
		return null
	var node := Node3D.new()
	node.name = "Prop%d_%d" % [room, slot]
	if plate:
		node.add_child(PhotoFurniture.make_shadow(prop_index))
		var finish_sprite := PhotoFurniture.make_sprite(prop_index, tint)
		if prop_index == PhotoFurniture.FLOOR and room == 1:
			finish_sprite.texture = Condition.KILIM
			finish_sprite.pixel_size = 2.25 / Condition.KILIM.get_width()
			finish_sprite.shaded = true
			finish_sprite.modulate = finish_sprite.modulate.darkened(.18)
		node.add_child(finish_sprite)
	else:
		node.add_child(source.duplicate())
		node.scale = Vector3.ONE * prop_scale(prop_index)
		var finish := Color.WHITE if is_zero_approx(tint) else Color.from_hsv(fposmod(tint / 360.0, 1.0), .65, 1.0).lerp(Color.WHITE, .50)
		EstateLook.paint_furniture(node, finish)
	node.position = district_origin(room) + prop_spot(room, slot)
	node.set_meta(&"estate_room", room)
	node.set_meta(&"estate_slot", slot)
	node.set_meta(&"overview_position", node.position)
	prop_layer.add_child(node)
	node.visible = zone_plate_room < 0 or zone_plate_room == room
	if zone_plate_room == room:
		node.position = district_origin(room) + ZonePlates.slot_offset(slot, zone_art_size, room)
	refresh_render()
	return node

func prop_spot(room: int, slot: int) -> Vector3:
	# Mirrors saina-estate.gd prop_spots() but in world units (4x4 room).
	var layouts := [
		[Vector2(35,45),Vector2(120,45),Vector2(205,45),Vector2(40,155),Vector2(200,155)],
		[Vector2(112,109),Vector2(82,121),Vector2(68,111),Vector2(130,100),Vector2(175,63)],
		[Vector2(40,45),Vector2(120,40),Vector2(200,45),Vector2(45,150),Vector2(195,150)],
		[Vector2(40,45),Vector2(120,40),Vector2(200,45),Vector2(45,150),Vector2(195,150)],
		[Vector2(40,45),Vector2(120,40),Vector2(200,45),Vector2(45,150),Vector2(195,150)],
		[Vector2(40,45),Vector2(120,40),Vector2(200,45),Vector2(45,150),Vector2(195,150)],
		[Vector2(40,45),Vector2(120,40),Vector2(200,45),Vector2(45,150),Vector2(195,150)],
		[Vector2(40,45),Vector2(120,40),Vector2(200,45),Vector2(45,150),Vector2(195,150)],
		[Vector2(40,45),Vector2(120,40),Vector2(200,45),Vector2(45,150),Vector2(195,150)],
		[Vector2(35,45),Vector2(120,45),Vector2(205,45),Vector2(40,155),Vector2(200,155)],
		[Vector2(65,65),Vector2(185,45),Vector2(35,145),Vector2(200,95),Vector2(105,45)],
		[Vector2(55,65),Vector2(95,105),Vector2(190,35),Vector2(120,85),Vector2(205,125)],
		[Vector2(40,45),Vector2(120,40),Vector2(200,45),Vector2(45,150),Vector2(195,150)],
		[Vector2(40,45),Vector2(120,40),Vector2(200,45),Vector2(45,150),Vector2(195,150)],
		[Vector2(40,45),Vector2(120,40),Vector2(200,45),Vector2(45,150),Vector2(195,150)],
		[Vector2(40,45),Vector2(120,40),Vector2(200,45),Vector2(45,150),Vector2(195,150)],
		[Vector2(35,45),Vector2(120,45),Vector2(205,45),Vector2(40,155),Vector2(200,155)],
		[Vector2(40,45),Vector2(120,40),Vector2(200,45),Vector2(45,150),Vector2(195,150)],
		[Vector2(40,45),Vector2(120,40),Vector2(200,45),Vector2(45,150),Vector2(195,150)],
		[Vector2(35,45),Vector2(120,45),Vector2(205,45),Vector2(40,155),Vector2(200,155)],
		[Vector2(35,45),Vector2(120,45),Vector2(205,45),Vector2(40,155),Vector2(200,155)],
		[Vector2(35,45),Vector2(120,45),Vector2(205,45),Vector2(40,155),Vector2(200,155)],
		[Vector2(35,45),Vector2(120,45),Vector2(205,45),Vector2(40,155),Vector2(200,155)],
	]
	var list: Array = layouts[clampi(room, 0, layouts.size() - 1)]
	var pick: Vector2 = list[clampi(slot, 0, list.size() - 1)]
	# 220-unit room depth maps to the 4 unit district floor.
	return Vector3(pick.x / 220.0 * ROOM_SIZE - ROOM_SIZE * .5, 0.0,
			pick.y / 220.0 * ROOM_SIZE - ROOM_SIZE * .5)

func prop_scale(prop_index: int) -> float:
	# Every prop was authored close to life size on a 4 unit room. Floor pieces stay
	# flat; furniture taller than the room wall gets pulled down a little.
	var props: Dictionary = PROP_INFO.data
	var info: Dictionary = props.get(str(prop_index), {})
	var height := float(info.get("height", 1.0))
	if height < .1:
		return 1.6      # rugs and tiles read better slightly oversized
	if height > 2.0:
		return .82      # canopies and doors stop poking through the roof
	return 1.0

func clear_props() -> void:
	for child in prop_layer.get_children():
		child.queue_free()
	refresh_render()

func _all_meshes(node: Node) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	if node is MeshInstance3D:
		out.append(node)
	for child in node.get_children():
		out.append_array(_all_meshes(child))
	return out

# ------------------------------------------------------------------ lanterns
func _build_lanterns() -> void:
	# Warm point lights per district. Godot's GL Compatibility renderer allows a
	# handful of omni lights, so only roofed rooms get one and the rest share the
	# directional sun.
	for index in CELLS.size():
		if not index in ROOFED:
			continue
		var lamp := OmniLight3D.new()
		lamp.light_color = Color("#ffc479")
		lamp.light_energy = .37
		lamp.omni_range = 3.6
		lamp.position = district_origin(index) + Vector3(0, 1.85, 0)
		lanterns.add_child(lamp)
	var pool := OmniLight3D.new()
	pool.light_color = Color("#8fd6e8")
	pool.light_energy = .35
	pool.omni_range = 5.0
	pool.position = Vector3(0, 1.0, 0)
	lanterns.add_child(pool)

func set_room_light(amount: float, room: int) -> void:
	room_light_amounts[room] = amount
	if room == zone_plate_room and zone_plate_room >= 0:
		_paint_zone_plate()
	refresh_render()
	if room < 0 or room >= room_nodes.size():
		return
	var holder := room_nodes[room]
	if holder == null:
		return
	_set_darkness(holder, amount)

func _set_darkness(node: Node, amount: float) -> void:
	# Every surface needs its own override material because the imported GLB
	# materials are shared between districts. Those overrides are created once and
	# then only recoloured: the lantern tween runs this every frame.
	if node is MeshInstance3D:
		var mesh_instance := node as MeshInstance3D
		var tint := Color(1.0 - amount * .62, 1.0 - amount * .58, 1.0 - amount * .48)
		var count := mesh_instance.mesh.get_surface_count() if mesh_instance.mesh else 0
		for surface in count:
			var material := mesh_instance.get_surface_override_material(surface)
			if material == null or not material is StandardMaterial3D:
				if is_zero_approx(amount):
					continue   # fully lit and untouched: leave the imported material alone
				material = StandardMaterial3D.new()
				material.vertex_color_use_as_albedo = true
				material.roughness = .85
				mesh_instance.set_surface_override_material(surface, material)
			var style := material as StandardMaterial3D
			var original: Color = style.get_meta(&"estate_base_color", Color.WHITE)
			style.albedo_color = original * tint
	for child in node.get_children():
		_set_darkness(child, amount)

# ------------------------------------------------------------ close room art
func _setup_zone_plate() -> void:
	zone_backdrop = ColorRect.new()
	zone_backdrop.hide()
	zone_backdrop.color = Color("#101c1a")
	zone_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(zone_backdrop)
	zone_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	zone_plate = TextureRect.new()
	zone_plate.hide()
	zone_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	zone_plate.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	zone_plate.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	zone_plate.stretch_mode = TextureRect.STRETCH_SCALE
	add_child(zone_plate)

func has_zone_plate(room: int) -> bool:
	var path := ZonePlates.path_for(room)
	return not path.is_empty() and ResourceLoader.exists(path, "Texture2D")

func show_zone_plate(room: int, repaired: bool, cleared: bool) -> bool:
	if not world_ready or walking or not has_zone_plate(room):
		return false
	var texture := ResourceLoader.load(ZonePlates.path_for(room), "Texture2D") as Texture2D
	if texture == null:
		return false
	zone_plate.texture = texture
	zone_plate_room = room
	zone_art_size = ZonePlates.world_size(texture.get_size(), Passages.AUTHORED_ROOM_SIZE, room)
	# Architecture is visible before repair, but never bakes in future purchases.
	zone_condition = Color.WHITE if cleared else (Color("#e0d8cc") if repaired else Color("#ada192"))
	_paint_zone_plate()
	_apply_zone_visibility()
	view_yaw = ZonePlates.YAW
	view_pitch = ZonePlates.PITCH
	var origin := district_origin(room)
	focus = Vector3(origin.x, FOCUS_HEIGHT, origin.z)
	frame_bias = zone_art_size.y * (ZonePlates.anchor_for(room).y - .5) - FOCUS_HEIGHT * cos(view_pitch)
	overview_zoom = 1.0
	base_ortho = ZonePlates.fit_ortho(zone_art_size, size)
	apply_camera()
	return true

func _paint_zone_plate() -> void:
	var dim := clampf(float(room_light_amounts.get(zone_plate_room, 0.0)), 0.0, .6)
	zone_plate.modulate = zone_condition * Color(1.0 - dim * .64, 1.0 - dim * .59, 1.0 - dim * .52, 1.0)

func _apply_zone_visibility() -> void:
	var active := zone_plate_room >= 0
	zone_backdrop.visible = active
	zone_plate.visible = active
	ground.visible = not active
	neighbourhood.visible = not active
	garden_dressing.visible = not active
	# The transparent live viewport sits in front of the art. Avoid drawing
	# the 3D sky or old room shells over the art; leave actor, effects and props.
	estate_environment.background_mode = Environment.BG_CLEAR_COLOR if active else Environment.BG_SKY
	# Bloom, distance fog and tone mapping are right for the 3D overview, but
	# bleach the authored colors when compositing a lit actor on transparent art.
	estate_environment.fog_enabled = not active
	estate_environment.glow_enabled = false
	estate_environment.adjustment_enabled = not active
	estate_environment.tonemap_mode = Environment.TONE_MAPPER_LINEAR if active else Environment.TONE_MAPPER_FILMIC
	estate_environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY if active else Environment.AMBIENT_SOURCE_COLOR
	estate_environment.ambient_light_energy = .44 if active else ESTATE_AMBIENT
	sun.light_energy = .77 if active else ESTATE_SUN
	fill.light_energy = .36 if active else ESTATE_FILL
	lanterns.visible = not active
	if is_instance_valid(avatar):
		avatar.scale = Vector3.ONE * (ZonePlates.HERO_ACTOR_SCALE if active else 1.0)
		avatar_shadow.visible = true
		if active and not walking:
			avatar.position = district_origin(zone_plate_room) + ZonePlates.avatar_offset(zone_art_size, zone_plate_room) + Vector3.UP * AVATAR_FOOT
	for room_node in room_nodes:
		if is_instance_valid(room_node):
			room_node.visible = not active
	for prop: Node3D in prop_layer.get_children():
		var room := int(prop.get_meta(&"estate_room", -1))
		prop.visible = not active or room == zone_plate_room
		if active and room == zone_plate_room:
			prop.position = district_origin(room) + ZonePlates.slot_offset(int(prop.get_meta(&"estate_slot", 0)), zone_art_size, room)
		elif prop.has_meta(&"overview_position"):
			prop.position = prop.get_meta(&"overview_position")

func _sync_zone_plate() -> void:
	if zone_plate_room < 0 or surface.size.x < 1 or surface.size.y < 1:
		return
	var surface_to_control := size / Vector2(surface.size)
	var anchor := screen_point(district_origin(zone_plate_room)) * surface_to_control
	var pixel_scale := surface_to_control * float(surface.size.y) / maxf(camera.size, .001)
	var rect := ZonePlates.draw_rect(anchor, zone_art_size, pixel_scale, zone_plate_room)
	zone_plate.position = rect.position
	zone_plate.size = rect.size

# ------------------------------------------------------------------ camera
func framing_size() -> float:
	# Orthographic size is the *vertical* world span. On a 900x500 window that
	# leaves only 1.8x as much horizontally, and the projected footprint of an
	# isometric estate is wider than it is tall, so the fit has to be solved from
	# the real corners instead of a constant: project the eight box corners of the
	# plot into camera space and take the larger of the two required spans.
	var viewport_px := surface.size if surface != null else Vector2i(900, 500)
	var aspect := float(viewport_px.x) / maxf(float(viewport_px.y), 1.0)
	var yaw := view_yaw
	var pitch := view_pitch
	var direction := Vector3(cos(pitch) * sin(yaw), sin(pitch), cos(pitch) * cos(yaw))
	var forward := -direction
	var right := forward.cross(Vector3.UP).normalized()
	var up := right.cross(forward).normalized()
	var min_x := INF
	var max_x := -INF
	var min_y := INF
	var max_y := -INF
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			for y in [0.0, ESTATE_TOP]:
				var point := Vector3(sx * ESTATE_HALF.x, y, sz * ESTATE_HALF.y)
				var px := point.dot(right)
				var py := point.dot(up)
				min_x = minf(min_x, px)
				max_x = maxf(max_x, px)
				min_y = minf(min_y, py)
				max_y = maxf(max_y, py)
	var needed_vertical := (max_y - min_y) * FRAME_MARGIN
	var needed_horizontal := (max_x - min_x) * FRAME_MARGIN / maxf(aspect, .2)
	# The estate is taller above the floor than below the focus point, so its
	# projected centre sits above the look-at point; remember the offset and aim
	# there instead, otherwise the domes clip at the top of the window.
	frame_bias = (max_y + min_y) * .5
	return maxf(maxf(needed_vertical, needed_horizontal), 6.0)

func refresh_render() -> void:
	# Any static visual change must ask the on-demand viewport for one more frame.
	if surface != null and not preview_mode:
		surface.render_target_update_mode = SubViewport.UPDATE_ONCE

func animate_for(seconds: float) -> void:
	# Tweens that move 3D nodes (a freshly placed prop, a lantern dimming) need
	# continuous frames while they run; static changes only need refresh_render().
	if surface == null or preview_mode or not is_inside_tree():
		return
	_wake_time = maxf(_wake_time, seconds)
	surface.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	if not _wake_timer:
		_wake_timer = true
		_run_wake_timer()

func _run_wake_timer() -> void:
	while _wake_time > 0.0:
		await get_tree().process_frame
		_wake_time -= get_process_delta_time()
	_wake_time = 0.0
	_wake_timer = false
	if walking:
		_wake_time = 2.0      # a long route outlived the first window; keep it alive
		_wake_timer = true
		_run_wake_timer()
		return
	refresh_render()

func apply_camera() -> void:
	if camera == null:
		return
	refresh_render()
	var direction := Vector3(cos(view_pitch) * sin(view_yaw), sin(view_pitch), cos(view_pitch) * cos(view_yaw))
	var forward := -direction
	var right := forward.cross(Vector3.UP).normalized()
	var up := right.cross(forward).normalized()
	var aim := focus + up * frame_bias
	camera.position = aim + direction * distance
	camera.look_at(aim, Vector3.UP)
	camera.size = base_ortho / maxf(overview_zoom, .05)
	# Keep the orthographic shadow splits near the visible slice of the estate.
	# The camera itself sits back far enough to clear the entire expanded map.
	camera.near = maxf(.1, distance - camera.size * 1.8 - ESTATE_TOP)
	sun.directional_shadow_max_distance = distance + camera.size * 1.05 + ESTATE_TOP
	_sync_zone_plate()

func room_zoom() -> float:
	var aspect := size.x / maxf(size.y, 1.0)
	var floor_width := ROOM_SIZE * (absf(cos(view_yaw)) + absf(sin(view_yaw)))
	return base_ortho * aspect * SCREEN_WIDTHS_PER_ROOM / floor_width


func maximum_zoom() -> float:
	return PLATE_MAX_ZOOM if zone_plate_room >= 0 else room_zoom() * DETAIL_WIDTHS_PER_ROOM / SCREEN_WIDTHS_PER_ROOM


func set_zoom(value: float) -> void:
	overview_zoom = clampf(value, .55, maximum_zoom())
	apply_camera()

func zoom_by(amount: float) -> void:
	set_zoom(overview_zoom + amount)

func restore_overview() -> void:
	if zone_plate_room >= 0:
		var last_room := zone_plate_room
		zone_plate_room = -1
		zone_plate.texture = null
		_apply_zone_visibility()
		place_home_avatar(last_room)
	frame_bias = 1.3
	overview_zoom = 1.0
	view_yaw = ZonePlates.YAW
	view_pitch = ZonePlates.PITCH
	focus = Vector3(0, FOCUS_HEIGHT, 0)
	base_ortho = framing_size()
	apply_camera()

func pan(offset: Vector2) -> void:
	var right := Vector3(cos(view_yaw), 0, -sin(view_yaw))
	var near := Vector3(sin(view_yaw), 0, cos(view_yaw))
	var world_per_pixel := camera.size / maxf(size.y, 1.0)
	focus -= world_per_pixel * (right * offset.x + near * offset.y / sin(view_pitch))
	var centre := district_origin(zone_plate_room) if zone_plate_room >= 0 else Vector3.ZERO
	var edge := 5.0 if zone_plate_room >= 0 else 16.0 * SPACE_SCALE
	focus.x = clampf(focus.x, centre.x - edge, centre.x + edge)
	focus.z = clampf(focus.z, centre.z - edge, centre.z + edge)
	focus.y = FOCUS_HEIGHT
	apply_camera()

func frame_room(zoom: float) -> void:
	frame_bias = 0.0
	overview_zoom = zoom
	follow(walking_position() - Vector3(0, 0, .35))

func orbit(delta_yaw: float, delta_pitch: float) -> void:
	if zone_plate_room >= 0:
		return # Art has one authored isometric angle.
	view_yaw += delta_yaw
	view_pitch = clampf(view_pitch + delta_pitch, .38, 1.32)
	base_ortho = framing_size()
	apply_camera()

func follow(point: Vector3) -> void:
	focus = Vector3(point.x, FOCUS_HEIGHT, point.z)
	apply_camera()

func set_viewport_size(new_size: Vector2) -> void:
	if surface == null:
		return
	refresh_render()
	if new_size.x < 2.0 or new_size.y < 2.0:
		return
	var floor_size := 96 if preview_mode else 320
	var pixel_ratio := 1.0
	if not preview_mode and DisplayServer.get_name() != "headless":
		var window_px := Vector2(get_window().size)
		pixel_ratio = clampf(minf(window_px.x / new_size.x, window_px.y / new_size.y), .72, 1280.0 / maxf(new_size.x, 900.0))
	var px := Vector2i(maxi(floor_size, int(new_size.x * pixel_ratio)), maxi(96 if preview_mode else 200, int(new_size.y * pixel_ratio)))
	if surface.size != px:
		surface.size = px
		if world_ready:
			var previous_span := base_ortho
			var previous_bias := frame_bias
			base_ortho = ZonePlates.fit_ortho(zone_art_size, size) if zone_plate_room >= 0 else framing_size()
			if overview_zoom > 1.01:
				frame_bias = previous_bias
				overview_zoom *= base_ortho / maxf(previous_span, .01)
			apply_camera()

func _notification(what: int) -> void:
	if what != NOTIFICATION_RESIZED or surface == null:
		return
	if preview_mode:
		set_viewport_size(size)
		_apply_preview_camera()
		return
	set_viewport_size(size)

func walking_position() -> Vector3:
	return avatar.position if is_instance_valid(avatar) else Vector3.ZERO

func set_selection(room: int) -> void:
	selected_room = room

# ------------------------------------------------------------------ walking
func walk(origin: int, destination: int, done: Callable = Callable()) -> void:
	if walking:
		return
	if not world_ready or origin < 0 or destination < 0 or origin >= CELLS.size() or destination >= CELLS.size():
		if done.is_valid():
			done.call()
		return
	route_points = build_route(origin, destination)
	route_index = 0
	route_done = done
	walking = route_points.size() > 1
	if not walking:
		_finish_walk()
		return
	# Keep Saina's exact prior position. Only a genuine gap from the entry
	# marker is inserted; the first frame must never put her outside the room.
	if avatar.position.distance_to(route_points[0] + Vector3.UP * AVATAR_FOOT) < .01:
		route_index = 1
	var total := 0.0
	for i in range(1, route_points.size()):
		total += route_points[i - 1].distance_to(route_points[i])
	walk_speed = clampf(total / 6.5, WALK_SPEED, WALK_MAX_SPEED)
	surface.render_target_update_mode = SubViewport.UPDATE_ALWAYS

const AVATAR_FOOT := .027

func build_route(origin: int, destination: int) -> Array[Vector3]:
	if origin < 0 or destination < 0 or origin >= CELLS.size() or destination >= CELLS.size():
		return []
	return passages.route(CELLS[origin], CELLS[destination])

func _finish_walk() -> void:
	walking = false
	refresh_render()
	var finished := route_done
	route_done = Callable()
	if finished.is_valid():
		finished.call()

func is_walking() -> bool:
	return walking

func _process(delta: float) -> void:
	if preview_mode:
		_process_preview(delta)
		return
	if is_instance_valid(avatar_animation):
		var next: StringName = &"Walk" if walking else &"Idle"
		if avatar_animation.current_animation != next:
			avatar_animation.play(next, .22)
	if not walking:
		return
	# Walking is the one time the estate animates, so keep the on-demand viewport
	# awake for the whole route instead of ticking it manually per step.
	surface.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var remaining := walk_speed * delta
	while remaining > .0001 and route_index < route_points.size():
		var target := route_points[route_index] + Vector3.UP * AVATAR_FOOT
		var step := target - avatar.position
		var length := step.length()
		if length > .001:
			avatar.rotation.y = atan2(step.x, step.z)
		if length <= remaining:
			avatar.position = target
			route_index += 1
			remaining -= length
		else:
			avatar.position = avatar.position.move_toward(target, remaining)
			remaining = 0.0
	# One fixed camera orientation, centred on Saina. Hold that framing on
	# arrival; manual scrolling/zoom is available again when she stops.
	frame_bias = 0.0
	overview_zoom = lerpf(overview_zoom, room_zoom(), 1.0 - exp(-delta * 7.0))
	var point := avatar.position
	var aim := Vector3(point.x, FOCUS_HEIGHT, point.z)
	focus = focus.lerp(aim, 1.0 - exp(-delta * 12.0))
	apply_camera()
	if route_index == route_points.size():
		_finish_walk()
