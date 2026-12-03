extends Node2D
## Short, local 2D candy effects. All primitives are antialiased CanvasItem
## geometry with bounded particle/segment counts; no blend shaders or HDR.

const CREAM := Color("#fff5d2")
const PINK := Color("#ff72ad")
const GOLD := Color("#ffc46a")
const PALETTE := [
	Color("#ff70a9"), Color("#ffb85f"), Color("#ffdf77"), Color("#71e8a7"),
	Color("#79d3ff"), Color("#a49bff"), Color("#ed8cff"),
]

var kind := "burst"
var tint := Color("#ffd15c")
var lifetime := .34
var age := 0.0
var delay := 0.0
var radius := 31.0
var span := Vector2.ZERO
var rays: Array[Vector2] = []

func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([kind, roundi(position.x), roundi(position.y), tint, radius])
	for i in 16:
		var theta := TAU * float(i) / 16.0 + rng.randf_range(-.12, .12)
		rays.append(Vector2.from_angle(theta) * rng.randf_range(.62, 1.0))
	# Keep queued duplicates, off-board inputs or missing lifetime bounded.
	lifetime = clampf(lifetime, .04, .65)
	radius = clampf(radius, 3.0, 330.0)


func _process(delta: float) -> void:
	age += delta
	if age >= delay + lifetime:
		queue_free()
	elif age >= delay:
		queue_redraw()

func _draw() -> void:
	if age < delay:
		return
	var t := clampf((age - delay) / maxf(.001, lifetime), 0.0, 1.0)
	var open := 1.0 - pow(1.0 - t, 3.0)
	var fade := pow(1.0 - t, .92)
	match kind:
		"match_snap":
			_match_snap(t, open, fade)
		"fan_sweep", "beam":
			_fan(t, fade)
		"rocket_trail":
			_draw_rocket(t)
		"crate_crack", "crate_shatter":
			_draw_wood(t, fade, kind == "crate_shatter")
		"wave":
			_bomb(t, open, fade)
		"kite_trail":
			_kite(t, fade)
		"spectrum_crown":
			_spectrum_crown(t)
		"spectrum_tether":
			_spectrum_tether(t)
		"kite_prism_impact":
			_kite_prism_impact(t)
		"spectrum_ring":
			_spectrum(t, open, fade)
		"color_link":
			_link(t, fade)
		"kite_impact":
			_impact(t, open, fade)
		"power_charge":
			_charge(t, open, fade)
		"combo", "combo_star":
			_combo(t, open, fade)
		_:
			_burst(t, open, fade)

func _fan(t: float, fade: float) -> void:
	if span.length_squared() < 1:
		_charge(t, t, fade)
		return
	var normal := span.normalized().orthogonal()
	var head := smoothstep(0.0, .63, t)
	var tail := smoothstep(.08, .96, t) * .79
	for j in 3:
		var lane := float(j - 1)
		var points := PackedVector2Array()
		for i in 15:
			var u := lerpf(tail, head, float(i) / 14.0)
			var curl := sin(u * TAU * 1.16 - t * TAU * 1.45 + lane * .64)
			var rim := sin(PI * float(i) / 14.0)
			points.append(span * u + normal * (lane * 7.0 + curl * (4.0 + 5.0 * rim)))
		var line_color := tint.lerp(Color("#9ff5ff"), .28 + .24 * float(j % 2))
		if j == 1:
			draw_polyline(points, Color(Color("#061734"), .44 * fade), 13.0, true)
		draw_polyline(points, Color(line_color, .31 * fade), 10.0, true)
		draw_polyline(points, Color(line_color, .77 * fade), 3.6 if j == 1 else 2.4, true)
		if j == 1:
			draw_polyline(points, Color(CREAM, .86 * fade), 1.25, true)
	for i in 8:
		var u := lerpf(tail, head, (float(i) + .32) / 8.0)
		var p := span * u + normal * sin(u * TAU * 2.7 + float(i) * 2.17 + t * 5.5) * 13.0
		_glint(p, 2.2 + float(i % 3), Color(CREAM if i % 3 == 0 else tint, (.66 if i % 2 == 0 else .44) * fade), .22)
	if t < .55:
		_star(span * head, 5.3 + 2.7 * fade, 4, .75, .35, Color(Color("#f7ffff"), .83 * fade))

