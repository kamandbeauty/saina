extends Node3D
## Baked botanical sublayer for the shared estate map. All foliage is rendered as
## two static batches (cutout atlas + soft ground contact), not separate nodes.
## The distances must match estate_passages.json; paint is intentionally inset
## from the paving and never becomes a navigation obstacle.

const ATLAS := preload("res://assets/garden/estate-botanicals.webp")
const Passages := preload("res://saina-estate-passages.gd")
const CELL := 4.6
const COLS := 5
const ROWS := 6
const SHOULDER := 1.67
const CROPS := [
	Vector2(.58, 2.32), # Persian cypress
	Vector2(1.38, 1.86), # mulberry
	Vector2(1.14, 1.41), # pomegranate
	Vector2(.90, .82), # rose
	Vector2(.91, .67), # leafy shrub
	Vector2(.59, .42), # fern
	Vector2(.48, .53), # lavender
	Vector2(.65, .31), # spring flowers
	Vector2(.34, .26), # grass
	Vector2(.51, .26), # herbs
	Vector2(.64, .68), # earthenware
	Vector2(.56, .29), # rock cluster
]
const ATLAS_SLOTS := Vector2i(4, 3)
const ATLAS_TILE := 256.0

var patch_count := 0
@export_range(.65, 1.55, .01) var canopy_scale := 1.14
var _foliage: SurfaceTool
var _shadows: SurfaceTool
var _right := Vector3.RIGHT

func populate(cells: Array, garden_rooms: Array = [0, 9, 16, 19, 22], view_yaw := .52) -> void:
	for old in get_children():
		remove_child(old)
		old.queue_free()
	patch_count = 0
	_right = Vector3(cos(view_yaw), 0, -sin(view_yaw))
	_foliage = SurfaceTool.new()
	_foliage.begin(Mesh.PRIMITIVE_TRIANGLES)
	_shadows = SurfaceTool.new()
	_shadows.begin(Mesh.PRIMITIVE_TRIANGLES)
	var occupied: Dictionary = {}
	for i in cells.size():
		var loc: Vector2i = cells[i]
		occupied[loc] = i
		if i in garden_rooms:
			_dress_room(i, _cell_center(loc))
	for row in ROWS:
		for col in COLS:
			var loc := Vector2i(col, row)
			if not occupied.has(loc):
				_dress_plot(loc, _cell_center(loc))
	_dress_border()
	_dress_meadow()
	_append_batches()
	set_meta(&"patches", patch_count)

static func _cell_center(cell: Vector2i) -> Vector3:
	return Vector3((cell.x - (COLS - 1) * .5) * CELL, 0, (cell.y - (ROWS - 1) * .5) * CELL)

