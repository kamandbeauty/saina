extends SceneTree
## Keep the supplied artwork; fit a slightly tilted, enlarged copy inside 256px.
## godot --headless --path . --script res://tools/tilt_power_v20_kite.gd
const SIDE := 256
const INNER := 241.0
const ANGLE := -30.0
const INK_THRESHOLD := .025

func _initialize() -> void:
	var src := Image.load_from_file("res://assets/power-v19/kite.webp")
	if src == null or src.get_size() != Vector2i(SIDE, SIDE):
		push_error("Expected the approved 256px kite")
		quit(1)
		return
	var angle := deg_to_rad(ANGLE)
	var low := Vector2(INF, INF)
	var high := -low
	for y in SIDE:
		for x in SIDE:
			if src.get_pixel(x, y).a <= INK_THRESHOLD:
				continue
			var p := (Vector2(x, y) - Vector2.ONE * (SIDE - 1) * .5).rotated(angle)
			low = low.min(p)
			high = high.max(p)
	var box := high - low
	var factor := minf(1.19, INNER / maxf(box.x, box.y))
	if factor < 1.025:
		push_error("Tilt must make room for a larger kite")
		quit(1)
		return
	var dst := Image.create_empty(SIDE, SIDE, false, Image.FORMAT_RGBA8)
	var offset := (high + low) * .5
	var mid := Vector2.ONE * (SIDE - 1) * .5
	for y in SIDE:
		for x in SIDE:
			var p := ((Vector2(x, y)-mid) / factor + offset).rotated(-angle) + mid
			dst.set_pixel(x, y, _sample(src, p))
	var status := dst.save_webp("res://assets/power-v20/kite.webp", false)
	print("Kite fit: rotated ", ANGLE, " degrees; scale ", factor, "; clip bounds ", dst.get_used_rect())
	quit(0 if status == OK else 1)

func _sample(src: Image, p: Vector2) -> Color:
	var lo := Vector2i(p.floor())
	var part := p - Vector2(lo)
	var total := Color(0, 0, 0, 0)
	for y in 2:
		for x in 2:
			var at := lo + Vector2i(x, y)
			if not Rect2i(0, 0, SIDE, SIDE).has_point(at):
				continue
			var w := (part.x if x else 1.0 - part.x) * (part.y if y else 1.0 - part.y)
			var c := src.get_pixelv(at)
			total.r += c.r * c.a * w
			total.g += c.g * c.a * w
			total.b += c.b * c.a * w
			total.a += c.a * w
	if total.a < .003:
		return Color(0, 0, 0, 0)
	return Color(total.r / total.a, total.g / total.a, total.b / total.a, total.a)
