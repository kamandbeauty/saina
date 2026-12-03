extends Node2D
## Presentation-only options for power pairs. Coordinates are local to layer.
## No effects in this helper select targets, damage cells or mutate game state.

const PowerMotion = preload("res://puzzle-power-motion.gd")
const DURATION := .60
const AIR_START := .08
const LAND := .80
const MILK := Color("#fff9d8")
const GOLD := Color("#ffd281")
const MINT := Color("#9ffff4")
const ROSE := Color("#f99fc3")
const ROCKET_START := .095
const ROCKET_PACE := .00058
const ROCKET_FADE := .075

var _art: Array[Texture2D] = []
var _rotations: Array[float] = []
var _source: Array[Vector2] = []
var _dest := Vector2.ZERO
var _heading := Vector2.RIGHT
var _size := 39.5
var _progress := 0.0


static func kite_bomb_flight(layer: Control, a: Texture2D, b: Texture2D, bomb: Texture2D,
		source_a: Vector2, source_b: Vector2, target: Vector2,
		rotation_a: float, rotation_b: float, size: float) -> void:
	if not is_instance_valid(layer) or not layer.is_inside_tree() or a == null or b == null or bomb == null:
		return
	var branch = (load("res://puzzle-combo-motion.gd") as Script).new()
	branch._art.assign([a,b,bomb])
	branch._rotations.assign([rotation_a,rotation_b])
	branch._source.assign([source_a,source_b])
	branch._dest = target
	var heading := (target-(source_a+source_b)*.5).normalized()
	branch._heading = heading if heading.length_squared() > .001 else Vector2.RIGHT
	branch._size = maxf(1.0,size)
	branch.z_index = 9
	branch.name = "KiteBombFlight"
	layer.add_child(branch,true)
	var timeline: Tween = branch.create_tween()
	timeline.tween_method(branch._advance,0.0,1.0,DURATION)
	await timeline.finished
	if is_instance_valid(branch):
		branch.hide()
		branch.queue_free()


static func rocket_cross(layer: Control, rocket: Texture2D, center: Vector2, origin: Vector2,
		grid_size: Vector2, step: float, icon_size: float, radius: int) -> void:
	if not is_instance_valid(layer) or not layer.is_inside_tree() or rocket == null or step <= 0.0 or grid_size.x <= 0.0 or grid_size.y <= 0.0:
		return
	var clip := Control.new()
	clip.name = "RocketComboCross"
	clip.position = origin
	clip.size = grid_size
	clip.clip_contents = true
	clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(clip,true)
	var focal := center-origin
	var life := 0.0
	for k in range(-clampi(radius,0,2),clampi(radius,0,2)+1):
		var row := focal + Vector2(0,float(k)*step)
		if row.y >= 0.0 and row.y < grid_size.y and row.x >= 0.0 and row.x <= grid_size.x:
			for edge: float in [0.0,grid_size.x]:
				life = maxf(life,_rocket(clip,rocket,row,Vector2(edge,row.y),icon_size))
		var column := focal + Vector2(float(k)*step,0)
		if column.x >= 0.0 and column.x < grid_size.x and column.y >= 0.0 and column.y <= grid_size.y:
			for edge: float in [0.0,grid_size.y]:
				life = maxf(life,_rocket(clip,rocket,column,Vector2(column.x,edge),icon_size))
	if life <= 0.0:
		clip.queue_free()
		return
	var cleanup := clip.create_tween()
	cleanup.tween_interval(life + .04)
	cleanup.tween_callback(clip.queue_free)


static func _rocket(clip: Control, rocket: Texture2D, a: Vector2, b: Vector2, icon_size: float) -> float:
	var distance := a.distance_to(b)
	if distance <= .5:
		return 0.0
	var motion := PowerMotion.new()
	motion.play(clip,"rocket_trail",rocket,a,b,distance*ROCKET_PACE,icon_size,ROCKET_START)
	return ROCKET_START + maxf(.012,distance*ROCKET_PACE) + ROCKET_FADE


func _advance(t: float) -> void:
	_progress = t
	queue_redraw()


func point_at_progress(index: int, t: float) -> Vector2:
	var start := _source[index]
	var wind := smoothstep(0.0,AIR_START,t)
	var lift := clampf((t-AIR_START)/(LAND-AIR_START),0.0,1.0)
	var direction := (-1.0 if index == 0 else 1.0)
	var normal := _heading.orthogonal()
	var prepared := start + wind * (Vector2.DOWN*3.3 + normal * direction*2.7)
	var loft := clampf(prepared.distance_to(_dest)*.29+35.0,42.0,95.0)
	loft = minf(loft,maxf(26.0,minf(prepared.y,_dest.y)*.86))
	var ease := lerpf(lift,smoothstep(0.0,1.0,lift),.55)
	var lead := prepared.lerp(_dest,.21) + Vector2.UP*loft + normal*direction*19.0
	var tuck := prepared.lerp(_dest,.70) + Vector2.UP*loft*.86 - normal*direction*19.0
	return prepared.bezier_interpolate(lead,tuck,_dest,ease)