func _dress_room(room: int, base: Vector3) -> void:
	# Each planted vignette is composed individually and stays outside the five
	# furniture anchor positions and the middle of the south entry.
	var spots: Array
	match room:
		0: # courtyard: low, restrained edging keeps attention on the howz
			spots = [[10,-1.74,-.27,.90], [7,-1.51,1.61,.86], [5,-1.16,1.65,.71], [6,1.53,1.59,.71],
				[7,1.16,1.54,.72], [8,-1.67,.87,.81], [7,1.67,.36,.70], [7,1.73,-.26,.71],
				[3,-1.39,-1.48,.97], [3,1.36,-1.49,.95], [6,-.91,-1.55,.72], [6,.94,-1.55,.71]]
		9: # Persian garden: cypress pair and meadow crescents
			spots = [[0,-1.40,-1.48,1.00], [0,1.50,-1.48,.93], [3,1.44,-.89,1.01], [5,-1.61,-.46,.79], [6,-1.65,.16,.84],
				[4,-1.67,.72,.80], [7,-1.35,1.41,.98], [7,-.91,1.69,.69], [6,1.39,1.56,.90],
				[7,1.63,1.09,.83], [10,1.76,.25,.91], [8,1.72,-.52,.90], [6,1.75,-.89,.86]]
		16: # orchard: sheltered mature trees at backs, readable fruit at eye level
			spots = [[2,-1.10,-1.55,1.00], [1,.99,-1.47,.96], [4,-1.46,-.97,.97], [6,-1.70,-.57,.79],
				[9,-1.61,.05,.88], [7,-1.45,.86,.76], [8,-1.32,1.49,.85], [7,-.84,1.67,.76],
				[5,1.53,1.60,.88], [3,1.53,.99,.82], [9,1.70,.58,.81], [8,1.59,.10,.86], [6,1.60,-.52,.85]]
		19: # water edge: small grasses, white flowers and pomegranate over the pond
			spots = [[2,-1.32,-1.66,.93], [5,1.47,-1.62,.86], [8,-1.62,-.95,1.03], [11,-1.71,-.40,.95],
				[5,-1.66,.65,.90], [8,-1.43,1.46,1.04], [7,-.89,1.64,.81], [8,1.57,1.61,.89],
				[11,1.68,.92,.90], [6,1.60,.35,.83], [5,1.71,-.68,.88], [8,1.26,-1.13,.80]]
		22: # celebration garden: subdued hedging and a pair of glazed pots
			spots = [[4,-1.50,-1.39,.91], [3,1.46,-1.57,.91], [8,-1.68,-.80,.77], [6,1.67,-.88,.76],
				[10,-1.48,1.63,.84], [10,1.48,1.63,.84], [7,-1.03,1.63,.71], [7,1.02,1.64,.75]]
		_:
			spots = [[5,-1.53,-1.52,.84], [7,1.51,1.61,.77], [6,-1.49,1.63,.78]]
	for data in spots:
		_plant(base + Vector3(data[1], 0, data[2]), data[0], data[3], room * 17 + spots.find(data))

func _dress_plot(loc: Vector2i, base: Vector3) -> void:
	var seed_value := 689 + loc.x * 223 + loc.y * 887
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	if loc == Vector2i(2, 1): # central fountain, not a garden bed
		for side in [-1.0, 1.0]:
			_plant(base + Vector3(side * 1.57, 0, -1.48), 5, .79, seed_value)
			_plant(base + Vector3(side * 1.51, 0, 1.50), 7, .68, seed_value + 23)
		return
	if loc == Vector2i(1, 4):
		# The two planted islands belong to the courtyard paving; leave a clear
		# passage between them and an open connection to the courtyard's howz.
		for side in [-1.0, 1.0]:
			var bed := base + Vector3(-.04, .08, side * 1.16)
			_plant(bed, 3 if side > 0 else 2, 1.05, seed_value + int(side))
			_plant(bed + Vector3(-.36, 0, -.16), 6, .77, seed_value + 4)
			_plant(bed + Vector3(.35, 0, .13), 7, .85, seed_value + 12)
			for i in 10:
				var a := TAU * float(i) / 10.0
				_plant(bed + Vector3(cos(a) * .49, 0, sin(a) * .43), 7 + i % 3, .64, seed_value + i * 5)
		return
	var rill := loc == Vector2i(0, 5)
	var tree_x := -1.15 if rill else rng.randf_range(-1.0, .85)
	var tree_z := rng.randf_range(-1.35, -.79)
	var tree: int = [0, 1, 2][posmod(loc.x * 2 + loc.y, 3)]
	_plant(base + Vector3(tree_x, 0, tree_z), tree, rng.randf_range(.81, 1.10), seed_value)
	# Seeds grow around three displaced centres rather than on a uniform grid.
	var clusters := [
		Vector2(-1.26, rng.randf_range(-.15, .65)),
		Vector2(rng.randf_range(-.85, .05), rng.randf_range(.80, 1.24)),
		Vector2(rng.randf_range(.87, 1.30), rng.randf_range(-.81, .54))
	]
	for k in clusters.size():
		var centre: Vector2 = clusters[k]
		if rill and absf(centre.x) < .75:
			continue
		_plant(base + Vector3(centre.x, 0, centre.y), 3 + posmod(k + loc.x + loc.y, 4), rng.randf_range(.75, 1.12), seed_value + k)
		for j in range(5 + k):
			var angle := rng.randf() * TAU
			var radius := rng.randf_range(.28, .73)
			var delta := Vector2(cos(angle), sin(angle)) * radius
			var point := (centre + delta).clamp(Vector2(-SHOULDER, -SHOULDER), Vector2(SHOULDER, SHOULDER))
			if rill and absf(point.x) < .63:
				continue
			_plant(base + Vector3(point.x, 0, point.y), 7 + rng.randi_range(0, 4), rng.randf_range(.62, 1.15), seed_value + 101 + j * 7 + k)
	# Isolated tall decor goes to the back, never over the walking lanes.
	if not rill and loc.y != ROWS - 1 and rng.randf() > .33:
		_plant(base + Vector3(1.03, 0, -1.13), 0, rng.randf_range(.74, .93), seed_value + 19)

