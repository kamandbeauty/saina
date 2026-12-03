extends Node2D
## Tiny, non-interactive overlay for assets/power-v19/bomb.webp.
## Add under the bomb TextureRect without an extra positional offset. Its native
## coordinates are normalized to the whole 256px source image (transparent edges included).
## setup(GEM_SIZE, tile_index); set_enabled(show_power and kind == 3).
##
## Draws only within the upper star's vicinity. Inherits gem rotation, scale,
## alpha and movement; no independent tweens, timers, particle nodes, or resources.

const STAR := Vector2(173.24 / 256.0, 50.24 / 256.0)
const NOMINAL := 39.5
const CADENCE := 1.0 / 24.0

var _icon_size := NOMINAL
var _phase := 0.0
var _clock := 0.0
var _draw_wait := 0.0
var _enabled := true


func _ready() -> void:
	visibility_changed.connect(_refresh_process)
	_refresh_process()
	queue_redraw()


func setup(icon_size: float, phase_seed: int) -> void:
	_icon_size = maxf(1.0, icon_size)
	# Scramble stable tile indices without using global RNG or wall-clock time.
	_phase = float(posmod(phase_seed * 53 + 17, 997)) / 997.0
	queue_redraw()


func set_enabled(value: bool) -> void:
	_enabled = value
	visible = value
	_refresh_process()
	queue_redraw()


func _refresh_process() -> void:
	set_process(_enabled and is_visible_in_tree())


func _process(delta: float) -> void:
	_clock = fmod(_clock + delta, 48.0)
	_draw_wait += delta
	if _draw_wait >= CADENCE:
		_draw_wait = fmod(_draw_wait, CADENCE)
		queue_redraw()


func _draw() -> void:
	if not _enabled or not is_visible_in_tree():
		return
	var unit := _icon_size / NOMINAL
	var tip := STAR * _icon_size
	# Two phase-shifted beats prevent all bombs pulsing together.
	var pulse := .65 * sin(TAU * (_clock * 2.6 + _phase)) + .35 * sin(TAU * (_clock * 5.2 + _phase * 2.1))
	var drift := .75 * sin(TAU * (_clock * 1.65 + _phase))
	var height := 4.9 + pulse * .83
	# Two feathered circles warm only the existing golden star, not the tile.
	draw_circle(tip, (3.15 + pulse * .32) * unit, Color("#ff8c43", .18 + .035 * pulse), true, -1.0, true)
	draw_circle(tip + Vector2(0, -.39) * unit, 2.06 * unit, Color("#ffbf59", .25 + .04 * pulse), true, -1.0, true)
	_draw_flame(tip, unit, height, drift)
	for i in 2:
		var cycle := fposmod(_clock * (1.66 + .19 * float(i)) + _phase + float(i) * .46, 1.0)
		var blink := sin(PI * cycle) * (1.0 - .58 * cycle)
		if blink <= .12:
			continue
		var side := -1.0 if i == 0 else 1.0
		var p := tip + unit * Vector2(side * (1.35 + 2.12 * cycle), -3.1 - cycle * 1.35)
		draw_circle(p, unit * (.61 + .22 * (1.0 - cycle)), Color("#ffcb73", .90 * blink), true, -1.0, true)


func _draw_flame(tip: Vector2, unit: float, height: float, drift: float) -> void:
	# Hand-built flame silhouette: grounded in the star, then narrow toward a
	# wandering tip. The cream core stays visibly distinct against yellow art.
	var rim := PackedVector2Array([
		tip + Vector2(-1.35, 1.05) * unit,
		tip + Vector2(-2.04, -.03) * unit,
		tip + Vector2(-1.74, -1.54) * unit,
		tip + Vector2(-.82, -2.02) * unit,
		tip + Vector2(drift, -height) * unit,
		tip + Vector2(1.28 + drift * .55, -height * .62) * unit,
		tip + Vector2(1.99, -1.82) * unit,
		tip + Vector2(2.07, -.15) * unit,
		tip + Vector2(1.37, .98) * unit,
	])
	draw_colored_polygon(rim, Color("#fa7238", .95))
	var inner := PackedVector2Array([
		tip + Vector2(-.93, .73) * unit,
		tip + Vector2(-1.25, -.36) * unit,
		tip + Vector2(-.78, -1.37) * unit,
		tip + Vector2(drift * .53, -height * .73) * unit,
		tip + Vector2(.88 + drift * .27, -height * .45) * unit,
		tip + Vector2(1.29, -.48) * unit,
		tip + Vector2(.85, .60) * unit,
	])
	draw_colored_polygon(inner, Color("#ffc44d"))
	draw_colored_polygon(PackedVector2Array([
		tip + Vector2(-.65, .25) * unit,
		tip + Vector2(-.67, -.66) * unit,
		tip + Vector2(.05 + drift * .28, -height * .51) * unit,
		tip + Vector2(.72, -.76) * unit,
		tip + Vector2(.62, .28) * unit,
	]), Color("#fff9d8"))
