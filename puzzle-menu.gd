extends RefCounted
## Compact RTL puzzle-only homepage. The candy samples are the actual board
## assets; the backdrop, embossed panels and tile display are drawn in Godot.

const PLUM := Color("#281633")
const INK := Color("#0e091c")
const GLASS := Color("#2d1b40")
const GILT := Color("#b37e5c")
const GOLD := Color("#ffc88f")
const CREAM := Color("#fff1eb")
const MID := Color("#edc7e0")
const SOFT := Color("#d1a7ce")
const PLAY_PINK := Color("#b9467e")

class MenuBackdrop extends Control:
	func fit(game: Control) -> void:
		position = (Vector2(900, 500) - game.size) * .5
		size = game.size
		queue_redraw()

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color("#140d23"))
		var pos := size * Vector2(.31, .49)
		for index in range(24, 0, -1):
			draw_circle(pos, float(index) * 15.0, Color(.45, .19, .43, .021), true, -1, true)
		var upper := size * Vector2(.81, .02)
		for index in range(16, 0, -1):
			draw_circle(upper, float(index) * 15.0, Color(.29, .20, .58, .022), true, -1, true)
		for i in 105:
			var p := Vector2(fposmod(float(i) * 197.29, maxf(1, size.x)), fposmod(float(i) * 83.19 + 4.0, maxf(1, size.y)))
			var strength := .14 + float(i % 5) * .03
			draw_circle(p, 1.1 if i % 8 == 0 else .60, Color(.95, .73, .67, strength), true, -1, true)

class CandyStageInk extends Control:
	func _draw() -> void:
		var centre := size * Vector2(.5, .47)
		for i in range(18, 0, -1):
			draw_circle(centre, float(i) * 8.3, Color(.61, .24, .56, .023), true, -1, true)
		draw_arc(centre, 151, -.61, 2.95, 72, Color("#f6ad8847"), 1.0, true)
		draw_arc(centre, 158, 2.65, 5.85, 72, Color("#d39cdf38"), 1.0, true)
		draw_arc(centre, 124, .52, 4.95, 64, Color("#f6ad8829"), 1.0, true)
		var star_points := [
			Vector2(33, 72), Vector2(365, 99), Vector2(64, 226),
			Vector2(320, 278), Vector2(346, 167), Vector2(96, 43),
			Vector2(53, 302), Vector2(309, 55), Vector2(127, 307)]
		for i in star_points.size():
			var p: Vector2 = star_points[i]
			var arm := 4.0 if i % 3 != 0 else 6.0
			draw_line(p - Vector2(arm, 0), p + Vector2(arm,0), Color("#ffe3a98a"), 1, true)
			draw_line(p - Vector2(0, arm), p + Vector2(0,arm), Color("#ffe3a98a"), 1, true)
			draw_circle(p, 1.2, Color("#fff3c9"), true, -1, true)

