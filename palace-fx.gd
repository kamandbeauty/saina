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

# A single small CanvasItem quad models flame and cooling smoke. The shader is
# shared by all bursts; material instances only carry progress and a seed.
const FIRE_LOOM := """
shader_type canvas_item;
render_mode unshaded, blend_mix;

uniform float rise = 0.0;
uniform float phase = 0.0;
uniform float wide_wave = 0.0;

float grit(vec2 p) {
	vec2 f = fract(p * vec2(124.27, 445.83));
	f += dot(f, f + 37.09);
	return fract(f.x * f.y);
}

float cells(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(grit(i), grit(i + vec2(1.0, 0.0)), f.x),
		mix(grit(i + vec2(0.0, 1.0)), grit(i + vec2(1.0)), f.x), f.y);
}

float turbulence(vec2 p) {
	mat2 turn = mat2(vec2(1.71, 1.23), vec2(-1.23, 1.71));
	float n = 0.56 * cells(p);
	p = turn * p + 12.30;
	n += 0.28 * cells(p);
	p = turn * p + 17.30;
	return n + 0.16 * cells(p);
}

void fragment() {
	vec2 p = (UV - vec2(0.5)) * 2.0;
	float t = clamp(rise, 0.0, 1.0);
	float open = 1.0 - pow(1.0 - t, 3.8);
	float wave = mix(0.70, 0.77, wide_wave);
	float spread = 0.06 + wave * open;
	float vertical_lift = smoothstep(0.0, 0.8, t);
	vec2 hot_pos = p + vec2(0.0, 0.11 * vertical_lift);
	vec2 soot_pos = p + vec2(-0.035 * t, 0.24 * vertical_lift);
	float d = length(hot_pos * vec2(1.0, 1.08));
	float smoke_d = length(soot_pos * vec2(0.97, 1.03));
	float angle = atan(hot_pos.y + 0.0001, hot_pos.x);
	float warp = turbulence(vec2(phase, 0.0) + hot_pos * vec2(4.6, 3.8) + vec2(0.0, 2.7 * t));
	float curls = turbulence(vec2(0.0, phase) + hot_pos * vec2(10.0, 7.8)
		+ vec2(warp * 1.3, 5.2 * t + warp * 1.9));
	float flame_shape = spread - d + (warp - 0.51) * 0.39
		+ (curls - 0.53) * 0.18 + sin(angle * 9.0 + warp * 14.0 - t * 9.0) * 0.045;
	float lip = 1.0 - smoothstep(0.78, 0.996, max(abs(p.x), abs(p.y)));
	float early = smoothstep(0.0, 0.035, t);
	float fire_life = early * (1.0 - smoothstep(0.31, 0.82, t));
	float flames = smoothstep(-0.055, 0.14, flame_shape)
		* (0.50 + 0.50 * smoothstep(0.23, 0.65, curls));
	float hot_curve = clamp(0.54 + flame_shape * 0.62 + (curls - 0.52) * 1.56
		+ (warp - 0.55) * 0.53 - t * 0.32, 0.0, 1.0);
	float pocket = max(0.0, 0.90 - d / max(spread, 0.07));
	hot_curve = min(1.0, hot_curve + pocket * (1.0 - smoothstep(0.19, 0.38, t)) * 0.22);
	vec3 ember = vec3(0.23, 0.034, 0.022);
	vec3 red_orange = vec3(0.93, 0.184, 0.020);
	vec3 orange = vec3(1.0, 0.48, 0.048);
	vec3 yellow = vec3(1.0, 0.78, 0.23);
	vec3 cream = vec3(1.0, 0.95, 0.75);
	vec3 pigment = mix(ember, red_orange, smoothstep(0.07, 0.37, hot_curve));
	pigment = mix(pigment, orange, smoothstep(0.30, 0.66, hot_curve));
	pigment = mix(pigment, yellow, smoothstep(0.55, 0.82, hot_curve));
	pigment = mix(pigment, cream, smoothstep(0.76, 0.98, hot_curve));

	float smoke_noise = turbulence(soot_pos * 5.2 + vec2(phase * 0.71, t * 2.1));
	float puff = 0.18 + open * 0.57 - smoke_d + (smoke_noise - 0.49) * 0.42;
	float rolling_smoke = smoothstep(-0.08, 0.24, puff) * smoothstep(0.11, 0.48, smoke_noise);
	float soot_a = rolling_smoke * smoothstep(0.11, 0.34, t)
		* (1.0 - smoothstep(0.48, 1.0, t)) * mix(0.57, 0.47, wide_wave);
	vec3 soot = mix(vec3(0.14, 0.087, 0.085), vec3(0.41, 0.29, 0.25), smoothstep(0.35, 0.71, smoke_noise));
	float flame_a = flames * fire_life * mix(0.94, 0.90, wide_wave);
	float overall = flame_a + soot_a * (1.0 - flame_a);
	vec3 shaded = (pigment * flame_a + soot * soot_a * (1.0 - flame_a)) / max(overall, 0.0001);
	COLOR = vec4(shaded, overall * lip);
}
"""
static var _shared_fire: Shader
var _fire_panel: ColorRect
var _fire_material: ShaderMaterial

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
	if kind in ["bomb_bloom", "mega_bomb_wave"]:
		_install_fire()


