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
	var plaster := Color("#d6ad88") if absf(a.x-b.x) > 1.0 else Color("#bc9475")
	quad(p,q,q+up,p+up,plaster)
	for band in range(5):
		var top := up * float(band) / 5.0
		var bottom := up * float(band + 1) / 5.0
		quad(p+top,q+top,q+bottom,p+bottom,plaster.lightened(float(band) * .028))
	if h > 30:
		for i in range(1, 13):
			var t := float(i) / 13.0
			var mark := p.lerp(q, t) + Vector2(0, -13)
			draw_line(mark, mark + Vector2(0, -8), plaster.darkened(.22), 1.0, true)
		draw_line(p+Vector2(0,-22),q+Vector2(0,-22),Color("#efd6aa"),2,true)
	for i in range(1,5):
		var v := up*i/5.0
		draw_line(p+v,q+v,Color("#b28e70"),1)
	draw_line(p+up,q+up,Color("#f4dfbf"),5)
	draw_line(p+Vector2(0,-9),q+Vector2(0,-9),Color("#326b91"),8)
	for i in range(1,9):
		var t := float(i)/9.0
		var m := p.lerp(q,t)+Vector2(0,-9)
		draw_colored_polygon(PackedVector2Array([m+Vector2(-4,0),m+Vector2(0,-3),m+Vector2(4,0),m+Vector2(0,3)]),Color("#e9c27e"))
func rosette(p: Vector2, radius: float, ink: Color, gold: Color) -> void:
	var points := PackedVector2Array()
	for k in 16:
		var angle := TAU*k/16.0
		var r := radius if k%2==0 else radius*.48
		points.append(project(p+Vector2(cos(angle),sin(angle))*r))
	draw_colored_polygon(points,ink)
	var inner := PackedVector2Array()
	for k in 8:
		var angle := TAU*k/8.0
		inner.append(project(p+Vector2(cos(angle),sin(angle))*radius*.32))
	draw_colored_polygon(inner,gold)
func floor_border(p: Vector2) -> void:
	var blue := Color("#315e79")
	var gold := Color("#d7ad72")
	for edge in [10.0,202.0]:
		floor_rect(p+Vector2(10,edge),Vector2(220,8),blue)
		for x in range(20,225,16):
			rosette(p+Vector2(x,edge+4),3.0,gold,Color("#91c8c0"))
	for edge in [10.0,222.0]:
		floor_rect(p+Vector2(edge,18),Vector2(8,184),blue)
		for y in range(25,202,16):
			rosette(p+Vector2(edge+4,y),3.0,gold,Color("#91c8c0"))
func lantern(p: Vector2) -> void:
	var v := project(p)+Vector2(0,-48)
	draw_circle(v,12,Color(1.0,.73,.32,.07))
	draw_circle(v,8,Color(1.0,.73,.32,.12))
	draw_line(v+Vector2(0,-15),v+Vector2(0,-6),Color("#79583c"),2,true)
	draw_colored_polygon(PackedVector2Array([v+Vector2(-5,-5),v+Vector2(5,-5),v+Vector2(4,6),v+Vector2(-4,6)]),Color("#a77a3f"))
	draw_rect(Rect2(v+Vector2(-2,-3),Vector2(4,7)),Color("#ffe3a2"))
	draw_line(v+Vector2(-5,-5),v+Vector2(5,-5),Color("#f0c77c"),2,true)
func plinth(p: Vector2) -> void:
	var a := project(p)
	var b := project(p+Vector2(BAY,0))
	var d := project(p+Vector2(0,DEPTH))
	var e := project(p+Vector2(BAY,DEPTH))
	var drop := Vector2(0,8)
	quad(d,e,e+drop,d+drop,Color("#9c8068"))
	quad(b,e,e+drop,b+drop,Color("#b69a7c"))
	draw_line(d,e,Color("#f2d9b6"),2,true)
	draw_line(b,e,Color("#e2c29c"),2,true)
