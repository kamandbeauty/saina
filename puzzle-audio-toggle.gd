extends Button
## Icon-only Saina sound button; settings owner applies state after invoking action.

const INK := Color("#39251d")
const BROWN := Color("#825438")
const IVORY := Color("#fff5d5")
var velvet_row := false
var _kind := "sound"
var _audio_enabled := true
var _action: Callable


func _ready() -> void:
	text = ""
	custom_minimum_size = Vector2(32, 32)
	focus_mode = Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	add_theme_stylebox_override("normal", _tile(Color("#eac18a"), Color("#785032"), Color("#7d5133")))
	add_theme_stylebox_override("hover", _tile(Color("#f7d8a1"), Color("#a36d3e"), Color("#8b5831")))
	add_theme_stylebox_override("pressed", _tile(Color("#c89d6c"), Color("#74492c"), Color("#5d3925")))
	add_theme_stylebox_override("disabled", _tile(Color("#cfbc9e"), Color("#8a7762"), Color("#8a7762")))
	if velvet_row:
		add_theme_stylebox_override("normal", _tile(Color("#531b30"), Color("#a97048"), Color.TRANSPARENT))
		add_theme_stylebox_override("hover", _tile(Color("#6c2840"), Color("#e8bf82"), Color.TRANSPARENT))
		add_theme_stylebox_override("pressed", _tile(Color("#3a1023"), Color("#ce9e67"), Color.TRANSPARENT))
	var ring := _tile(Color.TRANSPARENT, Color("#fff3c9"), Color.TRANSPARENT, 2)
	ring.set_expand_margin_all(2.0)
	ring.draw_center = false
	add_theme_stylebox_override("focus", ring)
	pressed.connect(_invoke)
	set_audio_enabled(_audio_enabled)


func setup(kind: String, enabled: bool, action: Callable) -> void:
	_kind = "music" if kind == "music" else "sound"
	_action = action
	set_audio_enabled(enabled)


func set_audio_enabled(enabled: bool) -> void:
	_audio_enabled = enabled
	var title := "موسیقی" if _kind == "music" else "جلوه‌های صوتی"
	var state := "روشن" if enabled else "خاموش"
	var next := "خاموش‌کردن" if enabled else "روشن‌کردن"
	accessibility_name = title + "، " + state
	accessibility_description = next + " " + title
	tooltip_text = title + " " + state + " است؛ برای " + next + " بزنید"
	queue_redraw()


func _invoke() -> void:
	if _action.is_valid():
		_action.call()


func _tile(fill: Color, edge: Color, shadow: Color, border_px: int = 1) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = edge
	box.shadow_color = shadow
	box.shadow_size = 1 if shadow.a > 0 else 0
	box.shadow_offset = Vector2(0, 1)
	box.set_border_width_all(border_px)
	box.set_corner_radius_all(7)
	box.corner_detail = 5
	box.anti_aliasing = true
	return box


func _draw() -> void:
	if size.x < 10.0 or size.y < 10.0:
		return
	if velvet_row:
		_draw_velvet_row()
		return
	var bevel := _tile(Color.TRANSPARENT, Color("#fff5d0"), Color.TRANSPARENT)
	bevel.draw_center = false
	bevel.corner_radius_top_left = 5
	bevel.corner_radius_top_right = 5
	bevel.corner_radius_bottom_left = 5
	bevel.corner_radius_bottom_right = 5
	draw_style_box(bevel, Rect2(Vector2(2, 2), size - Vector2(4, 4)))
	var f := minf(size.x, size.y) / 40.0
	draw_set_transform(size * 0.5, 0.0, Vector2(f, f))
	var fg := INK if not disabled else BROWN
	if not _audio_enabled:
		fg = Color("#675044")
	if _kind == "music":
		_note(fg)
	else:
		_speaker(fg)
	if not _audio_enabled:
		# A wide contrasting edge separates the slash from the icon beneath it.
		_slash(Vector2(-12, -12), Vector2(12, 12), IVORY, 5.2)
		_slash(Vector2(-12, -12), Vector2(12, 12), Color("#8c302c"), 2.85)
	draw_set_transform(Vector2.ZERO)


func _draw_velvet_row() -> void:
	var center := size.y * .5
	var track := _tile(Color("#61a919") if _audio_enabled else Color("#794359"), Color("#e2ac63"), Color.TRANSPARENT)
	track.set_corner_radius_all(15)
	draw_style_box(track, Rect2(size.x - 75, center - 15, 58, 30))
	draw_circle(Vector2(size.x - (32 if _audio_enabled else 60), center), 11, IVORY, true, -1, true)
	var title := "موسیقی" if _kind == "music" else "صدا"
	var shaped := TextLine.new()
	shaped.add_string(title, get_theme_font("font"), 21)
	shaped.draw(get_canvas_item(), Vector2((size.x - shaped.get_size().x) * .5, center - shaped.get_size().y * .5), IVORY)
	draw_set_transform(Vector2(33, center))
	if _kind == "music":
		_note(IVORY)
	else:
		_speaker(IVORY)
	draw_set_transform(Vector2.ZERO)


func _slash(from: Vector2, to: Vector2, color: Color, width: float) -> void:
	draw_line(from, to, color, width, true)
	draw_circle(from, width * 0.5, color, true, -1.0, true)
	draw_circle(to, width * 0.5, color, true, -1.0, true)


func _note(color: Color) -> void:
	draw_colored_polygon(PackedVector2Array([Vector2(-6, -8), Vector2(10, -12), Vector2(10, 4), Vector2(7, 4), Vector2(7, -7), Vector2(-3, -4.5), Vector2(-3, 8), Vector2(-6, 8)]), color)
	_egg(Vector2(-8.1, 8.0), color)
	_egg(Vector2(5.1, 4.0), color)


func _egg(p: Vector2, color: Color) -> void:
	var shape := PackedVector2Array()
	for i in 32:
		var theta := TAU * float(i) / 32.0
		shape.append(p + Vector2(cos(theta) * 5.15, sin(theta) * 3.55).rotated(-0.4))
	draw_colored_polygon(shape, color)


func _speaker(color: Color) -> void:
	draw_colored_polygon(PackedVector2Array([Vector2(-13, -4), Vector2(-8, -4), Vector2(-2, -10.5), Vector2(0, -10.5), Vector2(0, 10.5), Vector2(-2, 10.5), Vector2(-8, 4), Vector2(-13, 4)]), color)
	if _audio_enabled:
		var origin := Vector2(0.5, 0)
		draw_arc(origin, 6.6, -0.89, 0.89, 19, color, 2.05, true)
		draw_arc(origin, 11.6, -0.84, 0.84, 24, color, 2.05, true)