func _dress_border() -> void:
	for side in [-1.0, 1.0]:
		for i in range(11):
			var z := -12.65 + i * 2.52
			var jitter := sin(i * 9.2 + side) * .18
			_plant(Vector3(side * (11.55 + jitter), 0, z), [6, 7, 8, 4, 9, 5][i % 6], .74 + absf(jitter), i * 9)
	# Taller trees at the north wall only avoid silhouettes in front of plots.
	for i in range(5):
		var x := -7.65 + i * 3.55 + sin(i * 8.4) * .38
		_plant(Vector3(x, 0, -13.82), 0 if i != 2 else 1, .85, 6 + i * 14)
	# Safe, low ground cover behind the exterior footpath.
	for i in range(9):
		var x := -8.80 + i * 2.18
		if absf(x) > 1.42:
			_plant(Vector3(x, 0, 14.35), 8 + i % 2, .73, 111 + i * 32)

func _dress_meadow() -> void:
	# Loose clusters beyond the property wall give the camera a real
	# foreground and background when the player pans away from the house.
	var groups := [
		Vector2(-17.1,-11.9), Vector2(-14.7,-6.3), Vector2(-18.1, .24), Vector2(-15.4, 8.0),
		Vector2(14.8,-12.7), Vector2(16.6,-7.8), Vector2(14.6,-1.3), Vector2(17.8, 3.6),
		Vector2(14.7, 10.7), Vector2(18.5, 13.2), Vector2(-15.8,23.2), Vector2(10.5,23.4),
		Vector2(-7.2,-16.8), Vector2(-.8,-18.3), Vector2(6.2,-16.4), Vector2(14.0,-18.9),
	]
	for i in groups.size():
		var center: Vector2 = groups[i]
		var random := RandomNumberGenerator.new()
		random.seed = 398 + i * 93
		for j in 8:
			var angle := random.randf_range(0, TAU)
			var radius := 0.0 if j == 0 else random.randf_range(.59, 1.85)
			var q := center + Vector2(cos(angle), sin(angle)) * radius
			if q.y > 15.35 and q.y < 21.45:
				continue
			var species: int = i % 3 if j <= 1 else [4, 5, 7, 8, 9, 11][j - 2]
			_plant(Vector3(q.x,-.129,q.y),species,random.randf_range(.85,1.32),1000+i*39+j)