# Permanent architectural finishes only; furniture and landscaping remain purchasable.
const TIMBER_ROOMS := [4,7,10,11,17,18]
const FINISHES := ["#c2a88b","#e6c8a4","#bba18a","#c8a17e","#e1bda7","#c4c9ad","#b5c9c4","#e0c3a0","#a99b8c","#c3ad91","#e3c4b8","#d9c8b3","#b6a48d","#a9aaa5","#bda58c","#cbb394","#bba88b","#d8b28e","#c7b5a0","#b6b9b2","#a7a5a0","#a6aaa9","#d9bd98"]
var material_cache: Dictionary = {}
func material_floor(p: Vector2, s: Vector2, key: String) -> void:
	if not material_cache.has(key):
		var path := "res://assets/materials/" + key + ".jpg"
		material_cache[key] = load(path) if ResourceLoader.exists(path) else null
	var tex: Texture2D = material_cache[key]
	if tex == null:
		return
	var corners := PackedVector2Array([project(p),project(p+Vector2(s.x,0)),project(p+s),project(p+Vector2(0,s.y))])
	var uv_origin := Vector2(fposmod(p.x * .0073, .56), fposmod(p.y * .0091, .56))
	var uv_size := Vector2(minf(s.x * .012, .42), minf(s.y * .012, .42))
	var uv := PackedVector2Array([uv_origin, uv_origin + Vector2(uv_size.x, 0), uv_origin + uv_size, uv_origin + Vector2(0, uv_size.y)])
	draw_polygon(corners, PackedColorArray([Color("#fff5e8")]), uv, tex)
func courtyard_finish(p: Vector2) -> void:
	var stone := Color("#b89b78")
	var grout := Color("#8f785f")
	for y in range(0,220,22):
		for x in range(0,240,30):
			var start := float(x)+float(int(y/22)%2)*15.0
			if start >= BAY:
				continue
			var w := minf(30.0,BAY-start)
			var tile := p+Vector2(start,y)
			var tone := stone.lightened(float((x*7+y*3)%17)/100.0)
			floor_rect(tile,Vector2(w-.8,21.2),tone)
			material_floor(tile,Vector2(w-.8,21.2),"courtyard_stone")
			draw_line(project(tile),project(tile+Vector2(w-.8,0)),tone.lightened(.18),1,true)
			draw_line(project(tile+Vector2(0,21.2)),project(tile+Vector2(w-.8,21.2)),grout,.8,true)
	for y in [12.0,198.0]:
		floor_rect(p+Vector2(8,y),Vector2(224,10),Color("#795d46"))
		floor_rect(p+Vector2(10,y+2),Vector2(220,6),Color("#d3b38b"))
		for x in range(16,228,12):
			rosette(p+Vector2(x,y+5),3.2,Color("#587e83"),Color("#e9c78e"))
	for x in [8.0,222.0]:
		floor_rect(p+Vector2(x,22),Vector2(10,176),Color("#b39572"))
		for y in range(28,198,12):
			rosette(p+Vector2(x+5,y),3.2,Color("#587e83"),Color("#e9c78e"))
	# Flush drainage channel is architectural, not a purchasable fountain.
	floor_rect(p+Vector2(20,178),Vector2(200,5),Color("#8e7760"))
	for x in range(22,220,8):
		draw_line(project(p+Vector2(x,178)),project(p+Vector2(x,183)),Color("#c9ae8c"),1,true)
func hall_finish(p: Vector2) -> void:
	for x in range(20,220,25):
		for y in range(20,200,25):
			var t := p+Vector2(x,y)
			floor_rect(t,Vector2(24,24),Color("#ead3b4").darkened(float((x+y)%7)*.008))
			material_floor(t,Vector2(24,24),"hall_marble")
			rosette(t+Vector2(12,12),2.6,Color("#a68b70"),Color("#e9d8bd"))
	for radius in [42.0,35.0,27.0,16.0]:
		rosette(p+Vector2(120,110),radius,Color("#32677e") if int(radius)%2==0 else Color("#c59b63"),Color("#e5c998"))
	for x in [30.0,210.0]:
		for y in [30.0,190.0]:
			rosette(p+Vector2(x,y),12,Color("#32677e"),Color("#d4a970"))