func _bomb(t: float, open: float, fade: float) -> void:
	var rim := maxf(radius, 16.0)
	var pink := tint.lerp(PINK, .53)
	draw_circle(Vector2.ZERO, 4.0 + rim * open * .8, Color(pink, .115 * fade), true, -1.0, true)
	draw_circle(Vector2.ZERO, 2.0 + rim * .29 * open, Color(GOLD, .19 * fade), true, -1.0, true)
	for i in 3:
		var q := clampf((t - float(i) * .11) / .86, 0.0, 1.0)
		if q <= .001:
			continue
		var distance := 6.0 + rim * (1.0 - pow(1.0 - q, 2.6)) * (1.0 - .18 * float(i))
		var opacity := pow(1.0 - q, 1.6)
		var ring := [pink, GOLD, CREAM][i] as Color
		draw_arc(Vector2.ZERO, distance, float(i) * .82 + t, float(i) * .82 + t + TAU - (.19 + float(i) * .15),
			36, Color(ring, .84 * opacity), 1.8 + 4.0 * opacity, true)
		if i == 0:
			draw_arc(Vector2.ZERO, distance + 3.2, 0, TAU, 38, Color(GOLD, .37 * opacity), 1.35, true)
			draw_arc(Vector2.ZERO, distance - 1.5, 0, TAU, 38, Color(PINK, .42 * opacity), 1.1, true)
	if t < .44:
		var hit := (1.0 - smoothstep(.03, .44, t))
		_star(Vector2.ZERO, 10.0 + open * minf(38.0, rim * .51), 8, .18 + t, .31, Color(CREAM, .90 * hit))
		draw_circle(Vector2.ZERO, 4.2 + 5.0 * hit, Color(Color("#fffaf2"), .92 * hit), true, -1.0, true)
	for i in rays.size():
		var ray := rays[i]
		var p := ray * rim * (pow(t, .47) + .17) + Vector2(0, 26.0 * t * t)
		var color: Color = PALETTE[(i + 1) % PALETTE.size()]
		_chip(p, (2.1 + float(i % 4) * .9) * (1.0 - t * .42), ray.angle() + t * (2.0 + float(i % 3)), Color(color.lerp(tint, .22), .91 * fade))

func _kite_path(progress: float) -> Vector2:
	# Written in board coordinates. Must share the flyer tween's 67px arc.
	return span * progress + Vector2.UP * (sin(PI * progress) * 67.0)

func _kite(t: float, fade: float) -> void:
	var start := maxf(0.0, t - .42)
	var plume := tint.lerp(Color("#78e9ff"), .52)
	var first := PackedVector2Array()
	var second := PackedVector2Array()
	var core := PackedVector2Array()
	for i in 17:
		var ratio := float(i) / 16.0
		var u := lerpf(start, t, ratio)
		var p := _kite_path(u)
		var heading := (_kite_path(minf(1.0, u + .012)) - _kite_path(maxf(0.0, u - .012))).normalized()
		var wave := sin(u * TAU * 3.0) * (1.0 - ratio) * 10.0
		first.append(p + heading.orthogonal() * wave)
		second.append(p - heading.orthogonal() * wave * .78)
		core.append(p)
	var alive := lerpf(.48, .85, fade)
	draw_polyline(core, Color(Color("#0c1764"), .35 * alive), 14.0, true)
	draw_polyline(core, Color(plume, .25 * alive), 12.0, true)
	draw_polyline(first, Color(plume, .85 * alive), 3.6, true)
	draw_polyline(second, Color(PINK, .68 * alive), 2.0, true)
	draw_polyline(core, Color(CREAM, .65 * alive), 1.2, true)
	for i in 6:
		var u := lerpf(start, t, (float(i) + .28) / 6.0)
		var at := _kite_path(u) + Vector2(sin(u * 30 + i) * 3.7, cos(u * 34 + i) * 5.7)
		_glint(at, 2.0 + float(i % 3), Color(CREAM if i % 2 == 0 else PINK, .63 * alive), float(i) * .69)
	_glint(_kite_path(t), 5.2, Color(CREAM, .92 * alive), .9 + t)

