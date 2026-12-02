extends RefCounted

const Dressing := preload("res://saina-set-dressing.gd")
const Photo := preload("res://saina-photo-furniture.gd")
const FAMILY := preload("res://assets/estate-album/hall-family.webp")
const KILIM := preload("res://assets/estate-album/hall-kilim.webp")

# The repair target is a material on the original district shell. An empty
# target falls back to the floor on districts without that material.
const REPAIR := [
	["water", "floor_tiles"], ["glass", "plaster_warm", "tile_deep"], ["wood", "floor_tiles"],
	["tile_teal", "tile_cream"], ["glass", "plaster"], ["glass"], ["water", "tile_teal"],
	["glass", "wood"], ["stone", "wood_dark"], ["water", "floor_tiles"],
	["wood", "floor_tiles"], ["floor_tiles", "glow"], ["wood", "floor_tiles"],
	["metal", "floor_tiles"], ["stone", "wood"], ["wood", "floor_tiles"],
	["water", "floor_tiles"], ["wood", "floor_tiles"], ["glass", "floor_tiles"],
	["passage_edge", "stone", "floor_tiles"], ["floor_tiles"], ["floor_tiles"], ["floor_tiles", "gold"],
]

const CLUTTER := [
	"pot", "bench", "shelf", "bowls", "cloth", "seeds", "tiles", "cloth",
	"planks", "branches", "drawer", "tapes", "parcels", "crates", "bowls",
	"spools", "branches", "cups", "papers", "branches", "sign", "sign", "crates",
]

const PLASTER := [
	"#d8bf9c", "#e7c9a7", "#d4bd9e", "#d09b79", "#e0bdae", "#c5ceb1",
	"#b6cec5", "#dbbaa2", "#bfa78f", "#c6c89a", "#c9bfd4", "#d9b8a4",
	"#bcbcab", "#c7b5a2", "#bf9c7d", "#d4b68e", "#d2c49f", "#e4c2a8",
	"#c4bfd0", "#bec4a0", "#dbc2a6", "#b7c8c0", "#e1c0ae",
]

static func apply(shell: MeshInstance3D, room: int, fixed: bool, dim: float) -> void:
	var targets: Array = REPAIR[room]
	var matching := false
	for i in shell.mesh.get_surface_count():
		var source := shell.mesh.surface_get_material(i) as StandardMaterial3D
		if source != null and targets.has(source.resource_name):
			matching = true
			break
	for i in shell.mesh.get_surface_count():
		var source := shell.mesh.surface_get_material(i) as StandardMaterial3D
		var material := shell.get_surface_override_material(i) as StandardMaterial3D
		if source == null or material == null:
			continue
		var key := source.resource_name
		var base: Color = material.get_meta(&"clean_color", material.albedo_color)
		if not material.has_meta(&"clean_color"):
			if key.begins_with("plaster"):
				base = base.lerp(Color(PLASTER[room]), .64)
			material.set_meta(&"clean_color", base)
		var repaired_surface := key in targets or (not matching and key == "floor_tiles")
		var aged := base * Color("#ab9789")
		if key == "water" or key == "glass":
			aged = base.lerp(Color("#776d51"), .54)
		var finish := aged if repaired_surface and not fixed else base
		material.set_meta(&"estate_base_color", finish)
		material.albedo_color = finish * Color(1.0 - dim * .62, 1.0 - dim * .58, 1.0 - dim * .48)
		if repaired_surface and key in ["water", "glass"]:
			material.roughness = .42 if fixed else .86
			material.metallic_specular = .62 if fixed else .22


