extends Control
# One orthographic 2:1 projection for architecture, props and walking.
const BAY := 240.0
const DEPTH := 220.0
const ORIGIN := Vector2(1800, 180)
# Four wings, with a continuous cross-shaped outdoor gallery.
const CELLS := [Vector2i(2,4),Vector2i(2,2),Vector2i(1,1),Vector2i(3,1),Vector2i(0,1),Vector2i(4,3),Vector2i(3,2),Vector2i(1,2),Vector2i(0,0),Vector2i(4,4),Vector2i(1,0),Vector2i(3,0),Vector2i(4,0),Vector2i(0,3),Vector2i(4,1),Vector2i(0,2),Vector2i(0,4),Vector2i(1,3),Vector2i(2,0),Vector2i(3,4),Vector2i(2,5),Vector2i(4,5),Vector2i(2,3)]
const OUTSIDE := [0,9,16,19,20,21,22]
const STEP := Vector2(340,320)
static func project(p: Vector2) -> Vector2:
	return ORIGIN + Vector2(p.x-p.y,(p.x+p.y)*.5)
static func base(room: int) -> Vector2:
	return Vector2(CELLS[room])*STEP
static func feet(room: int) -> Vector2:
	return project(base(room)+Vector2(120,110))
static func doorway(room: int) -> Vector2:
	return base(room)+Vector2(120,DEPTH)
static func route(a: int,b: int) -> Array[Vector2]:
	var x := doorway(a)
	var y := doorway(b)
	var lane := -50.0
	if a == b:
		return [feet(b)]
	return [project(x),project(x+Vector2(0,50)),project(Vector2(lane,x.y+50)),project(Vector2(lane,y.y+50)),project(y+Vector2(0,50)),project(y),feet(b)]
func quad(a: Vector2,b: Vector2,c: Vector2,d: Vector2,color: Color) -> void:
	draw_colored_polygon(PackedVector2Array([a,b,c,d]),color)
func floor_rect(p: Vector2,s: Vector2,color: Color) -> void:
	quad(project(p),project(p+Vector2(s.x,0)),project(p+s),project(p+Vector2(0,s.y)),color)
func wall(a: Vector2,b: Vector2,h: float) -> void:
	var p := project(a)
	var q := project(b)
	var up := Vector2(0,-h)
	quad(p,q,q+up,p+up,Color("#d6ad88"))
	for i in range(1,5):
		var v := up*i/5.0
		draw_line(p+v,q+v,Color("#b28e70"),1)
	draw_line(p+up,q+up,Color("#f4dfbf"),5)
	draw_line(p+Vector2(0,-9),q+Vector2(0,-9),Color("#326b91"),8)
	for i in range(1,9):
		var t := float(i)/9.0
		var m := p.lerp(q,t)+Vector2(0,-9)
		draw_colored_polygon(PackedVector2Array([m+Vector2(-4,0),m+Vector2(0,-3),m+Vector2(4,0),m+Vector2(0,3)]),Color("#e9c27e"))
func window_panel(a: Vector2,b: Vector2) -> void:
	var p := project(a)
	var q := project(b)
	var bottom := Vector2(0,-24)
	var top := Vector2(0,-58)
	quad(p+bottom,q+bottom,q+top,p+top,Color("#805c43"))
	for i in range(4):
		var l := p.lerp(q,float(i)/4.0+.025)
		var r := p.lerp(q,float(i+1)/4.0-.025)
		quad(l+bottom+Vector2(0,-3),r+bottom+Vector2(0,-3),r+top+Vector2(0,5),l+top+Vector2(0,5),Color("#a8d1cf"))
		quad(l+top+Vector2(0,5),r+top+Vector2(0,5),r+top,l+top,Color("#d5a44e") if i%2==0 else Color("#528ba3"))
	draw_line(p+Vector2(0,-41),q+Vector2(0,-41),Color("#805c43"),3,true)
	draw_line(p+bottom,q+bottom,Color("#eed1a9"),4,true)