func room_finish(room: int, p: Vector2) -> void:
	if room == 0:
		courtyard_finish(p)
	elif room == 1:
		hall_finish(p)
	elif room == 2:
		for y in range(12, 208, 12):
			for x in range(12, 224, 52):
				var plank := p + Vector2(x, y)
				var size := Vector2(minf(50.5, 226.0 - x), 11.0)
				floor_rect(plank, size, Color("#946442"))
				material_floor(plank, size, "hall_wood")
	elif room in [20,21]:
		for x in range(20,220,40):
			floor_rect(p+Vector2(x,106),Vector2(20,3),Color("#e9d8b4"))
		if room==21:
			for y in [70.0,150.0]:
				floor_rect(p+Vector2(0,y),Vector2(BAY,3),Color("#696966"))
	elif room in [0,9,16,19,22]:
		for edge in [0.0,210.0]:
			floor_rect(p+Vector2(0,edge),Vector2(BAY,10),Color("#aa9275"))
	elif room in [3,6,14]:
		for x in range(25,220,35):
			rosette(p+Vector2(x,25),7,Color("#498c94"),Color("#e4c28b"))
	elif room in [8,12,13,15]:
		for x in range(20,220,40):
			draw_line(project(p+Vector2(x,15)),project(p+Vector2(x,205)),Color("#988675"),1,true)
	else:
		for corner in [Vector2(25,25),Vector2(215,25),Vector2(25,195),Vector2(215,195)]:
			rosette(p+corner,9,Color("#527f89"),Color("#d6aa73"))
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
func garden_edge(p: Vector2, variation: int) -> void:
	floor_rect(p,Vector2(218,18),Color("#9e8663"))
	floor_rect(p+Vector2(2,2),Vector2(214,14),Color("#554736"))
	for i in range(34):
		var x := 6.0 + i * 6.1
		var y := 4.0 + float((i * 11 + variation * 7) % 10)
		var stem := project(p+Vector2(x,y))
		var rise := 3.0 + float((i * 7 + variation) % 5)
		draw_line(stem,stem+Vector2(-3,-rise),Color("#456c36"),2,true)
		draw_line(stem,stem+Vector2(3,-rise-1),Color("#72964c"),2,true)
		if (i+variation)%3 == 0:
			var blossom := stem+Vector2(3,-rise-1)
			var petal := Color("#ec9a82") if (variation+i)%2 == 0 else Color("#ca82bd")
			draw_circle(blossom,2.4,petal)
			draw_circle(blossom+Vector2(0,-.7),.9,Color("#ffe6a3"))

func _draw() -> void:
	floor_rect(Vector2(-100,-100),Vector2(1800,2100),Color("#838c58"))
	for row in 6:
		for col in 5:
			var garden := Vector2(col,row)*STEP
			floor_rect(garden+Vector2(244,0),Vector2(60,220),Color("#74854e"))
			for strip in 12:
				var patch := garden+Vector2(251+float((strip*17+row*7)%29),8+strip*17)
				floor_rect(patch,Vector2(12,9),Color("#7f9057").lightened(float(strip%4)*.03))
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
		draw_line(project(Vector2(-80,y+30)),project(Vector2(1680,y+30)),Color("#bdaa8c"),1,true)
	for room in CELLS.size():
		var p := base(room)
		var outdoor: bool = room in OUTSIDE
		plinth(p)
		for x in 12:
			for y in 11:
				var tint := Color(FINISHES[room])
				var variation := float((x*13+y*7+room*3)%11)/180.0
				tint = tint.lightened(variation)
				if (x+y)%2==1:
					tint = tint.darkened(.055)
				floor_rect(p+Vector2(x*20,y*20),Vector2(20,20),tint)
				if not outdoor:
					var tile := p+Vector2(x*20,y*20)
					if room != 1 and room != 2:
						var surface := "hall_wood" if room in TIMBER_ROOMS else "hall_marble"
						material_floor(tile+Vector2(.6,.6),Vector2(18.8,18.8),surface)
					draw_line(project(tile),project(tile+Vector2(20,0)),tint.darkened(.21),.7,true)
					draw_line(project(tile),project(tile+Vector2(0,20)),Color("#c5a587"),.7,true)
		room_finish(room,p)
		if not outdoor:
			floor_border(p)
			if room in [1,6,7,18]:
				rosette(p+Vector2(120,110),28,Color("#557e8c"),Color("#e2bc82"))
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
		lantern(p+Vector2(120,0))
		lantern(p+Vector2(0,110))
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
