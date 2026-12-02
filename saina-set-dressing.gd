extends RefCounted
## Original, non-interactive set dressing for the 4×4 continuous-map districts.
## Mount build(room, socket_offsets) under the actual district's Node3D. Each populated
## room uses one indexed, vertex-colored surface, no textures, lights, physics, or shadows.

const POOL_ROOMS := [0, 6, 9, 19]
const OUTDOOR_ROOMS := [0, 9, 16, 19, 20, 21, 22]
const FLOOR_LEVEL := .024

const COLORS := [
	Color("#599693"), Color("#b2674a"), Color("#9889a9"), Color("#589340"),
	Color("#c39542"), Color("#416c92"), Color("#963f55"), Color("#789c54"),
]
const WOOD := Color("#966147")
const DARK_WOOD := Color("#513629")
const LIGHT_WOOD := Color("#c18a61")
const BRASS := Color("#d9a65a")
const IVORY := Color("#e2c995")
const CLAY := Color("#b8755e")
const DIRT := Color("#534035")
const GREEN := Color("#406640")
const GREEN_BRIGHT := Color("#83aa45")

# kind, X, Z, palette. Positions are intentionally outside the popular central route.
# Wall pieces use the left wall's interior, not the hidden east/front faces.
const PLANS := [
	[["bloom",1.58,-.57,6],["vine",-1.62,.00,3],["baskets",1.43,1.46,4]],
	[["ceramics",1.55,-.43,0],["scroll",-1.78,.16,4],["candles",-1.53,1.43,4]],
	[["books",1.43,-.22,6],["scroll",-1.78,-.62,5],["vine",-1.51,1.56,3]],
	[["kitchen",1.46,-.17,1],["baskets",-1.41,1.62,4],["scroll",-1.78,.14,0]],
	[["linen",1.45,-.15,2],["scroll",-1.78,-.62,6],["bloom",-1.51,1.54,6]],
	[["bloom",1.58,-.47,6],["vine",-1.54,.21,3],["baskets",1.45,1.58,4]],
	[["ceramics",1.59,-.20,0],["vine",-1.57,.20,0],["candles",1.48,1.56,4]],
	[["linen",1.50,-.13,6],["scroll",-1.78,-.25,5],["candles",-1.53,1.51,4]],
	[["crates",1.47,-.13,4],["scroll",-1.78,.44,4],["candles",-1.57,1.53,5]],
	[["bloom",1.55,-.12,4],["ceramics",-1.55,.21,0],["baskets",1.48,1.49,7]],
	[["linen",1.45,.78,2],["scroll",-1.78,-.40,6],["bloom",-1.53,1.61,6]],
	[["books",1.48,1.46,5],["scroll",-1.78,-.33,5],["vine",-1.53,1.02,3]],
	[["crates",1.45,-.23,4],["baskets",-1.42,1.58,4],["scroll",-1.78,-.54,7]],
	[["crates",1.44,-.18,5],["scroll",-1.78,-.17,5],["ceramics",-1.53,1.52,5]],
	[["baskets",1.49,-.19,1],["crates",-1.42,1.59,4],["scroll",-1.78,-.60,0]],
	[["linen",1.45,-.10,6],["books",-1.43,1.60,4],["scroll",-1.78,-.54,5]],
	[["crates",1.47,-.23,1],["bloom",-1.49,.11,4],["baskets",1.39,1.58,7]],
	[["ceramics",1.49,-.12,0],["candles",-1.58,1.51,4],["scroll",-1.78,-.63,6]],
	[["books",1.46,-.20,5],["vine",-1.57,1.50,0],["scroll",-1.78,-.55,4]],
	[["bloom",1.61,-.29,2],["baskets",-1.54,.10,4],["crates",1.43,1.58,5]],
	[["bloom",1.47,-.39,4],["crates",-1.50,.02,5]],
	[["bloom",1.48,-.31,6],["baskets",-1.51,.02,5]],
	[["bloom",1.63,-.25,6],["candles",-1.55,.16,4],["linen",1.46,1.61,2]],
]

# Conservative plan radii; functions below stay inside the footprint of their group.
const RADII := {"bloom":.31,"vine":.30,"linen":.39,"scroll":.40,"books":.45,
	"ceramics":.34,"candles":.25,"crates":.39,"baskets":.38,"kitchen":.45}

