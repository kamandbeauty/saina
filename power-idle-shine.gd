extends Node2D
## A short reflected glint, not a selection cue. Applied only to non-bombs.
## This child follows its parent texture through board swaps and cascades.
const CYCLE := 3.70
const FLASH := .49
const TICK := 1.0 / 24.0

var _kind := 0
var _time := 0.0
var _step := 0.0
var _spread := 0.0
var _size := 39.5
var _level := 0.0
var _anchor := Vector2.ZERO

func configure(kind: int, tile: int, stamp_size: float) -> void:
	if _kind == kind and _size == stamp_size:
		return
	_kind = kind
	_size = stamp_size
	var animated := kind in [1, 2, 4, 5]
	visible = animated
	set_process(animated)
	_level = 0.0
	_time = float(posmod(tile * 619 + 619, 3600)) / 1000.0
	_step = 0.0
	queue_redraw()

func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_time = fposmod(_time + delta, CYCLE)
	_step += delta
	if _step < TICK:
		return
	_step = fmod(_step, TICK)
	var was_lit := _level > 0.0
	var t := minf(1.0, _time / FLASH)
	_level = pow(sin(PI * t), 2.0) if t < 1.0 else 0.0
	if _level <= 0.0 and not was_lit:
		return
	_spread = lerpf(.55, 1.0, t)
	if _kind <= 2:
		_anchor = Vector2(.64, .40)
	elif _kind == 4:
		_anchor = Vector2(.47, .28)
	else:
		_anchor = Vector2(.38, .32)
	queue_redraw()

func _star(at: Vector2, width: float, opacity: float) -> void:
	var shape := PackedVector2Array()
	for i in 8:
		var arm := (width * .20 if i % 2 else width) * (1.0 if i % 4 == 0 else .7)
		shape.append(at + Vector2.from_angle(i * PI / 4.0) * arm)
	draw_colored_polygon(shape, Color("#fff9dc", opacity))

func _draw() -> void:
	if _level <= 0.0 or not is_visible_in_tree():
		return
	var unit := _size / 39.5
	var lens := _anchor * _size
	draw_circle(lens, 3.4 * unit * _spread, Color("#faffff", _level * .16), true, -1.0, true)
	_star(lens, 3.6 * unit * _spread, _level * .91)
	_star(lens + Vector2(4, -2) * unit, 1.12 * unit, _level * .55)