static func build(game: Control) -> void:
	var parent: Control = game.view
	var backdrop := MenuBackdrop.new()
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(backdrop)
	var scenery: TextureRect = game.picture(backdrop, Rect2(0,0,900,500), "")
	scenery.texture = load(game.ProvinceTour.texture_path(int(game.progress.level)))
	scenery.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	scenery.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	scenery.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scenery.modulate = Color(.71,.64,.78,.62)
	backdrop.fit(game)
	game.resized.connect(backdrop.fit.bind(game))

	var stage := _panel(game, parent, Rect2(31, 35, 405, 430), Color("#281c39d9"), Color("#c3926c"), 27, true)
	_panel(game, stage, Rect2(11, 11, 383, 408), Color("#130e211f"), Color("#ebba802d"), 21)
	var flourishes := CandyStageInk.new()
	flourishes.mouse_filter = Control.MOUSE_FILTER_IGNORE
	game.place(flourishes, stage, Rect2(0, 0, 405, 357))
	var pedestal := _panel(game, stage, Rect2(98,267,208,34), Color("#523751"), GOLD, 16, true)
	_panel(game,pedestal,Rect2(10,6,188,5),Color("#c7967a"),Color.TRANSPARENT,3)
	var hero: TextureRect = game.picture(stage,Rect2(116,88,174,174),"palace-piece-2.webp")
	if not game.rapid:
		var float_motion := hero.create_tween().set_loops().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		float_motion.tween_property(hero,"position:y",81.0,1.9)
		float_motion.tween_property(hero,"position:y",88.0,1.9)
	for spec in [[1,45,138,-13],[9,295,91,14],[11,293,222,10],[3,52,239,-8]]:
		_candy_tile(game,stage,[spec[0],spec[1],spec[2],spec[3],false])
	_label(game,stage,Rect2(28,328,349,45),str(game.ProvinceTour.for_stage(int(game.progress.level)).place),24,CREAM,false)
	_label(game,stage,Rect2(28,373,349,30),str(game.ProvinceTour.for_stage(int(game.progress.level)).province),16,GOLD,false)
	game.add_audio_toggles(stage, Vector2(18, 17), 46)

	var card := _panel(game, parent, Rect2(454, 35, 415, 430), Color("#251532f3"), Color("#dfad78"), 27, true)
	_panel(game, card, Rect2(11, 11, 393, 408), Color("#130e211f"), Color("#cb8cba41"), 21)
	var progress: Dictionary = game.progress
	var checkpoint: Dictionary = game.checkpoint
	var level := maxi(0, int(progress.get("level", 0)))
	var resume := int(checkpoint.get("level", -1)) == level
	var coins := maxi(0, int(progress.get("coins", 0)))
	var events: Dictionary = progress.get("events", {})
	var lives := clampi(int(events.get("lives", 5)), 0, 5)
	game.wallet = _counter(game, card, Rect2(22, 25, 106, 35), "●", "%s سکه" % game.fa(coins), GOLD)
	_counter(game, card, Rect2(133, 25, 86, 35), "◆", game.fa(int(progress.diamonds)), Color("#8de9ff"))
	_counter(game, card, Rect2(224, 25, 83, 35), "★", game.fa(game.collected_stars()), GOLD)
	game.life_label = _counter(game, card, Rect2(312, 25, 81, 35), "♥", "%s جان" % game.fa(lives), Color("#ff90b7"))
	var rewards := _action(game, card, Rect2(26, 376, 82, 33), "جوایز", Callable(game, "reward_menu"))
	rewards.name = "PuzzleRewards"
	var title := _label(game, card, Rect2(25, 73, 356, 65), "شیرینی‌چین", 54, CREAM, true)
	title.add_theme_color_override("font_shadow_color", Color("#aa4b905b"))
	title.add_theme_constant_override("shadow_offset_y", 2)
	_label(game, card, Rect2(25, 146, 356, 28), "مهره‌ها را جابه‌جا کن و هدف هر مرحله را بزن.", 16, MID, true)

	var play_label: String = ("ادامهٔ مرحلهٔ %s" if resume else "بازی  ·  مرحلهٔ %s") % game.fa(level + 1)
	var play := _action(game, card, Rect2(26, 195, 363, 68), play_label, Callable(game, "puzzle_play"), true)
	play.focus_neighbor_bottom = NodePath("../PuzzleLevels")
	play.focus_neighbor_top = NodePath("../PuzzleRewards")
	rewards.focus_neighbor_bottom = NodePath("../PuzzlePlay")
	play.name = "PuzzlePlay"
	game.arrive(card)
	_panel(game, play, Rect2(15, 11, 18, 1), Color("#ffe1a791"), Color.TRANSPARENT, 1)
	_panel(game, play, Rect2(330, 11, 18, 1), Color("#ffe1a791"), Color.TRANSPARENT, 1)
	var state: String = "از آخرین حرکت ادامه بده" if resume else "هدف تازه، مهره‌های آشنا"
	_label(game, card, Rect2(26, 276, 363, 24), state, 13, SOFT, false)

	var levels := _action(game, card, Rect2(211, 317, 178, 50), "مسیر بی‌پایان", Callable(game, "puzzle_levels"))
	var market := _action(game, card, Rect2(26, 317, 174, 50), "بازارچه", Callable(game, "puzzle_market"))
	market.name = "PuzzleMarket"
	market.focus_neighbor_top = NodePath("../PuzzlePlay")
	market.focus_neighbor_bottom = NodePath("../PuzzleRewards")
	levels.name = "PuzzleLevels"
	var help := _action(game, card, Rect2(115, 376, 133, 33), "راهنمای بازی", Callable(game, "puzzle_help"))
	help.name = "PuzzleHelp"
	var settings := _action(game, card, Rect2(255, 376, 134, 33), "تنظیمات", Callable(game, "audio_menu"))
	settings.name = "PuzzleSettings"
	levels.focus_neighbor_bottom = NodePath("../PuzzleSettings")
	levels.focus_neighbor_top = NodePath("../PuzzlePlay")
	settings.focus_neighbor_top = NodePath("../PuzzleLevels")
	help.focus_neighbor_top = NodePath("../PuzzleLevels")

