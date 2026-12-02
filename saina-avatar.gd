extends Control

const AvatarModel := preload("res://saina-avatar-model.gd")
const CAMERA_YAW = PI / 4.0
const VIEW_SIZE = Vector2i(320, 320)
var body: Node3D
var animation: AnimationPlayer
var heading := .38
var target_heading := .38
var stride_speed := 1.0
var target_speed := 1.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var surface := SubViewport.new()
	surface.size = VIEW_SIZE
	surface.transparent_bg = true
	surface.own_world_3d = true
	surface.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	if DisplayServer.get_name() != "headless":
		surface.msaa_3d = Viewport.MSAA_2X
	add_child(surface)
	var stage := Node3D.new()
	surface.add_child(stage)
	var sky := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_CLEAR_COLOR
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("#fff0df")
	environment.ambient_light_energy = .72
	sky.environment = environment
	stage.add_child(sky)
	var key := DirectionalLight3D.new()
	key.light_color = Color("#ffe4c2")
	key.light_energy = 1.18
	key.rotation_degrees = Vector3(-51,-33,0)
	stage.add_child(key)
	var fill := DirectionalLight3D.new()
	fill.light_energy = .44
	fill.light_color = Color("#c7ebff")
	fill.rotation_degrees = Vector3(-24,135,0)
	stage.add_child(fill)
	var rim := DirectionalLight3D.new()
	rim.light_color = Color("#ffcd84")
	rim.light_energy = .42
	rim.rotation_degrees = Vector3(-35, 155, 0)
	stage.add_child(rim)
	body = AvatarModel.scene().instantiate()
	stage.add_child(body)
	body.rotation.y = heading + CAMERA_YAW
	animation = body.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if is_instance_valid(animation):
		for name in [&"Walk",&"Idle"]:
			if animation.has_animation(name):
				animation.get_animation(name).loop_mode = Animation.LOOP_LINEAR
		animation.play(&"Idle")
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 2.20
	stage.add_child(camera)
	var focus := Vector3(0, .87, 0)
	# Equal world-axis components give a 45° azimuth and 35.264° elevation.
	camera.position = focus + Vector3(3.1, 3.1, 3.1)
	camera.look_at(focus, Vector3.UP)
	camera.current = true
	var viewport_image := TextureRect.new()
	viewport_image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	viewport_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	viewport_image.texture = surface.get_texture()
	add_child(viewport_image)
	viewport_image.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func face(angle: float, snap: bool = false) -> void:
	target_heading = angle
	if snap:
		heading = angle
		if is_instance_valid(body):
			body.rotation.y = angle + CAMERA_YAW

func travel(active: bool, velocity: Vector2 = Vector2.ZERO) -> void:
	if velocity.length_squared() > .001:
		face(atan2(velocity.x,velocity.y*1.47))
	target_speed = clampf(Vector2(velocity.x,velocity.y*1.63).length()/48.0, .82, 1.65) if active else 1.0
	if not is_instance_valid(animation):
		return
	var next: StringName = &"Walk" if active else &"Idle"
	if animation.current_animation != next:
		animation.play(next,.24)
		stride_speed = target_speed

func _process(delta: float) -> void:
	if is_instance_valid(body):
		heading = lerp_angle(heading, target_heading, 1.0-exp(-delta*11.0))
		body.rotation.y = heading + CAMERA_YAW


	if is_instance_valid(animation):
		stride_speed = lerpf(stride_speed, target_speed, 1.0-exp(-delta*9.0))
		animation.speed_scale = stride_speed