func _spectrum(t: float, open: float, fade: float) -> void:
	var outer := 6.0 + radius * open
	var inner := 6.0 + radius * open * .65
	var arc_len := TAU / float(PALETTE.size())
	draw_circle(Vector2.ZERO, inner * .79, Color(Color("#d592ff"), .11 * fade), true, -1.0, true)
	draw_arc(Vector2.ZERO, outer, 0, TAU, 48, Color(tint, .21 * fade), 8.0 * fade + 2.0, true)
	for i in PALETTE.size():
		var hue: Color = PALETTE[i]
		var turn := float(i) * arc_len - t * 2.0
		draw_arc(Vector2.ZERO, outer, turn + .025, turn + arc_len - .026, 9,
			Color(hue, .92 * fade), 4.0 * fade + 1.0, true)
		draw_arc(Vector2.ZERO, inner, turn + .075, turn + arc_len * .80, 8,
			Color(hue.lightened(.23), .50 * fade), 1.4, true)
		_glint(Vector2.from_angle(turn + arc_len * .48) * (outer + 4.0), 2.7 + 4.0 * fade, Color(hue, fade), t + float(i))
	for i in 7:
		var ray := rays[i * 2]
		_chip(ray * outer * 1.14, 2.1 + 1.5 * fade, ray.angle() + t, Color(PALETTE[i], .74 * fade))

func _link(t: float, fade: float) -> void:
	if span.length_squared() < 1.0:
		_impact(t, t, fade)
		return
	var direction := span.normalized()
	var normal := direction.orthogonal()
	var head := smoothstep(0.0, .53, t)
	var tail := smoothstep(.10, 1.0, t) * .83
	var edge := tint.lerp(Color("#c585fc"), .43)
	var points := PackedVector2Array()
	var echo := PackedVector2Array()
	for i in 12:
		var v := lerpf(tail, head, float(i) / 11.0)
		var pinch := sin(PI * v)
		var middle := span * v
		var drift := (sin(v * TAU * 3.0 - t * 8.0) * 6.0 + sin(v * TAU * 6.0 + t * 8.0) * 1.4) * pinch
		points.append(middle + normal * drift)
		echo.append(middle - normal * (drift * .60 + pinch * 2.2))
	draw_polyline(points, Color(Color("#371660"), .44 * fade), 8.0, true)
	draw_polyline(points, Color(edge, .31 * fade), 6.0, true)
	draw_polyline(echo, Color(PINK, .44 * fade), 1.65, true)
	draw_polyline(points, Color(edge.lightened(.35), .88 * fade), 2.55, true)
	draw_polyline(points, Color(CREAM, .72 * fade), 1.0, true)
	_glint(span * head, 3.3 + 2.4 * fade, Color(CREAM, .88 * fade), direction.angle())

func _impact(t: float, open: float, fade: float) -> void:
	var extent := minf(radius, 79.0) * open
	draw_circle(Vector2.ZERO, 4.0 + extent * .64, Color(tint, .20 * fade), true, -1.0, true)
	draw_arc(Vector2.ZERO, 3.0 + extent, 0.0, TAU, 28, Color(tint.lightened(.30), .88 * fade), 3.0 * fade + .8, true)
	_star(Vector2.ZERO, 6.0 + extent * .44, 5, t * 3.0, .33, Color(CREAM, .78 * fade))
	for i in 7:
		var ray := rays[i * 2]
		var p := ray * extent * 1.16 + Vector2(0, 8.0 * t * t)
		_glint(p, 2.6 + 2.0 * fade, Color(tint if i % 2 else CREAM, .81 * fade), ray.angle())