func _process(delta: float) -> void:
	age += delta
	if age >= delay + lifetime:
		queue_free()
	elif age >= delay:
		if is_instance_valid(_fire_panel):
			_fire_panel.show()
			_fire_material.set_shader_parameter("rise", clampf((age - delay) / lifetime, 0.0, 1.0))
		queue_redraw()

func _install_fire() -> void:
	if _shared_fire == null:
		_shared_fire = Shader.new()
		_shared_fire.code = FIRE_LOOM
	_fire_material = ShaderMaterial.new()
	_fire_material.shader = _shared_fire
	_fire_material.set_shader_parameter("phase", fposmod(position.x * .113 + position.y * .071, 20.0))
	_fire_material.set_shader_parameter("wide_wave", 1.0 if kind == "mega_bomb_wave" else 0.0)
	_fire_panel = ColorRect.new()
	_fire_panel.name = "TurbulentFire"
	_fire_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fire_panel.material = _fire_material
	_fire_panel.show_behind_parent = true
	var extent := Vector2(.99, .90) if kind == "mega_bomb_wave" else Vector2(1.0, 1.06)
	_fire_panel.size = extent * radius * 2.72
	_fire_panel.position = -_fire_panel.size * .5
	_fire_panel.visible = delay <= 0.0
	add_child(_fire_panel)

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
		"bomb_bloom", "mega_bomb_wave":
			_fire_embers(t, open, fade, kind == "mega_bomb_wave")
		"crate_crack", "crate_shatter":
			_draw_wood(t, fade, kind == "crate_shatter")
		"wave":
			_bomb(t, open, fade)
		"kite_trail":
			_kite(t, fade)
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


func _fire_embers(t: float, open: float, fade: float, mega: bool) -> void:
	# Bounded hot fragments break the otherwise soft silhouette at high speed,
	# then arc down and darken; the smoke remains softly layered beneath.
	var count := 16 if mega else 11
	var scale_draw := 1.15 if mega else 1.0
	var sparks := fade * (1.0 - smoothstep(.70, 1.0, t))
	for i in count:
		var ray := rays[i]
		var extend := radius * (.15 + 1.03 * open) * (1.0 + float(i % 3) * .10)
		var drift := Vector2(0, (39.0 if mega else 24.0) * t * t)
		var p := ray * extend * scale_draw + drift
		var axis := ray.normalized()
		var tail := axis * lerpf(3.0, 12.0, pow(1.0 - t, .55)) * scale_draw
		var a := sparks * (.69 + float(i % 2) * .27)
		var hot := Color("#ffa12d").lerp(Color("#fff0b0"), 1.0 - smoothstep(.08, .73, t))
		draw_line(p - tail, p, Color(Color("#ff5810"), a * .29), 3.4 * scale_draw, true)
		draw_line(p - tail * .55, p, Color(hot, a), 1.3 * scale_draw, true)
		draw_circle(p, 1.15 * scale_draw, Color(hot, a), true, -1.0, true)
	if t < .26:
		var early := smoothstep(0.0, .04, t) * (1.0 - smoothstep(.09, .26, t))
		var core := minf(radius, 145.0) * (.11 + open * .21)
		draw_circle(Vector2.ZERO, core, Color(Color("#ffdca1"), .19 * early), true, -1.0, true)
		draw_circle(Vector2.ZERO, core * .44, Color(Color("#fff6d8"), .31 * early), true, -1.0, true)


func _draw_wood(t: float, fade: float, shatter: bool) -> void:
	var parts := rays.size() if shatter else mini(rays.size(), 4)
	var throw_distance := (maxf(radius, 29.0) * 1.14) if shatter else (maxf(radius, 22.0) * .52)
	var dust := (1.0 - t) * (.27 if shatter else .14)
	draw_circle(Vector2.ZERO, 7.0 + throw_distance * .43 * t, Color("#d6a86f", dust), true, -1.0, true)
	for i in parts:
		var dir := rays[i]
		var tip := dir.normalized().rotated((5.0 + float(i) * .37) * t) * (5.0 if shatter else 3.0)
		var side := tip.orthogonal() * .43
		var p := dir * throw_distance * t * (1.34 - .34 * t) + Vector2.DOWN * throw_distance * .46 * t * t
		draw_colored_polygon(PackedVector2Array([p - tip - side, p + tip - side * .65,
			p + tip * .73 + side, p - tip * .57 + side * .77]), Color("#986341" if i % 2 == 0 else "#d09860", fade))
		draw_line(p - tip - side, p + tip - side * .65, Color("#ffe4ac", .84 * fade), 1.35, true)
	if not shatter:
		var a := Vector2(-1, -1) * (4.0 + radius * .12)
		var b := Vector2(1, 1) * (5.0 + radius * .12)
		draw_polyline(PackedVector2Array([a, Vector2(-1.0, 2.5), Vector2(3.0, -.5), b]),
			Color("#693929", fade * .89), 2.4, true)
