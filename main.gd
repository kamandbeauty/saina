extends Control

const Board = preload("res://board.gd")
const Obstacles = preload("res://obstacles.gd")
const SainaAvatar = preload("res://saina-avatar.gd")
const TINT = preload("res://assets/tint.gdshader")
const FONT = preload("res://assets/Vazirmatn.ttf")
const SAVE_PATH = "user://mansion.cfg"
const SaveStore = preload("res://save-store.gd")
const CREAM = Color("#fff1d2")
const GOLD = Color("#ebc97f")
const INK = Color("#3d2935")
const ROOMS = ["حیاط", "تالار", "کتابخانه", "آشپزخانهٔ سنتی", "اتاق مادربزرگ", "گلخانه", "حوضخانه", "مهمان‌خانه", "زیرزمین و گنجینه", "باغ ایرانی", "اتاق ساینا", "نشیمن و تلویزیون", "انباری", "گاراژ", "عصارخانه", "کارگاه صنایع دستی", "باغ میوه", "چایخانه", "اتاق موسیقی", "برکه و قایق", "خیابان و ایستگاه اتوبوس", "ایستگاه تراموا", "جشن بازگشایی"]
const ROOM_UNLOCK = [0, 15, 45, 75, 105, 135, 165, 195, 225, 255, 285, 315, 345, 375, 405, 435, 465, 495, 525, 555, 585, 615, 665]
const Rewards = preload("res://saina-rewards.gd")
const GameAudio = preload("res://saina-audio.gd")
const NAMES = ["شکلات خط‌دار", "شکلات قلبی", "کاپ‌کیک گیلاسی", "آب‌نبات صورتی", "آب‌نبات رنگین‌کمانی", "دونات پسته‌ای", "پیتزا", "برگر", "بلوک کاخ", "آب‌نبات بنفش", "آب‌نبات نعنایی", "ماکارون", "کیک توت‌فرنگی"]
const CANDY_SETS = [[0, 1, 2, 3, 4], [0, 2, 3, 5, 6], [1, 5, 6, 7, 9], [0, 2, 4, 10, 11], [3, 6, 9, 10, 12]]
const POWER_NAMES = ["", "پنکهٔ افقی", "پنکهٔ عمودی", "بمب", "کایت", "بمب رنگی"]
const WIDTH = 900.0
const HEIGHT = 500.0
const GRID_X = 252.0
const GRID_Y = 86.0
const STEP = 57.0
const TILE_SIZE = STEP - 4.0
const GRID_SIZE = STEP * 7.0
const PalaceFx = preload("res://palace-fx.gd")
const PIECE_FLASH = [Color("#ffb569"), Color("#ff80b4"), Color("#ff6f80"), Color("#ff42b8"), Color("#78f1ff"), Color("#9de875"), Color("#ffd059"), Color("#96ed5d"), Color("#ff59ad"), Color("#c477ff"), Color("#ff6063"), Color("#ac89ff"), Color("#ff9a76")]
const ROOM_FEET = [Vector2(207,317), Vector2(478,274), Vector2(736,215)]
const ROOM_TAGS = [Vector2(153,219), Vector2(413,98), Vector2(738,95)]
const ROOM_PATHS = [[Vector2(240,292), Vector2(280,249), Vector2(324,247), Vector2(383,288)], [Vector2(533,257),Vector2(589,214),Vector2(639,166),Vector2(686,179)]]
const ROOM_ITEMS = [[0,1,2,9,10],[3,4,5,11,12],[6,7,8,13,14]]
const ANNEX_SPOTS = [Vector2(205,240),Vector2(680,263),Vector2(340,300),Vector2(580,310),Vector2(461,278)]
const DRAW_ORDER = [3,13,0,1,2,4,5,6,7,8,9,10,11,12,14]
const WORLD_ITEMS = [Vector2(78,301),Vector2(149,337),Vector2(162,226),Vector2(407,255),Vector2(394,185),Vector2(505,202),Vector2(726,122),Vector2(795,163),Vector2(812,203),
	Vector2(100,365),Vector2(249,347),Vector2(404,232),Vector2(509,153),Vector2(778,226),Vector2(856,207)]
const WORLD_SIZES = [Vector2(62,58),Vector2(107,77),Vector2(52,58),Vector2(176,106),Vector2(119,80),Vector2(56,73),Vector2(85,94),Vector2(104,76),Vector2(76,75),
	Vector2(87,49),Vector2(54,52),Vector2(85,55),Vector2(52,69),Vector2(132,70),Vector2(59,60)]
const OLD_LAYOUT = [[0], [3,1], [2]]
const OLD_FEET = [Vector2(102,313), Vector2(411,194), Vector2(738,134), Vector2(434,250)]
const OLD_SIZES = [Vector2(65,62), Vector2(120,83), Vector2(94,103), Vector2(162,100)]

var art: Dictionary = {}
var audio: GameAudio
var checkpoint: Dictionary = {}
var target_signature: Array = []
var tile_styles: Dictionary = {}
var content: Dictionary
var progress := {"level":0, "coins":0, "items":{}, "scores":{}, "stars":{}, "fixed":{}, "cleared":{}, "visited":{}, "room":0, "events":{}, "options":{}}
var board = Board.new()
var view: Control
var backdrop: TextureRect
var overlay_shade: ColorRect
var pistachio_material: ShaderMaterial
var overlay: Control
var sugar_layer: Control
var wallet: Label
var moves_label: Label
var target_strip: GridContainer
var score_label: Label
var notice: Label
var hammer_button: Button
var hint_button: Button
var back_button: Button
var tiles: Array[Button] = []
var gems: Array[TextureRect] = []
var frosts: Array[Panel] = []
var obstacle_marks: Array[TextureRect] = []
var obstacle_hp: Array[Label] = []
var direction_marks: Array[Label] = []
var goals: Dictionary = {}
var moves := 0
var score := 0
var active_level := 0
var hammer := 1
var tools_left := {"row":1, "column":1, "swap":1}
var tool_mode := ""
var extra_used := false
var extra_purchases := 0
var extra_price := 90
var life_charged := false
var life_label: Label
var life_refresh := 0.0
var idle_time := 0.0
var tool_button: Button
const EXTRA_COST = 90
const MOVE_REWARD = 10
var hammer_active := false
var selected := -1
var hints: Array[int] = []
var screen := "home"
var busy := false
var loading := false
var done := false
var down_cell := -1
var down_pos := Vector2.ZERO
var after_close: Callable
var rapid := false
var test_mode := false
var mansion_scene: Control
var left_menu: Control
var right_menu: Control
const Estate = preload("res://saina-estate.gd")
const MAP_ART := Rect2(-230, 0, 3900, 2200)
var map_world: Control
var map_zoom := 0.0
var map_pan := Vector2.ZERO
var map_touches: Dictionary = {}
var map_mouse_down := false
var map_tags: Array[Button] = []
var map_tools: Array[Button] = []
var avatar: Control
var avatar_body: SainaAvatar
var avatar_yaw := .38
var travelling := false
var old_layers: Dictionary = {}
var wear_layers: Dictionary = {}

func _ready() -> void:
	content = JSON.parse_string(FileAccess.get_file_as_string("res://data.json"))
	test_mode = "--saina-test" in OS.get_cmdline_user_args()
	rapid = test_mode
	get_tree().set_auto_accept_quit(false)
	if not rapid:
		get_window().title = "عمارت ساینا"
		load_progress()
	var base_theme := Theme.new()
	base_theme.default_font = FONT
	base_theme.default_font_size = 16
	theme = base_theme
	pistachio_material = ShaderMaterial.new()
	pistachio_material.shader = preload("res://assets/pistachio.gdshader")
	resized.connect(layout_screen)
	sync_rewards()
	if not test_mode:
		audio = GameAudio.new()
		add_child(audio)
		audio.settings(progress.options)
	go_home()
	if not test_mode and checkpoint.is_empty() and int(progress.level) == 0 and not progress.visited.has(0):
		call_deferred("begin_intro")

func load_progress() -> void:
	var file := SaveStore.read(SAVE_PATH)
	if not file.has_section("game"):
		return
	progress.level = maxi(0, int(file.get_value("game", "level", 0)))
	progress.coins = maxi(0, int(file.get_value("game", "coins", 0)))
	progress.room = clampi(int(file.get_value("game", "room", 0)), 0, ROOMS.size() - 1)
	for key: String in ["items", "scores", "stars", "fixed", "cleared", "visited", "events", "options"]:
		var stored: Variant = file.get_value("game", key, {})
		if stored is Dictionary:
			progress[key] = stored
	var saved: Variant = file.get_value("session", "checkpoint", {})
	if saved is Dictionary:
		checkpoint = saved
	validate_loaded_progress()

func validate_loaded_progress() -> void:
	for key in progress.items.keys():
		if not key is int or key < 0 or key >= content.projects.size() or not progress.items[key] is int or progress.items[key] < 0 or progress.items[key] >= content.projects[key].styles.size():
			progress.items.erase(key)
	for field in ["fixed", "cleared", "visited"]:
		for key in progress[field].keys():
			if not key is int or key < 0 or key >= ROOMS.size():
				progress[field].erase(key)
	for field in ["scores", "stars"]:
		for key in progress[field].keys():
			if not key is int or key < 0 or key >= int(progress.level) or not progress[field][key] is int or progress[field][key] < 0:
				progress[field].erase(key)
			elif field == "stars":
				progress[field][key] = clampi(progress[field][key], 1, 3)
	if checkpoint.get("level", -1) != int(progress.level):
		checkpoint.clear()

func save_progress() -> void:
	if test_mode:
		return
	var file := ConfigFile.new()
	for key: String in progress:
		file.set_value("game", key, progress[key])
	file.set_value("session", "checkpoint", checkpoint)
	var result := SaveStore.write(SAVE_PATH, file)
	if result != OK:
		push_warning("Could not save Saina progress: %s" % error_string(result))
		if not test_mode and is_instance_valid(view):
			show_save_warning.call_deferred()

func show_save_warning() -> void:
	if is_instance_valid(view):
		var warning := label(view, Rect2(230, 4, 440, 32), "ذخیره ناموفق؛ فضای دستگاه را بررسی کن.", 14, Color("#ff8888"))
		warning.mouse_filter = Control.MOUSE_FILTER_IGNORE
		warning.z_index = 20
		get_tree().create_timer(5.0).timeout.connect(warning.queue_free)

func save_checkpoint() -> void:
	checkpoint = {"level":active_level, "moves":moves, "score":score, "hammer":hammer, "tools":tools_left.duplicate(), "extra_used":extra_used, "extra_purchases":extra_purchases, "extra_price":extra_price, "life_charged":life_charged, "goals":goals.duplicate(), "board":board.snapshot()}
	save_progress()

func restore_checkpoint(index: int, level: Dictionary) -> bool:
	if checkpoint.get("level", -1) != index:
		return false
	for key in ["moves", "score", "hammer"]:
		if not checkpoint.get(key) is int or checkpoint[key] < 0:
			return false
	if checkpoint.moves < 0 or checkpoint.moves > maxi(int(level.moves), 5) or checkpoint.hammer > 1:
		return false
	var saved_goals = checkpoint.get("goals")
	if not saved_goals is Dictionary or saved_goals.size() != level.goals.size():
		return false
	for key in level.goals:
		if not saved_goals.get(key) is int or saved_goals[key] < 0 or saved_goals[key] > int(level.goals[key]):
			return false
	var state = checkpoint.get("board")
	if not state is Dictionary or not board.restore(state, level) or board.won(saved_goals):
		return false
	moves = checkpoint.moves
	score = checkpoint.score
	hammer = checkpoint.hammer
	extra_used = checkpoint.get("extra_used", false) == true
	var purchases = checkpoint.get("extra_purchases", 1 if extra_used else 0)
	if not purchases is int or purchases < 0 or purchases > 1000:
		return false
	extra_purchases = purchases
	extra_price = EXTRA_COST
	for purchase in extra_purchases:
		extra_price = mini(1000000000, roundi(float(extra_price) * (4.0 / 3.0 if purchase < 2 else 1.05)))
	life_charged = checkpoint.get("life_charged", false) == true
	var saved_tools = checkpoint.get("tools", {})
	if saved_tools is Dictionary:
		for key in tools_left:
			tools_left[key] = clampi(int(saved_tools.get(key, 1)), 0, 1)
	goals = saved_goals.duplicate()
	return true

func fa(value: int) -> String:
	var result := ""
	var digits := "۰۱۲۳۴۵۶۷۸۹"
	for digit in str(value):
		result += digits[int(digit)] if digit.is_valid_int() else digit
	return result