class Craft:
	var st := SurfaceTool.new()
	var pos := Vector3.ZERO
	var axes := Basis.IDENTITY

	func _init() -> void:
		st.begin(Mesh.PRIMITIVE_TRIANGLES)

	func mount(p: Vector3, yaw: float) -> void:
		pos = p
		axes = Basis(Vector3.UP,yaw)

	func tri(a: Vector3,b: Vector3,c: Vector3,n: Vector3,col: Color) -> void:
		for v in [a,b,c]:
			st.set_normal(axes*n)
			st.set_color(col)
			st.add_vertex(pos + axes * (v as Vector3))

	func quad(a: Vector3,b: Vector3,c: Vector3,d: Vector3,n: Vector3,col: Color) -> void:
		tri(a,b,c,n,col)
		tri(a,c,d,n,col)

	func box(p: Vector3,s: Vector3,c: Color) -> void:
		var d := s*.5
		var a := p + Vector3(-d.x,-d.y,-d.z)
		var b := p + Vector3(d.x,-d.y,-d.z)
		var cw := p + Vector3(d.x,-d.y,d.z)
		var e := p + Vector3(-d.x,-d.y,d.z)
		var u := Vector3.UP * s.y
		quad(a+u,b+u,cw+u,e+u,Vector3.UP,c.lightened(.12))
		quad(a,a+u,e+u,e,Vector3.LEFT,c.darkened(.15))
		quad(cw,cw+u,b+u,b,Vector3.RIGHT,c.lightened(.03))
		quad(e,e+u,cw+u,cw,Vector3.BACK,c)
		quad(b,b+u,a+u,a,Vector3.FORWARD,c.darkened(.19))
		quad(e,cw,b,a,Vector3.DOWN,c.darkened(.22))

	# Short profile lathe, with subtly burnished facets rather than a hard cylinder seam.
	func lathe(p: Vector3, profile: Array[Vector2], c: Color,n: int = 10) -> void:
		for j in range(profile.size()-1):
			var lo := profile[j]
			var hi := profile[j+1]
			for i in n:
				var a := TAU * float(i)/float(n)
				var b := TAU * float(i+1)/float(n)
				var v := Vector3(cos(a),0,sin(a))
				var w := Vector3(cos(b),0,sin(b))
				var normal := (v+w+Vector3.UP*(lo.x-hi.x)/maxf(.005,absf(hi.y-lo.y))*.4).normalized()
				var shade := c.lightened(.08 + .055*sin(a*3.0+j)).darkened(.05 if j == 0 else 0.0)
				var d0 := p + v * lo.x + Vector3.UP * lo.y
				var d1 := p + w * lo.x + Vector3.UP * lo.y
				var d2 := p + w * hi.x + Vector3.UP * hi.y
				var d3 := p + v * hi.x + Vector3.UP * hi.y
				if hi.x < .0001:
					tri(d0,d3,d1,Vector3.UP,shade)
				elif lo.x < .0001:
					tri(d0,d3,d2,Vector3.DOWN,shade)
				else:
					quad(d0,d3,d2,d1,normal,shade)

	func tube(a: Vector3,b: Vector3,r: float,c: Color) -> void:
		var line := (b-a).normalized()
		var n := line.cross(Vector3.RIGHT if absf(line.dot(Vector3.UP)) > .7 else Vector3.UP).normalized()
		var w := line.cross(n)
		for i in 5:
			var t0 := TAU*float(i)/5.
			var t1 := TAU*float(i+1)/5.
			var v0 := n*cos(t0)+w*sin(t0)
			var v1 := n*cos(t1)+w*sin(t1)
			quad(a+v0*r,a+v1*r,b+v1*r,b+v0*r,(v0+v1).normalized(),c)

	func leaf(a: Vector3,b: Vector3,w: float,c: Color) -> void:
		var p := a.lerp(b,.45)
		var side := (b-a).cross(Vector3.UP).normalized()*w
		var crest := p + Vector3.UP*w*.34
		tri(a,p-side,crest,Vector3.UP,c.darkened(.15))
		tri(p-side,b,crest,Vector3.UP,c.darkened(.10))
		tri(a,crest,p+side,Vector3.UP,c.lightened(.10))
		tri(crest,b,p+side,Vector3.UP,c)

	func star(p: Vector3,r: float,c: Color) -> void:
		for i in 12:
			var a := TAU*float(i)/12.
			var b := TAU*float(i+1)/12.
			var x := r if i%2 == 0 else r*.42
			var y := r*.42 if i%2 == 0 else r
			tri(p,p+Vector3(cos(a)*x,sin(a)*x,0),p+Vector3(cos(b)*y,sin(b)*y,0),Vector3.BACK,c)

	func flush() -> ArrayMesh:
		st.index()
		return st.commit()


