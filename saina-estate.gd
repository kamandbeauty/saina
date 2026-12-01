extends Control
# Shared world coordinates: twelve bays on each side of a continuous gallery.
const BAY := 240.0
const DEPTH := 220.0
const ORIGIN := Vector2(2200, 100)
static func project(p: Vector2) -> Vector2:
	return ORIGIN + Vector2(p.x-p.y, (p.x+p.y)*0.5)
static func base(room: int) -> Vector2:
	return Vector2(floori(room / 2.0)*BAY, 0 if room % 2 == 0 else DEPTH+100)
static func feet(room: int) -> Vector2:
	return project(base(room)+Vector2(120,110))
static func doorway(room: int) -> Vector2:
	return base(room)+Vector2(120,DEPTH if room%2==0 else 0)
static func route(a: int,b: int) -> Array[Vector2]:
	var x := doorway(a)
	var y := doorway(b)
	return [project(x),project(Vector2(x.x,DEPTH+50)),project(Vector2(y.x,DEPTH+50)),project(y),feet(b)]
func quad(a: Vector2,b: Vector2,c: Vector2,d: Vector2,color: Color) -> void:
	draw_colored_polygon(PackedVector2Array([a,b,c,d]),color)
func floor_rect(p: Vector2,s: Vector2,color: Color) -> void:
	quad(project(p),project(p+Vector2(s.x,0)),project(p+s),project(p+Vector2(0,s.y)),color)
func wall(a: Vector2,b: Vector2,h: float) -> void:
	var p := project(a)
	var q := project(b)
	var up := Vector2(0,-h)
	quad(p,q,q+up,p+up,Color("#d6ad88"))
	for i in range(1,4):
		var v := up*i/4.0
		draw_line(p+v,q+v,Color("#ad886d"),1)
	draw_line(p+up,q+up,Color("#f4dfbf"),5)
	draw_line(p+Vector2(0,-8),q+Vector2(0,-8),Color("#326b91"),6)
func _draw() -> void:
	floor_rect(Vector2(-40,-40),Vector2(2960,620),Color("#a8a28a"))
	floor_rect(Vector2(0,DEPTH),Vector2(2880,100),Color("#c8b9a2"))
	for room in 23:
		var p := base(room)
		for x in 12:
			for y in 11:
				floor_rect(p+Vector2(x*20,y*20),Vector2(20,20),Color("#e4c4a4") if (x+y)%2==0 else Color("#d9b795"))
		for edge in [0.0,DEPTH]:
			var door: bool = (edge==DEPTH and room%2==0) or (edge==0 and room%2==1)
			var h := 75.0 if edge==0 else 20.0
			if door:
				wall(p+Vector2(0,edge),p+Vector2(85,edge),h)
				wall(p+Vector2(155,edge),p+Vector2(BAY,edge),h)
			else:
				wall(p+Vector2(0,edge),p+Vector2(BAY,edge),h)
		wall(p,p+Vector2(0,DEPTH),75)
		if room/2==11 or room>=21:
			wall(p+Vector2(BAY,0),p+Vector2(BAY,DEPTH),20)
