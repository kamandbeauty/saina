extends Node2D

var kind := "burst"
var tint := Color("#ffd15c")
var lifetime := .34
var age := 0.0
var delay := 0.0
var radius := 31.0
var span := Vector2.ZERO
var rays: Array[Vector2] = []

func _ready() -> void:
	for i in 8:
		rays.append(Vector2.from_angle(TAU * i / 8.0 + randf_range(-.18, .18)) * randf_range(.62, 1.0))

func _process(delta: float) -> void:
	age += delta
	if age >= delay + lifetime:
		queue_free()
	else:
		queue_redraw()

func _draw() -> void:
	if age < delay:
		return
	var t := clampf((age - delay) / lifetime, 0.0, 1.0)
	var open := 1.0 - pow(1.0 - t, 3.0)
	var fade := pow(1.0 - t, 1.45)
	match kind:
		"beam":
			draw_line(Vector2.ZERO, span * open, Color(tint, .18 * fade), 38.0 * fade, true)
			draw_line(Vector2.ZERO, span * open, Color(tint, .74 * fade), 17.0 * fade, true)
			draw_line(Vector2.ZERO, span * open, Color("#fff9d1", .94 * fade), 5.0 * fade, true)
			for i in 5:
				var p := span * (float(i + 1) / 5.0) * open
				draw_line(p - span.normalized() * 18.0, p, Color("#fff6b8", fade), 2.0, true)
		"combo":
			var outer := radius * open
			draw_arc(Vector2.ZERO, outer, 0, TAU, 48, Color(tint, .75 * fade), 3.0, true)
			for ray in rays:
				var pos := ray.normalized() * outer
				var diamond := PackedVector2Array([pos + Vector2.UP * 5, pos + Vector2.RIGHT * 3, pos + Vector2.DOWN * 5, pos + Vector2.LEFT * 3])
				draw_colored_polygon(diamond, Color("#fff1bb", fade))
		"wave":
			draw_circle(Vector2.ZERO, 12.0 + radius * open, Color(tint, .17 * fade), true, -1.0, true)
			draw_arc(Vector2.ZERO, 8.0 + radius * open, 0, TAU, 48, Color(tint, .9 * fade), 7.0 * fade + 1.0, true)
			draw_arc(Vector2.ZERO, 5.0 + radius * open * .78, 0, TAU, 40, Color("#fffcdd", .83 * fade), 3.0, true)
		_:
			draw_circle(Vector2.ZERO, 12.0 + radius * open * .39, Color(tint, .20 * fade), true, -1.0, true)
			draw_circle(Vector2.ZERO, 10.0 * fade + 1.0, Color("#fffce1", fade), true, -1.0, true)
			for i in rays.size():
				var p := rays[i] * radius * open + Vector2(0, 12.0 * t * t)
				var axis := rays[i].normalized()
				var tip := axis * (3.0 + 5.0 * fade)
				draw_line(p - tip, p + tip, Color(tint if i % 2 == 0 else Color("#fff9c9"), fade), 2.6, true)
				if i % 2 == 0:
					draw_line(p - tip.orthogonal() * .55, p + tip.orthogonal() * .55, Color("#fffce5", fade), 1.8, true)

