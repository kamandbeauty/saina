extends RefCounted
## Art plates for the fixed-angle estate. IDs are existing GLB library indices,
## not project indices; saved purchases and room slots stay unchanged.
const PLATES := {
	0: "courtyard-flower-pot",
	1: "courtyard-fountain",
	2: "courtyard-lantern",
	3: "reception-carpet",
	4: "reception-walnut-bench",
	5: "reception-floor-lamp",
	8: "walnut-armchair",
	9: "courtyard-stone-bench",
	10: "courtyard-bird-bath",
	11: "khatam-tea-table",
	12: "turquoise-vase",
	85: "copper-samovar"
}
const HEIGHT := {0: .68, 1: 1.0, 2: 1.17, 4: .77, 5: 1.17, 8: 1.08, 9: .67, 10: .59, 11: .83, 12: .78, 85: .85}
const SHADOW := {
	0: Vector2(.41, .36), 1: Vector2(1.11, 1.03), 2: Vector2(.38, .28),
	4: Vector2(1.05, .57), 5: Vector2(.4, .34), 8: Vector2(.65, .46),
	9: Vector2(1.13, .48), 10: Vector2(.48, .43), 11: Vector2(.99, .75),
	12: Vector2(.33, .25), 85: Vector2(.43, .34)
}
const FLOOR := 3
const CARPET_WIDTH := 1.75
const ALPHA_MARGIN := 12.0
static var contact_texture: GradientTexture2D

static func relative_path(index: int) -> String:
	if not PLATES.has(index):
		return ""
	return "furniture-photo/%s.webp" % PLATES[index]

static func supports(index: int) -> bool:
	var path := relative_path(index)
	return not path.is_empty() and ResourceLoader.exists("res://assets/" + path)

static func make_sprite(index: int, hue: float) -> Sprite3D:
	var sprite := Sprite3D.new()
	sprite.name = "FurniturePlate"
	sprite.texture = load("res://assets/" + relative_path(index))
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sprite.shaded = false
	sprite.double_sided = true
	sprite.centered = false
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sprite.alpha_scissor_threshold = .14
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var image_size := sprite.texture.get_size()
	if index == FLOOR:
		# This art was authored directly overhead, so it lies on the real
		# ground and keeps the right perspective as the estate camera pans.
		sprite.billboard = BaseMaterial3D.BILLBOARD_DISABLED
		sprite.axis = Vector3.AXIS_Y
		sprite.centered = true
		sprite.position.y = .042
		sprite.pixel_size = CARPET_WIDTH / maxf(image_size.x - 2.0 * ALPHA_MARGIN, 1.0)
	else:
		sprite.offset = Vector2(-image_size.x * .5, -ALPHA_MARGIN)
		sprite.pixel_size = float(HEIGHT[index]) / maxf(image_size.y - 2.0 * ALPHA_MARGIN, 1.0)
	if not is_zero_approx(hue):
		sprite.modulate = Color.from_hsv(fposmod(hue / 360.0, 1.0), .55, 1.0).lerp(Color.WHITE, .55)
	return sprite

static func make_shadow(index: int) -> Sprite3D:
	if index == FLOOR:
		var no_shadow := Sprite3D.new()
		no_shadow.name = "ContactShadow"
		no_shadow.visible = false
		return no_shadow
	if contact_texture == null:
		var falloff := Gradient.new()
		falloff.offsets = PackedFloat32Array([0.0, .32, .73, 1.0])
		falloff.colors = PackedColorArray([Color(.16, .082, .035, .39), Color(.16, .082, .035, .31),
			Color(.16, .082, .035, .09), Color(.16, .082, .035, 0.0)])
		contact_texture = GradientTexture2D.new()
		contact_texture.width = 64
		contact_texture.height = 64
		contact_texture.gradient = falloff
		contact_texture.fill = GradientTexture2D.FILL_RADIAL
		contact_texture.fill_from = Vector2(.5, .5)
		contact_texture.fill_to = Vector2(1, .5)
	var shadow := Sprite3D.new()
	shadow.name = "ContactShadow"
	shadow.texture = contact_texture
	shadow.axis = Vector3.AXIS_Y
	shadow.pixel_size = 1.0 / 64.0
	shadow.position.y = .031
	shadow.shaded = false
	var footprint: Vector2 = SHADOW[index]
	shadow.scale = Vector3(footprint.x, 1, footprint.y)
	shadow.render_priority = -2
	return shadow