func _charge(t: float, open: float, fade: float) -> void:
	var r := 5.0 + minf(radius, 58.0) * (.28 + .72 * open)
	draw_circle(Vector2.ZERO, r * .60, Color(tint, .17 * fade), true, -1.0, true)
	for i in 3:
		var a := t * 3.7 + TAU * float(i) / 3.0
		draw_arc(Vector2.ZERO, r, a, a + 1.13, 12, Color(tint, .81 * fade), 2.25, true)
		_glint(Vector2.from_angle(a + .03) * r, 2.5 + 2.0 * fade, Color(CREAM, .93 * fade), a)
	_star(Vector2.ZERO, 8.0 * fade + r * .16, 5, t * 2.0, .34, Color(CREAM, .79 * fade))

func _combo(t: float, open: float, fade: float) -> void:
	var r := 5.0 + radius * open
	draw_circle(Vector2.ZERO, r * .70, Color(tint, .12 * fade), true, -1.0, true)
	draw_arc(Vector2.ZERO, r, t, TAU + t, 42, Color(GOLD, .88 * fade), 4.0 * fade + 1.0, true)
	draw_arc(Vector2.ZERO, r * .70, -.4 - t, TAU - .63 - t, 38, Color(PINK, .63 * fade), 2.0, true)
	var body := minf(55.0, radius * .59) * (.28 + .72 * open)
	_star(Vector2.ZERO, body * 1.29, 8, t * 1.4, .24, Color(PINK, .65 * fade))
	_star(Vector2.ZERO, body, 6, -t, .39, Color(GOLD, .94 * fade))
	_star(Vector2.ZERO, body * .73, 6, -t, .40, Color(CREAM, .91 * fade))
	for i in 8:
		var ray := rays[i * 2]
		_chip(ray * r, 3.0 + 2.2 * fade, ray.angle(), Color(GOLD if i % 2 == 0 else PINK, .79 * fade))

func _burst(t: float, open: float, fade: float) -> void:
	draw_circle(Vector2.ZERO, 3.0 + radius * open * .48, Color(tint, .16 * fade), true, -1.0, true)
	_glint(Vector2.ZERO, 6.0 * fade + 1.4, Color(CREAM, fade), t * 3.6)
	for i in 8:
		var ray := rays[i * 2]
		var p := ray * radius * open + Vector2(0, 12.0 * t * t)
		_glint(p, 2.1 + 4.2 * fade, Color(tint if i % 2 == 0 else CREAM, fade), ray.angle())

# Small confection shards use the matched candy's color, rather than a large
# screen flash. Geometry is bounded even when several ordinary runs overlap.
func _match_snap(t: float, open: float, fade: float) -> void:
	var r := 3.0 + radius * open
	var sweet := tint.lerp(Color("#fff3c6"), .24)
	if t < .58:
		draw_circle(Vector2.ZERO, 4.0 + r * .38, Color(sweet, .22 * fade), true, -1.0, true)
		draw_arc(Vector2.ZERO, r * .66, -.28, TAU - .47, 21, Color(sweet, .66 * fade), 1.7, true)
	if t < .43:
		_star(Vector2.ZERO, 4.0 + r * .23, 4, .58, .36, Color(CREAM, .89 * fade))
	for i in 6:
		var ray := rays[i * 2]
		var p := ray * r + Vector2(0, 9.0 * t * t)
		var color := tint if i % 2 == 0 else sweet
		if i % 3 == 0:
			_chip(p, 1.6 + 2.4 * fade, ray.angle() + 2.8 * t, Color(color, .95 * fade))
		else:
			draw_circle(p, 1.1 + 1.6 * fade, Color(color, .83 * fade), true, -1.0, true)
	for i in 3:
		var ray := rays[3 + i * 4]
		var p := ray * (r * .7 + 4.0) + Vector2(0, 9.0 * t * t)
		_glint(p, 1.2 + 1.9 * fade, Color(CREAM, .77 * fade), ray.angle() + .56)