func texture_asset(file: String) -> Texture2D:
	if not art.has(file):
		var path := "res://assets/" + file
		art[file] = load(path) if ResourceLoader.exists(path) else null
	return art[file]

func box(color: Color, outline: Color, radius: int = 14, shadow: bool = false) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = outline
	style.set_border_width_all(1)
	style.set_corner_radius_all(radius)
	if shadow:
		style.shadow_color = Color("#0a121a55")
		style.shadow_size = 5
		style.shadow_offset = Vector2(0, 4)
	return style

func place(node: Control, parent: Control, rect: Rect2) -> void:
	parent.add_child(node)
	node.position = rect.position
	node.size = rect.size

func panel(parent: Control, rect: Rect2, color: Color, outline: Color, radius: int = 14) -> Panel:
	var node := Panel.new()
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.add_theme_stylebox_override("panel", box(color, outline, radius))
	place(node, parent, rect)
	return node

func label(parent: Control, rect: Rect2, text: String, font_size: int = 16, color: Color = CREAM) -> Label:
	var node := Label.new()
	node.text = text
	node.add_theme_font_size_override("font_size", font_size)
	if parent.has_meta("paper_menu"):
		node.add_theme_color_override("font_color", Color("#775017") if color == GOLD else Color("#20382f"))
	else:
		node.add_theme_color_override("font_color", color)
	node.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	node.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	node.text_direction = Control.TEXT_DIRECTION_AUTO
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place(node, parent, rect)
	return node

func wrap_label(parent: Control, rect: Rect2, text: String, font_size: int, color: Color = CREAM) -> Label:
	var node := label(parent, rect, text, font_size, color)
	node.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return node

func button_face(palette: String, tint: Color = Color.WHITE) -> StyleBoxTexture:
	var style := StyleBoxTexture.new()
	style.texture = texture_asset("ui-glaze-" + palette + ".png")
	style.modulate_color = tint
	for side in [SIDE_LEFT, SIDE_RIGHT, SIDE_TOP, SIDE_BOTTOM]:
		style.set_texture_margin(side, 13)
		style.set_content_margin(side, 5)
	return style

func menu_face(fill: Color) -> StyleBoxFlat:
	var style := box(fill, Color("#bfa16c"), 10)
	style.content_margin_top = 3
	style.content_margin_bottom = 3
	return style

func button(parent: Control, rect: Rect2, text: String, action: Callable, accent: bool = false) -> Button:
	var node := Button.new()
	node.text = text
	node.text_direction = Control.TEXT_DIRECTION_AUTO
	node.action_mode = BaseButton.ACTION_MODE_BUTTON_RELEASE
	node.add_theme_font_size_override("font_size", 16)
	if accent:
		node.add_theme_stylebox_override("normal", menu_face(Color("#edcb8d")))
		node.add_theme_stylebox_override("hover", menu_face(Color("#ffe3a9")))
		node.add_theme_stylebox_override("pressed", menu_face(Color("#cfab67")))
		for key: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			node.add_theme_color_override(key, Color("#4b2c20"))
	else:
		node.add_theme_stylebox_override("normal", menu_face(Color("#205249")))
		node.add_theme_stylebox_override("hover", menu_face(Color("#326b5c")))
		node.add_theme_stylebox_override("pressed", menu_face(Color("#153b34")))
		node.add_theme_color_override("font_outline_color", Color("#17404a"))
		node.add_theme_constant_override("outline_size", 2)
	var focus := box(Color.TRANSPARENT, Color("#ffe4a0"), 10)
	focus.set_border_width_all(2)
	focus.set_expand_margin_all(1)
	node.add_theme_stylebox_override("focus", focus)
	node.add_theme_stylebox_override("disabled", box(Color("#e8d6bd"), Color("#b49a89"), 12))
	node.add_theme_color_override("font_disabled_color", Color("#5d4a49"))
	if action.is_valid():
		node.pressed.connect(action)
	place(node, parent, rect)
	return node

func menu_icon(node: Button, name: String) -> void:
	node.icon = texture_asset("ui-" + name + ".png")
	node.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	node.alignment = HORIZONTAL_ALIGNMENT_CENTER
	node.add_theme_constant_override("icon_max_width", 21)
	node.add_theme_constant_override("h_separation", 6)

func palace_control(parent: Control, rect: Rect2, caption: String, icon: String, action: Callable, golden: bool = false) -> Button:
	var node := button(parent, rect, caption, action)
	var fill := Color("#72502c") if golden else Color("#214c42")
	var face := box(fill, Color("#d9b670"), 13, true)
	face.set_border_width_all(2)
	face.content_margin_top = 30 if not caption.is_empty() else 0
	face.content_margin_bottom = 4
	node.add_theme_stylebox_override("normal", face)
	var hover := face.duplicate() as StyleBoxFlat
	hover.bg_color = fill.lightened(.18)
	node.add_theme_stylebox_override("hover", hover)
	var pressed := face.duplicate() as StyleBoxFlat
	pressed.bg_color = fill.darkened(.19)
	pressed.shadow_size = 0
	node.add_theme_stylebox_override("pressed", pressed)
	var disabled := face.duplicate() as StyleBoxFlat
	disabled.bg_color = Color("#40524a")
	node.add_theme_stylebox_override("disabled", disabled)
	node.add_theme_font_size_override("font_size", 12)
	node.add_theme_color_override("font_color", CREAM)
	node.add_theme_color_override("font_outline_color", Color("#102b25"))
	var art_size := 30.0 if not caption.is_empty() else 32.0
	picture(node, Rect2((rect.size.x - art_size) * .5, 6, art_size, art_size), "palace-ui-" + icon + ".png")
	return node

func palace_finial(parent: Control, center: Vector2, width: float) -> void:
	var tip := Polygon2D.new()
	tip.position = center
	tip.polygon = PackedVector2Array([Vector2(-width*.5,0), Vector2(width*.5,0), Vector2(width*.36,11), Vector2(0,22), Vector2(-width*.36,11)])
	tip.color = Color("#ffc854")
	parent.add_child(tip)
	var fill := Polygon2D.new()
	fill.position = Vector2(0,2)
	fill.polygon = PackedVector2Array([Vector2(-width*.42,0), Vector2(width*.42,0), Vector2(width*.28,8), Vector2(0,16), Vector2(-width*.28,8)])
	fill.color = Color("#8b225a")
	tip.add_child(fill)
	label(parent, Rect2(center.x-9, center.y-2, 18, 19), "◆", 9, Color("#ffe090"))

func picture(parent: Control, rect: Rect2, file: String, crop: bool = false) -> TextureRect:
	var node := TextureRect.new()
	node.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	node.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED if crop else TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not file.is_empty():
		node.texture = texture_asset(file)
		style_piece(node, file)
	place(node, parent, rect)
	return node

func flat(parent: Control, rect: Rect2, color: Color) -> ColorRect:
	var node := ColorRect.new()
	node.color = color
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place(node, parent, rect)
	return node

func layout_screen() -> void:
	var offset := (size - Vector2(WIDTH, HEIGHT)) * .5
	if is_instance_valid(view):
		view.position = offset
	if is_instance_valid(backdrop):
		backdrop.position = -offset
		backdrop.size = size
	if screen == "home" and is_instance_valid(mansion_scene):
		mansion_scene.position = -offset
		mansion_scene.size = size
		left_menu.position = Vector2(16, (size.y - left_menu.size.y) * .5)
		right_menu.position = Vector2(size.x - right_menu.size.x - 16, (size.y - right_menu.size.y) * .5)
		if travelling:
			follow_avatar()
		else:
			map_zoom = maxf(map_zoom, minimum_map_zoom())
			map_pan = bound_map_pan(map_pan, map_zoom)
			apply_map_view()
	if is_instance_valid(overlay):
		overlay.position = offset
	if is_instance_valid(overlay_shade):
		overlay_shade.position = -offset
		overlay_shade.size = size

func style_piece(node: TextureRect, file: String) -> void:
	node.material = pistachio_material if file == "palace-piece-5.webp" else null

func new_view() -> void:
	close_dialog(false)
	if is_instance_valid(view):
		view.hide()
		view.queue_free()
	view = Control.new()
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place(view, self, Rect2(0, 0, WIDTH, HEIGHT))
	mansion_scene = null
	backdrop = null
	if screen == "board":
		backdrop = picture(view, Rect2(0, 0, WIDTH, HEIGHT), "courtyard.jpg", true)
		backdrop.modulate = Color("#b5a9a2")
	layout_screen()

func update_wallet() -> void:
	if is_instance_valid(wallet):
		wallet.text = "◈  " + fa(int(progress.coins))

func wordmark(parent: Control, at: Vector2) -> void:
	var name := label(parent, Rect2(at + Vector2(0, -4), Vector2(102, 47)), "ساینا", 35, Color("#ffd97d"))
	var descriptor := label(parent, Rect2(at + Vector2(104, 3), Vector2(64, 34)), "عمارت", 20, Color("#fff1d2"))
	for part in [name, descriptor]:
		part.add_theme_color_override("font_outline_color", Color("#402138"))
		part.add_theme_constant_override("outline_size", 4)
	panel(parent, Rect2(at + Vector2(19, 40), Vector2(65, 2)), Color("#e6aa51"), Color.TRANSPARENT, 1)
	label(parent, Rect2(at + Vector2(88, 27), Vector2(13, 16)), "◆", 9, Color("#ffd47f"))

func owns(index: int) -> bool:
	return progress.items.has(index)

func cleared(room: int) -> bool:
	return progress.cleared.has(room)


func room_items(room: int) -> Array:
	if room < ROOM_ITEMS.size():
		return ROOM_ITEMS[room]
	var first := 15 + (room - 3) * 5
	return range(first, first + 5)

func room_feet(room: int) -> Vector2:
	return Estate.feet(room)


func next_item(room: int) -> int:
	for index: int in room_items(room):
		if not owns(index):
			return index
	return -1

func item_room(index: int) -> int:
	for room in ROOMS.size():
		if room_items(room).has(index):
			return room
	return -1

func room_unlocked(room: int) -> bool:
	if room == 0 or progress.visited.has(room) or progress.fixed.has(room):
		return true
	return int(progress.level) >= ROOM_UNLOCK[room] and next_item(room-1)<0

func current_room() -> int:
	return int(progress.room) if room_unlocked(int(progress.room)) else 0

func next_level() -> int:
	return int(progress.level)

func reward(index: int) -> int:
	return 300

func level_data(index: int) -> Dictionary:
	if index < content.levels.size():
		return content.levels[index]
	# Reuse validated board layouts with deterministic variation; no unbounded array growth.
	var rng := RandomNumberGenerator.new()
	rng.seed = index * 7919 + 2026
	var template_index := rng.randi_range(30, content.levels.size() - 1)
	var level: Dictionary = content.levels[template_index].duplicate(true)
	level.title = "جورچین " + fa(index + 1)
	# Vary move allowance conservatively without altering obstacle geometry.
	level.moves = int(level.moves) + rng.randi_range(0, 3)
	return level

func stage_chapter(index: int) -> int:
	for room in range(ROOM_UNLOCK.size()-1, -1, -1):
		if index >= ROOM_UNLOCK[room]:
			return room
	return 0

func room_texture(room: int) -> String:
	if room >= 3:
		return "annex-%d.webp" % (room if room < 10 else 3 + (room - 10) % 7)
	return "iso-chapter-%d.webp" % room

func prop_texture(index: int) -> String:
	var render := "estate-props/prop-%03d.webp" % index
	if ResourceLoader.exists("res://assets/" + render):
		return render
	if index in [3,4,5,11,12]:
		return "hall-%d.svg" % index
	if index in [0,1,2,9,10]:
		return "courtyard-%d.svg" % index
	return "prop-%d.webp" % int(content.projects[index].get("art", index))

func candy_style(index: int, level_index: int) -> int:
	return CANDY_SETS[(level_index / 3) % CANDY_SETS.size()][index]

func candy_texture(index: int, level_index: int = -1) -> String:
	var theme_level := active_level if level_index < 0 else level_index
	return "palace-piece-%d.webp" % candy_style(index, theme_level)

func apply_hue(node: TextureRect, hue: float) -> void:
	var material := ShaderMaterial.new()
	material.shader = TINT
	material.set_shader_parameter("angle", deg_to_rad(hue))
	node.material = material