static func add_memories(parent: Node3D, room: int, floor_scale: Vector3) -> void:
	match room:
		1:
			var vignette := Node3D.new()
			vignette.name = "FamilyMemories"
			vignette.position = Vector3(-1.37, .027, .39)
			vignette.scale = Vector3.ONE / floor_scale
			parent.add_child(vignette)
			var craft := Dressing.Craft.new()
			craft.mount(Vector3.ZERO, PI * .5)
			Dressing._sideboard(craft, Color("#775046"), "books")
			craft.box(Vector3(.080, .600, -.015), Vector3(.35, .29, .039), Dressing.DARK_WOOD)
			craft.box(Vector3(.080, .600, .012), Vector3(.319, .254, .019), Dressing.BRASS.darkened(.17))
			craft.box(Vector3(.080, .600, .026), Vector3(.286, .219, .016), Dressing.IVORY)
			vignette.add_child(finish_mesh(craft, "FamilyPhotographFrame"))
			var photograph := Sprite3D.new()
			photograph.name = "FamilyPhotograph"
			photograph.texture = FAMILY
			photograph.pixel_size = .264 / FAMILY.get_width()
			photograph.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			photograph.rotation.y = PI * .5
			photograph.position = Vector3(.039, .600, -.08)
			photograph.shaded = true
			vignette.add_child(photograph)
			add_contact(vignette, Vector3(.01, .002, 0), Vector2(.42, .90))
		4, 15:
			var craft := Dressing.Craft.new()
			craft.mount(Vector3.ZERO, .1)
			Dressing._baskets(craft, Color("#6a9890"))
			add_spool(craft, Vector3(-.12, .114, -.045), Color("#477e76"))
			craft.box(Vector3(.073, .045, -.128), Vector3(.24, .038, .18), Color("#d6b3a5"))
			craft.tube(Vector3(.002, .069, -.15), Vector3(.14, .069, -.10), .004, Color("#dcd0b5"))
			var basket := finish_mesh(craft, "MendingBasket")
			basket.position = Vector3(-1.48, .029, .62)
			basket.scale = Vector3.ONE / floor_scale
			parent.add_child(basket)
		0, 9:
			var craft := Dressing.Craft.new()
			var x := 1.40 if room == 0 else -1.40
			craft.mount(Vector3(x, .031, -.55), 0.0)
			Dressing._plant(craft, Color("#984d53") if room == 0 else Color("#bc8450"), true)
			craft.mount(Vector3(x, .031, -.95), 1.2)
			Dressing._plant(craft, Color("#639a87"), false)
			add_contact(parent, Vector3(x, .026, -.75), Vector2(.48, .89))
			if room == 9:
				add_lilies(craft)
			else:
				add_basin_inlay(craft)
			parent.add_child(finish_mesh(craft, "PottedBorder"))


static func add_contact(parent: Node3D, at: Vector3, span: Vector2) -> void:
	var shadow := Photo.make_shadow(9)
	shadow.position = at
	shadow.scale = Vector3(span.x, 1, span.y)
	parent.add_child(shadow)


static func add_lilies(craft: Dressing.Craft) -> void:
	for i in 5:
		var x := .13 + .12 * sin(float(i) * 2.71)
		var z := -.34 + .14 * cos(float(i) * 2.71)
		var radius := .058 + (i % 3) * .023
		craft.mount(Vector3(x, .044 + i * .0007, z), float(i) * 2.71)
		for j in range(1, 10):
			var a := TAU * float(j) / 10.0
			var b := TAU * float(j + 1) / 10.0
			var pigment := Color("#4b7553").lerp(Color("#9ba66d"), .48 + .30 * sin(a + i))
			craft.tri(Vector3.ZERO, Vector3(cos(a), 0, sin(a)) * radius,
				Vector3(cos(b), 0, sin(b)) * radius, Vector3.UP, pigment)
		if i == 2:
			for j in 6:
				var a := TAU * float(j) / 6.0
				craft.leaf(Vector3(0, .009, 0), Vector3(cos(a) * .074, .036, sin(a) * .074), .024, Color("#dea8a0"))
			craft.lathe(Vector3.UP * .015, [Vector2(.025, 0), Vector2(0, .026)], Dressing.BRASS, 8)


