extends Node2D
## Short, presentation-only cinematic. Board centers are local to layer.
## Await play() before changing the board or starting the actual game effect.

const DURATION := .70
const WINDUP := .155
const APEX := .345
const CROSS := .640
const ARRIVE := .840
const RELEASE := .900
const PEARL := Color("#fff9d8")
const AMBER := Color("#ffd177")
const CHERRY := Color("#f792aa")
const SHADE := Color("#2a1538")
const NOSE_A := Vector2(-1.09, -.24)
const NOSE_B := Vector2(1.13, .14)
const TURN_A := Vector2(1.12, -.37)
const TURN_B := Vector2(-1.00, .24)
const SEAL_A := Vector2(.31, .06)
const SEAL_B := Vector2(-.33, -.115)

var _images: Array[Texture2D] = []
var _start: Array[Vector2] = []
var _rotations: Array[float] = []
var _base := Vector2.ZERO
var _focus := Vector2.ZERO
var _span := Vector2.ZERO
var _farthest := 1200.0
var _size := 39.5
var _progress := 0.0
var _mirror := 1.0
var _mega := false


func play(layer: Control, a: Texture2D, b: Texture2D, from: Vector2, to: Vector2,
		rotation_a: float, rotation_b: float, gem_size: float, mega: bool = false) -> void:
	if not is_instance_valid(layer) or not layer.is_inside_tree() or a == null or b == null:
		free()
		return
	_images.assign([a, b])
	_start.assign([from, to])
	_rotations.assign([rotation_a, rotation_b])
	_base = (from + to) * .5
	_span = to - from
	_size = maxf(1.0, gem_size)
	_mega = mega
	_mirror = -1.0 if _span.x < -.5 or (absf(_span.x) <= .5 and _span.y < 0.0) else 1.0
	_focus = _base + Vector2.UP * _size * (1.11 if layer.size.y <= 1.0 or _base.y > _size * 1.7 else .66)
	_farthest = maxf(900.0, layer.size.length() + _focus.length())
	name = "PowerComboAirOrbit"
	z_index = 9
	layer.add_child(self)
	var tween := create_tween().set_trans(Tween.TRANS_LINEAR)
	tween.tween_method(_apply_progress, 0.0, 1.0, DURATION)
	await tween.finished
	hide()
	queue_free()


func _apply_progress(t: float) -> void:
	_progress = t
	queue_redraw()


func _unit(t: float, from: float, to: float) -> float:
	return clampf((t - from) / (to - from), 0.0, 1.0)


func _world(v: Vector2) -> Vector2:
	return _focus + Vector2(v.x * _mirror, v.y) * (_size * (1.08 if _mega else 1.0))


func _wind(index: int, t: float) -> Vector2:
	var s := smoothstep(0.0, WINDUP, t)
	var outward := (_start[index] - _base).normalized()
	return _start[index] + _size * s * (Vector2.DOWN * .095 + outward * .125)


func _pose(index: int, t: float) -> Vector2:
	if t < WINDUP:
		return _wind(index, t)
	if t < APEX:
		var u := _unit(t, WINDUP, APEX)
		# Rise faster than horizontal reblocking so this reads as a jump, not
		# a trail starting before the two candies have left their cells.
		var p := smoothstep(0.0, 1.0, u)
		var lift := 1.0 - pow(1.0 - u, 2.45)
		var end := _world(NOSE_A if index == 0 else NOSE_B)
		var begin := _wind(index, WINDUP)
		return Vector2(lerpf(begin.x, end.x, p), lerpf(begin.y, end.y, lift))
	if t < CROSS:
		var u := _unit(t, APEX, CROSS)
		var sweep := lerpf(u, smoothstep(0.0, 1.0, u), .44)
		if index == 0:
			return _world(NOSE_A.bezier_interpolate(Vector2(-.83, -1.41), Vector2(.87, -1.20), TURN_A, sweep))
		return _world(NOSE_B.bezier_interpolate(Vector2(.85, 1.10), Vector2(-.82, 1.12), TURN_B, sweep))
	if t < ARRIVE:
		var u := smoothstep(0.0, 1.0, _unit(t, CROSS, ARRIVE))
		if index == 0:
			return _world(TURN_A.bezier_interpolate(Vector2(1.06, .43), Vector2(.71, .62), SEAL_A, u))
		return _world(TURN_B.bezier_interpolate(Vector2(-1.09, -.50), Vector2(-.61, -.69), SEAL_B, u))
	var seal := SEAL_A if index == 0 else SEAL_B
	var stamp := smoothstep(RELEASE, .983, t)
	return _world(seal.lerp(Vector2.ZERO, stamp))


func _pose_rotation(index: int, t: float) -> float:
	var sign_x := _mirror * (-1.0 if index == 0 else 1.0)
	var u := _unit(t, APEX, ARRIVE)
	var rise := sin(PI * _unit(t, WINDUP, APEX))
	var turn := sin(TAU * (u * .84 + .04)) * smoothstep(0.0, .20, u)
	var recoil := sin(PI * _unit(t, 0.0, APEX))
	return _rotations[index] + sign_x * (recoil * .12 + rise * .29 + turn * .35)