func draw_cracks(parent: Control) -> void:
	var positions := [Vector2(109, 243), Vector2(515, 266), Vector2(407, 310)]
	for origin: Vector2 in positions:
		var crack := Line2D.new()
		crack.width = 2.2
		crack.antialiased = true
		crack.default_color = Color("#432619b6")
		crack.points = PackedVector2Array([origin, origin + Vector2(15, -16), origin + Vector2(29, -11), origin + Vector2(41, -37), origin + Vector2(54, -44)])
		parent.add_child(crack)

func go_home(placed_item: int = -1) -> void:
	screen = "home"
	down_cell = -1
	new_view()
	var room := current_room()
	mansion_scene = Control.new()
	mansion_scene.clip_contents = true
	mansion_scene.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place(mansion_scene, view, Rect2(Vector2.ZERO, size))
	map_world = Control.new()
	map_world.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place(map_world, mansion_scene, MAP_ART)
	map_world.position = Vector2.ZERO
	var architecture := Estate.new()
	architecture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for zone in ROOMS.size():
		if not room_unlocked(zone) or (zone != 0 and not progress.visited.has(zone)):
			architecture.locked_rooms.append(zone)
	place(architecture, map_world, Rect2(Vector2.ZERO, MAP_ART.size))
	map_tags.clear()
	map_tools.clear()
	map_touches.clear()
	map_mouse_down = false
	old_layers.clear()
	wear_layers.clear()
	for zone in ROOMS.size():
		var p := Estate.base(zone)
		if room_unlocked(zone) and not progress.fixed.has(zone):
			var wear := panel(map_world, Rect2(Estate.feet(zone)-Vector2(45,12),Vector2(90,24)),Color("#70513b44"),Color.TRANSPARENT,5)
			wear_layers[zone] = wear
		if not cleared(zone):
			var debris := Control.new()
			debris.mouse_filter = Control.MOUSE_FILTER_IGNORE
			map_world.add_child(debris)
			old_layers[zone] = debris
			for k in (1 if zone%3==0 else 2):
				var old_prop := picture(debris,Rect2(Estate.project(p+Vector2(50+k*120,45))-Vector2(30,50),Vector2(60,50)),"old-%d.webp" % ((zone+k)%4))
				if zone in architecture.locked_rooms:
					old_prop.modulate = Color(.8,.8,.8)
		var spots := Estate.prop_spots(zone)
		for slot in room_items(zone).size():
			var index: int = room_items(zone)[slot]
			if not room_unlocked(zone) or not owns(index):
				continue
			var foot := Estate.project(p+spots[slot])
			var extent := Estate.prop_extent(zone,slot)
			add_prop_shadow(map_world, foot, extent)
			var prop := picture(map_world,Rect2(foot-Vector2(extent.x*.5,extent.y),extent),prop_texture(index))
			prop.z_index = 1
			if int(progress.items[index]) == 1:
				apply_hue(prop,float(content.projects[index].hue))
			if index == placed_item:
				place_new_item(prop,foot)
		var tag := button(map_world,Rect2(Estate.project(Estate.doorway(zone)+Vector2(0,22))-Vector2(55,16),Vector2(110,32)),ROOMS[zone]+("" if room_unlocked(zone) else " ◇"),func(): pick_room(zone),zone==room)
		tag.add_theme_font_size_override("font_size",12)
		map_tags.append(tag)
	create_avatar(room)
	avatar.z_index = 2
	build_mansion_menus(room)
	layout_screen()
	if map_zoom <= minimum_map_zoom()+.001:
		restore_overview()


func ornamented_rail(parent: Control, rect: Rect2) -> Panel:
	var frame := panel(parent, rect, Color("#341523"), Color("#ffce78"), 17)
	var edge := box(Color("#341523"), Color("#ffce78"), 17, true)
	edge.set_border_width_all(2)
	frame.add_theme_stylebox_override("panel", edge)
	panel(frame, Rect2(Vector2(5, 5), rect.size - Vector2(10, 10)), Color("#722447"), Color("#b76d57"), 13)
	for x in [9.0, rect.size.x - 9.0]:
		for y in [12.0, rect.size.y - 12.0]:
			var inlay := flat(frame, Rect2(x - 2, y - 2, 4, 4), Color("#e8bf81"))
			inlay.pivot_offset = Vector2(2, 2)
			inlay.rotation_degrees = 45
	return frame

func rail_button(parent: Control, rect: Rect2, caption: String, action: Callable, icon: String = "", accent: bool = false) -> Button:
	var control := button(parent, rect, caption, action, accent)
	var palette := "amber" if accent else "teal"
	control.add_theme_stylebox_override("normal", button_face(palette))
	control.add_theme_stylebox_override("hover", button_face(palette, Color("#ffebc8")))
	control.add_theme_stylebox_override("pressed", button_face(palette, Color("#b4b1bd")))
	control.add_theme_font_size_override("font_size", 14)
	if not icon.is_empty():
		control.icon = texture_asset(icon)
		control.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		control.add_theme_constant_override("icon_max_width", 22)
		control.add_theme_constant_override("h_separation", 6)
	return control

func build_mansion_menus(room: int) -> void:
	left_menu = ornamented_rail(mansion_scene, Rect2(0, 0, 132, 281))
	left_menu.z_index = 5
	right_menu = ornamented_rail(mansion_scene, Rect2(0, 0, 142, 325))
	right_menu.z_index = 5
	button(left_menu, Rect2(10, 10, 112, 42), "بخش‌ها", room_directory)
	button(left_menu, Rect2(10, 59, 112, 42), "جوایز", reward_menu)
	button(left_menu, Rect2(10, 108, 112, 42), "تنظیمات", audio_menu)
	button(left_menu, Rect2(10, 157, 112, 42), "راهنما", help)
	var zoom_out := button(left_menu, Rect2(10, 220, 34, 41), "−", func(): change_map_zoom(-.12))
	zoom_out.tooltip_text = "دور کردن نما"
	var zoom_in := button(left_menu, Rect2(49, 220, 34, 41), "+", func(): change_map_zoom(.12))
	zoom_in.tooltip_text = "نزدیک کردن نما"
	var overview := button(left_menu, Rect2(88, 220, 34, 41), "⌂", restore_overview)
	overview.tooltip_text = "نمای کامل عمارت"
	map_tools.assign([zoom_out, zoom_in, overview])
	var stars := 0
	for i in int(progress.level):
		stars += clampi(int(progress.stars.get(i, 1)), 1, 3)
	label(right_menu, Rect2(10, 8, 60, 33), "★ "+fa(stars), 15, GOLD)
	wallet = label(right_menu, Rect2(70, 8, 62, 33), "", 15, GOLD)
	update_wallet()
	menu_icon(button(right_menu, Rect2(10, 49, 122, 42), "فروشگاه", shop), "shop")
	menu_icon(button(right_menu, Rect2(10, 98, 122, 42), "دفتر کارها", quest_book), "tasks")
	var count := room_items(room).size()
	for index: int in room_items(room):
		if not owns(index):
			count -= 1
	var room_status := "در انتظار تعمیر" if not progress.fixed.has(room) else ("خروج وسایل کهنه" if not cleared(room) else fa(count)+" از ۵ وسیله")
	var room_task := button(right_menu, Rect2(10, 147, 122, 57), ROOMS[room]+"\n"+room_status, story_task)
	room_task.add_theme_font_size_override("font_size", 12)
	life_label = label(right_menu, Rect2(8, 209, 126, 49), "", 13, GOLD)
	refresh_life_display()
	var resume_index := int(checkpoint.get("level", -1))
	var has_resume: bool = resume_index == int(progress.level)
	var index := resume_index if has_resume else next_level()
	var caption := ("ادامهٔ مرحلهٔ " if has_resume else "بازی  ·  مرحلهٔ ")+fa(index+1)
	var play := button(right_menu, Rect2(10, 262, 122, 50), caption, func(): enter_stage(index), true)
	play.add_theme_font_size_override("font_size", 14)

func avatar_center_in_map() -> Vector2:
	return avatar.position + avatar_body.position + avatar_body.size * .5

func minimum_map_zoom() -> float:
	return minf(mansion_scene.size.x / MAP_ART.size.x, mansion_scene.size.y / MAP_ART.size.y)

func bound_map_pan(offset: Vector2, zoom: float) -> Vector2:
	var upper := -MAP_ART.position * zoom
	var lower := mansion_scene.size - MAP_ART.end * zoom
	return Vector2(clampf(offset.x, lower.x, upper.x) if lower.x <= upper.x else (lower.x+upper.x)*.5, clampf(offset.y, lower.y, upper.y) if lower.y <= upper.y else (lower.y+upper.y)*.5)

func apply_map_view() -> void:
	if not is_instance_valid(map_world) or not is_instance_valid(avatar_body):
		return
	map_world.scale = Vector2.ONE * map_zoom
	map_world.position = map_pan
	avatar_body.pivot_offset = avatar_body.size * .5
	avatar_body.scale = Vector2.ONE * .65
	if map_tools.size() == 3:
		map_tools[0].disabled = travelling or map_zoom <= minimum_map_zoom() + .001
		map_tools[1].disabled = travelling or map_zoom >= maxf(3.2, minimum_map_zoom()) - .001
		map_tools[2].disabled = travelling

func follow_avatar() -> void:
	map_zoom = maxf(map_zoom, 1.0)
	map_pan = mansion_scene.size*.5-avatar_center_in_map()*map_zoom
	apply_map_view()


func zoom_map_at(zoom: float, previous_anchor: Vector2, next_anchor: Vector2) -> void:
	if travelling or is_instance_valid(overlay):
		return
	var minimum := minimum_map_zoom()
	var next_zoom := clampf(zoom, minimum, maxf(3.2, minimum))
	map_pan = bound_map_pan(next_anchor - (previous_anchor - map_pan) * (next_zoom / map_zoom), next_zoom)
	map_zoom = next_zoom
	apply_map_view()

func change_map_zoom(amount: float) -> void:
	var center := mansion_scene.size * .5
	zoom_map_at(map_zoom + amount, center, center)

func restore_overview() -> void:
	if travelling or is_instance_valid(overlay):
		return
	map_zoom = minimum_map_zoom()
	map_pan = mansion_scene.size * .5 - MAP_ART.get_center() * map_zoom
	apply_map_view()

func shade_room(zone: int) -> void:
	var shade := Polygon2D.new()
	if zone == 1:
		shade.polygon = PackedVector2Array([Vector2(239,128),Vector2(314,63),Vector2(400,4),Vector2(475,-3),Vector2(565,41),Vector2(606,156),Vector2(646,211),Vector2(433,310),Vector2(336,339),Vector2(255,244)])
	else:
		shade.polygon = PackedVector2Array([Vector2(557,68),Vector2(622,16),Vector2(734,-10),Vector2(807,-8),Vector2(885,39),Vector2(899,127),Vector2(884,206),Vector2(773,246),Vector2(646,257),Vector2(600,186)])
	shade.color = Color("#19283343")
	shade.antialiased = true
	map_world.add_child(shade)

func add_prop_shadow(parent: Control, foot: Vector2, extent: Vector2) -> void:
	for shadow in range(3):
		var contact := Polygon2D.new()
		var outline := PackedVector2Array()
		var radius := extent.x * (0.32 - 0.06 * shadow)
		for edge in range(24):
			var angle := TAU * edge / 24.0
			outline.append(foot + Vector2(cos(angle) * radius, sin(angle) * radius * .28))
		contact.polygon = outline
		contact.color = Color(.17, .11, .08, .10)
		contact.antialiased = true
		parent.add_child(contact)

func place_new_item(prop: TextureRect, feet: Vector2) -> void:
	if rapid or DisplayServer.get_name() == "headless":
		return
	var final_position := prop.position
	prop.pivot_offset = Vector2(prop.size.x*.5,prop.size.y)
	prop.position.y -= 42.0
	prop.scale = Vector2(.76,.76)
	prop.modulate.a = .0
	var movement := prop.create_tween().set_parallel(true)
	movement.tween_property(prop,"position",final_position,.56).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	movement.tween_property(prop,"scale",Vector2.ONE,.54).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	movement.tween_property(prop,"modulate:a",1.0,.38)
	await movement.finished
	sparkles(map_world,feet,12,43)

func add_wear(parent: Control, zone: int) -> void:
	var center: Vector2 = ROOM_FEET[zone]
	for origin: Vector2 in [center + Vector2(-61, -32), center + Vector2(39, -26), center + Vector2(9, 20)]:
		var crack := Line2D.new()
		crack.width = 1.65
		crack.antialiased = true
		crack.default_color = Color("#66473376")
		crack.points = PackedVector2Array([origin, origin + Vector2(10, -5), origin + Vector2(19, -3), origin + Vector2(33, -10)])
		parent.add_child(crack)