func _glint(center: Vector2, width: float, color: Color, rotation: float) -> void:
	var axis := Vector2.from_angle(rotation)
	var cross := axis.orthogonal()
	draw_line(center - axis * width, center + axis * width, color, 1.35, true)
	draw_line(center - cross * width * .54, center + cross * width * .54, color, 1.05, true)

func _chip(center: Vector2, width: float, rotation: float, color: Color) -> void:
	var along := Vector2.from_angle(rotation) * width
	var across := along.orthogonal() * .52
	draw_colored_polygon(PackedVector2Array([center - along, center - across, center + along, center + across]), color)
	draw_line(center - along * .55, center + across * .36, Color(CREAM, color.a * .60), .90, true)

func _star(center: Vector2, extent: float, points: int, rotation: float, depth: float, color: Color) -> void:
	var shape := PackedVector2Array()
	for i in points * 2:
		var r := extent if i % 2 == 0 else extent * depth
		shape.append(center + Vector2.from_angle(rotation + TAU * float(i) / float(points * 2)) * r)
	draw_colored_polygon(shape, color)


# Cartoon candy firework. Travel is in board pixels; negative spans flip the
# entire silhouette and exhaust so row/column and left/up remain unambiguous.
func _draw_rocket(t: float) -> void:
	var direction := span.normalized() if not span.is_zero_approx() else Vector2.RIGHT
	var wing := direction.orthogonal()
	var distance := span.length() if not span.is_zero_approx() else radius * 2.0
	var motion := clampf(t / .93, 0.0, 1.0)
	var pos := direction * distance * (motion * (.65 + .35 * motion))
	var trail := minf(114.0, 21.0 + pos.length() * .54)
	var tail := pos - direction * (trail * (.70 + .30 * t))
	var fade := 1.0 - smoothstep(.80, 1.0, t)
	draw_line(tail, pos, Color("#ff7820", .22 * fade), 26.0 * fade + 3.0, true)
	draw_line(tail + direction * 13.0, pos, Color("#ff9138", .84 * fade), 13.0 * fade + 1.0, true)
	draw_line(tail + direction * 29.0, pos, Color("#fff1ac", .94 * fade), 5.2 * fade + 1.0, true)
	for i in 6:
		var ratio := float(i + 1) / 7.0
		var wobble := sin(float(i) * 2.7 + t * 11.0) * (3.0 + ratio * 15.0)
		var spark := pos.lerp(tail, ratio) + wing * wobble
		var spark_color := Color("#ffcc51" if i % 2 == 0 else "#fff6bf", (1.0-ratio*.64) * fade)
		draw_line(spark, spark - direction * (10.0 - ratio * 4.0), spark_color, 2.8, true)
	var rear := pos - direction * 16.0
	var join := pos + direction * 4.2
	var tip := pos + direction * 15.0
	draw_colored_polygon(PackedVector2Array([rear + wing * 3.2, rear - wing * 3.2,
		join - wing * 7.5, tip, join + wing * 7.5]), Color("#763b74", fade))
	draw_colored_polygon(PackedVector2Array([rear + wing * 1.8, rear - wing * 1.8,
		join - wing * 5.1, tip - direction * 3.0, join + wing * 5.1]), Color(tint.lerp(Color("#ff7b55"), .50), fade))
	draw_line(rear - wing, join - wing * 2.7, Color("#fff5d5", fade), 2.6, true)
	draw_colored_polygon(PackedVector2Array([join + wing * 5.8, pos - direction * 7.0 + wing * 10.1,
		rear + wing * 1.9]), Color("#ff7d59", fade))
	draw_colored_polygon(PackedVector2Array([join - wing * 5.8, pos - direction * 7.0 - wing * 10.1,
		rear - wing * 1.9]), Color("#ffb358", fade))