func _piece(index: int, p: Vector2, t: float, opacity: float) -> void:
	var lift := smoothstep(WINDUP, APEX, t)
	var wind := sin(PI * _unit(t, 0.0, APEX)) * (1.0 - lift)
	var depth := clampf((p.y - _focus.y) / (_size * .85), -1.0, 1.0)
	var base_scale := lerpf(1.0, (1.60 if _mega else 1.52) + depth * .115, lift)
	var stamp := smoothstep(RELEASE, 1.0, t)
	var scale_now := base_scale * (1.0 - .30 * stamp)
	var square := Rect2(Vector2.ONE * (-_size * .5), Vector2.ONE * _size)
	var stretch := Vector2(scale_now * (1.0 + wind * .12), scale_now * (1.0 - wind * .15))
	draw_set_transform(p, _pose_rotation(index,t), stretch)
	draw_texture_rect(_images[index],square,false,Color(1.0,1.0,1.0,opacity))
	draw_set_transform(Vector2.ZERO)


# Surrounding board dim without covering the spotlight or making UI hitboxes.
# Linear vertex alpha keeps the falloff soft; only one layer masks the board.
func _spotlight(amount: float) -> void:
	if amount < .008:
		return
	var inner := _size * (1.84 if _mega else 1.71)
	var outer := inner + _size * 3.25
	var dark := Color(SHADE, amount * (.40 if _mega else .31))
	var soap := Color(SHADE, 0.0)
	var band := PackedColorArray([soap, dark, dark, soap])
	var solid := PackedColorArray([dark, dark, dark, dark])
	for i in 16:
		var a := Vector2.from_angle(TAU * float(i) / 16.0)
		var b := Vector2.from_angle(TAU * float(i+1) / 16.0)
		draw_polygon(PackedVector2Array([_focus+a*inner,_focus+a*outer,_focus+b*outer,_focus+b*inner]),band)
		draw_polygon(PackedVector2Array([_focus+a*outer,_focus+a*_farthest,_focus+b*_farthest,_focus+b*outer]),solid)


func _shadow(at: Vector2, scale_now: float, opacity: float) -> void:
	draw_set_transform(Vector2(at.x, _base.y + _size * .28),0.0,Vector2(1.0,.38))
	draw_circle(Vector2.ZERO, _size * scale_now, Color(SHADE,opacity),true,-1.0,true)
	draw_set_transform(Vector2.ZERO)


func _comet(index: int, t: float, alpha: float) -> void:
	if alpha < .012:
		return
	var points := PackedVector2Array()
	for i in 10:
		var u := float(i) / 9.0
		points.append(_pose(index, maxf(WINDUP, t - (1.0-u)*.13)))
	var warm := AMBER if index == 0 else CHERRY
	draw_polyline(points,Color(warm,alpha*.29),_size*.148,true)
	draw_polyline(points,Color(warm,alpha*.60),_size*.056,true)
	for j in 3:
		var u := float(j) / 3.0
		var point := _pose(index,maxf(WINDUP,t-.035-u*.071))
		var jitter := Vector2.from_angle(float(j)*1.87+t*7.0) * (3.7+u*6.4)
		_diamond(point+jitter, 1.7+u*.36, Color(PEARL,alpha*(.85-.40*u)),.40+t*3.0)


func _diamond(p: Vector2, r: float, color: Color, spin: float) -> void:
	var x := Vector2.from_angle(spin) * r * .50
	var y := x.orthogonal() * 2.0
	draw_colored_polygon(PackedVector2Array([p-x,p-y,p+x,p+y]),color)


func _seal(t: float) -> void:
	var cue := smoothstep(ARRIVE,.935,t) * (1.0 - smoothstep(.947,1.0,t))
	if cue < .005:
		return
	var expand := smoothstep(RELEASE,1.0,t)
	var p := _focus
	draw_circle(p,_size*(.32+.25*expand),Color(AMBER,cue*.22),true,-1.0,true)
	draw_circle(p,_size*.18+1.0,Color(AMBER,cue*.76),true,-1.0,true)
	_diamond(p,_size*(.20+.13*cue),Color(PEARL,cue),0.0)
	for i in 6:
		var direction := Vector2.from_angle(TAU*float(i)/6.0+.37)
		var end := p + direction * (_size * (.25+expand*.43))
		_diamond(end,2.1+cue*1.6,Color(PEARL if i%2==0 else AMBER,cue*.88),direction.angle())


func _draw() -> void:
	if _images.size() != 2:
		return
	var t := _progress
	var a := _pose(0,t)
	var b := _pose(1,t)
	var lifted := smoothstep(WINDUP,APEX,t)
	var energy := smoothstep(.18,.37,t) * (1.0-smoothstep(.86,1.0,t))
	var alive := 1.0 - smoothstep(.929,1.0,t)
	var hold := smoothstep(.77,RELEASE,t) * (1.0-smoothstep(RELEASE,.985,t))
	_spotlight(smoothstep(.06,.32,t) * (1.0-smoothstep(.86,1.0,t)))
	_shadow(a,.33+.17*lifted,energy*.33)
	_shadow(b,.33+.17*lifted,energy*.33)
	draw_circle(_focus, _size * (.77 + .24 * hold), Color(AMBER, energy*.11 + hold*.055),true,-1.0,true)
	_comet(0,t,energy)
	_comet(1,t,energy)
	if a.y > b.y:
		_piece(1,b,t,alive)
		_piece(0,a,t,alive)
	else:
		_piece(0,a,t,alive)
		_piece(1,b,t,alive)
	_seal(t)