func decorate_annex(room: int, placed_item: int) -> void:
	if not progress.fixed.has(room):
		var wear := Control.new()
		map_world.add_child(wear)
		wear_layers[room] = wear
		draw_cracks(wear)
	if not cleared(room):
		old_layers[room] = picture(map_world, Rect2(393, 183, 118, 100), "old-%d.webp" % ((room-3)%4))
	for slot in 5:
		var index: int = room_items(room)[slot]
		if not owns(index):
			continue
		var point: Vector2 = ANNEX_SPOTS[slot]
		var prop := picture(map_world, Rect2(point - Vector2(51, 91), Vector2(102, 91)), prop_texture(index))
		if int(progress.items[index]) == 1:
			apply_hue(prop, float(content.projects[index].hue))
		if index == placed_item:
			place_new_item(prop, point)

func room_directory(page: int = 0) -> void:
	if travelling:
		return
	var last := int((ROOMS.size() - 1) / 8)
	page = clampi(page, 0, last)
	var card := show_dialog("بخش‌های عمارت", "", "", Callable(), Callable(), 403, 556)
	for room in range(page * 8, mini((page + 1) * 8, ROOMS.size())):
		var slot := room % 8
		var marker := "  ·  ✓" if next_item(room) < 0 else ("  ·  ◇" if not room_unlocked(room) else "")
		var point := Vector2(20 + (1-slot%2)*260, 62 + (slot/2)*63)
		button(card, Rect2(point, Vector2(250, 51)), ROOMS[room]+marker, func():
			close_dialog(false)
			pick_room(room), room == current_room())
	var previous := button(card, Rect2(20, 330, 120, 44), "قبلی", func(): room_directory(page-1))
	previous.disabled = page == 0
	var next := button(card, Rect2(416, 330, 120, 44), "بعدی", func(): room_directory(page+1))
	next.disabled = page == last
	label(card, Rect2(190, 330, 176, 44), fa(page+1)+" / "+fa(last+1), 15)

func create_avatar(room: int) -> void:
	avatar = Control.new()
	avatar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place(avatar, map_world, Rect2(room_feet(room), Vector2(1,1)))
	var shade := panel(avatar, Rect2(-20, -5, 40, 10), Color("#241f1b66"), Color.TRANSPARENT, 8)
	shade.z_index = 1
	avatar_body = SainaAvatar.new()
	place(avatar_body, avatar, Rect2(-63, -107, 126, 126))
	avatar_body.z_index = 2
	avatar_body.face(avatar_yaw, true)

func path_between(origin: int, destination: int) -> Array[Vector2]:
	return Estate.route(origin,destination)


func place_walking_avatar(point: Vector2) -> void:
	avatar.position = point
	follow_avatar()

func walk_avatar(route: Array[Vector2]) -> void:
	map_touches.clear()
	map_mouse_down = false
	follow_avatar()
	for segment in route.size():
		var point := route[segment]
		if not is_instance_valid(avatar):
			return
		var delta := point-avatar.position
		if delta.length_squared()<1.0:
			continue
		var ground_distance := Vector2(delta.x,delta.y*1.63).length()
		var time := ground_distance/69.0
		avatar_body.travel(true,delta/time)
		var movement := avatar.create_tween()
		var stride := movement.tween_method(place_walking_avatar, avatar.position, point, time)
		if segment == 0 or segment == route.size()-1:
			stride.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		await movement.finished
	avatar_yaw = avatar_body.target_heading
	avatar_body.travel(false)

func quest_book() -> void:
	if travelling:
		return
	var room := current_room()
	var card := show_dialog("دفتر کارهای عمارت", "", "", Callable(), Callable(), 455)
	var renovation: Dictionary = content.renovations[room]
	var heading := "%s  ·  %s" % [ROOMS[room], "چیدن وسایل" if progress.fixed.has(room) else "آماده‌سازی فضا"]
	label(card, Rect2(17, 51, 338, 30), heading, 15, GOLD)
	var cleanup := button(card, Rect2(19, 128, 334, 39), "خروج وسایل کهنه"+("  ·  ✓" if cleared(room) else " · ۳۰ سکه"), func(): cleanup_room(room), not cleared(room))
	cleanup.disabled = not progress.fixed.has(room) or cleared(room)
	var repair := button(card, Rect2(19, 84, 334, 39), str(renovation.name)+("  ·  ✓" if progress.fixed.has(room) else " · ۶۰ سکه"), func(): repair_room(room), not progress.fixed.has(room))
	repair.disabled = progress.fixed.has(room)
	for row: int in room_items(room).size():
		var index: int = room_items(room)[row]
		var item: Dictionary = content.projects[index]
		var state := "✓" if owns(index) else fa(int(item.cost))+" سکه"
		var item_button := button(card, Rect2(19, 172+row*44, 334, 38), str(item.name)+"  ·  "+state, func(): shop_item(index))
		item_button.disabled = not owns(index) and (not progress.fixed.has(room) or not cleared(room) or next_item(room)!=index)
	button(card, Rect2(100, 400, 172, 39), "داستان ساینا", func(): story_page(0))