func column(p: Vector2) -> void:
	var v := project(p)
	draw_rect(Rect2(v+Vector2(-5,-85),Vector2(10,85)),Color("#c49b77"))
	draw_rect(Rect2(v+Vector2(-4,-82),Vector2(5,79)),Color("#ecd0ae"))
	draw_rect(Rect2(v+Vector2(-8,-86),Vector2(16,6)),Color("#f0d7b6"))
	draw_rect(Rect2(v+Vector2(-8,-7),Vector2(16,7)),Color("#e2bd98"))
func arch(a: Vector2,b: Vector2) -> void:
	var p := project(a)
	var q := project(b)
	var points := PackedVector2Array([p,p+Vector2(0,-36)])
	for i in range(17):
		var t := float(i)/16.0
		points.append(p.lerp(q,t)+Vector2(0,-36-sin(t*PI)*23))
	points.append(q)
	draw_polyline(points,Color("#b78c66"),12,true)
	draw_polyline(points,Color("#f1d4ae"),7,true)
var locked_rooms: Array[int] = []
var darkness: Dictionary = {}
func set_room_light(value: float, room: int) -> void:
	darkness[room] = value
	queue_redraw()
func _draw() -> void:
	floor_rect(Vector2(-100,-100),Vector2(1800,2100),Color("#b4a58c"))
	# Continuous paved access lanes between every row and along the west edge.
	floor_rect(Vector2(-80,-40),Vector2(60,2000),Color("#d3c4ad"))
	for row in 6:
		var y := row*STEP.y+DEPTH+20
		floor_rect(Vector2(-80,y),Vector2(1760,60),Color("#d3c4ad"))
		for x in range(-80,1680,40):
			var a := project(Vector2(x,y))
			draw_line(a,project(Vector2(x,y+60)),Color("#b6a58e"),1,true)
		for edge in [0.0,60.0]:
			draw_line(project(Vector2(-80,y+edge)),project(Vector2(1680,y+edge)),Color("#eee0c8"),3,true)
	for room in CELLS.size():
		var p := base(room)
		var outdoor: bool = room in OUTSIDE
		for x in 12:
			for y in 11:
				var tint := Color("#bca88c") if outdoor else Color("#e4c4a4")
				if (x+y)%2==1:
					tint = tint.darkened(.055)
				floor_rect(p+Vector2(x*20,y*20),Vector2(20,20),tint)
				if not outdoor:
					var tile := p+Vector2(x*20,y*20)
					draw_line(project(tile),project(tile+Vector2(20,0)),Color("#c5a587"),.7,true)
					draw_line(project(tile),project(tile+Vector2(0,20)),Color("#c5a587"),.7,true)
		if not outdoor:
			floor_rect(p+Vector2(12,12),Vector2(216,5),Color("#477d99"))
			floor_rect(p+Vector2(12,12),Vector2(5,196),Color("#477d99"))
	# Back-to-front wall ordering; front walls are cut away.
	var order: Array = range(CELLS.size())
	order.sort_custom(func(a,b): return base(a).x+base(a).y < base(b).x+base(b).y)
	for room in order:
		if room in OUTSIDE:
			continue
		var p := base(room)
		wall(p,p+Vector2(BAY,0),85)
		wall(p,p+Vector2(0,DEPTH),85)
		for offset in [30.0,145.0]:
			window_panel(p+Vector2(offset,0),p+Vector2(offset+60,0))
			window_panel(p+Vector2(0,offset),p+Vector2(0,offset+60))
		column(p)
		column(p+Vector2(120,0))
		wall(p+Vector2(BAY,0),p+Vector2(BAY,DEPTH),18)
		wall(p+Vector2(0,DEPTH),p+Vector2(85,DEPTH),18)
		wall(p+Vector2(155,DEPTH),p+Vector2(BAY,DEPTH),18)
		arch(p+Vector2(85,DEPTH),p+Vector2(155,DEPTH))
	for room in CELLS.size():
		var alpha := float(darkness.get(room,.20 if room in locked_rooms else 0.0))
		if alpha <= 0.0:
			continue
		var p := base(room)
		floor_rect(p,Vector2(BAY,DEPTH),Color(0.08,0.07,0.06,alpha))
		if not room in OUTSIDE:
			var a := project(p)
			var b := project(p+Vector2(BAY,0))
			var d := project(p+Vector2(0,DEPTH))
			var lift := Vector2(0,-85)
			quad(a,b,b+lift,a+lift,Color(0.08,0.07,0.06,alpha))
			quad(a,d,d+lift,a+lift,Color(0.08,0.07,0.06,alpha))

