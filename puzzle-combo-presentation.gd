extends Node2D
## Presentation-only prelude for swapping two power pieces. Positions are local
## to the supplied overlay parent; do not mutate the board until play() returns.
## A single CanvasItem performs all drawing, with no physics or hit targets.

const DURATION := .60
const LIFT_END := .21
const ORBIT_END := .80
const MILK := Color("#fff9d8")
const GOLD := Color("#ffc96d")
const HONEY := Color("#eaa54b")
const ROSE := Color("#f487ad")

var _images: Array[Texture2D] = []
var _start: Array[Vector2] = []
var _rotations: Array[float] = []
var _pivot := Vector2.ZERO
var _center := Vector2.ZERO
var _phase := 0.0
var _size := 39.5
var _progress := 0.0


func play(layer: Control, a: Texture2D, b: Texture2D, from: Vector2, to: Vector2,
		rotation_a: float, rotation_b: float, gem_size: float) -> void:
	if not is_instance_valid(layer) or not layer.is_inside_tree() or a == null or b == null:
		free()
		return
	_images.assign([a, b])
	_start.assign([from, to])
	_rotations.assign([rotation_a, rotation_b])
	_pivot = (from + to) * .5
	_center = _pivot + Vector2.UP * gem_size * .76
	_phase = (from - _pivot).angle()
	_size = maxf(1.0, gem_size)
	name = "PowerComboAirOrbit"
	z_index = 9
	layer.add_child(self)
	var tween := create_tween()
	tween.set_trans(Tween.TRANS_LINEAR)
	tween.tween_method(_apply_progress, 0.0, 1.0, DURATION)
	await tween.finished
	hide()
	queue_free()


func _apply_progress(value: float) -> void:
	_progress = value
	queue_redraw()


func _pose(index: int, t: float) -> Vector2:
	var turn_t := clampf((t - LIFT_END) / (ORBIT_END - LIFT_END), 0.0, 1.0)
	# Uniform enough to visibly complete a full orbit, with a small ease at its ends.
	var cycles := lerpf(turn_t, smoothstep(0.0, 1.0, turn_t), .24)
	var angle := _phase + PI * float(index) + TAU * cycles
	var rise := 1.0 - pow(1.0 - clampf(t / LIFT_END, 0.0, 1.0), 2.8)
	var snap := smoothstep(ORBIT_END, 1.0, t)
	var stretch := .75 + .06 * sin(PI * turn_t)
	var field := Vector2(cos(angle), sin(angle) * .82) * (_size * stretch)
	return _start[index].lerp(_center + field, rise).lerp(_center, .91 * snap)


func _piece(index: int, p: Vector2, t: float, fade: float) -> void:
	var airborne := smoothstep(.015, LIFT_END, t)
	var contact := smoothstep(.83, 1.0, t)
	var t_depth := clampf((p.y - _center.y) / (_size * .72), -1.0, 1.0)
	var puff := sin(PI * clampf(t / LIFT_END, 0.0, 1.0)) * .105
	var scale_now := lerpf(1.0, 1.51 + t_depth * .08, airborne) + puff
	scale_now *= 1.0 - contact * .48
	var wiggle := sin(PI * 4.0 * t + PI * float(index)) * airborne * .18
	draw_set_transform(p, _rotations[index] + wiggle, Vector2.ONE * scale_now)
	var rect := Rect2(Vector2.ONE * (-_size * .5), Vector2.ONE * _size)
	draw_texture_rect(_images[index], rect, false, Color(1.0, 1.0, 1.0, fade))
	draw_set_transform(Vector2.ZERO)


func _ribbons(t: float, opacity: float) -> void:
	if opacity < .012:
		return
	for index in 2:
		var trail := PackedVector2Array()
		for i in 12:
			var u := float(i) / 11.0
			trail.append(_pose(index, maxf(0.0, t - (1.0 - u) * .142)))
		var honey := GOLD if index == 0 else ROSE
		draw_polyline(trail, Color("#6a3559", opacity * .24), 10.1, true)
		draw_polyline(trail, Color(honey, opacity * .46), 6.2, true)
		draw_polyline(trail, Color(MILK, opacity * .77), 2.3, true)
		for j in 3:
			var u := float(j + 1) / 4.0
			var sample := _pose(index, maxf(0.0, t - (.035 + .100 * u)))
			var offset := Vector2.from_angle(2.4 * float(j) + t * 9.0) * (4.0 + u * 7.0)
			_spark(sample + offset, (1.35 + .9 * u), MILK if j % 2 == 0 else honey, opacity * (.96 - .42*u))


func _vortex(t: float, alpha: float) -> void:
	if alpha < .012:
		return
	var radius := _size * (.92 + .16 * sin(PI * t))
	for ring in 3:
		var points := PackedVector2Array()
		var r := radius * (.87 + .16 * float(ring))
		var turn := t * TAU + float(ring) * 2.12
		for i in 22:
			var q := turn + float(i) / 21.0 * (TAU * (.60 + .04 * float(ring)))
			points.append(_center + Vector2(cos(q), sin(q) * .61) * r)
		var pigment := MILK if ring == 0 else HONEY if ring == 1 else ROSE
		draw_polyline(points, Color(pigment, alpha * (.48 - .10 * float(ring))), 2.15 if ring == 0 else 1.38, true)


func _spark(p: Vector2, extent: float, pigment: Color, alpha: float) -> void:
	var x := Vector2.RIGHT * extent
	var y := Vector2.UP * extent * 1.21
	draw_line(p-x, p+x, Color(pigment, alpha), 1.15, true)
	draw_line(p-y, p+y, Color(pigment, alpha), 1.15, true)


func _draw() -> void:
	if _images.size() != 2:
		return
	var t := _progress
	var takeoff := smoothstep(.02, .25, t)
	var finale := smoothstep(.84, 1.0, t)
	var live := 1.0 - smoothstep(.925, 1.0, t)
	var energy := takeoff * (1.0 - smoothstep(.66, .97, t))
	var p0 := _pose(0,t)
	var p1 := _pose(1,t)
	# Small floor shadows stay on the original baseline while the pieces lift.
	for p in [p0, p1]:
		var shadow := Vector2(p.x, _pivot.y + _size * .24)
		draw_set_transform(shadow, 0.0, Vector2(1.0, .34))
		draw_circle(Vector2.ZERO, _size * (.31 + .14 * takeoff), Color("#382448", .32 * takeoff * live), true, -1.0, true)
	draw_set_transform(Vector2.ZERO)
	draw_circle(_center, _size * .76, Color(HONEY, .10 * energy), true, -1.0, true)
	_vortex(t,energy)
	_ribbons(t,takeoff * (1.0 - finale))
	if p0.y > p1.y:
		_piece(1,p1,t,live)
		_piece(0,p0,t,live)
	else:
		_piece(0,p0,t,live)
		_piece(1,p1,t,live)
	# The narrow final collect cue finishes before real board FX take over.
	var cup := smoothstep(.82,.93,t) * (1.0-smoothstep(.94,1.0,t))
	if cup > .002:
		draw_circle(_center, _size * .17 * cup + 1.0, Color(MILK, cup * .91), true, -1.0, true)
		for i in 5:
			var a := TAU * float(i) / 5.0 + t
			var p := _center + Vector2.from_angle(a) * (_size * (.31 + .35 * finale))
			_spark(p, 1.8 + cup * 1.15, GOLD, .82 * cup)