func _texture(art: Texture2D, location: Vector2, angle: float, scale_now: float, opacity: float) -> void:
	var dim := Vector2.ONE*_size
	draw_set_transform(location,angle,Vector2.ONE*scale_now)
	draw_texture_rect(art,Rect2(-dim*.5,dim),false,Color(1.0,1.0,1.0,opacity))
	draw_set_transform(Vector2.ZERO)


func _spark(p: Vector2, size: float, tilt: float, pigment: Color) -> void:
	var x := Vector2.from_angle(tilt)*size
	var y := x.orthogonal()*.48
	draw_colored_polygon(PackedVector2Array([p-x,p-y,p+x,p+y]),pigment)


func _ribbon(index: int, t: float, opacity: float) -> void:
	if opacity < .012:
		return
	var ink := MINT if index == 0 else GOLD
	var contrast := ROSE if index == 0 else Color("#ffa870")
	var silk := PackedVector2Array()
	var thread := PackedVector2Array()
	for i in 12:
		var s := float(i)/11.0
		var sample := maxf(AIR_START,t - (1.0-s)*.215)
		var p := point_at_progress(index,sample)
		var sway := sin(sample*TAU*2.4 + index) * (1.0-s) * 6.7
		silk.append(p)
		thread.append(p + _heading.orthogonal()*sway)
	draw_polyline(silk,Color("#4f315d",opacity*.33),7.8,true)
	draw_polyline(silk,Color(ink,opacity*.48),4.6,true)
	draw_polyline(thread,Color(contrast,opacity*.89),1.85,true)
	# A handful of moving sugar sparks, no independent emitters.
	for i in 3:
		var s := float(i+1)/4.0
		var sample := maxf(AIR_START,t - (.042+s*.12))
		var p := point_at_progress(index,sample)
		var direction := Vector2.from_angle(float(i)*2.65 + float(index) + t*8.6)
		_spark(p+direction*(3.0+s*5.5), 1.8+s, direction.angle(), Color(MILK if i%2==0 else ink,opacity*(.97-s*.51)))


func _mark(t: float, pull: float) -> void:
	if pull < .012:
		return
	var contraction := 1.0 - smoothstep(.47,LAND,t)
	var r := _size*(.32+.34*contraction)
	draw_circle(_dest,r*.92,Color(GOLD,pull*.13),true,-1.0,true)
	for j in 3:
		var aim := TAU*float(j)/3.0 + t*1.35
		draw_arc(_dest,r,aim,aim+.91,10,Color(GOLD if j==0 else MINT,pull*.63),1.30,true)
		_spark(_dest+Vector2.from_angle(aim+.92)*r,2.1,aim,Color(MILK,pull*.87))


func _draw() -> void:
	if _art.size() != 3:
		return
	var t := _progress
	var airborne := smoothstep(.09,.27,t)
	var merge := smoothstep(.715,LAND+.027,t)
	var source_alpha := 1.0 - merge
	var transit := airborne * (1.0 - smoothstep(.70,LAND+.06,t))
	_mark(t,airborne*(1.0-smoothstep(.71,.91,t)))
	_ribbon(0,t,transit)
	_ribbon(1,t,transit)
	if source_alpha > .002:
		for i in 2:
			var p := point_at_progress(i,t)
			var tangent := point_at_progress(i,minf(1.0,t+.012))-point_at_progress(i,maxf(0.0,t-.012))
			var bank := clampf(sin(tangent.angle())*.32 + sin(t*TAU)*.105,-.43,.43) * airborne
			var puff := 1.0 + .22*airborne - .27*merge
			_texture(_art[i],p,_rotations[i]+bank,puff,source_alpha)
	var seal := smoothstep(LAND-.024,LAND+.047,t)
	var finish := 1.0 - smoothstep(.92,1.0,t)
	var joined := seal*finish
	if joined > .002:
		var glow := seal * (1.0-smoothstep(.86,.99,t))
		draw_circle(_dest,_size*(.40+.30*glow),Color(GOLD,.28*joined),true,-1.0,true)
		var zoom := 1.0 + .23*sin(PI*clampf((t-LAND)/.13,0.0,1.0))
		_texture(_art[2],_dest,0.0,zoom,joined)
		for j in 5:
			var a := TAU*float(j)/5.0+.29
			var p := _dest + Vector2.from_angle(a)*_size*(.43+.38*smoothstep(LAND,.98,t))
			_spark(p,2.0+2.7*glow,a,Color(MILK if j%2==0 else GOLD,.9*glow))