func _draw_wood(t: float, fade: float, shatter: bool) -> void:
	var range_px := (maxf(radius, 29.0) * 1.04) if shatter else (maxf(radius, 24.0) * .66)
	var opened := 1.0 - pow(1.0 - t, 2.45)
	var dust := (1.0 - t) * (.21 if shatter else .12)
	draw_circle(Vector2.ZERO, 7.0 + range_px * .40 * t, Color("#d6a86f", dust), true, -1.0, true)
	var plank_count := 8 if shatter else 4
	for i in plank_count:
		var ray := rays[(i * (2 if shatter else 4) + 1) % rays.size()]
		var launch := range_px * (.53 + .15 * float(i % 4))
		var home := Vector2(-4.5 + float(i % 3) * 4.5, (float(i % 4) - 1.5) * 3.9)
		var p := home + ray * launch * opened + Vector2.DOWN * range_px * .42 * t * t
		var tilt := (float(i % 3) - 1.0) * .22 + (2.65 + float(i % 3) * .51) * t * (1.0 if i % 2 == 0 else -1.0)
		var axis := Vector2.from_angle(tilt)
		var half := (8.3 + float(i % 4) * 1.65) if shatter else (6.2 + float(i % 3) * 1.7)
		var side := axis.orthogonal() * (2.7 + float(i % 3) * .42)
		var end := axis * half
		# Uneven board tips, a darker thickness face, then a readable grain line.
		var outline := PackedVector2Array([p-end-side, p+end*.68-side, p+end-side*.60, p+end*.69-side*.09,
			p+end*.91+side*.22, p+end*.56+side, p-end*.74+side,p-end+side*.43])
		var thickness := PackedVector2Array([p-end*.73+side, p+end*.56+side, p+end*.91+side*.22,
			p+end*.68+side*1.35, p-end*.67+side*1.43])
		draw_colored_polygon(thickness, Color("#57382d", fade))
		draw_colored_polygon(outline, Color("#9c6a4e" if i % 2 == 0 else "#bd895b", fade))
		draw_line(p-end*.91-side*.90,p+end*.63-side*.90,Color("#ebc991",.92*fade),1.25,true)
		draw_line(p-end*.81+side*.14,p+end*.58+side*.29,Color("#5b392f",.67*fade),.85,true)
		if shatter and i % 3 == 0:
			draw_line(p-end*.54-side*.75,p-end*.60+side*.87,Color("#6d6356",fade),2.1,true)
	var splinters := 10 if shatter else 3
	for i in splinters:
		var ray := rays[(i * 3) % rays.size()]
		var p := ray * range_px * (1.08 + float(i % 3) * .11) * opened + Vector2.DOWN * range_px * .48 * t * t
		var shard := ray.normalized().rotated((3.0 + float(i) * .8) * t) * (2.0 + float(i % 3) * .7)
		var width := shard.orthogonal() * .28
		draw_colored_polygon(PackedVector2Array([p - shard, p + width, p + shard * 1.28, p - width * .54]),
			Color("#e3b585" if i % 2 == 0 else "#8a5942", fade))