static func _default_sockets(room: int) -> Array[Vector3]:
	var xy := [Vector2(40,45),Vector2(120,40),Vector2(200,45),Vector2(45,150),Vector2(195,150)]
	match room:
		0, 9, 16, 19, 20, 21, 22:
			xy = [Vector2(35,45),Vector2(120,45),Vector2(205,45),Vector2(40,155),Vector2(200,155)]
		10:
			xy = [Vector2(65,65),Vector2(185,45),Vector2(35,145),Vector2(200,95),Vector2(105,45)]
		11:
			xy = [Vector2(55,65),Vector2(95,105),Vector2(190,35),Vector2(120,85),Vector2(205,125)]
	var out: Array[Vector3] = []
	for spot: Vector2 in xy:
		out.append(Vector3(spot.x/55.-2.,0,spot.y/55.-2.))
	return out


static func placements(room: int, socket_offsets: Array[Vector3] = []) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if room < 0 or room >= PLANS.size():
		return out
	var sockets := socket_offsets if not socket_offsets.is_empty() else _default_sockets(room)
	for row: Array in PLANS[room]:
		var kind: String = row[0]
		var p := Vector3(float(row[1]),FLOOR_LEVEL,float(row[2]))
		var radius: float = RADII[kind]
		if kind == "scroll":
			p.y = 1.28 if room != 1 else 1.42
			out.append({"kind":kind,"position":p,"radius":radius,"color":int(row[3]),"yaw":PI*.5})
			continue
		# Keep the 1.34 m entrance and the rectangular pool itself unoccupied.
		if p.z+radius > 1.15 and absf(p.x)-radius < .70:
			continue
		if room in POOL_ROOMS and absf(p.x)-radius < 1.12 and absf(p.z)-radius < .95:
			continue
		var blocked := false
		for socket: Vector3 in sockets:
			if Vector2(socket.x,socket.z).distance_to(Vector2(p.x,p.z)) < radius+.30:
				blocked = true
				break
		if blocked:
			continue
		var yaw := .12 * float((room+out.size())%3-1)
		out.append({"kind":kind,"position":p,"radius":radius,"color":int(row[3]),"yaw":yaw})
	return out


static func build(room: int, socket_offsets: Array[Vector3] = [], placement_scale := Vector3.ONE) -> MeshInstance3D:
	var plan := placements(room,socket_offsets)
	if plan.is_empty():
		return null
	var c := Craft.new()
	for item in plan:
		var accent: Color = COLORS[int(item["color"])]
		var at: Vector3 = item["position"]
		c.mount(at * placement_scale,item["yaw"])
		match String(item["kind"]):
			"bloom": _plant(c,accent,true)
			"vine": _plant(c,accent,false)
			"linen": _sideboard(c,accent,"linen")
			"books": _sideboard(c,accent,"books")
			"kitchen": _sideboard(c,accent,"kitchen")
			"scroll": _wall_art(c,accent,room)
			"ceramics": _ceramics(c,accent)
			"candles": _candles(c,accent)
			"crates": _crates(c,accent)
			"baskets": _baskets(c,accent)
	var node := MeshInstance3D.new()
	node.name = "EstateSetDressing"
	node.mesh = c.flush()
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := StandardMaterial3D.new()
	material.resource_name = "Saina original ambient details"
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.roughness = .87
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	node.material_override = material
	node.set_meta(&"set_dressing_count",plan.size())
	node.set_meta(&"estate_room",room)
	return node


static func _vessel(c: Craft,p: Vector3,r: float,h: float,color: Color) -> void:
	c.lathe(p,[Vector2(r*.58,0),Vector2(r*.79,h*.14),Vector2(r,h*.40),
		Vector2(r*.90,h*.69),Vector2(r*.62,h*.87),Vector2(r*.62,h)],color)
	c.lathe(p+Vector3.UP*h*.70,[Vector2(r*.90,0),Vector2(r*.88,h*.07)],IVORY)
	c.lathe(p+Vector3.UP*h*.93,[Vector2(r*.58,0),Vector2(r*.69,h*.07),
		Vector2(r*.49,h*.07),Vector2(0,h*.035)],color.darkened(.19))