static func market_shelf(game: Control, parent: Control, rect: Rect2, is_coin: bool) -> void:
	var tone := Color("#ffe39b") if is_coin else Color("#a2efff")
	var shelf := _panel(game, parent, rect, Color("#462c42") if is_coin else Color("#26364f"), Color("#bb9068") if is_coin else Color("#6290ab"), 16, true)
	_panel(game, shelf, Rect2(13, 12, 46, 46), Color("#65444c") if is_coin else Color("#355a72"), tone, 14)
	_label(game, shelf, Rect2(13, 12, 46, 46), "●" if is_coin else "◆", 28, tone, false)
	_label(game, shelf, Rect2(66, 10, 146, 29), "سکه" if is_coin else "الماس", 20, CREAM, true)
	_label(game, shelf, Rect2(66, 37, 146, 21), "موجودی: " + game.fa(int(game.progress.coins if is_coin else game.progress.diamonds)), 13, tone, true)
	var sizes: Array = [500, 1200, 3000] if is_coin else [3, 8, 20]
	for i in sizes.size():
		var tile := _panel(game, shelf, Rect2(13, 69 + i*37, 201, 31), Color("#20142383"), Color("#ffffff24"), 8)
		_label(game, tile, Rect2(95, 0, 96, 31), game.fa(sizes[i]) + (" سکه" if is_coin else " الماس"), 14, CREAM, true)
		_label(game, tile, Rect2(6, 0, 87, 31), "به‌زودی", 12, tone, false)

static func _candy_tile(game: Control, parent: Control, spec: Array) -> void:
	var a: bool = bool(spec[4])
	var tile := _panel(game, parent, Rect2(float(spec[1]), float(spec[2]), 68, 68),
		Color("#552a5c") if a else Color("#38244b"), Color("#e8a57e") if a else Color("#7d5d88"), 15, true)
	tile.pivot_offset = tile.size * .5
	tile.rotation_degrees = float(spec[3])
	_panel(game, tile, Rect2(5, 5, 58, 58), Color("#77406077") if a else Color("#5d367555"), Color("#fff3da35"), 11)
	var piece: TextureRect = game.picture(tile, Rect2(8, 8, 52, 52), "palace-piece-%d.webp" % int(spec[0]))
	piece.position.y -= 1

static func _label(game: Control, parent: Control, rect: Rect2, content: String, font_size: int, color: Color, right: bool) -> Label:
	var label: Label = game.label(parent, rect, content, font_size, color)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if right else HORIZONTAL_ALIGNMENT_CENTER
	return label

static func _counter(game: Control, parent: Control, rect: Rect2, symbol: String, amount: String, accent: Color) -> Label:
	var panel := _panel(game, parent, rect, Color("#382243"), Color("#875e82"), 17)
	_label(game, panel, Rect2(rect.size.x - 26, 3, 23, 29), symbol, 16, accent, false)
	var value := _label(game, panel, Rect2(5, 3, rect.size.x - 31, 29), amount, 13, CREAM, false)
	value.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	return value

static func _panel(game: Control, parent: Control, rect: Rect2, fill: Color, border: Color, radius: int, shadow: bool = false) -> Panel:
	var panel := Panel.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", _face(fill, border, radius, shadow))
	game.place(panel, parent, rect)
	return panel

static func _face(fill: Color, border: Color, radius: int, shadow: bool = false, stroke: int = 1) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(stroke)
	style.set_corner_radius_all(radius)
	style.corner_detail = 10
	style.anti_aliasing = true
	if shadow:
		style.shadow_color = Color("#07040e92")
		style.shadow_size = 8
		style.shadow_offset = Vector2(0, 4)
	return style

static func _action(game: Control, parent: Control, rect: Rect2, caption: String, callback: Callable, strong: bool = false) -> Button:
	var button := Button.new()
	button.text = caption
	button.text_direction = Control.TEXT_DIRECTION_RTL
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_size_override("font_size", 25 if strong else 17)
	button.add_theme_color_override("font_color", CREAM)
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.add_theme_color_override("font_focus_color", Color.WHITE)
	button.add_theme_color_override("font_pressed_color", CREAM)
	var edge := GOLD if strong else Color("#976994")
	var rounding := 19 if strong else 12
	button.add_theme_stylebox_override("normal", _face(PLAY_PINK if strong else GLASS, edge, rounding, strong, 2 if strong else 1))
	button.add_theme_stylebox_override("hover", _face(Color("#ca5a90") if strong else Color("#4c2b5b"), edge, rounding, strong, 2 if strong else 1))
	button.add_theme_stylebox_override("pressed", _face(Color("#9b3568") if strong else PLUM, edge, rounding, false, 2 if strong else 1))
	button.add_theme_stylebox_override("focus", _face(Color.TRANSPARENT, Color("#ffe4a0"), rounding, false, 2))
	button.pressed.connect(callback)
	game.place(button, parent, rect)
	return button