static func prop_spots(room: int) -> Array[Vector2]:
	var layouts := [
		[Vector2(35,45),Vector2(120,45),Vector2(205,45),Vector2(40,155),Vector2(200,155)],
		[Vector2(40,45),Vector2(120,40),Vector2(200,45),Vector2(45,150),Vector2(195,150)],
		[Vector2(40,45),Vector2(120,40),Vector2(200,45),Vector2(45,150),Vector2(195,150)],
		[Vector2(40,45),Vector2(120,40),Vector2(200,45),Vector2(45,150),Vector2(195,150)],
		[Vector2(40,45),Vector2(120,40),Vector2(200,45),Vector2(45,150),Vector2(195,150)],
		[Vector2(40,45),Vector2(120,40),Vector2(200,45),Vector2(45,150),Vector2(195,150)],
		[Vector2(40,45),Vector2(120,40),Vector2(200,45),Vector2(45,150),Vector2(195,150)],
		[Vector2(40,45),Vector2(120,40),Vector2(200,45),Vector2(45,150),Vector2(195,150)],
		[Vector2(40,45),Vector2(120,40),Vector2(200,45),Vector2(45,150),Vector2(195,150)],
		[Vector2(35,45),Vector2(120,45),Vector2(205,45),Vector2(40,155),Vector2(200,155)],
		[Vector2(65,65),Vector2(185,45),Vector2(35,145),Vector2(200,95),Vector2(105,45)],
		[Vector2(55,65),Vector2(95,105),Vector2(190,35),Vector2(120,85),Vector2(205,125)],
		[Vector2(40,45),Vector2(120,40),Vector2(200,45),Vector2(45,150),Vector2(195,150)],
		[Vector2(40,45),Vector2(120,40),Vector2(200,45),Vector2(45,150),Vector2(195,150)],
		[Vector2(40,45),Vector2(120,40),Vector2(200,45),Vector2(45,150),Vector2(195,150)],
		[Vector2(40,45),Vector2(120,40),Vector2(200,45),Vector2(45,150),Vector2(195,150)],
		[Vector2(35,45),Vector2(120,45),Vector2(205,45),Vector2(40,155),Vector2(200,155)],
		[Vector2(40,45),Vector2(120,40),Vector2(200,45),Vector2(45,150),Vector2(195,150)],
		[Vector2(40,45),Vector2(120,40),Vector2(200,45),Vector2(45,150),Vector2(195,150)],
		[Vector2(35,45),Vector2(120,45),Vector2(205,45),Vector2(40,155),Vector2(200,155)],
		[Vector2(35,45),Vector2(120,45),Vector2(205,45),Vector2(40,155),Vector2(200,155)],
		[Vector2(35,45),Vector2(120,45),Vector2(205,45),Vector2(40,155),Vector2(200,155)],
		[Vector2(35,45),Vector2(120,45),Vector2(205,45),Vector2(40,155),Vector2(200,155)],
	]
	var result: Array[Vector2] = []
	result.assign(layouts[room])
	return result
static func prop_extent(room: int, slot: int) -> Vector2:
	if room == 10 and slot == 0:
		return Vector2(116,90)
	if room == 11 and slot == 0:
		return Vector2(110,80)
	if room == 19 and slot == 0:
		return Vector2(110,75)
	if room == 16 and slot < 2:
		return Vector2(92,125)
	return Vector2(74,76)