static func _plant(c: Craft,color: Color,flower: bool) -> void:
	var r := .166 if flower else .137
	c.lathe(Vector3.ZERO,[Vector2(r*.70,0),Vector2(r,.165),Vector2(r*1.11,.179),
		Vector2(r*1.10,.213),Vector2(r*.83,.213),Vector2(r*.80,.174),Vector2(0,.174)],CLAY.lerp(color,.33))
	c.lathe(Vector3.UP*.171,[Vector2(r*.98,0),Vector2(r*1.09,.025)],color)
	c.lathe(Vector3.UP*.175,[Vector2(r*.80,0),Vector2(0,.004)],DIRT)
	for i in 9:
		var a := TAU*float(i)/9.
		var d := Vector3(cos(a),0,sin(a))
		var length := .18 + .10*absf(sin(a*3.+.86))
		var high := .29 + .11*absf(sin(a*4.+1.28))
		var base := Vector3.UP*.18+d*.04
		var mid := Vector3.UP*high+d*length*.48
		var tip := Vector3.UP*(high+.05 if flower else high-.12)+d*length
		c.tube(base,mid,.009,GREEN)
		c.tube(mid,tip,.007,GREEN)
		var offset := d.cross(Vector3.UP)
		c.leaf(mid,mid+d*.067+offset*.099,.032,GREEN.lerp(GREEN_BRIGHT,.48+.3*cos(a*3.)))
		c.leaf(base.lerp(mid,.64),base.lerp(mid,.64)+d*.085-offset*.092+Vector3.UP*.022,.043,GREEN.lerp(GREEN_BRIGHT,.56))
		if flower and (i%2==0 or i==3):
			for j in 5:
				var z := TAU*float(j)/5.+a
				var v := Vector3(cos(z),.26,sin(z))
				c.leaf(tip,tip+v*.061,.027,color.lightened(.27+.09*sin(a+j)))
			c.lathe(tip,[Vector2(.023,0),Vector2(.017,.019),Vector2(0,.025)],BRASS,6)
		else:
			c.leaf(mid,tip+d*.024,.048,GREEN_BRIGHT)


static func _sideboard(c: Craft,color: Color,scene: String) -> void:
	var w := .73 if scene != "linen" else .60
	c.box(Vector3(0,.215,0),Vector3(w,.36,.28),WOOD)
	c.box(Vector3(0,.392,0),Vector3(w+.035,.052,.32),LIGHT_WOOD)
	c.box(Vector3(0,.100,.152),Vector3(w+.005,.044,.045),DARK_WOOD)
	for x in [-w*.43,w*.43]:
		for z in [-.11,.11]:
			c.box(Vector3(x,.045,z),Vector3(.066,.09,.066),DARK_WOOD)
		c.box(Vector3(x,.232,.150),Vector3(.034,.279,.025),BRASS.darkened(.22))
	for i in 3:
		var x := w*.26*(i-1)
		c.box(Vector3(x,.275,.149),Vector3(w*.238,.074,.025),color.darkened(.2))
		c.box(Vector3(x,.275,.164),Vector3(.044,.014,.012),BRASS)
	if scene == "books":
		for i in 6:
			var x := -.27+.076*i
			var h := .105+.064*absf(sin(i*2.4))
			var binding: Color = COLORS[(i*3+1)%COLORS.size()]
			c.box(Vector3(x,.417+h*.5,.013),Vector3(.051,h,.10),binding)
			c.box(Vector3(x,.417+h*.20,.067),Vector3(.049,.011,.006),IVORY)
		_vessel(c,Vector3(.265,.419,.013),.064,.135,color)
	elif scene == "kitchen":
		for i in 4:
			var x := -.28+.164*i
			_vessel(c,Vector3(x,.419,sin(i*4.0)*.026),.052+.009*(i%2),.105+.03*(i%3),color.lerp(CLAY,i*.21))
	else:
		for i in 3:
			c.box(Vector3(-.092,.434+i*.034,0),Vector3(.261-i*.013,.034,.13-i*.012),color.lerp(IVORY,.10+.23*i))
		_vessel(c,Vector3(.178,.419,0),.068,.142,color.darkened(.12))


