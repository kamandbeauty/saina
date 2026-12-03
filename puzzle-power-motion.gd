extends Node2D
## Candy-only flight visuals. The caller passes the exact resolved endpoints and
## timings; this non-interactive CanvasItem never reads or mutates board state.

const CREAM := Color("#fff9d1")
const PEACH := Color("#ffb85b")
const HOT_PINK := Color("#ff7cab")
const MINT := Color("#91fff2")
const COOL_BLUE := Color("#59d6ff")
const ROCKET_FADE := .075
const KITE_FADE := .055

var kind := ""
var lifetime := .0
var span := Vector2.ZERO
var delay := .0
var age := .0
var _flight := .0
var _size := 39.5
var _art: Texture2D


func play(layer: Control, effect_kind: String, texture: Texture2D, start: Vector2,
		finish: Vector2, seconds: float, gem_size: float, wait: float = 0.0) -> void:
	if not is_instance_valid(layer) or not layer.is_inside_tree() or texture == null or start.is_equal_approx(finish):
		free()
		return
	kind = effect_kind
	_art = texture
	span = finish - start
	position = start
	_flight = maxf(.012,seconds)
	_size = maxf(1.0,gem_size)
	delay = maxf(0.0,wait)
	lifetime = minf(.65,delay + _flight + (ROCKET_FADE if kind == "rocket_trail" else KITE_FADE))
	z_index = 5
	name = "SugarRocketMotion" if kind == "rocket_trail" else "SilkKiteMotion"
	layer.add_child(self, true)


func _process(delta: float) -> void:
	age += delta
	if age >= lifetime:
		queue_free()
	else:
		queue_redraw()


func fraction_at_time(seconds: float) -> float:
	return clampf((seconds-delay)/_flight,0.0,1.0)


func point_at_progress(progress: float) -> Vector2:
	var u := clampf(progress,0.0,1.0)
	if kind == "rocket_trail":
		return span * u
	var direction := span.normalized()
	var crosswind := direction.orthogonal()
	var loft := clampf(span.length() * .28 + 43.0,54.0,100.0)
	# If the start is close to the top of the landscape frame, avoid a path
	# that jumps out of the picture. The endpoint remains exact.
	loft = minf(loft,maxf(26.0,minf(position.y,position.y+span.y)*.86))
	var lead := span*.20 + Vector2.UP*loft + crosswind*(8.0 if span.x>=0.0 else -8.0)
	var bow := span*.73 + Vector2.UP*loft*.93 - crosswind*(21.0 if span.x>=0.0 else -21.0)
	return Vector2.ZERO.bezier_interpolate(lead,bow,span,u)


func _texture(at: Vector2, angle: float, zoom: float, alpha: float) -> void:
	draw_set_transform(at,angle,Vector2.ONE*zoom)
	draw_texture_rect(_art,Rect2(Vector2.ONE*(-_size*.5),Vector2.ONE*_size),false,Color(1.0,1.0,1.0,alpha))
	draw_set_transform(Vector2.ZERO)


func _spark(at: Vector2, r: float, turn: float, c: Color) -> void:
	var a := Vector2.from_angle(turn)*r
	var b := a.orthogonal()*.57
	draw_colored_polygon(PackedVector2Array([at+a,at+b,at-a,at-b]),c)


func _rocket(u: float, visibility: float) -> void:
	var along := span.normalized()
	var wing := along.orthogonal()
	var at := span*u
	var width := _size/39.5
	var stage := smoothstep(0.0,.125,u)
	var wind := minf(at.length(), maxf(20.0, minf(111.0,span.length()*.69)))
	var trail := at-along*wind
	if wind > .5:
		draw_line(trail,at,Color("#87385b",visibility*.47),width*17.0,true)
		draw_line(trail,at,Color(HOT_PINK,visibility*.34),width*12.0,true)
		draw_line(trail.lerp(at,.055),at,Color(PEACH,visibility*.79),width*5.7,true)
		draw_line(trail.lerp(at,.23),at,Color(CREAM,visibility*.86),width*1.95,true)
		for index in 7:
			var d := float(index+1) / 8.0
			var spin := d*7.0+u*19.0
			var point := at.lerp(trail,d) + wing*sin(spin) * (2.9+d*7.7) * width
			var pigment := PEACH if index % 2 == 0 else CREAM
			_spark(point,width*(3.25-d*1.55),along.angle(),Color(pigment,visibility*(.92-d*.51)))
	draw_circle(at,10.2*width,Color(PEACH,visibility*.15),true,-1.0,true)
	_texture(at,along.angle(), .82+.21*stage,visibility)


func _kite(u: float, visibility: float) -> void:
	var at := point_at_progress(u)
	var trail_start := maxf(0.0,u-.36)
	var teal := PackedVector2Array()
	var cream := PackedVector2Array()
	var ribbon := PackedVector2Array()
	for i in 12:
		var ratio := float(i)/11.0
		var t := lerpf(trail_start,u,ratio)
		var p := point_at_progress(t)
		var tangent := (point_at_progress(minf(1.0,t+.012))-point_at_progress(maxf(0.0,t-.012))).normalized()
		var sway := sin(t*TAU*1.94+u*3.1)*(1.0-ratio)*8.0
		teal.append(p)
		cream.append(p+tangent.orthogonal()*sway)
		ribbon.append(p-tangent.orthogonal()*sway*.70)
	if u > .008:
		draw_polyline(teal,Color("#2b4373",visibility*.36),8.4,true)
		draw_polyline(teal,Color(COOL_BLUE,visibility*.37),5.2,true)
		draw_polyline(cream,Color(MINT,visibility*.90),2.7,true)
		draw_polyline(ribbon,Color(HOT_PINK,visibility*.65),1.7,true)
		for i in 4:
			var q := float(i+1)/5.0
			var spark := point_at_progress(lerpf(trail_start,u,q)) + Vector2.from_angle(u*10.0+q*12.0)*5.8
			_spark(spark,1.8+q*1.75,u*2.7+i,Color(CREAM if i%2==0 else MINT,visibility*(.4+q*.5)))
	var angle := (point_at_progress(minf(1.0,u+.013))-point_at_progress(maxf(0.0,u-.013))).angle()
	var bank := clampf(sin(angle)*.34+sin(u*TAU)*.12,-.43,.43)
	_texture(at,bank,1.0+.11*sin(PI*u),visibility)


func _draw() -> void:
	if _art == null or age < delay:
		return
	var u := fraction_at_time(age)
	var opacity := 1.0 - smoothstep(delay+_flight,lifetime,age)
	if kind == "rocket_trail":
		_rocket(u,opacity)
	else:
		_kite(u,opacity)