func _plant(p: Vector3, species: int, scale_value: float, variation: int) -> void:
	if coast_intersects_path(p):
		return
	patch_count += 1
	var dims: Vector2 = CROPS[species] * scale_value * canopy_scale
	var col := species % ATLAS_SLOTS.x
	@warning_ignore("integer_division")
	var row := species / ATLAS_SLOTS.x
	var margin := 2.0
	var uv0 := (Vector2(col, row) * ATLAS_TILE + Vector2.ONE * margin) / (Vector2(ATLAS_SLOTS) * ATLAS_TILE)
	var uv1 := (Vector2(col + 1, row + 1) * ATLAS_TILE - Vector2.ONE * margin) / (Vector2(ATLAS_SLOTS) * ATLAS_TILE)
	var flip := (variation % 2) == 1
	if flip:
		var temp := uv0.x
		uv0.x = uv1.x
		uv1.x = temp
	var tone := posmod(variation * 53, 19) / 110.0
	var lit := Color(.89 + tone, .94 + tone * .35, .88 + tone * .52, 1)
	var location := p * Vector3(Passages.SPACE_SCALE, 1, Passages.SPACE_SCALE)
	var middle := location + Vector3.UP * .033
	_quad(_foliage, middle - _right * dims.x * .5, middle + _right * dims.x * .5,
		middle + _right * dims.x * .5 + Vector3.UP * dims.y, middle - _right * dims.x * .5 + Vector3.UP * dims.y,
		Vector3(-_right.z, 0, _right.x), uv0, uv1, lit)
	if species in [0,1,2,3,4,10]:
		var d := clampf(dims.x * .52, .22, .63)
		var shadow_p := location + Vector3(.06, .032, .047)
		_quad(_shadows, shadow_p + Vector3(-d, 0, d * .67), shadow_p + Vector3(d, 0, d * .67),
			shadow_p + Vector3(d, 0, -d * .67), shadow_p + Vector3(-d, 0, -d * .67),
			Vector3.UP, Vector2.ZERO, Vector2.ONE, Color(.08, .10, .045, .30))

static func coast_intersects_path(p: Vector3) -> bool:
	# Keep sprite feet out of the public path regardless of a placement typo.
	for row in ROWS:
		var z := (row - 2) * CELL
		if absf(p.z - z) < .32 and absf(p.x) < 9.53:
			return true
	for col in COLS - 1:
		var x := (col - 1.5) * CELL
		if absf(p.x - x) < .32 and p.z > -9.53 and p.z < 14.13:
			return true
	for col in COLS:
		for row in ROWS:
			var c := _cell_center(Vector2i(col,row))
			if absf(p.x - c.x) < .48 and p.z - c.z > 1.26 and p.z - c.z <= 2.31:
				return true
	return false

func _quad(target: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3,
		normal: Vector3, uv0: Vector2, uv1: Vector2, tint: Color) -> void:
	for corner in [[a, Vector2(uv0.x, uv1.y)], [b, uv1], [c, Vector2(uv1.x, uv0.y)],
			[a, Vector2(uv0.x, uv1.y)], [c, Vector2(uv1.x, uv0.y)], [d, uv0]]:
		target.set_color(tint)
		target.set_normal(normal)
		target.set_uv(corner[1])
		target.add_vertex(corner[0])

func _append_batches() -> void:
	if patch_count == 0:
		return
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.disable_fog = true
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	material.alpha_scissor_threshold = .42
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	material.albedo_texture = ATLAS
	material.vertex_color_use_as_albedo = true
	_foliage.set_material(material)
	var plants := MeshInstance3D.new()
	plants.name = "BotanicalCanopies"
	plants.mesh = _foliage.commit()
	plants.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(plants)
	var img := Image.create_empty(32, 32, false, Image.FORMAT_RGBA8)
	for y in 32:
		for x in 32:
			var q := Vector2(x - 15.5, y - 15.5).length() / 15.5
			img.set_pixel(x, y, Color(1, 1, 1, 1.0 - smoothstep(.25, 1.0, q)))
	var shadow_material := StandardMaterial3D.new()
	shadow_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shadow_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	shadow_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shadow_material.albedo_texture = ImageTexture.create_from_image(img)
	shadow_material.vertex_color_use_as_albedo = true
	_shadows.set_material(shadow_material)
	var shadows := MeshInstance3D.new()
	shadows.name = "BotanicalContact"
	shadows.mesh = _shadows.commit()
	shadows.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shadows)
	_foliage = null
	_shadows = null