static func _wall_art(c: Craft,color: Color,room: int) -> void:
	var w := .55 if room%2==0 else .62
	c.box(Vector3.ZERO,Vector3(w,.395,.047),DARK_WOOD)
	c.box(Vector3(0,0,.027),Vector3(w-.049,.345,.016),BRASS.darkened(.12))
	c.box(Vector3(0,0,.039),Vector3(w-.09,.301,.012),color.darkened(.28))
	for side: int in [-1,1]:
		c.box(Vector3(0,side*.123,.047),Vector3(w-.11,.012,.006),IVORY)
		c.box(Vector3(side*(w-.127)*.5,0,.048),Vector3(.012,.257,.006),IVORY)
	c.star(Vector3(0,0,.050),.108,BRASS)
	c.star(Vector3(0,0,.0515),.068,color.lightened(.27))
	for side: int in [-1,1]:
		c.star(Vector3(side*.151,0,.050),.036,IVORY)


static func _ceramics(c: Craft,color: Color) -> void:
	c.box(Vector3(.046,.028,-.014),Vector3(.55,.053,.28),DARK_WOOD)
	_vessel(c,Vector3(-.127,.055,.00),.111,.335,color)
	_vessel(c,Vector3(.120,.055,-.043),.113,.216,color.lerp(CLAY,.40))
	_vessel(c,Vector3(.202,.055,.087),.074,.119,IVORY.lerp(color,.43))


static func _candles(c: Craft,color: Color) -> void:
	c.lathe(Vector3.ZERO,[Vector2(.183,0),Vector2(.204,.021),
		Vector2(.204,.038),Vector2(0,.041)],DARK_WOOD.lerp(color,.27),12)
	for i in 3:
		var a := TAU*float(i)/3.
		var p := Vector3(cos(a)*.092,.041,sin(a)*.096)
		var h := .107+.048*i
		c.lathe(p,[Vector2(.046,0),Vector2(.042,h),Vector2(0,h)],IVORY.lerp(color,.12*i),8)
		c.tube(p+Vector3.UP*h,p+Vector3.UP*(h+.012),.0038,DARK_WOOD)
		c.lathe(p+Vector3.UP*(h+.014),[Vector2(.009,0),Vector2(.014,.016),Vector2(0,.036)],Color("#f7ad55"),6)


static func _crate(c: Craft,p: Vector3,size: Vector3,color: Color) -> void:
	c.box(p+Vector3.UP*size.y*.5,size,DARK_WOOD.lerp(WOOD,.42))
	for i in 4:
		var x := p.x+size.x*(i*.22-.33)
		var shade := LIGHT_WOOD.lerp(color,.18).darkened(.13*i/4.)
		c.box(Vector3(x,p.y+size.y+.006,p.z),Vector3(size.x*.20,.014,size.z),shade)
		c.box(Vector3(x,p.y+size.y*.49,p.z+size.z*.515),Vector3(size.x*.20,size.y*.94,.018),shade.darkened(.12))
	for i: int in [-1,1]:
		c.box(p+Vector3(0,size.y*(.5+.39*i),size.z*.55),Vector3(size.x+.019,.027,.028),WOOD.darkened(.18))


static func _crates(c: Craft,color: Color) -> void:
	_crate(c,Vector3(-.085,0,-.022),Vector3(.43,.21,.27),color)
	_crate(c,Vector3(.065,.223,-.045),Vector3(.30,.152,.216),color.darkened(.2))
	_copper_bowl(c,Vector3(.226,.002,.116),.092,color)


static func _copper_bowl(c: Craft,p: Vector3,r: float,color: Color) -> void:
	c.lathe(p,[Vector2(r*.61,0),Vector2(r*.76,.020),
		Vector2(r,.059),Vector2(r*.94,.071),Vector2(r*.78,.059),Vector2(0,.015)],BRASS.lerp(color,.24),11)


static func _baskets(c: Craft,color: Color) -> void:
	var p := Vector3(-.103,0,-.048)
	c.lathe(p,[Vector2(.136,0),Vector2(.158,.043),Vector2(.166,.143),
		Vector2(.153,.152),Vector2(.137,.147),Vector2(.113,.069),Vector2(0,.061)],LIGHT_WOOD,12)
	for i in 4:
		var r := .151+.004*i
		c.lathe(p+Vector3.UP*(.039+i*.028),[Vector2(r,0),Vector2(r+.007,.010)],WOOD,12)
	for i in 5:
		var a := TAU*float(i)/5.
		var t := p+Vector3(cos(a)*.080,.098,sin(a)*.078)
		var pigment := color.lerp(Color("#d69d50"),.28+.56*absf(sin(a*2.4)))
		c.lathe(t,[Vector2(.031,0),Vector2(.043,.034),Vector2(.034,.061),Vector2(0,.068)],pigment,7)
	_copper_bowl(c,Vector3(.170,.002,.107),.126,color)