func arrive(node: Control) -> void:
	if rapid or DisplayServer.get_name() == "headless":
		return
	node.modulate.a = .0
	var original := node.position
	node.position.y += 14
	var tween := node.create_tween().set_parallel(true)
	tween.tween_property(node, "position", original, .32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(node, "modulate:a", 1.0, .28)

func pick_room(room: int) -> void:
	if travelling or room == current_room():
		return
	if not room_unlocked(room):
		show_dialog(ROOMS[room]+" قفل است","مرحلهٔ "+fa(ROOM_UNLOCK[room])+" و چیدمان بخش قبلی را تمام کن.","فهمیدم",close_dialog)
		return
	var origin := current_room()
	if not rapid:
		travelling = true
		await walk_avatar(path_between(origin,room))
		travelling = false
	progress.room = room
	save_progress()
	go_home()
	if not progress.visited.has(room):
		var estate = map_world.get_child(0)
		estate.set_room_light(.20,room)
		if not rapid:
			travelling = true
			var light := estate.create_tween()
			light.tween_method(func(v): estate.set_room_light(v,room),.20,0.0,.9)
			var debris: Control = old_layers.get(room)
			if is_instance_valid(debris):
				for prop in debris.get_children():
					light.parallel().tween_property(prop,"modulate",Color.WHITE,.9)
			await light.finished
			travelling = false
		else:
			estate.set_room_light(0.0,room)
		begin_intro()


func begin_intro() -> void:
	progress.visited[current_room()] = true
	save_progress()
	story_page(0)

func story_task() -> void:
	if travelling:
		return
	var room := current_room()
	if not progress.fixed.has(room):
		repair_room(room)
	elif not cleared(room):
		cleanup_room(room)
	else:
		var index := next_item(room)
		if index >= 0:
			shop_item(index)
		else:
			story_page(0)


func show_dialog(title: String, body: String, action_text: String = "", action: Callable = Callable(), on_close: Callable = Callable(),
	height: float = 265.0, width: float = 372.0, closable: bool = true) -> Panel:
	close_dialog(false)
	map_touches.clear()
	map_mouse_down = false
	if is_instance_valid(avatar):
		avatar.hide()
	after_close = on_close
	overlay = Control.new()
	overlay.z_index = 10
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	place(overlay, self, Rect2(0, 0, WIDTH, HEIGHT))
	overlay_shade = flat(overlay, Rect2(0, 0, WIDTH, HEIGHT), Color("#142b25b5"))
	layout_screen()
	var bounds := Rect2((WIDTH-width)*.5, (HEIGHT-height)*.5, width, height)
	panel(overlay, Rect2(bounds.position + Vector2(0, 6), bounds.size), Color("#081d19a0"), Color.TRANSPARENT, 15)
	var card := panel(overlay, bounds, Color("#fff3dc"), Color("#ba9657"), 17)
	card.set_meta("paper_menu", true)
	var ribbon := panel(card, Rect2(53, 8, width-70, 43), Color("#17443c"), Color("#bfa16c"), 10)
	label(ribbon, Rect2(7, 0, width-84, 42), title, 19, CREAM)
	if closable:
		button(card, Rect2(11, 13, 34, 34), "×", close_dialog)
	if not body.is_empty():
		wrap_label(card, Rect2(24, 66, 324, 76), body, 16)
	if not action_text.is_empty():
		var act := button(card, Rect2(22, height - 61, 328, 43), action_text, func():
			close_dialog(false)
			if action.is_valid():
				action.call(), true)
		act.grab_focus()
	view.process_mode = Node.PROCESS_MODE_DISABLED
	if not rapid and DisplayServer.get_name() != "headless":
		card.modulate.a = .0
		card.pivot_offset = card.size * .5
		card.scale = Vector2.ONE * .965
		var entrance := card.create_tween().set_parallel(true)
		entrance.tween_property(card, "modulate:a", 1.0, .16)
		entrance.tween_property(card, "scale", Vector2.ONE, .21).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	return card

func close_dialog(run_callback: bool = true) -> void:
	if not is_instance_valid(overlay):
		return
	var callback := after_close
	after_close = Callable()
	overlay.hide()
	overlay.queue_free()
	overlay = null
	overlay_shade = null
	if is_instance_valid(avatar):
		avatar.show()
	if is_instance_valid(view):
		view.process_mode = Node.PROCESS_MODE_INHERIT
	if run_callback and callback.is_valid():
		callback.call()

func story_page(page: int) -> void:
	if travelling:
		return
	if screen != "home":
		go_home()
	var chapter: Dictionary = content.chapters[current_room()]
	var last: bool = page == chapter.lines.size() - 1
	var speakers: Array = chapter.get("speakers", [])
	var speaker: String = speakers[page] if page < speakers.size() else "ساینا"
	show_scene_line(str(chapter.title), str(chapter.lines[page]), "بازگشت به عمارت" if last else "ادامهٔ داستان",
		func(): close_dialog() if last else story_page(page+1), speaker)

func show_scene_line(heading: String, body: String, action_text: String, action: Callable, speaker: String = "ساینا") -> void:
	close_dialog(false)
	map_touches.clear()
	map_mouse_down = false
	overlay = Control.new()
	overlay.z_index = 10
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	place(overlay, self, Rect2(0, 0, WIDTH, HEIGHT))
	layout_screen()
	view.process_mode = Node.PROCESS_MODE_DISABLED
	if speaker == "ساینا":
		picture(overlay, Rect2(682, 142, 186, 239), "saina.webp")
	var dialogue := panel(overlay, Rect2(30, 353, 840, 135), Color("#fff3dc"), Color("#ba9657"), 17)
	var title := label(dialogue, Rect2(50, 8, 737, 28), speaker + "  ·  " + heading, 17, Color("#775017"))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var line := wrap_label(dialogue, Rect2(50, 32, 737, 49), body, 17, Color("#20382f"))
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	button(dialogue, Rect2(14, 86, 109, 35), "رد کردن", close_dialog)
	button(dialogue, Rect2(650, 83, 171, 41), action_text, action, true)

func stage_brief(index: int, starter: int = 0) -> void:
	if travelling or index != int(progress.level) or index < 0:
		return
	var level: Dictionary = level_data(index)
	var card := show_dialog("مرحلهٔ "+fa(index+1)+"  ·  "+str(level.title), "", "شروع مرحله",
		func(): enter_stage(index, starter), Callable(), 333)
	label(card, Rect2(18, 54, 336, 30), "هدف‌ها  ·  "+difficulty_name(index), 16, GOLD)
	var objectives: Array[Dictionary] = []
	for key: String in level.goals:
		objectives.append({"art": candy_texture(int(key), index), "count": int(level.goals[key]), "title": NAMES[candy_style(int(key), index)]})
	if not level.get("bricks",[]).is_empty():
		objectives.append({"art": "palace-piece-8.webp", "count": level.bricks.size(), "title": "بلوک کاخ"})
	if not level.get("ice",[]).is_empty():
		objectives.append({"art": "", "count": level.ice.size(), "title": "یخ"})
	var challenge: Dictionary = level.get("obstacle", {})
	var obstacle_kind: String = challenge.get("kind", "")
	if not obstacle_kind.is_empty():
		objectives.append({"art": Obstacles.art(obstacle_kind), "count":challenge.cells.size(), "title":Obstacles.NAMES[obstacle_kind]})
		wrap_label(card, Rect2(18,245,336,27), Obstacles.HELP[obstacle_kind], 12, INK)
	for i in objectives.size():
		var objective := objectives[i]
		var x := 186.0 + (i - (objectives.size()-1)*.5)*61.0
		var token := panel(card, Rect2(x-28, 86, 56, 58), Color("#f4dfc6"), Color("#e8b88b"), 12)
		token.mouse_filter = Control.MOUSE_FILTER_PASS
		token.tooltip_text = objective.title
		if objective.art.is_empty():
			label(token, Rect2(6, 1, 44, 34), "❄", 25, Color("#167b9c"))
		else:
			picture(token, Rect2(11, 3, 34, 34), objective.art)
		label(token, Rect2(3, 35, 50, 20), fa(objective.count), 16, Color("#64303b"))
	var available := int(progress.level) >= 3
	label(card, Rect2(18, 152, 336, 26), "قدرتی آغاز مرحله" if available else "قدرتی آغاز مرحله پس از مرحلهٔ ۳ باز می‌شود", 14)
	var power_files := ["fan.webp","bomb.webp","kite.webp"]
	var kinds := [1,3,4]
	for i in 3:
		var kind: int = kinds[i]
		var x := 76+i*75
		var option := button(card, Rect2(x, 184, 69, 61), "", func(): stage_brief(index,0 if starter==kind else kind),starter==kind)
		option.disabled = not available
		picture(card, Rect2(x+10,190,49,47),power_files[i]).modulate.a = 1 if available else .53

func help() -> void:
	if busy or travelling:
		return
	show_dialog("چطور بازی کنم؟", "سه مهرهٔ هم‌شکل را جور کن. چهار مهره در یک خط پنکه، پنج مهره بمب رنگی، تقاطع بمب، و چهار مهره در یک مربع کایت می‌دهد. با سکهٔ برد، عمارت را تعمیر کن و وسیله بخر.", "فهمیدم", close_dialog, Callable(), 265)

func shop() -> void:
	if travelling:
		return
	var room := current_room()
	var card := show_dialog("فروشگاه " + ROOMS[room], "", "", Callable(), Callable(), 453)
	label(card, Rect2(10, 56, 352, 32), "◈  " + fa(int(progress.coins)) + " سکه", 18, GOLD)
	var renovation: Dictionary = content.renovations[room]
	var repair_text: String = renovation.name + "  ·  " + ("انجام شد" if progress.fixed.has(room) else fa(60) + " سکه")
	var task := func(): story_task()
	button(card, Rect2(15, 95, 342, 49), repair_text if not progress.fixed.has(room) else ("جمع‌آوری وسایل · ۳۰ سکه" if not cleared(room) else "چیدمان وسایل"), task, true)
	for i: int in room_items(room).size():
		var index: int = room_items(room)[i]
		var project: Dictionary = content.projects[index]
		var row := 151 + i * 58
		var item_button := button(card, Rect2(15, row, 342, 52), "", func(): shop_item(index))
		item_button.disabled = not owns(index) and (not progress.fixed.has(room) or not cleared(room) or next_item(room)!=index)
		picture(card, Rect2(21, row + 2, 68, 47), prop_texture(index))
		var name := label(card, Rect2(99, row + 3, 241, 24), project.name, 16)
		name.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		var price_state := "در عمارت" if owns(index) else ("بعد از تعمیر" if not progress.fixed.has(room) else fa(int(project.cost))+" سکه")
		var price := label(card, Rect2(99, row + 27, 241, 19), price_state, 12, GOLD)
		price.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

func cleanup_room(room: int) -> void:
	if travelling or room != current_room():
		return
	if not progress.fixed.has(room):
		repair_room(room)
		return
	if cleared(room):
		story_task()
		return
	var price := 30
	var affordable := int(progress.coins) >= price
	show_scene_line("خروج وسایل کهنه","هزینهٔ جمع‌آوری "+fa(price)+" سکه است.","پرداخت و جمع‌آوری" if affordable else "بازی برای کسب سکه",func():
		if affordable:
			await perform_room_work(room,false)
		else:
			stage_brief(next_level()))


func repair_room(room: int) -> void:
	if travelling or room != current_room():
		return
	var project: Dictionary = content.renovations[room]
	if progress.fixed.has(room):
		show_dialog(project.name, project.line, "فروشگاه", shop)
		return
	var price := 60
	var affordable := int(progress.coins) >= price
	var body := str(project.discover) + (" مصالح " +fa(price)+" سکه می‌شود." if affordable else " برای مصالح "+fa(price-int(progress.coins))+" سکهٔ دیگر لازم دارم.")
	show_scene_line(project.name, body, "شروع تعمیر" if affordable else "بازی برای کسب سکه", func():
		if affordable:
			await perform_room_work(room,true)
		else:
			stage_brief(next_level()))

func perform_room_work(room: int, repair: bool) -> void:
	if travelling or room != current_room():
		return
	var price := 60 if repair else 30
	if int(progress.coins) < price:
		return
	if repair and progress.fixed.has(room):
		return
	if not repair and (not progress.fixed.has(room) or cleared(room)):
		return
	progress.coins -= price
	if repair:
		progress.fixed[room] = true
	else:
		progress.cleared[room] = true
	save_progress()
	close_dialog(false)
	travelling = true
	play_audio("work")
	var layer: Control = wear_layers.get(room) if repair else old_layers.get(room)
	if not rapid and DisplayServer.get_name() != "headless" and is_instance_valid(layer):
		if repair:
			sparkles(map_world,room_feet(room),20,65)
			var motion := layer.create_tween()
			motion.tween_property(layer,"modulate:a",0.0,.8)
			await motion.finished
		else:
			for prop in layer.get_children():
				var motion := prop.create_tween().set_parallel(true)
				motion.tween_property(prop,"position",prop.position+Vector2(-65,35),.55)
				motion.tween_property(prop,"modulate:a",0.0,.55)
				await motion.finished
	go_home()
	travelling = false
	show_scene_line("تعمیر انجام شد" if repair else "اتاق خالی شد","حالا وسایل کهنه را بیرون می‌بریم." if repair else "وقت چیدن وسایل تازه است.","ادامهٔ داستان",story_task)


func shop_item(index: int, style: int = -1, with_story: bool = true) -> void:
	var project: Dictionary = content.projects[index]
	var room := item_room(index)
	var bought := owns(index)
	if travelling or room != current_room():
		return
	if not bought and (not progress.fixed.has(room) or not cleared(room)):
		story_task()
		return
	if not bought and index!=next_item(room):
		story_task()
		return
	if not bought and with_story:
		show_scene_line(project.name,project.discover,"انتخاب وسیله",func(): shop_item(index,-1,false))
		return
	if style < 0:
		style = int(progress.items.get(index, 0))
	var choice := style
	var price := int(project.cost)
	var affordable := int(progress.coins) >= price
	var title: String = project.name
	var action := "ذخیرهٔ رنگ" if bought else ("خرید با " + fa(price) + " سکه" if affordable else "بازی برای کسب سکه")
	var card := show_dialog(title, "", action, func():
		if not bought and not affordable:
			stage_brief(next_level())
			return
		if not bought:
			progress.coins -= price
		progress.items[index] = choice
		if not bought:
			play_audio("work")
		save_progress()
		go_home(index)
		if bought:
			return
		if not rapid and DisplayServer.get_name() != "headless":
			travelling = true
			await get_tree().create_timer(.58).timeout
			travelling = false
		placement_story(room,project.line), shop, 345)
	label(card, Rect2(12, 54, 348, 28), "رنگ وسیله را انتخاب کن" if affordable or bought else fa(price - int(progress.coins)) + " سکهٔ دیگر لازم داری.", 16, GOLD)
	for i in 2:
		var x := 22 + i * 170
		button(card, Rect2(x, 100, 158, 158), "", func(): shop_item(index, i, false), i == choice)
		var preview := picture(card, Rect2(x + 14, 102, 130, 128), prop_texture(index))
		if i == 1:
			apply_hue(preview, float(project.hue))
		label(card, Rect2(x, 226, 158, 30), project.styles[i], 15, INK if i == choice else CREAM)

func placement_story(room: int, line: String) -> void:
	if next_item(room)>=0:
		show_scene_line("چیدمان "+ROOMS[room],line,"ادامهٔ داستان",story_task)
	elif room+1<ROOMS.size() and room_unlocked(room+1):
		show_scene_line(ROOMS[room]+" آماده شد",line,"رفتن به "+ROOMS[room+1],func():
			close_dialog()
			pick_room(room+1))
	elif room+1<ROOMS.size():
		var unlock: int = ROOM_UNLOCK[room+1]
		show_scene_line(ROOMS[room]+" آماده شد",line+" برای بازکردن "+ROOMS[room+1]+" باید به پایان مرحلهٔ "+fa(unlock)+" برسم.","رفتن به جورچین",func(): stage_brief(next_level()))
	else:
		show_scene_line("عمارت آماده شد",line,"دیدن عمارت",close_dialog)

func difficulty_name(index: int) -> String:
	return {"normal":"معمولی", "hard":"سخت", "expert":"فوق‌سخت"}.get(level_data(index).get("difficulty", "normal"), "معمولی")

func enter_stage(index: int, starter: int = 0, resume: bool = true) -> void:
	if loading or (not test_mode and (index != int(progress.level) or index < 0)):
		return
	sync_rewards()
	if not test_mode and int(progress.events.lives) <= 0 and not (resume and checkpoint.get("level", -1) == index):
		show_dialog("جان‌ها تمام شد", "زمان تا جان بعدی " + fa(minutes_to_life()) + " دقیقه", "بازگشت به عمارت", go_home)
		return
	if rapid:
		start_level(index, starter, resume)
		return
	loading = true
	var card := show_dialog("مرحلهٔ " + fa(index+1), "", "", Callable(), Callable(), 214, 372, false)
	picture(card, Rect2(30, 58, 312, 105), room_texture(stage_chapter(index)), true)
	label(card, Rect2(25, 167, 322, 31), "آماده‌سازی جورچین", 15)
	var dots: Array[Label] = []
	for n in 3:
		dots.append(label(card, Rect2(139+n*32, 132, 28, 29), "◆", 19, CREAM))
		dots[n].modulate.a = .3
	var pulse := card.create_tween()
	for dot in dots:
		pulse.tween_property(dot, "modulate:a", 1.0, .105)
	await pulse.finished
	loading = false
	start_level(index, starter, resume)

func start_level(index: int, starter: int = 0, resume: bool = true) -> void:
	var level: Dictionary = level_data(index)
	screen = "board"
	active_level = index
	goals = level.goals.duplicate()
	for key in goals:
		goals[key] = int(goals[key])
	moves = int(level.moves)
	score = 0
	hammer = 1
	tools_left = {"row":1, "column":1, "swap":1}
	extra_used = false
	extra_purchases = 0
	extra_price = EXTRA_COST
	life_charged = false
	tool_mode = ""
	idle_time = 0.0
	if resume and restore_checkpoint(index, level):
		pass
	else:
		# A failed restore may have touched the board; regenerate cleanly.
		board.create(level)
		if starter:
			for cell: int in [24,23,25,17,31,16,18,22,26]:
				if board.cells[cell]>=0:
					board.specials[cell] = starter
					break
		checkpoint.clear()
	hammer_active = false
	selected = -1
	hints.clear()
	busy = false
	done = false
	down_cell = -1
	new_view()
	target_signature.clear()
	save_checkpoint()

	panel(view, Rect2(42, 18, 194, 55), Color("#551f3b"), Color("#ffcf72"), 11)
	wordmark(view, Vector2(53, 24))
	back_button = palace_control(view, Rect2(65, 439, 48, 48), "", "back", confirm_leave_stage, true)
	back_button.tooltip_text = "بازگشت به عمارت"
	var guide := palace_control(view, Rect2(786, 439, 48, 48), "", "help", help, true)
	guide.tooltip_text = "راهنمای بازی"
	var badge := panel(view, Rect2(724, 22, 111, 46), Color("#551f3b"), Color("#ffcf72"), 11)
	var best_stars := clampi(int(progress.stars.get(index, 1 if progress.scores.has(index) else 0)), 0, 3)
	label(badge, Rect2(4, 0, 103, 44), "★".repeat(best_stars)+"☆".repeat(3-best_stars), 22, GOLD)
	var objectives := ornamented_rail(view, Rect2(73, 100, 146, 326))
	var stage := panel(objectives, Rect2(12, 12, 122, 34), Color("#e6bc76"), Color("#ffe4aa"), 8)
	label(stage, Rect2(0, 0, 122, 34), "مرحلهٔ " + fa(index + 1), 16, Color("#462a19"))
	var countdown := panel(objectives, Rect2(12, 54, 122, 81), Color("#0a2528"), Color("#678674"), 12)
	moves_label = label(countdown, Rect2(0, 1, 122, 52), "", 38, GOLD)
	label(countdown, Rect2(0, 52, 122, 23), "حرکت باقی‌مانده", 12, CREAM)
	label(objectives, Rect2(12, 145, 122, 26), "هدف‌ها", 14, GOLD)
	target_strip = GridContainer.new()
	target_strip.columns = 2
	target_strip.add_theme_constant_override("h_separation", 6)
	target_strip.add_theme_constant_override("v_separation", 6)
	target_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place(target_strip, objectives, Rect2(12, 177, 122, 108))
	var score_chip := panel(objectives, Rect2(12, 285, 122, 29), Color("#0a2528"), Color("#678674"), 8)
	score_label = label(score_chip, Rect2(0, 0, 122, 29), "", 12, GOLD)
	if board.blocked.is_empty():
		panel(view, Rect2(GRID_X - 10, GRID_Y - 10, GRID_SIZE + 16, GRID_SIZE + 18), Color("#713720"), Color("#723c21"), 16)
		panel(view, Rect2(GRID_X - 8, GRID_Y - 8, GRID_SIZE + 12, GRID_SIZE + 12), Color("#e09616"), Color("#ffec84"), 15)
		panel(view, Rect2(GRID_X - 4, GRID_Y - 4, GRID_SIZE + 4, GRID_SIZE + 4), Color("#9a4f25"), Color("#ffe5a0"), 10)
	tiles.clear()
	gems.clear()
	frosts.clear()
	obstacle_marks.clear()
	obstacle_hp.clear()
	direction_marks.clear()
	for i in Board.COUNT:
		var x: float = GRID_X + (i % Board.SIDE) * STEP
		var y: float = GRID_Y + (i / Board.SIDE) * STEP
		if not board.blocked.is_empty() and not board.blocked.has(i):
			panel(view, Rect2(x-2, y-2, STEP, STEP), Color("#f5b534"), Color("#ffeb98"), 9)
		var tile := button(view, Rect2(x, y, TILE_SIZE, TILE_SIZE), "", func(): choose(i))
		tile.visible = not board.blocked.has(i)
		tiles.append(tile)
		var gem := picture(tile, Rect2(2, 2, TILE_SIZE - 4, TILE_SIZE - 4), "")
		gem.pivot_offset = Vector2.ONE * (TILE_SIZE - 4) * .5
		gems.append(gem)
		var frost := panel(tile, Rect2(1, 1, TILE_SIZE - 2, TILE_SIZE - 2), Color("#9fe4ff3c"), Color("#b1ecff"), 8)
		frosts.append(frost)
		obstacle_marks.append(picture(tile, Rect2(3, 3, 22, 22), ""))
		obstacle_hp.append(label(tile, Rect2(34, 1, 17, 18), "", 11, GOLD))
		obstacle_hp.back().add_theme_color_override("font_outline_color", Color("#20342b"))
		obstacle_hp.back().add_theme_constant_override("outline_size", 4)
		direction_marks.append(label(tile, Rect2(29, 28, 16, 16), "", 13, Color("#263b43")))
	sugar_layer = Control.new()
	sugar_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place(sugar_layer, view, Rect2(0, 0, WIDTH, HEIGHT))
	var tools := ornamented_rail(view, Rect2(694, 100, 146, 326))
	var tools_title := panel(tools, Rect2(12, 12, 122, 34), Color("#e6bc76"), Color("#ffe4aa"), 8)
	label(tools_title, Rect2(0, 0, 122, 34), "ابزارها", 16, Color("#462a19"))
	hammer_button = rail_button(tools, Rect2(12, 57, 122, 48), "چکش ۱", toggle_hammer, "palace-ui-hammer.png")
	hint_button = rail_button(tools, Rect2(12, 115, 122, 48), "سرنخ", show_hint, "palace-ui-hand.png")
	tool_button = rail_button(tools, Rect2(12, 173, 122, 48), "ابزار بیشتر", show_tools, "palace-ui-chest.png")
	tool_button.tooltip_text = "ابزارهای کمکی و راهنما"
	var tip := panel(tools, Rect2(12, 235, 122, 78), Color("#0a2528"), Color("#678674"), 9)
	notice = wrap_label(tip, Rect2(8, 4, 106, 70), "", 11, CREAM)
	render_board()
	message("کنار بلوک‌های کاخ مهره‌ها را جور کن تا بشکنند." if board.bricks.size() else "برای جورکردن، یک مهره را به کنار بکش.")
	if moves == 0:
		done = true
		render_board()
		show_out_of_moves()
		return
	var challenge_kind: String = level.get("obstacle", {}).get("kind", "")
	if not challenge_kind.is_empty():
		message(Obstacles.HELP[challenge_kind])
	if index == 0 and int(progress.level) == 0:
		show_hint()
		message("دو مهرهٔ روشن را جابه‌جا کن تا مهره‌های هم‌شکل جور شوند.")

func sync_rewards() -> void:
	Rewards.synchronize(progress.events, int(Time.get_unix_time_from_system()), Time.get_date_string_from_system())

func minutes_to_life() -> int:
	var elapsed := int(Time.get_unix_time_from_system()) - int(progress.events.life_clock)
	return ceili(maxi(0, Rewards.REFILL_SECONDS - elapsed)/60.0)

func reward_menu() -> void:
	sync_rewards()
	save_progress()
	var state: Dictionary = progress.events
	var card := show_dialog("جوایز و دستاوردها", "", "", Callable(), Callable(), 440)
	label(card, Rect2(20, 54, 332, 33), "جان "+fa(state.lives)+" از ۵  ·  سکه "+fa(progress.coins), 15)
	if state.lives < Rewards.MAX_LIVES:
		label(card, Rect2(20, 85, 332, 26), "جان بعدی تا "+fa(minutes_to_life())+" دقیقه", 13)
	var daily := button(card, Rect2(24, 117, 324, 44), "هدیهٔ امروز · ۵۰ سکه", func(): claim_reward("daily"))
	daily.disabled = state.daily
	var mission := button(card, Rect2(24, 170, 324, 44), "مأموریت · سه برد ("+fa(mini(state.wins,3))+" از ۳)", func(): claim_reward("mission"))
	mission.disabled = state.mission or state.wins < Rewards.DAILY_WINS
	var chest := button(card, Rect2(24, 223, 324, 44), "صندوق · ۱۲۰ سکه و یک ابزار", func(): claim_reward("chest"), true)
	chest.disabled = not state.daily or not state.mission or state.chest
	var stock := button(card, Rect2(24, 276, 324, 44), "خرید بستهٔ ابزار · ۷۵ سکه", buy_tool_pack)
	stock.disabled = int(progress.coins) < Rewards.TOOL_PRICE
	label(card, Rect2(24, 324, 324, 30), "بستهٔ ابزار در انبار "+fa(int(state.get("stock",0))), 14)
	var achievements: Array[String] = []
	if int(progress.level) >= 1:
		achievements.append("اولین پیروزی")
	if int(progress.level) >= 50:
		achievements.append("پنجاه مرحله")
	if next_item(9) < 0:
		achievements.append("بازگشایی باغ")
	wrap_label(card, Rect2(24, 360, 324, 56), "همهٔ افتخارات هنوز باز نشده‌اند" if achievements.is_empty() else "  ·  ".join(achievements), 14)

func claim_reward(kind: String) -> void:
	sync_rewards()
	progress.coins += Rewards.claim(progress.events, kind)
	save_progress()
	update_wallet()
	reward_menu()

func buy_tool_pack() -> void:
	if int(progress.coins) < Rewards.TOOL_PRICE:
		return
	progress.coins -= Rewards.TOOL_PRICE
	progress.events.stock = int(progress.events.get("stock",0)) + 1
	save_progress()
	update_wallet()
	reward_menu()

func use_tool_pack() -> void:
	var stock := int(progress.events.get("stock",0))
	if screen != "board" or busy or done or stock <= 0:
		return
	progress.events.stock = stock - 1
	for key in tools_left:
		tools_left[key] += 1
	save_checkpoint()
	show_tools()

func play_audio(kind: String) -> void:
	if is_instance_valid(audio):
		audio.cue(kind, progress.options)

func audio_menu() -> void:
	var card := show_dialog("تنظیمات صدا", "", "", Callable(), Callable(), 276)
	for i in 3:
		var key: String = ["music", "sound", "haptic"][i]
		var caption: String = ["موسیقی", "افکت صوتی", "لرزش گوشی"][i]
		var enabled: bool = progress.options.get(key, true)
		button(card, Rect2(28, 64+i*59, 316, 48), caption+"  ·  "+("روشن" if enabled else "خاموش"), func():
			progress.options[key] = not enabled
			if is_instance_valid(audio):
				audio.settings(progress.options)
			save_progress()
			audio_menu(), enabled)

func show_tools() -> void:
	if busy or done:
		return
	var card := show_dialog("ابزارهای کمکی", "", "راهنمای قدرتی‌ها", show_power_guide, Callable(), 405)
	for i in 3:
		var key: String = ["row","column","swap"][i]
		var title: String = ["حذف یک سطر","حذف یک ستون","جابه‌جایی آزاد"][i]
		var option := button(card, Rect2(35,65+i*58,302,47), title+"  ·  "+fa(tools_left[key]), func(): select_tool(key))
		option.disabled = tools_left[key] <= 0
	var pack := button(card, Rect2(35, 241, 302, 47), "استفاده از بستهٔ ابزار", use_tool_pack)
	pack.disabled = int(progress.events.get("stock",0)) <= 0

func select_tool(key: String) -> void:
	close_dialog(false)
	if tools_left.get(key, 0) <= 0:
		return
	tool_mode = key
	hammer_active = false
	selected = -1
	hints.clear()
	idle_time = 0
	render_board()
	message("دو مهره را انتخاب کن." if key == "swap" else "خانه‌ای از سطر یا ستون مورد نظر را انتخاب کن.")

func show_power_guide() -> void:
	if busy:
		return
	var card := show_dialog("صندوق قدرتی‌ها", "", "فهمیدم", close_dialog, Callable(), 284)
	var files := ["fan.webp", "bomb.webp", "kite.webp", "color-bomb.svg"]
	var captions := ["چهار در خط", "تقاطع", "چهار مربع", "پنج در خط"]
	for i in files.size():
		var x := 14 + i * 87
		picture(card, Rect2(x + 13, 69, 61, 58), files[i])
		label(card, Rect2(x, 132, 87, 52), captions[i], 12)

func render_board() -> void:
	moves_label.text = fa(moves)
	score_label.text = "امتیاز " + fa(score)
	var challenge_kind: String = level_data(active_level).get("obstacle", {}).get("kind", "")
	var remaining: int = board.obstacle_count(challenge_kind) if not challenge_kind.is_empty() else 0
	var old_bricks: int = board.bricks.size()
	for index in board.obstacles:
		if board.bricks.has(index):
			old_bricks -= 1
	var signature: Array = [goals.duplicate(), board.ice_left(), old_bricks, remaining]
	if signature != target_signature:
		target_signature = signature
		for node in target_strip.get_children():
			target_strip.remove_child(node)
			node.queue_free()
		for key: String in goals:
			add_target(candy_texture(int(key)), int(goals[key]))
		if not level_data(active_level).get("ice", []).is_empty():
			add_target("", board.ice_left())
		if not level_data(active_level).get("bricks", []).is_empty():
			add_target("palace-piece-8.webp", old_bricks)
		if not challenge_kind.is_empty():
			add_target(Obstacles.art(challenge_kind), remaining)
	for i in Board.COUNT:
		if board.blocked.has(i):
			continue
		var kind: int = board.specials[i]
		var brick: bool = board.bricks.has(i)
		var tray: bool = board.trays.has(i)
		var obstacle: Dictionary = board.obstacles.get(i, {})
		var obstacle_kind: String = obstacle.get("kind", "tray" if tray else "")
		var selected_now := i == selected or hints.has(i)
		var tint := Color("#fff2a1") if selected_now else (Color("#ffe2b7") if i % 2 == 0 else Color("#efbd87"))
		var style_key := str(tint)
		if not tile_styles.has(style_key):
			tile_styles[style_key] = [box(tint, Color("#edce7f") if selected_now else Color("#ecdfeb"), 8), box(tint.lightened(.12), GOLD, 8), box(tint, GOLD, 8)]
		var styles: Array = tile_styles[style_key]
		if tiles[i].get_theme_stylebox("normal") != styles[0]:
			tiles[i].add_theme_stylebox_override("normal", styles[0])
			tiles[i].add_theme_stylebox_override("hover", styles[1])
			tiles[i].add_theme_stylebox_override("pressed", styles[2])
		tiles[i].tooltip_text = Obstacles.NAMES[obstacle_kind] if not obstacle_kind.is_empty() else ("بلوک کاخ" if brick else (POWER_NAMES[kind] if kind else NAMES[candy_style(board.cells[i], active_level)]))
		var file := Obstacles.art(obstacle_kind) if tray or (brick and not obstacle_kind.is_empty()) else ("palace-piece-8.webp" if brick else (candy_texture(board.cells[i]) if kind == 0 else ("fan.webp" if kind <= 2 else ("bomb.webp" if kind == 3 else ("kite.webp" if kind == 4 else "color-bomb.svg")))))
		gems[i].texture = texture_asset(file)
		style_piece(gems[i], file)
		var mark_visible := not obstacle_kind.is_empty() and not brick and not tray
		obstacle_marks[i].visible = mark_visible
		if mark_visible:
			obstacle_marks[i].texture = texture_asset(Obstacles.art(obstacle_kind))
		obstacle_hp[i].text = fa(int(obstacle.get("hp", 0))) if int(obstacle.get("hp", 0)) > 1 else ""
		gems[i].position = Vector2(2, 2)
		gems[i].scale = Vector2.ONE
		gems[i].rotation = 0.0
		gems[i].modulate = Color.WHITE
		frosts[i].visible = board.frost[i] > 0
		frosts[i].modulate.a = .9 if board.frost[i] > 1 else .61
		direction_marks[i].text = "↔" if kind == 1 else ("↕" if kind == 2 else "")
	back_button.disabled = busy
	hint_button.disabled = busy or done
	hammer_button.disabled = busy or done or hammer == 0
	tool_button.disabled = busy or done
	hammer_button.text = "انتخاب مهره" if hammer_active else "چکش " + fa(hammer)

func add_target(file: String, left: int) -> void:
	var target := Control.new()
	target.custom_minimum_size = Vector2(58, 28)
	target.mouse_filter = Control.MOUSE_FILTER_IGNORE
	target_strip.add_child(target)
	panel(target, Rect2(0, 0, 58, 28), Color("#193f38"), Color("#668273"), 7)
	if file.is_empty():
		label(target, Rect2(0, 0, 26, 29), "❄", 20, Color("#b1ecff"))
	else:
		picture(target, Rect2(3, 1, 26, 26), file)
	label(target, Rect2(30, 0, 25, 28), "✓" if left == 0 else fa(left), 16, GOLD)

func message(text: String) -> void:
	if is_instance_valid(notice):
		notice.text = text

func show_hint() -> void:
	idle_time = 0
	tool_mode = ""
	selected = -1
	hammer_active = false
	hints = board.hint()
	render_board()
	for index: int in hints:
		var tween := gems[index].create_tween().set_loops(2)
		tween.tween_property(gems[index], "scale", Vector2(1.13, 1.13), .15)
		tween.tween_property(gems[index], "scale", Vector2.ONE, .15)
	message("این دو مهره را جابه‌جا کن.")

func toggle_hammer() -> void:
	idle_time = 0
	tool_mode = ""
	hammer_active = not hammer_active
	selected = -1
	hints.clear()
	render_board()
	message("روی مهره‌ای بزن تا چکش آن را بردارد." if hammer_active else "چکش کنار گذاشته شد.")

func choose(index: int) -> void:
	if busy or done or index < 0 or index >= Board.COUNT or (board.cells[index] < 0 and not ((hammer_active or tool_mode in ["row","column"]) and board.bricks.has(index))):
		return
	idle_time = 0
	if hammer_active and board.obstacles.get(index, {}).get("kind", "") == "lock":
		message(Obstacles.HELP.lock)
		return
	if tool_mode in ["row", "column"] and tools_left[tool_mode] > 0:
		var forced: Array = []
		for i in Board.COUNT:
			if not board.blocked.has(i) and ((tool_mode == "row" and i/Board.SIDE == index/Board.SIDE) or (tool_mode == "column" and i%Board.SIDE == index%Board.SIDE)):
				forced.append(i)
		tools_left[tool_mode] -= 1
		tool_mode = ""
		busy = true
		await resolve(board.plan(forced, [], goals))
	elif tool_mode == "swap":
		if selected >= 0 and selected != index:
			await exchange(selected, index)
		else:
			selected = index
			render_board()
	elif hammer_active and hammer > 0:
		hammer -= 1
		hammer_active = false
		hints.clear()
		busy = true
		await resolve(board.plan([index], [], goals))
	elif selected >= 0 and Board.adjacent(selected, index):
		await exchange(selected, index)
	else:
		selected = -1 if selected == index else index
		hints.clear()
		render_board()

func exchange(a: int, b: int) -> void:
	var free_swap: bool = tool_mode == "swap" and tools_left.swap > 0
	if busy or done or a < 0 or b < 0 or a >= Board.COUNT or b >= Board.COUNT or a == b or (not free_swap and not Board.adjacent(a, b)) or board.cells[a] < 0 or board.cells[b] < 0:
		return
	busy = true
	idle_time = 0
	selected = -1
	hints.clear()
	render_board()
	if not rapid:
		await animate_exchange(a,b,.14)
	board.swap_cells(a, b)
	var forced: Array = []
	for index: int in [a, b]:
		if board.specials[index] > 0:
			forced.append(index)
	var plan: Dictionary = board.plan(forced, [b, a], goals)
	render_board()
	if free_swap:
		tools_left.swap -= 1
		tool_mode = ""
		if not board.has_effect(plan):
			if board.hint().is_empty():
				board.shuffle()
			busy = false
			save_checkpoint()
			render_board()
			return
	if not board.has_effect(plan):
		if not rapid:
			await animate_exchange(a,b,.16)
		board.swap_cells(a, b)
		busy = false
		render_board()
		message("این جابه‌جایی جور نشد.")
		return
	var first_move := active_level == 0 and int(progress.level) == 0 and moves == int(content.levels[0].moves)
	if not free_swap:
		moves -= 1
	await resolve(plan)
	if first_move and not done:
		message("آفرین! هدف‌ها سمت چپ‌اند. برای شکستن بلوک کاخ، کنارش مهره‌ها را جور کن.")

func animate_exchange(a: int,b: int,time: float) -> void:
	var motion := create_tween().set_parallel(true)
	var offset: Vector2 = tiles[b].position-tiles[a].position
	for index in [a,b]:
		gems[index].z_index = 1
		motion.tween_property(gems[index],"position",Vector2(2,2)+(offset if index==a else -offset),time).set_trans(Tween.TRANS_SINE)
		motion.tween_property(gems[index],"scale",Vector2(1.045,1.045),time*.7).set_trans(Tween.TRANS_SINE)
	await motion.finished
	for index in [a,b]:
		gems[index].z_index = 0

func resolve(step: Dictionary) -> void:
	var round := 0
	var crafted := 0
	while board.has_effect(step) and round < Board.MAX_CASCADE:
		var removed: Dictionary = step.removed
		var goal_tokens := {}
		for creation in step.creations:
			crafted = int(creation.kind)
		for index: int in removed:
			var fruit := str(board.cells[index])
			if int(goals.get(fruit, 0)) > 0 and not goal_tokens.has(fruit):
				goal_tokens[fruit] = index
		board.apply_round(step, goals)
		round += 1
		score += removed.size() * 10 * round
		render_board()
		if not rapid:
			play_audio("power" if removed.keys().any(func(cell): return board.specials[cell] > 0) else "match")
			var impact_delay := play_boosters(removed, step.kite_destinations)
			if round > 1 and not removed.is_empty():
				palace_flash("combo", tile_center(int(removed.keys()[0])), GOLD, 42.0 + minf(round, 5)*7.0, .38)
			var kite_hits: Array = step.kite_destinations.values()
			for fruit: String in goal_tokens:
				var source_index: int = goal_tokens[fruit]
				toss_to_goal(int(fruit), source_index, impact_delay.get(source_index, 0.0))
			var burst := create_tween().set_parallel(true)
			for index: int in removed:
				var jewel: TextureRect = gems[index]
				var wait_time: float = impact_delay.get(index, 0.0)
				var expand := burst.tween_property(jewel,"scale",Vector2(1.14,1.14),.06)
				expand.set_delay(wait_time).set_trans(Tween.TRANS_SINE)
				burst.tween_property(jewel,"scale",Vector2(.23,.23),.13).from(Vector2(1.14,1.14)).set_delay(wait_time+.06).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
				burst.tween_property(jewel,"modulate:a",.0,.13).set_delay(wait_time+.05)
				var style := 8 if board.bricks.has(index) else candy_style(board.cells[index], active_level)
				palace_flash("burst", tile_center(index), PIECE_FLASH[style], 46.0 if kite_hits.has(index) else 33.0, .30, wait_time)
			await burst.finished
		var falls: Dictionary = board.collapse(removed)
		render_board()
		if not rapid and not falls.is_empty():
			play_audio("fall")
			var fall := create_tween().set_parallel(true)
			for index: int in falls:
				var distance: int = falls[index].rows
				var fresh: bool = falls[index].fresh
				var time := .13 + distance*.038
				var delay := float(index%Board.SIDE)*.008
				gems[index].position.y = 2 - distance*STEP -(12 if fresh else 0)
				if fresh:
					gems[index].modulate.a = .0
					fall.tween_property(gems[index],"modulate:a",1.0,.10).set_delay(delay)
				fall.tween_property(gems[index],"position:y",2.0,time).set_delay(delay).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
				fall.tween_property(gems[index],"scale",Vector2(1.08,.93),.044).set_delay(delay+time)
				fall.tween_property(gems[index],"scale",Vector2.ONE,.075).from(Vector2(1.08,.93)).set_delay(delay+time+.044)
			await fall.finished
		if not rapid and not step.creations.is_empty():
			var spawn_fx := create_tween().set_parallel(true)
			spawn_fx.tween_interval(.27)
			for creation in step.creations:
				var destination: int = creation.index
				for target: int in falls:
					if not falls[target].fresh and target - int(falls[target].rows)*Board.SIDE == creation.index:
						destination = target
						break
				if board.specials[destination] == creation.kind:
					palace_flash("wave", tile_center(destination), GOLD, 40, .32)
					gems[destination].scale = Vector2(.76,.76)
					spawn_fx.tween_property(gems[destination],"scale",Vector2.ONE,.27).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			if spawn_fx.is_running():
				await spawn_fx.finished
		step = board.plan([], [], goals)
	if board.has_effect(step):
		board.shuffle()
	busy = false
	var won: bool = board.won(goals)
	if won:
		complete_stage()
	elif moves <= 0:
		done = true
		save_checkpoint()
		render_board()
		show_out_of_moves()
	elif board.hint().is_empty():
		board.shuffle()
		save_checkpoint()
		render_board()
		message("مهره‌ها دوباره چیده شدند.")
	else:
		save_checkpoint()
		render_board()
		message("«" + POWER_NAMES[crafted] + "» ساختی. آن را جابه‌جا کن تا فعال شود." if crafted else
			("ترکیب زنجیره‌ای × " + fa(round) if round > 1 else "روی هدف‌های باقی‌مانده تمرکز کن."))

func confirm_leave_stage() -> void:
	if busy or done:
		return
	show_dialog("خروج از مرحله", "با انصراف یک جان از دست می‌دهی.", "انصراف از مرحله", func(): leave_failed(false), close_dialog)

func leave_failed(retry: bool) -> void:
	if not life_charged:
		sync_rewards()
		Rewards.lose_life(progress.events, int(Time.get_unix_time_from_system()))
		life_charged = true
	checkpoint.clear()
	save_progress()
	if retry:
		enter_stage(active_level, 0, false)
	else:
		go_home()

func show_out_of_moves() -> void:
	var can_buy := int(progress.coins) >= extra_price
	var card := show_dialog("حرکت‌ها تمام شد", "", "تلاش دوباره", func(): leave_failed(true), func(): leave_failed(false), 325)
	label(card, Rect2(16, 58, 340, 36), "مرحلهٔ "+fa(active_level+1)+"  ·  امتیاز "+fa(score), 17)
	label(card, Rect2(16, 94, 340, 36), "موجودی "+fa(int(progress.coins))+" سکه", 15)
	var buy := button(card, Rect2(28, 140, 316, 51), "۵ حرکت اضافه · "+fa(extra_price)+" سکه", buy_extra_moves, true)
	buy.disabled = not can_buy
	button(card, Rect2(28, 200, 316, 42), "بازگشت به عمارت", func(): leave_failed(false))

func buy_extra_moves() -> void:
	if not done or moves > 0 or int(progress.coins) < extra_price:
		return
	progress.coins -= extra_price
	extra_purchases += 1
	extra_price = mini(1000000000, roundi(float(extra_price) * (4.0 / 3.0 if extra_purchases < 3 else 1.05)))
	extra_used = true
	moves = 5
	done = false
	if board.hint().is_empty():
		board.shuffle()
	close_dialog(false)
	save_checkpoint()
	render_board()

func refresh_life_display() -> void:
	if screen != "home" or not is_instance_valid(life_label):
		return
	var before := int(progress.events.lives)
	sync_rewards()
	var lives := int(progress.events.lives)
	var remaining := clampi(Rewards.REFILL_SECONDS - (int(Time.get_unix_time_from_system()) - int(progress.events.life_clock)), 0, Rewards.REFILL_SECONDS)
	life_label.text = "♥ " + fa(lives) + " / ۵\n" + ("جان کامل" if lives == Rewards.MAX_LIVES else "%02d:%02d" % [remaining / 60, remaining % 60])
	if lives != before:
		save_progress()

func _process(delta: float) -> void:
	life_refresh += delta
	if life_refresh >= 1.0:
		life_refresh = 0.0
		refresh_life_display()
	if screen != "board" or busy or done or is_instance_valid(overlay) or hammer_active or not tool_mode.is_empty() or selected >= 0:
		idle_time = 0
		return
	idle_time += delta
	if idle_time >= 7.0:
		show_hint()

func toss_to_goal(kind: int,index: int, delay: float = 0.0) -> void:
	var origin: Vector2 = tiles[index].position+Vector2(8,8)
	var keys := goals.keys()
	var goal_slot := keys.find(str(kind))
	if goal_slot<0:
		return
	var finish := Vector2(95+(goal_slot%2)*52,262+(goal_slot/2)*37)
	var token := picture(sugar_layer,Rect2(origin,Vector2(28,28)),candy_texture(kind))
	var flight := token.create_tween()
	token.hide()
	flight.tween_interval(delay + .05)
	flight.tween_callback(token.show)
	flight.tween_property(token,"position",(origin+finish)*.5+Vector2(8,-43),.16).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	flight.tween_property(token,"position",finish,.20).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	flight.parallel().tween_property(token,"modulate:a",.05,.20)
	flight.tween_callback(token.queue_free)

func complete_stage() -> void:
	done = true
	checkpoint.clear()
	sync_rewards()
	progress.events.wins = int(progress.events.wins) + 1
	play_audio("win")
	var first := active_level == int(progress.level)
	if first:
		progress.level += 1
		progress.coins += reward(active_level) + maxi(0, moves)*MOVE_REWARD
	var stars := 1 + int(moves >= 3) + int(moves >= 7)
	progress.stars[active_level] = maxi(stars, int(progress.stars.get(active_level, 0)))
	progress.scores[active_level] = maxi(score, int(progress.scores.get(active_level, 0)))
	save_progress()
	update_wallet()
	render_board()
	var card := show_dialog("مرحله کامل شد", "", "برگشت به عمارت", go_home, go_home, 330)
	var medallion := panel(card, Rect2(42, 63, 288, 79), Color("#153f38"), Color("#cfa65b"), 18)
	var star := label(medallion, Rect2(0, 0, 288, 79), "★".repeat(stars)+"☆".repeat(3-stars), 45, GOLD)
	arrive(star)
	label(card, Rect2(20, 148, 332, 35), "امتیاز "+fa(score)+"  ·  حرکت مانده "+fa(moves), 16)
	var details := fa(stars)+" ستاره و "+fa(reward(active_level)+maxi(0,moves)*MOVE_REWARD)+" سکه گرفتی (شامل پاداش حرکت‌ها)." if first else "امتیاز مرحله ثبت شد."
	wrap_label(card, Rect2(25, 190, 322, 58), details, 15)

func tile_center(index: int) -> Vector2:
	return tiles[index].position + Vector2.ONE * (TILE_SIZE * .5)

func palace_flash(kind: String, center: Vector2, tint: Color, radius: float, length: float, delay: float = 0.0, span: Vector2 = Vector2.ZERO) -> void:
	var effect := PalaceFx.new()
	effect.kind = kind
	effect.tint = tint
	effect.radius = radius
	effect.lifetime = length
	effect.delay = delay
	effect.span = span
	effect.position = center
	effect.z_index = 4
	sugar_layer.add_child(effect)

func play_boosters(removed: Dictionary, kite_destinations: Dictionary) -> Dictionary:
	var impacts := {}
	for index: int in removed:
		var kind: int = board.specials[index]
		if kind == 0:
			continue
		var center := tile_center(index)
		if kind <= 2:
			var source := picture(sugar_layer, Rect2(center - Vector2(27, 27), Vector2(54, 54)), "fan.webp")
			source.pivot_offset = Vector2(27, 27)
			var spin := source.create_tween().set_parallel(true)
			spin.tween_property(source, "rotation", TAU, .34).set_trans(Tween.TRANS_CUBIC)
			spin.tween_property(source, "modulate:a", .0, .34)
			spin.chain().tween_callback(source.queue_free)
			var axis := Vector2.RIGHT if kind == 1 else Vector2.DOWN
			var along: float = (index % Board.SIDE) * STEP if kind == 1 else (index / Board.SIDE) * STEP
			palace_flash("beam", center, Color("#6deeff"), 0, .36, .05, axis * (GRID_SIZE - along - TILE_SIZE * .5))
			palace_flash("beam", center, Color("#6deeff"), 0, .36, .05, -axis * (along + TILE_SIZE * .5))
			for target: int in removed:
				var delta := tile_center(target) - center
				if absf(delta.cross(axis)) < 1.0:
					impacts[target] = maxf(impacts.get(target, 0.0), .05 + absf(delta.dot(axis)) * .00035)
		elif kind == 3:
			palace_flash("wave", center, Color("#ff862e"), 116.0, .42, .07)
			palace_flash("burst", center, Color("#ffda4b"), 99.0, .42, .07)
			for target: int in removed:
				var distance := tile_center(target).distance_to(center)
				if distance < STEP * 1.5:
					impacts[target] = maxf(impacts.get(target, 0.0), .07 + distance * .00065)
		elif kind == 5:
			palace_flash("wave", center, Color("#ebff93"), GRID_SIZE, .55, .02)
			for target in removed:
				impacts[target] = .08 + tile_center(target).distance_to(center)*.0004
		elif kite_destinations.has(index):
			var target: int = kite_destinations[index]
			var destination := tile_center(target)
			impacts[target] = maxf(impacts.get(target, 0.0), .43)
			var kite := picture(sugar_layer, Rect2(center - Vector2(21, 21), Vector2(42, 42)), "kite.webp")
			kite.z_index = 5
			kite.pivot_offset = Vector2(21, 21)
			kite.rotation = (destination - center).angle() * .22
			var flight := kite.create_tween()
			var middle := (center + destination) * .5 + Vector2(0, -67)
			flight.tween_property(kite, "position", middle - Vector2(21, 21), .20).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			flight.tween_property(kite, "position", destination - Vector2(21, 21), .23).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			palace_flash("burst", center, Color("#fc75e3"), 37.0, .25)
			palace_flash("burst", middle, Color("#c49dff"), 38.0, .23, .18)
			palace_flash("wave", destination, Color("#ff91ef"), 62.0, .34, .43)
			flight.tween_callback(kite.queue_free)
	return impacts

func sparkles(parent: Control, center: Vector2, amount: int, radius: float) -> void:
	if rapid or DisplayServer.get_name() == "headless":
		return
	var colors := [Color("#fff6bb"), Color("#ffe08c"), Color("#f9a4ac"), Color("#b3f0ef")]
	for i in amount:
		var star := flat(parent, Rect2(center, Vector2(4, 4)), colors[i % colors.size()])
		star.rotation = randf_range(0, TAU)
		var angle := randf_range(0, TAU)
		var target := center + Vector2.from_angle(angle) * randf_range(radius * .35, radius)
		var tween := star.create_tween().set_parallel(true)
		tween.tween_property(star, "position", target, .42).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		tween.tween_property(star, "modulate:a", .0, .39)
		tween.chain().tween_callback(star.queue_free)

func celebrate(center: Vector2, amount: int) -> void:
	sparkles(view, center, amount, 137)

func hit_cell(pos: Vector2) -> int:
	var local := pos - Vector2(GRID_X, GRID_Y)
	if local.x < 0 or local.y < 0 or local.x >= STEP * 7 or local.y >= STEP * 7:
		return -1
	var index := int(local.y / STEP) * Board.SIDE + int(local.x / STEP)
	return index if not board.blocked.has(index) else -1

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		handle_back()
		get_viewport().set_input_as_handled()
		return
	if screen=="home" and not is_instance_valid(overlay) and not travelling:
		handle_map_input(event)
		return
	if screen != "board" or is_instance_valid(overlay) or busy or done:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var pos: Vector2 = event.position - view.position
		if event.pressed:
			down_cell = hit_cell(pos)
			down_pos = pos
			if down_cell >= 0:
				get_viewport().set_input_as_handled()
		elif down_cell >= 0:
			var from := down_cell
			down_cell = -1
			get_viewport().set_input_as_handled()
			var delta: Vector2 = pos - down_pos
			if hammer_active or not tool_mode.is_empty() or maxf(absf(delta.x), absf(delta.y)) < 18.0:
				choose(from)
			else:
				var target := from + (signi(int(delta.x)) if absf(delta.x) > absf(delta.y) else signi(int(delta.y)) * Board.SIDE)
				exchange(from, target)

func map_gesture_area(point: Vector2) -> bool:
	if not mansion_scene.get_global_rect().has_point(point):
		return false
	if left_menu.get_global_rect().has_point(point) or right_menu.get_global_rect().has_point(point):
		return false
	for tag in map_tags:
		if tag.get_global_rect().has_point(point):
			return false
	return true

func pan_map(relative: Vector2) -> void:
	if travelling or is_instance_valid(overlay):
		return
	map_pan = bound_map_pan(map_pan + relative, map_zoom)
	apply_map_view()

func handle_map_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and map_gesture_area(event.position):
			map_touches[event.index] = mansion_scene.get_global_transform().affine_inverse() * event.position
		else:
			map_touches.erase(event.index)
	elif event is InputEventScreenDrag and map_touches.has(event.index):
		var previous: Vector2 = map_touches[event.index]
		var point: Vector2 = mansion_scene.get_global_transform().affine_inverse() * event.position
		map_touches[event.index] = point
		if map_touches.size() == 1:
			pan_map(point - previous)
		elif map_touches.size() == 2:
			for id in map_touches:
				if id == event.index:
					continue
				var other: Vector2 = map_touches[id]
				var distance := previous.distance_to(other)
				if distance > 1.0:
					zoom_map_at(map_zoom * point.distance_to(other) / distance, (previous + other) * .5, (point + other) * .5)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.device != InputEvent.DEVICE_ID_EMULATION:
		if event.button_index == MOUSE_BUTTON_LEFT:
			map_mouse_down = event.pressed and map_gesture_area(event.position)
		elif event.pressed and map_gesture_area(event.position) and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			var anchor: Vector2 = mansion_scene.get_global_transform().affine_inverse() * event.position
			var amount := .12 if event.button_index == MOUSE_BUTTON_WHEEL_UP else -.12
			zoom_map_at(map_zoom + amount, anchor, anchor)
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and event.device != InputEvent.DEVICE_ID_EMULATION and map_mouse_down:
		if (event.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
			pan_map(event.relative)
			get_viewport().set_input_as_handled()
		else:
			map_mouse_down = false

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		handle_back()
	elif what == NOTIFICATION_WM_CLOSE_REQUEST:
		save_progress()
		get_tree().quit()
	elif what == NOTIFICATION_APPLICATION_PAUSED:
		save_progress()

func handle_back() -> void:
	if loading:
		return
	if is_instance_valid(overlay):
		close_dialog()
	elif screen == "board" and not busy:
		confirm_leave_stage()