static func add_basin_inlay(craft: Dressing.Craft) -> void:
	craft.mount(Vector3.ZERO, 0.0)
	for side in [-1, 1]:
		for i in 6:
			var along := -.59 + i * .235
			craft.box(Vector3(along, .142, side * .736), Vector3(.087, .011, .073),
				Color("#46857f") if i % 2 == 0 else Color("#c7ae83"))
			craft.box(Vector3(side * .736, .142, along), Vector3(.073, .011, .087),
				Color("#46857f") if i % 2 == 0 else Color("#c7ae83"))


static func add_spool(craft: Dressing.Craft, point: Vector3, thread: Color) -> void:
	craft.lathe(point, [Vector2(.046, 0), Vector2(.046, .013), Vector2(.031, .016), Vector2(.031, .087),
		Vector2(.046, .09), Vector2(.046, .103), Vector2(0, .103)], Dressing.WOOD, 10)
	craft.lathe(point + Vector3.UP * .022, [Vector2(.035, 0), Vector2(.035, .06)], thread, 10)


static func finish_mesh(craft: Dressing.Craft, title: String) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = title
	node.mesh = craft.flush()
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.roughness = .83
	node.material_override = material
	return node


static func clean_up_object(room: int, center_for_preview := false) -> Node3D:
	var container := Node3D.new()
	container.name = "WeatheredFurnishings"
	var craft := Dressing.Craft.new()
	var wear := Color("#887464")
	var point := Vector3.ZERO
	match String(CLUTTER[room]):
		"bench":
			Dressing._sideboard(craft, wear, "linen")
			var runner := Photo.make_sprite(Photo.FLOOR, 0)
			runner.modulate = Color("#877464")
			runner.scale = Vector3(.48, 1, .30)
			runner.position = Vector3(0, .045, .36)
			container.add_child(runner)
		"pot":
			Dressing._vessel(craft, point, .21, .29, wear)
			for i in 4:
				craft.box(Vector3(-.17 + i * .11, .016, .21 + i * .02), Vector3(.075, .029, .063), Dressing.CLAY.darkened(.2))
		"shelf", "drawer":
			Dressing._sideboard(craft, wear, "books" if room == 2 else "linen")
			craft.box(Vector3(.07, .27, .192), Vector3(.20, .045, .106), Dressing.WOOD)
		"bowls", "cups":
			Dressing._copper_bowl(craft, Vector3(-.15, 0, .06), .128, wear)
			Dressing._vessel(craft, Vector3(.104, 0, -.048), .073, .12, wear)
			craft.box(Vector3(.18, .018, .125), Vector3(.103, .024, .077), Dressing.CLAY.darkened(.2))
		"cloth", "papers", "tiles", "tapes":
			for i in 5:
				craft.mount(Vector3(i * .05 - .12, .01 + i * .014, -.025), i * .19)
				craft.box(point, Vector3(.28, .016, .20), wear.lightened(i * .055))
		"spools", "seeds":
			Dressing._baskets(craft, wear)
			add_spool(craft, Vector3(.08, .02, .13), wear)
		"branches", "planks":
			for i in 5:
				var spread := i * .055
				craft.tube(Vector3(-.23, .046 + spread * .12, spread - .13),
					Vector3(.24, .055 + spread * .13, -spread + .11), .017 + spread * .05, Dressing.DARK_WOOD.lerp(wear, spread * 2.0))
		"sign":
			craft.box(Vector3(0, .18, 0), Vector3(.30, .30, .027), wear)
			craft.box(Vector3(0, .035, 0), Vector3(.40, .061, .12), Dressing.DARK_WOOD)
		_:
			Dressing._crates(craft, Color("#68777b") if room == 12 else wear)
	container.add_child(finish_mesh(craft, "CleanupTarget"))
	if not center_for_preview:
		container.position = Vector3(-1.24, .032, -.60) if room == 1 else Vector3(1.35, .033, .63)
	return container