# New non-bomb visual family. The v14 handlers remain above so bomb-related
# combinations keep their original rhythm and style.
func _kite_prism_impact(t: float) -> void:
	var out := 1.0 - pow(1.0 - t, 3.2)
	var alpha := (1.0 - smoothstep(.19,.98,t))
	var r := 4.0 + minf(radius,.76*radius+8.0) * out
	var blue := Color("#73e5ff")
	var turquoise := Color("#cdfff4")
	draw_circle(Vector2.ZERO,r*.49,Color(blue,.17*alpha),true,-1.0,true)
	for j in 2:
		var v := r*(.92 if j==0 else .60)
		var d := PackedVector2Array([Vector2(0,-v),Vector2(v*.85,0),Vector2(0,v),Vector2(-v*.85,0),Vector2(0,-v)])
		draw_polyline(d,Color(blue if j==0 else turquoise,alpha*(.65 if j==0 else .43)),2.0 if j==0 else 1.25,true)
	var hit := (1.0 - smoothstep(.04,.41,t))
	if hit > 0.0:
		_star(Vector2.ZERO,3.8+13.4*hit,4,0.0,.38,Color(CREAM,hit))
	for j in 7:
		var ray := rays[j*2]
		var point := ray*r*1.17
		_glint(point,1.35+alpha*2.35,Color(turquoise if j%2==0 else blue,alpha*.80),ray.angle())


func _spectrum_crown(t: float) -> void:
	var opened := 1.0 - pow(1.0 - t, 2.6)
	var fade := 1.0 - smoothstep(.19,.98,t)
	var outer := 6.0 + minf(radius,96.0)*opened
	var core := 8.0 + outer*.42
	draw_circle(Vector2.ZERO,core,Color("#e4a8f3",.16*fade),true,-1.0,true)
	var seg := TAU/float(PALETTE.size())
	for i in PALETTE.size():
		var ink: Color = PALETTE[i]
		var angle := t*1.66 + float(i)*seg
		draw_arc(Vector2.ZERO, outer,angle-.06,angle+seg*.75,12,Color(ink,.73*fade),4.4*fade+1.15,true)
		draw_arc(Vector2.ZERO, outer*.77,angle+.19,angle+seg*.58,8,Color(ink.lightened(.46),.68*fade),1.85,true)
		_glint(Vector2.from_angle(angle+seg*.53)*outer*.93,2.4+3.1*fade,Color(ink.lightened(.30),.81*fade),angle+t)
	var pulse := 1.0-smoothstep(.04,.48,t)
	_star(Vector2.ZERO,core*.72,6,t*1.7,.34,Color("#fac5fb",.68*pulse))
	_star(Vector2.ZERO,core*.43,6,-t,.28,Color(CREAM,.96*pulse))


func _spectrum_tether(t: float) -> void:
	if span.length_squared() < 1.0:
		return
	var u := clampf(t/.72,0.0,1.0)
	var tail := smoothstep(.37,1.0,t)
	var running := 1.0-smoothstep(.73,1.0,t)
	var normal := span.normalized().orthogonal()
	var braid := PackedVector2Array()
	var gloss := PackedVector2Array()
	var candy := tint.lerp(Color("#ffd8f2"),.22)
	var bloom := tint.lerp(Color("#9d6bc8"),.40)
	for i in 12:
		var q := lerpf(tail,u,float(i)/11.0)
		var width := sin(PI*q)
		var p := span*q+normal*sin(q*TAU*1.18-t*4.8)*width*13.0
		braid.append(p)
		gloss.append(p+normal*cos(q*TAU*2.6-t*4.6)*width*3.1)
	draw_polyline(braid,Color("#542c75",.46*running),7.4,true)
	draw_polyline(braid,Color(bloom,.67*running),4.5,true)
	draw_polyline(gloss,Color(candy,.89*running),2.65,true)
	var spot := braid[braid.size()-1]
	_glint(spot,3.2+running*2.1,Color(CREAM,.89*running),span.angle()+.31)
	var impact := smoothstep(.70,.76,t)*(1.0-smoothstep(.82,1.0,t))
	if impact > .01:
		var r := 5.0+smoothstep(.72,1.0,t)*18.0
		draw_arc(span,r,0.0,TAU,18,Color(candy,.80*impact),1.65,true)
		_star(span,r*.57,4,span.angle(),.36,Color(CREAM,.90*impact))
