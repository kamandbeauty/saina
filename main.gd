extends Control

const Board = preload("res://board.gd")
const WideGrid = preload("res://wide-grid.gd")
const IntroCampaign = preload("res://intro-campaign.gd")
const ProvinceTour = preload("res://province-tour.gd")
const EndlessStages = preload("res://endless-stages.gd")
const PowerBank = preload("res://puzzle-reward-bank.gd")
const ComboPresentation = preload("res://puzzle-combo-presentation.gd")
const Obstacles = preload("res://obstacles.gd")
const FONT = preload("res://assets/Vazirmatn.ttf")
const SAVE_PATH = "user://saina-puzzle.cfg"
const SaveStore = preload("res://save-store.gd")
const CREAM = Color("#fff1d2")
const GOLD = Color("#ebc97f")
const INK = Color("#3d2935")
const Rewards = preload("res://saina-rewards.gd")
const GameAudio = preload("res://saina-audio.gd")
const AudioToggle = preload("res://puzzle-audio-toggle.gd")
const MusicTrack = preload("res://lofi rain.mp3")
const PuzzleFoley = preload("res://puzzle-foley.gd")
const SfxPlan = preload("res://puzzle-sfx-plan.gd")
const NAMES = ["شکلات خط‌دار", "شکلات قلبی", "کاپ‌کیک گیلاسی", "آب‌نبات صورتی", "آب‌نبات رنگین‌کمانی", "دونات پسته‌ای", "پیتزا", "برگر", "بلوک کاخ", "آب‌نبات بنفش", "آب‌نبات نعنایی", "ماکارون", "کیک توت‌فرنگی", "آب‌نبات سبز گرد"]
const CANDY_SETS = [[0, 1, 2, 13, 4], [0, 2, 3, 5, 6], [1, 5, 6, 7, 9], [0, 2, 4, 13, 11], [3, 6, 9, 10, 12]]
const POWER_NAMES = ["", "موشک افقی", "موشک عمودی", "بمب", "کایت", "بمب رنگی"]
const POWER_FILES := ["", "rocket.svg", "rocket-vertical.webp", "bomb.webp", "kite.webp", "color-bomb.svg"]
const RAIL_WIDTH := 80.5
const LEFT_RAIL_X := 116.0
const RIGHT_RAIL_X := 703.5
const WIDTH = 900.0
const HEIGHT = 500.0
const STEP := 52.0
const TILE_SIZE := STEP - 2.5
const GRID_WIDTH := STEP * (Board.COLS - 1) + TILE_SIZE
const GRID_HEIGHT := STEP * (Board.ROWS - 1) + TILE_SIZE
const GRID_X := (WIDTH - GRID_WIDTH) * .5
const GRID_Y := (HEIGHT - GRID_HEIGHT) * .5
const GEM_PAD := 1.0
const GEM_SIZE := TILE_SIZE - 2.0 * GEM_PAD
const TILE_ART_SCALE := TILE_SIZE / 53.0
# Per-cell contour: added padding and rim only where active cells meet
# scenery, including enclosed holes. Adjacent backing cells merge visually.
class BoardBed extends Control:
	const NORTH := 1
	const EAST := 2
	const SOUTH := 4
	const WEST := 8
	const CREAM_BED := Color("#eadcca")
	const RIM := Color("#837464")
	const PAD := 3.8
	var holes: Dictionary = {}
	var styles: Dictionary = {}

	func _draw() -> void:
		for i in Board.COUNT:
			if holes.has(i):
				continue
			@warning_ignore("integer_division")
			var xy := Vector2i(i % Board.COLS, i / Board.COLS)
			var n := xy.y == 0 or holes.has(i - Board.COLS)
			var e := xy.x == Board.COLS - 1 or holes.has(i + 1)
			var so := xy.y == Board.ROWS - 1 or holes.has(i + Board.COLS)
			var w := xy.x == 0 or holes.has(i - 1)
			var mask := (NORTH if n else 0) | (EAST if e else 0) | (SOUTH if so else 0) | (WEST if w else 0)
			var start := Vector2(xy) * STEP - Vector2((PAD if w else .25) + 1.25, (PAD if n else .25) + 1.25)
			var length := Vector2(STEP + (PAD if w else .25) + (PAD if e else .25),
				STEP + (PAD if n else .25) + (PAD if so else .25))
			draw_style_box(_rim_style(mask), Rect2(start, length))

	func _rim_style(mask: int) -> StyleBoxFlat:
		if styles.has(mask):
			return styles[mask]
		var style := StyleBoxFlat.new()
		style.bg_color = CREAM_BED
		style.border_color = RIM
		style.border_width_top = 1 if mask & NORTH else 0
		style.border_width_right = 1 if mask & EAST else 0
		style.border_width_bottom = 1 if mask & SOUTH else 0
		style.border_width_left = 1 if mask & WEST else 0
		style.corner_radius_top_left = 7 if (mask & (NORTH | WEST)) == (NORTH | WEST) else 0
		style.corner_radius_top_right = 7 if (mask & (NORTH | EAST)) == (NORTH | EAST) else 0
		style.corner_radius_bottom_right = 7 if (mask & (SOUTH | EAST)) == (SOUTH | EAST) else 0
		style.corner_radius_bottom_left = 7 if (mask & (SOUTH | WEST)) == (SOUTH | WEST) else 0
		style.corner_detail = 8
		styles[mask] = style
		return style

const PalaceFx = preload("res://palace-fx.gd")
const PowerMotion = preload("res://puzzle-power-motion.gd")
const ComboMotion = preload("res://puzzle-combo-motion.gd")
const CellFire = preload("res://puzzle-cell-fire.gd")
const BombFuseEffect = preload("res://bomb-fuse.gd")
const PowerIdleShine = preload("res://power-idle-shine.gd")
const PIECE_FLASH = [Color("#ffb569"), Color("#ff80b4"), Color("#ff6f80"), Color("#ff42b8"), Color("#78f1ff"), Color("#9de875"), Color("#ffd059"), Color("#96ed5d"), Color("#ff59ad"), Color("#c477ff"), Color("#ff6063"), Color("#ac89ff"), Color("#ff9a76"), Color("#a5ea56")]
const POWER_INK := [Color.WHITE, Color("#77edff"), Color("#77edff"), Color("#ffae77"), Color("#ff9de9"), Color("#ddd0ff")]
const POWER_TILES := [Color.WHITE, Color("#657983"), Color("#657983"), Color("#826675"), Color("#32666d"), Color("#5c4c76")]
const POWER_TILE_EDGES := [Color.WHITE, Color("#b8cbd0"), Color("#b8cbd0"), Color("#ffb76a"), Color("#8bfbe4"), Color("#e1befb")]
const PUZZLE_ART := {
	"palace-piece-0.webp": preload("res://assets/candy-v6/piece-00.webp"),
	"palace-piece-1.webp": preload("res://assets/candy-v6/piece-01.webp"),
	"palace-piece-2.webp": preload("res://assets/candy-v6/piece-02.webp"),
	"palace-piece-3.webp": preload("res://assets/candy-v6/piece-03.webp"),
	"palace-piece-4.webp": preload("res://assets/candy-v6/piece-04.webp"),
	"palace-piece-5.webp": preload("res://assets/candy-v6/piece-05.webp"),
	"palace-piece-6.webp": preload("res://assets/candy-v6/piece-06.webp"),
	"palace-piece-7.webp": preload("res://assets/candy-v6/piece-07.webp"),
	"palace-piece-8.webp": preload("res://assets/palace-piece-8.webp"),
	"palace-piece-9.webp": preload("res://assets/candy-v6/piece-09.webp"),
	"palace-piece-10.webp": preload("res://assets/candy-v6/piece-10.webp"),
	"palace-piece-11.webp": preload("res://assets/candy-v6/piece-11.webp"),
	"palace-piece-12.webp": preload("res://assets/candy-v6/piece-12.webp"),
	"candy-lime-round.svg": preload("res://assets/candy-v6/piece-13.webp"),
	"bomb.webp": preload("res://assets/power-v19/bomb.webp"),
	"color-bomb.svg": preload("res://assets/power-v20/color-bomb.webp"),
	"rocket.svg": preload("res://assets/power-v20/rocket-horizontal.webp"),
	"rocket-vertical.webp": preload("res://assets/power-v20/rocket-vertical.webp"),
	"kite.webp": preload("res://assets/power-v20/kite.webp"),
	"palace-ui-back.png": preload("res://assets/palace-ui-back.png"),
	"palace-ui-chest.png": preload("res://assets/palace-ui-chest.png"),
	"palace-ui-hammer.png": preload("res://assets/palace-ui-hammer.png"),
	"palace-ui-hand.png": preload("res://assets/palace-ui-hand.png"),
	"palace-ui-help.png": preload("res://assets/palace-ui-help.png"),
	"palace-ui-hint.png": preload("res://assets/palace-ui-hint.png"),
	"obstacle-crate.svg": preload("res://assets/obstacles-v24/crate.webp"),
	"obstacle-crate-cracked.svg": preload("res://assets/obstacles-v24/crate-cracked.webp"),
	"obstacle-tile.svg": preload("res://assets/obstacles-v24/tile.webp"),
	"obstacle-lock.svg": preload("res://assets/obstacles-v24/lock.webp"),
	"obstacle-key.svg": preload("res://assets/obstacles-v24/key.webp"),
	"obstacle-jam.svg": preload("res://assets/obstacles-v24/jam.webp"),
	"obstacle-honey.svg": preload("res://assets/obstacles-v24/honey.webp"),
	"obstacle-black-sand.svg": preload("res://assets/obstacles-v24/black-sand.webp"),
	"frozen-slot.svg": preload("res://assets/obstacles-v24/frozen-slot.webp"),
	"obstacle-rug.svg": preload("res://assets/obstacles-v24/rug.webp"),
	"obstacle-chocolate.svg": preload("res://assets/obstacles-v24/chocolate.webp"),
	"obstacle-tray.svg": preload("res://assets/obstacles-v24/tray.webp"),
}
var audio: GameAudio
var audio_toggles: Array[AudioToggle] = []
var foley: PuzzleFoley
var checkpoint: Dictionary = {}
var target_signature: Array = []
var tile_styles: Dictionary = {}
var content: Dictionary
var progress := {"level":0, "coins":0, "diamonds":1, "scores":{}, "stars":{}, "events":{}, "options":{}, "power_bank":PowerBank.normalize(null), "combo_awarded_through":-1}
var stage_combo_reward := 0
var board = Board.new()
var view: Control
var backdrop: TextureRect
var overlay_shade: ColorRect
var overlay: Control
var sugar_layer: Control
var wallet: Label
var moves_label: Label
var target_strip: GridContainer
var score_label: Label
var notice: Label
var hammer_button: Button
var hint_button: Button
var hand_button: Button
var back_button: Button
var tiles: Array[Button] = []
var gems: Array[TextureRect] = []
var frosts: Array[TextureRect] = []
var sand_layers: Array[TextureRect] = []
var obstacle_marks: Array[TextureRect] = []
var honey_layers: Array[TextureRect] = []
var obstacle_hp: Array[Label] = []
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
const HINT_IDLE_DELAY := 5.0
const HINT_BEAT := .22
var idle_time := 0.0
var hint_tween: Tween
var hint_gem_poses: Array[Dictionary] = []
var hint_screen_touches: Dictionary = {}
var hint_mouse_held := false
var tool_button: Button
const DIAMOND_SKIP_COST := 1
const EXTRA_COST = 90
const MOVE_REWARD = 10
var hammer_active := false
var last_power_tap := -1000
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
const Palette = preload("res://saina-album.gd")
const PuzzleMenu = preload("res://puzzle-menu.gd")

func _ready() -> void:
	content = JSON.parse_string(FileAccess.get_file_as_string("res://puzzle-levels.json"))
	var intro: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://puzzle-intro-v9.json"))
	content.levels = IntroCampaign.assemble(content.levels, intro.levels)
	content.levels[EndlessStages.SAND_LESSON] = EndlessStages.sand_lesson()
	for i in range(20, content.levels.size()):
		content.levels[i] = EndlessStages.with_variation(content.levels[i], i)
	var launch_args := OS.get_cmdline_user_args()
	test_mode = "--saina-test" in launch_args
	rapid = test_mode
	get_tree().set_auto_accept_quit(false)
	get_tree().set_quit_on_go_back(false)
	if not test_mode:
		var previous := FileAccess.get_file_as_string(SESSION_REPORT) if FileAccess.file_exists(SESSION_REPORT) else ""
		if not previous.is_empty():
			write_report(EXIT_REPORT, previous)
		record_exit("session started")
	if not rapid:
		get_window().title = "جورچین ساینا"
		load_progress()
	var base_theme := Theme.new()
	base_theme.default_font = FONT
	base_theme.default_font_size = 16
	theme = base_theme
	resized.connect(layout_screen)
	sync_rewards()
	if not test_mode:
		install_puzzle_audio()
		foley = PuzzleFoley.new()
		add_child(foley)
	go_home()
	apply_window_mode()

func install_puzzle_audio() -> void:
	if is_instance_valid(audio):
		return
	audio = GameAudio.new()
	var background := MusicTrack.duplicate() as AudioStreamMP3
	background.loop = true
	audio.custom_soundtrack = background
	add_child(audio)
	audio.settings(progress.options)

func load_progress() -> void:
	var file := SaveStore.read(SAVE_PATH)
	if not file.has_section("game"):
		return
	progress.level = maxi(0, int(file.get_value("game", "level", 0)))
	progress.coins = maxi(0, int(file.get_value("game", "coins", 0)))
	var stored_diamonds: Variant = file.get_value("game", "diamonds", 1)
	progress.diamonds = maxi(0, stored_diamonds) if stored_diamonds is int else 0
	progress.power_bank = PowerBank.normalize(file.get_value("game", "power_bank") if file.has_section_key("game", "power_bank") else null)
	var awarded: Variant = file.get_value("game", "combo_awarded_through", -1)
	if awarded is int:
		progress.combo_awarded_through = clampi(awarded, -1, int(progress.level))
	for key: String in ["scores", "stars", "events", "options"]:
		var stored: Variant = file.get_value("game", key, {})
		if stored is Dictionary:
			progress[key] = stored
	var saved: Variant = file.get_value("session", "checkpoint", {})
	if saved is Dictionary:
		checkpoint = saved
	validate_loaded_progress()

func validate_loaded_progress() -> void:
	for field in ["scores", "stars"]:
		for key in progress[field].keys():
			if not key is int or key < 0 or key >= int(progress.level) or not progress[field][key] is int or progress[field][key] < 0:
				progress[field].erase(key)
			elif field == "stars":
				progress[field][key] = clampi(progress[field][key], 1, 3)
	if not checkpoint.is_empty() and not checkpoint_matches_layout(int(progress.level)):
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
	if active_level != int(progress.level):
		save_progress() # Replay never replaces the live frontier checkpoint.
		return
	checkpoint = {"level":active_level, "layout_revision":int(level_data(active_level).get("layout_revision", 0)), "moves":moves, "score":score, "hammer":hammer, "tools":tools_left.duplicate(), "extra_used":extra_used, "extra_purchases":extra_purchases, "extra_price":extra_price, "life_charged":life_charged, "combo_reward":stage_combo_reward, "goals":goals.duplicate(), "board":board.snapshot()}
	save_progress()

func checkpoint_matches_layout(index: int) -> bool:
	return checkpoint.get("level", -1) == index and checkpoint.get("layout_revision", 0) == int(level_data(index).get("layout_revision", 0))

func restore_checkpoint(index: int, level: Dictionary) -> bool:
	if not checkpoint_matches_layout(index):
		return false
	for key in ["moves", "score", "hammer"]:
		if not checkpoint.get(key) is int or checkpoint[key] < 0:
			return false
	if checkpoint.moves < 0 or checkpoint.moves > maxi(maxi(int(level.moves), int(level.get("previous_moves", 0))), 5) or checkpoint.hammer > 1:
		return false
	var saved_goals = checkpoint.get("goals")
	if not saved_goals is Dictionary or saved_goals.size() != level.goals.size():
		return false
	for key in level.goals:
		if not saved_goals.get(key) is int or saved_goals[key] < 0 or saved_goals[key] > int(level.goals[key]):
			return false
	var state = checkpoint.get("board")
	if not state is Dictionary:
		return false
	if state.get("cells") is Array and state.cells.size() == WideGrid.OLD_COUNT:
		state = WideGrid.expand_checkpoint(state, level)
	if not board.restore(state, level) or board.won(saved_goals):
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
	var earned: Variant = checkpoint.get("combo_reward", 0)
	stage_combo_reward = clampi(earned, 0, 5) if earned is int else 0
	var saved_tools = checkpoint.get("tools", {})
	if saved_tools is Dictionary:
		for key in tools_left:
			tools_left[key] = maxi(0, int(saved_tools.get(key, 1)))
	goals = saved_goals.duplicate()
	return true

func fa(value: int) -> String:
	var result := ""
	var digits := "۰۱۲۳۴۵۶۷۸۹"
	for digit in str(value):
		result += digits[int(digit)] if digit.is_valid_int() else digit
	return result

func texture_asset(file: String) -> Texture2D:
	return PUZZLE_ART.get(file) as Texture2D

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
		node.add_theme_color_override("font_color", Color("#ffe0a2") if color == GOLD else Color("#fff0e2"))
	else:
		node.add_theme_color_override("font_color", color)
	node.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	node.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	node.text_direction = Control.TEXT_DIRECTION_AUTO
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place(node, parent, rect)
	return node

func wrap_label(parent: Control, rect: Rect2, text: String, font_size: int, color: Color = CREAM) -> Label:
	var node := label(parent, rect, "", font_size, color)
	node.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	node.text = text
	return node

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
	style_button(node, accent)
	var focus := box(Color.TRANSPARENT, Color("#ffe4a0"), 10)
	focus.set_border_width_all(2)
	focus.set_expand_margin_all(1)
	node.add_theme_stylebox_override("focus", focus)
	node.add_theme_stylebox_override("disabled", box(Color("#e8d6bd"), Color("#b49a89"), 12))
	node.add_theme_color_override("font_disabled_color", Color("#5d4a49"))
	if screen == "home" or parent.has_meta("paper_menu"):
		album_style(node, accent, parent.has_meta("paper_menu"))
	if action.is_valid():
		node.pressed.connect(action)
	place(node, parent, rect)
	return node

func style_button(node: Button, accent: bool) -> void:
	for key: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		node.remove_theme_color_override(key)
	node.remove_theme_color_override("font_outline_color")
	node.remove_theme_constant_override("outline_size")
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

func picture(parent: Control, rect: Rect2, file: String, crop: bool = false) -> TextureRect:
	var node := TextureRect.new()
	node.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	node.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED if crop else TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not file.is_empty():
		node.texture = texture_asset(file)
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
		if screen == "board":
			align_puzzle_hud(offset)
	if is_instance_valid(backdrop):
		backdrop.position = -offset
		backdrop.size = size
	if is_instance_valid(overlay):
		overlay.position = offset
	if is_instance_valid(overlay_shade):
		overlay_shade.position = -offset
		overlay_shade.size = size

func align_puzzle_hud(view_offset: Vector2) -> void:
	# Nodes live under the centered board canvas but hug the real screen edge,
	# even when Godot expands the logical width for tall phones in landscape.
	var inset := 19.0
	if OS.get_name() == "Android":
		var window := get_window()
		var safe := DisplayServer.get_display_safe_area()
		if window != null and window.size.x > 0 and safe.size.x > 0:
			var pixel_scale := size.x / float(window.size.x)
			var left_cutout := maxf(0, safe.position.x - window.position.x) * pixel_scale
			var right_cutout := maxf(0, (window.position.x + window.size.x) - safe.end.x) * pixel_scale
			_set_hud_x(maxf(inset, left_cutout + 9.0) - view_offset.x,
				size.x - maxf(inset, right_cutout + 9.0) - RAIL_WIDTH - view_offset.x)
			return
	_set_hud_x(inset - view_offset.x, size.x - inset - RAIL_WIDTH - view_offset.x)

func _set_hud_x(left_x: float, right_x: float) -> void:
	for node_name: String in ["PuzzleObjectiveRail", "PuzzleMenuFooter"]:
		var left := view.get_node_or_null(node_name) as Control
		if left != null:
			left.position.x = left_x + (RAIL_WIDTH - left.size.x) * .5
	var audio_rail := view.get_node_or_null("PuzzleBoardAudioToggles") as Control
	if audio_rail != null:
		audio_rail.position.x = left_x
	for node_name: String in ["PuzzleToolRail", "PuzzleHelpFooter"]:
		var right := view.get_node_or_null(node_name) as Control
		if right != null:
			right.position.x = right_x + (RAIL_WIDTH - right.size.x) * .5

func new_view() -> void:
	back_deadline = 0
	_reset_hint_idle()
	close_dialog(false)
	if is_instance_valid(view):
		view.hide()
		view.queue_free()
	view = Control.new()
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place(view, self, Rect2(0, 0, WIDTH, HEIGHT))
	backdrop = null
	if screen == "board":
		backdrop = picture(view, Rect2(0, 0, WIDTH, HEIGHT), "", true)
		backdrop.name = "IranianHeritageBackdrop"
		backdrop.texture = load(ProvinceTour.texture_path(active_level)) as Texture2D
		backdrop.modulate = Color("#d6d3ce")
	layout_screen()

func update_wallet() -> void:
	if is_instance_valid(wallet):
		wallet.text = fa(int(progress.coins)) + " سکه"

func next_level() -> int:
	return int(progress.level)

func collected_stars() -> int:
	var total := 0
	for value: int in progress.stars.values():
		total += value
	return total

func reward(_index: int) -> int:
	return 300

func level_data(index: int) -> Dictionary:
	index = maxi(0, index)
	if index < content.levels.size():
		return content.levels[index]
	var level := EndlessStages.generated(content.levels, index)
	level.title = "جورچین " + fa(index + 1)
	return level

func candy_style(index: int, level_index: int) -> int:
	return CANDY_SETS[(level_index / 3) % CANDY_SETS.size()][index]

func candy_texture(index: int, level_index: int = -1) -> String:
	var theme_level := active_level if level_index < 0 else level_index
	var style := candy_style(index, theme_level)
	return "candy-lime-round.svg" if style == 13 else "palace-piece-%d.webp" % style

func go_home() -> void:
	screen = "home"
	down_cell = -1
	new_view()
	sync_rewards()
	PuzzleMenu.build(self)
	update_wallet()
	refresh_life_display()

func puzzle_play() -> void:
	if loading:
		return
	var current := int(progress.level)
	if checkpoint_matches_layout(current):
		enter_stage(current)
	else:
		stage_brief(current)

func puzzle_levels(_page: int = -1) -> void:
	var frontier := int(progress.level)
	var resume := checkpoint_matches_layout(frontier)
	var card := show_dialog("مسیر بی‌پایان", "", "ادامهٔ مرحله" if resume else "بازیِ مرحلهٔ فعلی",
		puzzle_play, Callable(), 356, 446)
	var route := ProvinceTour.for_stage(frontier)
	var current := hud_inset(card, Rect2(31, 67, 384, 111), Color("#203940"), HUD_BRONZE, 16)
	label(current, Rect2(7, 9, 370, 45), "مرحلهٔ فعلی: " + fa(frontier + 1), 26, HUD_PAPER)
	label(current, Rect2(7, 58, 370, 33), str(route.province) + "  ·  " + str(route.place) + "  ·  " + difficulty_name(frontier), 15, HUD_LIGHT)
	label(card, Rect2(28, 192, 390, 27), "مرحلهٔ بعد با بردن همین مرحله باز می‌شه.", 15, INK)
	label(card, Rect2(28, 222, 390, 25), "مراحل انتها ندارن؛ همیشه از همین‌جا جلو می‌ری.", 13, INK)
	var skip := button(card, Rect2(46, 248, 354, 36), "رد کردن مرحله · ۱ الماس", func(): confirm_stage_skip(frontier, false))
	skip.name = "PuzzleRouteSkip"
	skip.disabled = int(progress.diamonds) < DIAMOND_SKIP_COST

func puzzle_help() -> void:
	help()

const PUZZLE_RAIL_BACKPLATE := preload("res://assets/puzzle-hud-rail.svg")
const HUD_INK := Color("#122a34")
const HUD_PAPER := Color("#f5ecda")
const HUD_BRONZE := Color("#b39972")
const HUD_LIGHT := Color("#f0d7a4")
const HUD_RAIL_Y := 54.0
const HUD_RAIL_HEIGHT := 376.0
const HUD_ICON_CARD := 62.0
const WOOD_DARK := Color("#4b2d20")
const WOOD_RIM := Color("#b18459")
const WOOD_LABEL := Color("#f3d9b3")
const WOOD_PAPER := Color("#fff3de")

func ornamented_rail(parent: Control, rect: Rect2) -> Panel:
	var frame := panel(parent, rect, Color.TRANSPARENT, Color.TRANSPARENT, 37)
	var artwork := picture(frame, Rect2(Vector2.ZERO, rect.size), "")
	artwork.texture = PUZZLE_RAIL_BACKPLATE
	artwork.stretch_mode = TextureRect.STRETCH_SCALE
	return frame

# Recessed petrol enamel with a single champagne highlight.
func hud_inset(parent: Control, rect: Rect2, fill: Color, rim: Color = HUD_BRONZE, radius: int = 9) -> Panel:
	var part := panel(parent, rect, fill, rim, radius)
	var face := box(fill, rim, radius, true)
	face.shadow_color = Color("#071a25a0")
	face.shadow_size = 3
	face.shadow_offset = Vector2(0, 1)
	part.add_theme_stylebox_override("panel", face)
	flat(part, Rect2(7, 2, rect.size.x - 14, 1), Color("#e1c39352"))
	return part

# The rails use warm paper and softer brown shadows. Keep the existing modal
# badges on their own color scheme.
func wood_inset(parent: Control, rect: Rect2, fill: Color, rim: Color = WOOD_RIM, radius: int = 9) -> Panel:
	var part := panel(parent, rect, fill, rim, radius)
	var face := box(fill, rim, radius, true)
	face.shadow_color = Color("#6b432749")
	face.shadow_size = 3
	face.shadow_offset = Vector2(0, 1)
	part.add_theme_stylebox_override("panel", face)
	flat(part, Rect2(7, 2, rect.size.x - 14, 1), Color("#fff9e3b8"))
	return part

func hud_tool_card(parent: Control, rect: Rect2, title: String, action: Callable, artfile: String, tooltip: String, amount: bool = true) -> Button:
	var card := button(parent, rect, "", action)
	card.toggle_mode = amount
	card.accessibility_name = title
	card.tooltip_text = tooltip
	card.set_meta(&"tool_title", title)
	card.set_meta(&"tool_help", tooltip)
	card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var fill: Color = {
			"normal": Color("#f1dab9"), "hover": Color("#fff2db"), "pressed": Color("#deb488"),
			"hover_pressed": Color("#e8bf95"), "disabled": Color("#e6d5bd"),
		}[state]
		var rim := Color("#996037") if state in ["pressed", "hover_pressed"] else WOOD_RIM
		if state == "disabled":
			rim = Color("#b6a084")
		var face := box(fill, rim, 10, true)
		face.shadow_color = Color("#633b256b")
		face.shadow_size = 4
		face.shadow_offset = Vector2(0, 2)
		face.set_border_width_all(2 if state in ["pressed", "hover_pressed"] else 1)
		card.add_theme_stylebox_override(state, face)
	var bevel := panel(card, Rect2(4, 4, rect.size.x - 8, rect.size.y - 8),
		Color.TRANSPARENT, Color("#fff7df95"), 8)
	bevel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flat(card, Rect2(10, 4, rect.size.x - 20, 1), Color("#fff8e2d9"))
	var focus_ring := box(Color.TRANSPARENT, Color("#86512d"), 11)
	focus_ring.set_border_width_all(2)
	focus_ring.set_expand_margin_all(1)
	card.add_theme_stylebox_override("focus", focus_ring)
	var icon_width := minf(54.0, rect.size.x - 8.0)
	var icon := picture(card, Rect2((rect.size - Vector2.ONE * icon_width) * .5, Vector2.ONE * icon_width), artfile)
	icon.name = "ToolIcon"
	if artfile == "palace-ui-back.png":
		icon.self_modulate = Color("#80532f")
	if amount:
		for i in 3:
			var dot := panel(card, Rect2(rect.size.x - 10.0 - i * 6.0, rect.size.y - 10.0, 4.0, 4.0),
				Color("#9c633e"), Color("#fff2d6"), 2)
			dot.name = "ToolDot%d" % i
	return card

func refresh_hud_tool(card: Button, _caption: String, remaining: int, active: bool) -> void:
	var icon := card.get_node("ToolIcon") as TextureRect
	icon.modulate.a = .51 if remaining <= 0 else 1.0
	for i in 3:
		var dot := card.get_node("ToolDot%d" % i) as Panel
		dot.visible = i < remaining
	var title: String = card.get_meta(&"tool_title")
	var note := "مانده: " + fa(remaining)
	card.tooltip_text = str(card.get_meta(&"tool_help")) + "  ·  " + note
	card.accessibility_name = title + "، " + note + ("، انتخاب شده" if active else "")
	card.set_pressed_no_signal(active)

func album_corners(parent: Control, rect: Rect2) -> void:
	var corners := Palette.Corners.new()
	corners.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place(corners, parent, rect)


func garden_action(node: Button, home_play := false) -> void:
	var art := preload("res://assets/velvet-play.webp") if home_play else preload("res://assets/velvet-action.webp")
	for state in ["normal", "hover", "pressed"]:
		var face := StyleBoxTexture.new()
		face.texture = art
		face.modulate_color = Color.WHITE if state == "normal" else (Color(1.16, 1.16, 1.16) if state == "hover" else Color(.77, .87, .87))
		node.add_theme_stylebox_override(state, face)
	node.add_theme_color_override("font_outline_color", Color("#32100e"))
	node.add_theme_constant_override("outline_size", 4)

func garden_art(parent: Control, rect: Rect2, texture: Texture2D) -> TextureRect:
	var art := picture(parent, rect, "")
	art.texture = texture
	art.stretch_mode = TextureRect.STRETCH_SCALE
	return art

func album_style(node: Button, accent: bool, paper: bool = false) -> void:
	var fill := Color("#648e15") if accent else (Color("#63253c") if paper else Color("#63253c"))
	var ink := Palette.LINEN
	for state in ["normal", "hover", "pressed"]:
		var color := fill
		if state == "hover":
			color = fill.lightened(.12)
		elif state == "pressed":
			color = fill.darkened(.19)
		var face := box(color, Color("#dbad76") if accent or not paper else Color("#bf956a"), 15, state == "normal")
		face.border_width_bottom = 3 if state != "pressed" else 1
		face.content_margin_left = 7
		face.content_margin_right = 7
		node.add_theme_stylebox_override(state, face)
		var font_key: String = "font_color" if state == "normal" else "font_" + state + "_color"
		node.add_theme_color_override(font_key, ink)
	node.add_theme_color_override("font_focus_color", ink)
	node.remove_theme_constant_override("outline_size")
	node.add_theme_stylebox_override("disabled", box(Color("#e1d3bc") if paper else Color("#554641"), Color("#a78e74"), 8))
	node.add_theme_color_override("font_disabled_color", Color("#6a594a") if paper else Color("#deceb3"))
	if accent:
		garden_action(node)


func album_button(parent: Control, rect: Rect2, caption: String, action: Callable, icon: String = "", accent := false) -> Button:
	var node := button(parent, rect, caption, action, accent)
	node.add_theme_font_size_override("font_size", 15)
	if not icon.is_empty():
		var emblem := Palette.Emblem.new()
		emblem.kind = icon
		emblem.ink = Palette.LINEN
		emblem.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if not caption.is_empty():
			node.text_direction = Control.TEXT_DIRECTION_RTL
			node.alignment = HORIZONTAL_ALIGNMENT_RIGHT
			for state in ["normal", "hover", "pressed", "disabled"]:
				var face := node.get_theme_stylebox(state).duplicate()
				face.content_margin_right = 39
				node.add_theme_stylebox_override(state, face)
		var x := rect.size.x - 33.0 if not caption.is_empty() else (rect.size.x - 24.0) * .5
		place(emblem, node, Rect2(x, (rect.size.y - 24.0) * .5, 24, 24))
	return node


func arrive(node: Control) -> void:
	if rapid or DisplayServer.get_name() == "headless":
		return
	node.modulate.a = .0
	var original := node.position
	node.position.y += 14
	var tween := node.create_tween().set_parallel(true)
	tween.tween_property(node, "position", original, .32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(node, "modulate:a", 1.0, .28)

func show_dialog(title: String, body: String, action_text: String = "", action: Callable = Callable(), on_close: Callable = Callable(),
	height: float = 265.0, width: float = 372.0, closable: bool = true) -> Panel:
	_reset_hint_idle()
	down_cell = -1
	close_dialog(false)
	after_close = on_close
	overlay = Control.new()
	overlay.z_index = 10
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	place(overlay, self, Rect2(0, 0, WIDTH, HEIGHT))
	overlay_shade = flat(overlay, Rect2(0, 0, WIDTH, HEIGHT), Color("#240816"))
	var bakery := picture(overlay_shade, Rect2(0, 0, WIDTH, HEIGHT), "", true)
	bakery.texture = preload("res://assets/velvet-bakery.webp")
	bakery.modulate = Color(.72, .62, .60)
	bakery.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layout_screen()
	var bounds := Rect2((WIDTH-width)*.5, (HEIGHT-height)*.5, width, height)
	var card := panel(overlay, bounds, Color("#fff3dc"), Color("#ba9657"), 17)
	card.set_meta("paper_menu", true)
	card.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	garden_art(card, Rect2(-15, -13, width + 30, height + 28), preload("res://assets/velvet-frame.webp"))
	if not title.is_empty():
		var plaque_width := minf(270.0, width - 95.0)
		garden_art(card, Rect2((width - plaque_width) * .5, -23, plaque_width, 88), preload("res://assets/velvet-title.webp"))
		var heading := label(card, Rect2(75, 12, width - 150, 36), title, 22, GOLD)
		heading.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	if closable:
		var dismiss := button(card, Rect2(width - 49, 17, 40, 40), "", close_dialog)
		for state in ["normal", "hover", "pressed"]:
			dismiss.add_theme_stylebox_override(state, StyleBoxEmpty.new())
		var rim := box(Color("#541a32"), Color("#f9d38c"), 22, true)
		for state in ["normal", "hover", "pressed"]:
			dismiss.add_theme_stylebox_override(state, rim)
		dismiss.text = "×"
		dismiss.add_theme_font_size_override("font_size", 25)
		dismiss.accessibility_name = "بستن"
	if not body.is_empty():
		wrap_label(card, Rect2(24, 66, width - 48, 76), body, 16)
	if not action_text.is_empty():
		var action_width := minf(288.0, width - 68.0)
		var act := button(card, Rect2((width - action_width) * .5, height - 69, action_width, 55), action_text, func():
			close_dialog(false)
			if action.is_valid():
				action.call(), true)
		act.add_theme_font_size_override("font_size", 22)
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
	_reset_hint_idle()
	var callback := after_close
	after_close = Callable()
	overlay.hide()
	overlay.queue_free()
	overlay = null
	overlay_shade = null
	if is_instance_valid(view):
		view.process_mode = Node.PROCESS_MODE_INHERIT
	if run_callback and callback.is_valid():
		callback.call()

func stage_brief(index: int) -> void:
	if loading or index < 0 or index != int(progress.level):
		return
	var level: Dictionary = level_data(index)
	var resume_game: bool = checkpoint_matches_layout(index)
	var picks: Array[int] = []
	var card := show_dialog("مرحلهٔ "+fa(index+1)+"  ·  "+str(level.title), "", "ادامهٔ مرحله" if resume_game else "شروع مرحله",
		func(): enter_stage(index, picks), Callable(), 333, 540)
	var visit := ProvinceTour.for_stage(index)
	var brief_subtitle := str(visit.province) + "  ·  " + str(visit.place) + "  ·  " + difficulty_name(index)
	label(card, Rect2(25, 61, 490, 24), brief_subtitle, 14, GOLD)
	var objectives: Array[Dictionary] = []
	for key: String in level.goals:
		objectives.append({"art": candy_texture(int(key), index), "count": int(level.goals[key]), "title": NAMES[candy_style(int(key), index)]})
	if not level.get("ice",[]).is_empty():
		objectives.append({"art": "frozen-slot.svg", "count": level.ice.size(), "title": "یخ‌زدگی"})
	if not level.get("sand", []).is_empty():
		objectives.append({"art":"obstacle-black-sand.svg", "count":Board.COUNT - level.get("holes", []).size() - level.sand.size(), "title":"خانهٔ باقی‌مانده برای پخش شن سیاه"})
	var challenge: Dictionary = level.get("obstacle", {})
	var obstacle_kind: String = challenge.get("kind", "")
	var authored := Obstacles.initial(level)
	var crate_count := 0
	for entry in authored.values():
		if entry.kind == "crate":
			crate_count += 1
	if crate_count > 0:
		objectives.append({"art": Obstacles.art("crate"), "count":crate_count, "title":Obstacles.NAMES.crate})
	if not obstacle_kind.is_empty() and obstacle_kind != "crate":
		objectives.append({"art": Obstacles.art(obstacle_kind), "count":challenge.cells.size(), "title":Obstacles.NAMES[obstacle_kind]})
	var tip_kind := obstacle_kind if not obstacle_kind.is_empty() else ("crate" if crate_count > 0 else "")
	var authored_tip: String = level.get("intro", "")
	if authored_tip.is_empty() and not tip_kind.is_empty():
		authored_tip = Obstacles.HELP[tip_kind]
	if not authored_tip.is_empty():
		wrap_label(card, Rect2(28,224,484,40), authored_tip, 12, INK)
	panel(card, Rect2(24, 84, 242, 130), Color("#521c32"), Color("#c08a51"), 17)
	label(card, Rect2(32, 90, 225, 28), "هدف‌های مرحله", 16, GOLD)
	for i in objectives.size():
		var objective := objectives[i]
		var columns := mini(4, objectives.size())
		var x := 145.0 + (i % columns - (columns - 1)*.5)*52.0
		var token := panel(card, Rect2(x-24, 118 + (i / 4) * 47, 48, 45), Color("#f4dfc6"), Color("#e8b88b"), 12)
		token.mouse_filter = Control.MOUSE_FILTER_PASS
		token.tooltip_text = objective.title
		if objective.art.is_empty():
			label(token, Rect2(6, 1, 44, 34), "❄", 25, Color("#167b9c"))
		else:
			picture(token, Rect2(11, 2, 26, 26), objective.art)
		label(token, Rect2(0, 27, 48, 17), fa(objective.count), 16, Color("#64303b"))
	if resume_game:
		label(card, Rect2(277, 110, 228, 70), "مرحله از همون حرکت ذخیره‌شده ادامه پیدا می‌کنه.", 14, GOLD)
		return
	panel(card, Rect2(274, 84, 242, 130), Color("#521c32"), Color("#c08a51"), 17)
	var title := label(card, Rect2(279, 90, 232, 29), "قدرتی‌های شروع  ·  از هر مدل یکی", 13, GOLD)
	title.name = "StarterChooserTitle"
	for slot in PowerBank.KINDS.size():
		var kind: int = PowerBank.KINDS[slot]
		var x := 282 + (PowerBank.KINDS.size() - 1 - slot) * 75
		var count := PowerBank.remaining(progress.power_bank, kind)
		var option := button(card, Rect2(x, 125, 68, 72), "", Callable())
		option.name = "StarterPower" + str(kind)
		option.toggle_mode = true
		option.disabled = count <= 0
		var category := starter_power_name(kind)
		option.accessibility_name = category + "، موجودی " + fa(count)
		option.tooltip_text = category + "  ·  موجودی " + fa(count)
		if kind == PowerBank.ROCKET:
			option.tooltip_text += "  ·  جهت موشک هنگام ورود تعیین می‌شود"
		var art := picture(option, Rect2(14, 6, 40, 40), POWER_FILES[kind])
		if kind == 3:
			attach_bomb_fuse(art, 7)
		art.modulate.a = .40 if count <= 0 else 1.0
		var badge := panel(option, Rect2(47, 3, 17, 16), Color("#5b376a"), Color("#aa7f55"), 7)
		var counter := label(badge, Rect2(0, 0, 19, 15), fa(count), 10, CREAM)
		counter.name = "Stock"
		label(option, Rect2(0, 47, 68, 20), category, 14, CREAM)
		option.toggled.connect(func(on: bool):
			if on:
				picks.append(kind)
			else:
				picks.erase(kind)
			title.text = "قدرتی‌های شروع  ·  " + (fa(picks.size()) + " انتخاب شد" if not picks.is_empty() else "از هر مدل یکی"))


func starter_power_name(kind: int) -> String:
	return "موشک" if kind == PowerBank.ROCKET else POWER_NAMES[kind]


func help() -> void:
	if busy:
		return
	show_dialog("چطور بازی کنم؟", "سه مهرهٔ هم‌شکل را جور کن. چهار مهره در یک خط موشک، پنج مهره بمب رنگی، تقاطع بمب، و چهار مهره در یک مربع کایت می‌دهد. سکه‌ها رو می‌تونی برای حرکت اضافه یا بستهٔ ابزار خرج کنی.", "فهمیدم", close_dialog, Callable(), 265)

func difficulty_name(index: int) -> String:
	return {"easy":"آسان", "normal":"معمولی", "hard":"سخت", "expert":"فوق‌سخت"}.get(level_data(index).get("difficulty", "normal"), "معمولی")

func enter_stage(index: int, starter: Variant = [], resume: bool = true) -> void:
	if loading or index < 0 or index != int(progress.level):
		return
	sync_rewards()
	if not test_mode and int(progress.events.lives) <= 0 and not (resume and checkpoint_matches_layout(index)):
		show_dialog("جان‌ها تمام شد", "زمان تا جان بعدی " + fa(minutes_to_life()) + " دقیقه", "بازگشت به منو", go_home)
		return
	if rapid:
		start_level(index, starter, resume)
		return
	loading = true
	var card := show_dialog("مرحلهٔ " + fa(index+1), "", "", Callable(), Callable(), 214, 372, false)
	for i in 3:
		picture(card, Rect2(77 + i * 75, 58, 66, 66), candy_texture(i, index))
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

func start_level(index: int, starter: Variant = [], resume: bool = true) -> void:
	if index < 0 or (not test_mode and index != int(progress.level)):
		return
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
	_reset_hint_idle()
	stage_combo_reward = 0
	var deliveries := {}
	if not (resume and restore_checkpoint(index, level)):
		# A failed restore may have touched the board; regenerate cleanly.
		board.create(level)
		var requested: Array = starter if starter is Array else ([starter] if starter is int and starter > 0 else [])
		deliveries = plant_starter_powers(requested)
		if index == int(progress.level):
			checkpoint.clear()
	hammer_active = false
	selected = -1
	busy = false
	done = false
	down_cell = -1
	new_view()
	target_signature.clear()
	save_checkpoint()

	# Level, moves and goals share the left rail so the board stays clear.
	var objectives := ornamented_rail(view, Rect2(LEFT_RAIL_X, HUD_RAIL_Y, RAIL_WIDTH, HUD_RAIL_HEIGHT))
	objectives.name = "PuzzleObjectiveRail"
	var stage_header := wood_inset(objectives, Rect2(8, 25, 64.5, 43), WOOD_LABEL, WOOD_RIM, 9)
	stage_header.name = "PuzzleStageBadge"
	label(stage_header, Rect2(0, 3, 64.5, 22), "مرحلهٔ " + fa(index + 1), 13, WOOD_DARK)
	var best_stars := clampi(int(progress.stars.get(index, 1 if progress.scores.has(index) else 0)), 0, 3)
	label(stage_header, Rect2(0, 24, 64.5, 15), "★".repeat(best_stars) + "☆".repeat(3 - best_stars), 11, Color("#80532d"))
	var countdown := wood_inset(objectives, Rect2(8, 76, 64.5, 59), WOOD_PAPER, WOOD_RIM, 9)
	countdown.name = "PuzzleMovesBadge"
	moves_label = label(countdown, Rect2(0, 0, 64.5, 38), "", 29, WOOD_DARK)
	label(countdown, Rect2(0, 36, 64.5, 18), "حرکت مانده", 11, WOOD_DARK)
	label(objectives, Rect2(8, 141, 64.5, 20), "هدف‌ها", 14, WOOD_DARK)
	target_strip = GridContainer.new()
	target_strip.name = "PuzzleTargetStrip"
	target_strip.columns = 1
	target_strip.add_theme_constant_override("v_separation", 2)
	target_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place(target_strip, objectives, Rect2(11, 165, 58, 145))
	var score_plate := wood_inset(objectives, Rect2(9, 313, 62.5, 34), WOOD_LABEL, WOOD_RIM, 8)
	label(score_plate, Rect2(0, 2, 62.5, 15), "امتیاز", 10, WOOD_DARK)
	score_label = label(score_plate, Rect2(0, 15, 62.5, 17), "", 14, WOOD_DARK)

	var bed := BoardBed.new()
	bed.name = "PuzzleBoardBed"
	bed.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bed.holes = board.blocked.duplicate()
	place(bed, view, Rect2(GRID_X, GRID_Y, GRID_WIDTH, GRID_HEIGHT))
	tiles.clear()
	gems.clear()
	frosts.clear()
	sand_layers.clear()
	obstacle_marks.clear()
	obstacle_hp.clear()
	honey_layers.clear()
	for i in Board.COUNT:
		var x := GRID_X + (i % Board.COLS) * STEP
		@warning_ignore("integer_division")
		var y := GRID_Y + (i / Board.COLS) * STEP
		var tile := button(view, Rect2(x, y, TILE_SIZE, TILE_SIZE), "", func(): choose(i))
		tile.visible = not board.blocked.has(i)
		tiles.append(tile)
		var sand_back := flat(tile, Rect2(-2, -2, STEP + 1, STEP + 1), Color("#232124"))
		sand_back.name = "SandBacking"
		var sand := picture(tile, Rect2(-2, -2, STEP + 1, STEP + 1), "obstacle-black-sand.svg")
		sand.hide()
		sand_layers.append(sand)
		var honey := picture(tile, Rect2(0, 0, TILE_SIZE, TILE_SIZE), "obstacle-honey.svg")
		honey.hide()
		honey_layers.append(honey)
		var gem := picture(tile, Rect2(GEM_PAD, GEM_PAD, GEM_SIZE, GEM_SIZE), "")
		gem.pivot_offset = Vector2.ONE * GEM_SIZE * .5
		gems.append(gem)
		var frost := picture(tile, Rect2(0, 0, TILE_SIZE, TILE_SIZE), "frozen-slot.svg")
		frosts.append(frost)
		obstacle_marks.append(picture(tile, Rect2(2, 2, 17, 17), ""))
		obstacle_hp.append(label(tile, Rect2(TILE_SIZE - 16, 0, 15, 16), "", 10, GOLD))
		obstacle_hp.back().add_theme_color_override("font_outline_color", Color("#20342b"))
		obstacle_hp.back().add_theme_constant_override("outline_size", 4)
	sugar_layer = Control.new()
	sugar_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place(sugar_layer, view, Rect2(0, 0, WIDTH, HEIGHT))
	var tools := ornamented_rail(view, Rect2(RIGHT_RAIL_X, HUD_RAIL_Y, RAIL_WIDTH, HUD_RAIL_HEIGHT))
	tools.name = "PuzzleToolRail"
	var card_x := (RAIL_WIDTH - HUD_ICON_CARD) * .5
	hammer_button = hud_tool_card(tools, Rect2(card_x, 26, HUD_ICON_CARD, HUD_ICON_CARD), "چکش", toggle_hammer, "palace-ui-hammer.png",
		"چکش: یک مهره را بشکن.")
	hammer_button.name = "PuzzleHammerTool"
	hand_button = hud_tool_card(tools, Rect2(card_x, 93, HUD_ICON_CARD, HUD_ICON_CARD), "دست", toggle_free_swap, "palace-ui-hand.png",
		"دست: دو مهره را آزاد جابه‌جا کن.")
	hand_button.name = "PuzzleHandTool"
	tool_button = hud_tool_card(tools, Rect2(card_x, 160, HUD_ICON_CARD, HUD_ICON_CARD), "جعبه‌ابزار", show_tools, "palace-ui-chest.png",
		"ابزارهای کمکی و راهنمای قدرتی‌ها", false)
	tool_button.name = "PuzzleToolbox"
	hint_button = hud_tool_card(tools, Rect2(card_x, 227, HUD_ICON_CARD, HUD_ICON_CARD), "سرنخ", show_hint, "palace-ui-hint.png",
		"سرنخ: یک حرکت مناسب رو نشون بده.", false)
	hint_button.name = "PuzzleManualHint"
	var tip := wood_inset(tools, Rect2(8, 294, 64.5, 58), WOOD_PAPER, WOOD_RIM, 10)
	tip.clip_contents = true
	notice = wrap_label(tip, Rect2(3, 2, 58.5, 53), "", 10, WOOD_DARK)
	notice.add_theme_constant_override("line_spacing", -2)
	notice.max_lines_visible = 3
	notice.text_overrun_behavior = TextServer.OVERRUN_TRIM_WORD_ELLIPSIS
	back_button = hud_tool_card(view, Rect2(LEFT_RAIL_X, 436, 56, 56), "منو", confirm_leave_stage,
		"palace-ui-back.png", "بازگشت به منوی اصلی", false)
	back_button.name = "PuzzleMenuFooter"
	var help_button := hud_tool_card(view, Rect2(RIGHT_RAIL_X, 436, 56, 56), "راهنما", help,
		"palace-ui-help.png", "راهنمای بازی", false)
	help_button.name = "PuzzleHelpFooter"
	var quick_audio := add_audio_toggles(view, Vector2(LEFT_RAIL_X, 4), 46)
	quick_audio.name = "PuzzleBoardAudioToggles"
	layout_screen()
	render_board()
	message("جعبه‌ها با دو ضربه خرد می‌شن." if board.bricks.size() else "برای جورکردن، یک مهره را به کنار بکش.")
	if moves == 0:
		done = true
		render_board()
		show_out_of_moves()
		return
	var challenge_kind: String = level.get("obstacle", {}).get("kind", "")
	if not challenge_kind.is_empty():
		message(Obstacles.HELP[challenge_kind])
	if not str(level.get("intro", "")).is_empty():
		message(str(level.intro))
	elif index == 0 and int(progress.level) == 0:
		message("اگه گیر کردی، پنج ثانیه صبر کن تا دو مهره تکون بخورن.")
	if not rapid and not deliveries.is_empty():
		animate_starter_delivery(deliveries)

func plant_starter_powers(requested: Array) -> Dictionary:
	if requested.is_empty():
		return {}
	var cells: Array[int] = []
	var reserve: Array[int] = []
	for index in Board.COUNT:
		if board.cells[index] < 0 or board.specials[index] != 0:
			continue
		if not board.obstacles.has(index) and board.frost[index] == 0:
			cells.append(index)
		else:
			reserve.append(index)
	# Testable across seeded boards, but separate from the gameplay RNG.
	var chooser := RandomNumberGenerator.new()
	chooser.seed = board.rng.state ^ 0x0B774512
	_shuffle_starter_cells(cells, chooser)
	_shuffle_starter_cells(reserve, chooser)
	cells.append_array(reserve)
	if cells.is_empty():
		return {}
	var claimed: Array[int] = PowerBank.redeem(progress.power_bank, requested)
	var deliveries := {}
	for i in mini(claimed.size(), cells.size()):
		var index: int = cells[i]
		var kind: int = claimed[i]
		# Draw independently from the board RNG. A saved board keeps the
		# delivered direction, but fresh boards get a fair 50/50 roll.
		if kind == PowerBank.ROCKET:
			kind = chooser.randi_range(1, 2)
		board.specials[index] = kind
		deliveries[index] = kind
	# All installed layouts have room; defend against narrower future boards.
	for i in range(cells.size(), claimed.size()):
		var key := str(claimed[i])
		progress.power_bank.stock[key] += 1
	return deliveries

func _shuffle_starter_cells(cells: Array[int], chooser: RandomNumberGenerator) -> void:
	for i in range(cells.size() - 1, 0, -1):
		var j := chooser.randi_range(0, i)
		var temp := cells[i]
		cells[i] = cells[j]
		cells[j] = temp

func animate_starter_delivery(deliveries: Dictionary) -> void:
	busy = true
	render_board()
	var landing := create_tween().set_parallel(true)
	var order := 0
	for index: int in deliveries:
		var kind: int = deliveries[index]
		gems[index].hide()
		var home := tile_center(index)
		var half := Vector2.ONE * GEM_SIZE * .5
		var flier := picture(sugar_layer, Rect2(home - half - Vector2(0, 108), half * 2.0), POWER_FILES[kind])
		flier.name = "StarterDelivery" + str(index)
		flier.pivot_offset = half
		flier.scale = Vector2.ONE * .60
		flier.modulate.a = 0.0
		flier.rotation = -.36
		flier.z_index = 7
		var delay := order * .055
		var duration := .34
		var final_rotation := 0.0
		landing.tween_property(flier, "position", home - half, duration).set_delay(delay).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
		landing.tween_property(flier, "modulate:a", 1.0, .13).set_delay(delay)
		landing.tween_property(flier, "rotation", final_rotation, duration).set_delay(delay).set_trans(Tween.TRANS_CUBIC)
		landing.tween_property(flier, "scale", Vector2.ONE * 1.13, duration).set_delay(delay)
		landing.tween_property(flier, "scale", Vector2.ONE, .12).from(Vector2.ONE * 1.13).set_delay(delay + duration).set_trans(Tween.TRANS_BACK)
		palace_flash("power_charge", home, POWER_INK[kind], 30, .32, delay + duration)
		landing.tween_callback(func():
			if is_instance_valid(flier):
				flier.queue_free()
			gems[index].show()).set_delay(delay + duration + .12)
		order += 1
	await landing.finished
	busy = false
	render_board()
	_reset_hint_idle()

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
	if not progress.stars.is_empty():
		achievements.append("اولین پیروزی")
	if int(progress.level) >= 50:
		achievements.append("پنجاه مرحله")
	if int(progress.level) >= 150:
		achievements.append("صد و پنجاه مرحله")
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

func play_audio(kind: String, haptic_only: bool = false) -> void:
	if is_instance_valid(audio):
		audio.cue(kind, progress.options, haptic_only)

func play_round_foley(event: Dictionary) -> void:
	if is_instance_valid(foley) and bool(progress.options.get("sound", true)):
		foley.cue(event.kind, event.gain, event.pitch)

func audio_enabled(kind: String) -> bool:
	return bool(progress.options.get(kind, kind != "music"))

func add_audio_toggles(parent: Control, at: Vector2, edge: float, row_width := 0.0) -> Control:
	var strip := Control.new()
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place(strip, parent, Rect2(at, Vector2(edge * 2.0 + 7, edge)))
	for i in 2:
		var kind: String = ["music", "sound"][i]
		var item := AudioToggle.new()
		item.name = "PuzzleMusicToggle" if kind == "music" else "PuzzleSfxToggle"
		item.velvet_row = row_width > 0.0
		var bounds := Rect2(0, float(i) * (edge + 8), row_width, edge) if item.velvet_row else Rect2(float(i) * (edge + 7), 0, edge, edge)
		place(item, strip, bounds)
		item.setup(kind, audio_enabled(kind), toggle_audio_option.bind(kind))
		item.set_meta("puzzle_audio_kind", kind)
		audio_toggles.append(item)
	_prune_audio_toggles()
	return strip

func _prune_audio_toggles() -> void:
	for i in range(audio_toggles.size() - 1, -1, -1):
		if not is_instance_valid(audio_toggles[i]):
			audio_toggles.remove_at(i)

func toggle_audio_option(kind: String) -> void:
	if kind not in ["music", "sound"]:
		return
	progress.options[kind] = not audio_enabled(kind)
	if is_instance_valid(audio):
		audio.settings(progress.options)
	if kind == "sound" and not audio_enabled("sound") and is_instance_valid(foley):
		foley.stop_all()
	_prune_audio_toggles()
	for item in audio_toggles:
		var item_kind := str(item.get_meta("puzzle_audio_kind"))
		item.set_audio_enabled(audio_enabled(item_kind))
	save_progress()

func audio_menu() -> void:
	var card := show_dialog("تنظیمات", "", "", Callable(), Callable(), 333, 500)
	add_audio_toggles(card, Vector2(59, 76), 54, 382)
	var enabled := bool(progress.options.get("haptic", true))
	button(card, Rect2(59, 210, 187, 39), "لرزش گوشی  ·  "+("روشن" if enabled else "خاموش"), func():
		progress.options.haptic = not enabled
		save_progress()
		audio_menu())
	button(card, Rect2(254, 210, 187, 39), "نمایش  ·  "+("تمام‌صفحه" if is_fullscreen() else "پنجره‌ای"), func():
		toggle_fullscreen()
		audio_menu())
	button(card, Rect2(135, 258, 230, 37), "گزارش آخرین خروج", show_exit_report)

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

func toggle_free_swap() -> void:
	if busy or done or int(tools_left.get("swap", 0)) <= 0:
		return
	if tool_mode != "swap":
		select_tool("swap")
		return
	tool_mode = ""
	selected = -1
	render_board()
	message("دست کنار گذاشته شد.")

func select_tool(key: String) -> void:
	close_dialog(false)
	if tools_left.get(key, 0) <= 0:
		return
	tool_mode = key
	hammer_active = false
	selected = -1
	_reset_hint_idle()
	render_board()
	message("دو مهره را انتخاب کن." if key == "swap" else "خانه‌ای از سطر یا ستون مورد نظر را انتخاب کن.")

func show_power_guide() -> void:
	if busy:
		return
	var card := show_dialog("صندوق قدرتی‌ها", "", "فهمیدم", close_dialog, Callable(), 345, 420)
	var files := [POWER_FILES[1], POWER_FILES[3], POWER_FILES[4], POWER_FILES[5]]
	var captions := ["چهار در خط", "تقاطع", "چهار در مربع", "پنج در خط"]
	for i in files.size():
		var x := 23 + i * 94
		if i == 0:
			picture(card, Rect2(x + 4, 67, 45, 45), POWER_FILES[1])
			picture(card, Rect2(x + 46, 67, 45, 45), POWER_FILES[2])
		else:
			var art := picture(card, Rect2(x + 19.5, 61, 55, 55), files[i])
			if i == 1:
				attach_bomb_fuse(art, 11)
		label(card, Rect2(x, 118, 94, 29), captions[i], 12, INK)
	var recipes := hud_inset(card, Rect2(21, 153, 378, 117), Color("#e9d8b7"), Color("#ba9657"), 12)
	for i in 4:
		var recipe: String = ["دو موشک: یک سطر و یک ستون", "بمب و موشک: سه سطر و سه ستون",
			"دو بمب: انفجار کل صفحه", "کایت با بمب یا موشک: بمب روی یکی از هدف‌ها"][i]
		label(recipes, Rect2(7, 6 + i * 26, 364, 24), recipe, 14, INK)

func attach_bomb_fuse(gem: TextureRect, phase: int) -> BombFuseEffect:
	# A square art rect keeps the ember over the same point in every view.
	var fuse := BombFuseEffect.new()
	fuse.name = "BombFuse"
	gem.add_child(fuse)
	fuse.setup(gem.size.x, phase)
	return fuse

func set_tile_fuse(index: int, lit: bool) -> void:
	var gem := gems[index]
	var fuse := gem.get_node_or_null("BombFuse") as BombFuseEffect
	if lit and fuse == null:
		fuse = attach_bomb_fuse(gem, index)
	if fuse != null:
		fuse.set_enabled(lit)

func set_tile_power_shine(index: int, kind: int) -> void:
	var gem := gems[index]
	var shimmer := gem.get_node_or_null("PowerIdleShine") as PowerIdleShine
	if shimmer == null and kind in [1, 2, 4, 5]:
		shimmer = PowerIdleShine.new()
		shimmer.name = "PowerIdleShine"
		gem.add_child(shimmer)
	if shimmer != null:
		shimmer.configure(kind, index, GEM_SIZE)

func render_board() -> void:
	moves_label.text = fa(moves)
	score_label.text = fa(score)
	var level: Dictionary = level_data(active_level)
	var challenge_kind: String = level.get("obstacle", {}).get("kind", "")
	var remaining: int = board.obstacle_count(challenge_kind) if not challenge_kind.is_empty() else 0
	var crates: int = board.obstacle_count("crate")
	var sand_remaining: int = maxi(0, board.sand_goal() - board.sand_count())
	var signature: Array = [goals.duplicate(), board.ice_left(), crates, remaining, sand_remaining]
	if signature != target_signature:
		target_signature = signature
		for node in target_strip.get_children():
			target_strip.remove_child(node)
			node.queue_free()
		for key: String in goals:
			add_target(candy_texture(int(key)), int(goals[key]))
		if not level_data(active_level).get("ice", []).is_empty():
			add_target("frozen-slot.svg", board.ice_left())
		if board.sand_goal() > 0:
			add_target("obstacle-black-sand.svg", sand_remaining)
		var had_crates := false
		for entry in Obstacles.initial(level).values():
			had_crates = had_crates or entry.kind == "crate"
		if had_crates:
			add_target(Obstacles.art("crate"), crates)
		if not challenge_kind.is_empty() and challenge_kind != "crate":
			add_target(Obstacles.art(challenge_kind), remaining)
	for i in Board.COUNT:
		if board.blocked.has(i):
			continue
		var kind: int = board.specials[i]
		var brick: bool = board.bricks.has(i)
		var tray: bool = board.trays.has(i)
		var obstacle: Dictionary = board.obstacles.get(i, {})
		var obstacle_kind: String = obstacle.get("kind", "tray" if tray else "")
		var selected_now := i == selected
		var show_power := kind > 0 and not brick and not tray
		set_tile_fuse(i, show_power and kind == 3)
		set_tile_power_shine(i, kind if show_power else 0)
		@warning_ignore("integer_division")
		var checker := ((i / Board.COLS) + i % Board.COLS) % 2
		var tint := Color("#e8cca2") if selected_now else (Color("#b7a795") if checker == 0 else Color("#ae9d8b"))
		var border := Color("#e9b966") if selected_now else Color("#a08f7e")
		if show_power:
			tint = POWER_TILES[kind].lightened(.20) if selected_now else POWER_TILES[kind]
			border = GOLD if selected_now else POWER_TILE_EDGES[kind]
		var style_key := str(tint) + str(border) + str(show_power)
		if not tile_styles.has(style_key):
			var base := box(tint, border, 7)
			if show_power:
				base.set_border_width_all(2)
				base.shadow_color = Color(border, .25)
				base.shadow_size = 3
				base.shadow_offset = Vector2.ZERO
			tile_styles[style_key] = [base, box(tint.lightened(.08), border, 7), box(tint, border, 7)]
		var styles: Array = tile_styles[style_key]
		if tiles[i].get_theme_stylebox("normal") != styles[0]:
			tiles[i].add_theme_stylebox_override("normal", styles[0])
			tiles[i].add_theme_stylebox_override("hover", styles[1])
			tiles[i].add_theme_stylebox_override("pressed", styles[2])
		tiles[i].tooltip_text = Obstacles.NAMES[obstacle_kind] if not obstacle_kind.is_empty() else ("بلوک کاخ" if brick else (POWER_NAMES[kind] if kind else NAMES[candy_style(board.cells[i], active_level)]))
		var file: String = Obstacles.art(obstacle_kind, int(obstacle.get("hp", 2))) if tray or (brick and not obstacle_kind.is_empty()) else ("palace-piece-8.webp" if brick else (candy_texture(board.cells[i]) if kind == 0 else POWER_FILES[kind]))
		gems[i].texture = texture_asset(file)
		tiles[i].get_node("SandBacking").visible = board.sand.has(i)
		sand_layers[i].visible = board.sand.has(i)
		sand_layers[i].modulate.a = 1.0
		honey_layers[i].visible = obstacle_kind == "honey"
		var mark_visible := not obstacle_kind.is_empty() and obstacle_kind != "honey" and not brick and not tray
		obstacle_marks[i].visible = mark_visible
		if mark_visible:
			obstacle_marks[i].texture = texture_asset(Obstacles.art(obstacle_kind))
		obstacle_hp[i].text = fa(int(obstacle.get("hp", 0))) if int(obstacle.get("hp", 0)) > 1 else ""
		gems[i].position = Vector2.ONE * GEM_PAD
		gems[i].scale = Vector2.ONE
		gems[i].rotation = 0.0 # Each board rocket has its own correctly oriented supplied sprite.
		gems[i].modulate = Color.WHITE
		frosts[i].visible = board.frost[i] > 0
		frosts[i].modulate.a = 1.0 if board.frost[i] > 1 else .82
		if frosts[i].visible:
			tiles[i].tooltip_text = "اول یخ رو بشکن؛ این مهره فعلاً جابه‌جا نمی‌شه."
	back_button.disabled = busy
	hint_button.disabled = busy or done
	hammer_button.disabled = busy or done or hammer == 0
	hand_button.disabled = busy or done or int(tools_left.get("swap", 0)) <= 0
	tool_button.disabled = busy or done
	refresh_hud_tool(hammer_button, "بزن" if hammer_active else "چکش", hammer, hammer_active)
	refresh_hud_tool(hand_button, "انتخاب کن" if tool_mode == "swap" else "دست", int(tools_left.get("swap", 0)), tool_mode == "swap")

func add_target(file: String, left: int) -> void:
	var target := Control.new()
	target.custom_minimum_size = Vector2(58, 22)
	target.mouse_filter = Control.MOUSE_FILTER_IGNORE
	target_strip.add_child(target)
	wood_inset(target, Rect2(0, 0, 58, 22), Color("#f5e1c5"), Color("#bd9974"), 6)
	if file.is_empty():
		label(target, Rect2(0, 0, 24, 22), "❄", 18, Color("#2b6174"))
	else:
		picture(target, Rect2(4, 1, 20, 20), file)
	label(target, Rect2(25, 0, 31, 22), "✓" if left == 0 else fa(left), 15, Color("#3c613d") if left == 0 else WOOD_DARK)

func message(text: String) -> void:
	if is_instance_valid(notice):
		notice.text = text

# Idle hints only animate a suggestion; never swap cells or spend a move.
func _clear_hint_animation() -> void:
	if hint_tween != null:
		hint_tween.kill()
		hint_tween = null
	for pose in hint_gem_poses:
		var gem := pose["gem"] as TextureRect
		if is_instance_valid(gem):
			gem.position = pose["position"]
			gem.rotation = pose["rotation"]
			gem.scale = pose["scale"]
	hint_gem_poses.clear()
	hints.clear()

func _reset_hint_idle() -> void:
	idle_time = 0.0
	if not hint_gem_poses.is_empty():
		_clear_hint_animation()

func _animate_hint() -> void:
	var pair: Array[int] = board.hint_for_goals(goals)
	if pair.size() != 2 or not Board.adjacent(pair[0], pair[1]):
		return
	hints = pair
	var axis := (tiles[pair[1]].position - tiles[pair[0]].position).normalized()
	var nudge := minf(6.0, STEP * .115)
	var lean := deg_to_rad(7.0) * signf(axis.x + axis.y)
	for index in pair:
		var gem: TextureRect = gems[index]
		hint_gem_poses.append({"gem":gem, "position":gem.position, "rotation":gem.rotation, "scale":gem.scale})
	hint_tween = create_tween().set_parallel(true)
	for beat in 4:
		if beat > 0:
			hint_tween.chain()
		var inward := beat % 2 == 0
		for i in 2:
			var pose := hint_gem_poses[i]
			var gem := pose["gem"] as TextureRect
			var direction := 1.0 if i == 0 else -1.0
			var position: Vector2 = pose["position"]
			var rotation: float = pose["rotation"]
			var scale: Vector2 = pose["scale"]
			if inward:
				position += axis * nudge * direction
				rotation += lean * direction
				scale *= 1.055
			var transition := Tween.TRANS_SINE if inward else Tween.TRANS_BACK
			var easing := Tween.EASE_IN_OUT if inward else Tween.EASE_OUT
			hint_tween.tween_property(gem, "position", position, HINT_BEAT).set_trans(transition).set_ease(easing)
			hint_tween.tween_property(gem, "rotation", rotation, HINT_BEAT).set_trans(transition).set_ease(easing)
			hint_tween.tween_property(gem, "scale", scale, HINT_BEAT).set_trans(transition).set_ease(easing)
	hint_tween.finished.connect(func():
		hint_tween = null
		_clear_hint_animation())

func show_hint() -> void:
	if screen != "board" or loading or busy or done or is_instance_valid(overlay):
		return
	_reset_hint_idle()
	if selected >= 0 or hammer_active or not tool_mode.is_empty():
		tool_mode = ""
		selected = -1
		hammer_active = false
		render_board()
	_animate_hint()
	if not hints.is_empty():
		message("این دو مهره رو جابه‌جا کن.")

func toggle_hammer() -> void:
	_reset_hint_idle()
	tool_mode = ""
	hammer_active = not hammer_active
	selected = -1
	render_board()
	message("روی مهره‌ای بزن تا چکش آن را بردارد." if hammer_active else "چکش کنار گذاشته شد.")

func choose(index: int) -> void:
	if busy or done or index < 0 or index >= Board.COUNT or (board.cells[index] < 0 and not ((hammer_active or tool_mode in ["row","column"]) and board.bricks.has(index))):
		return
	_reset_hint_idle()
	if not hammer_active and not tool_mode in ["row", "column"] and not board.swappable(index):
		if board.frost[index] > 0:
			message("اول یخ این خونه رو بشکن.")
		return
	if hammer_active and board.obstacles.get(index, {}).get("kind", "") == "lock":
		message(Obstacles.HELP.lock)
		return
	if tool_mode.is_empty() and not hammer_active and board.specials[index] > 0:
		var now := Time.get_ticks_msec()
		if selected == index and now - last_power_tap <= 420:
			selected = -1
			last_power_tap = -1000
			busy = true
			moves -= 1
			await resolve(board.plan([index], [], goals), true)
			return
		last_power_tap = now
	if tool_mode in ["row", "column"] and tools_left[tool_mode] > 0:
		var forced: Array = []
		for i in Board.COUNT:
			if not board.blocked.has(i) and ((tool_mode == "row" and i/Board.COLS == index/Board.COLS) or (tool_mode == "column" and i%Board.COLS == index%Board.COLS)):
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
		busy = true
		await resolve(board.plan([index], [], goals))
	elif selected >= 0 and Board.adjacent(selected, index):
		await exchange(selected, index)
	else:
		selected = -1 if selected == index else index
		render_board()

func exchange(a: int, b: int) -> void:
	var free_swap: bool = tool_mode == "swap" and tools_left.swap > 0
	if busy or done or a < 0 or b < 0 or a >= Board.COUNT or b >= Board.COUNT or a == b or (not free_swap and not Board.adjacent(a, b)) or board.cells[a] < 0 or board.cells[b] < 0:
		return
	if not board.swappable(a) or not board.swappable(b):
		message("اول یخ این خونه رو بشکن.")
		return
	_reset_hint_idle()
	busy = true
	selected = -1
	render_board()
	var double_power: bool = Board.adjacent(a, b) and board.specials[a] > 0 and board.specials[b] > 0
	var mega_pair: bool = double_power and board.specials[a] == 3 and board.specials[b] == 3
	var combo_plan := {}
	var both_flight_sources_hidden := false
	if double_power:
		# Preview in the post-swap arrangement, but undo it before the first
		# frame. The animation and impact share this exact plan and target.
		board.swap_cells(a, b)
		combo_plan = board.plan([a, b], [b, a], goals)
		board.swap_cells(a, b)
		combo_plan["combo_sources"] = [a, b]
	if not rapid:
		if double_power:
			var first: TextureRect = gems[a]
			var second: TextureRect = gems[b]
			# The visual pair plays over the old positions. No cells/score/moves change until landing.
			first.hide()
			second.hide()
			play_audio("chain")
			var landing := int(combo_plan.get("combo_target", -1))
			if combo_plan.get("combo_kind", "") == "kite_bomb" and landing >= 0:
				var kite_first: bool = board.specials[a] == 4
				await ComboMotion.kite_bomb_flight(sugar_layer, first.texture if kite_first else second.texture, second.texture if kite_first else first.texture,
					second.texture if kite_first else first.texture, tile_center(a if kite_first else b), tile_center(b if kite_first else a), tile_center(landing),
					first.rotation, second.rotation, GEM_SIZE)
				# The two powers are already gone from their source tiles.
				both_flight_sources_hidden = true
			else:
				await ComboPresentation.new().play(sugar_layer, first.texture, second.texture,
					tile_center(a), tile_center(b), first.rotation, second.rotation, GEM_SIZE, mega_pair)
				first.show()
				second.show()
		else:
			await animate_exchange(a, b, .14)
	board.swap_cells(a, b)
	var forced: Array = []
	for index: int in [a, b]:
		if board.specials[index] > 0:
			forced.append(index)
	var plan: Dictionary = combo_plan if double_power else board.plan(forced, [b, a], goals)
	render_board()
	if free_swap:
		tools_left.swap -= 1
		tool_mode = ""
		if not board.has_effect(plan):
			gems[a].show()
			gems[b].show()
			if board.hint().is_empty():
				board.shuffle()
			busy = false
			save_checkpoint()
			render_board()
			return
	if not board.has_effect(plan):
		gems[a].show()
		gems[b].show()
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
	await resolve(plan, not free_swap, true, double_power)
	if both_flight_sources_hidden:
		gems[a].show()
		gems[b].show()
	if first_move and not done:
		message("آفرین! هدف‌ها سمت چپن.")

func animate_exchange(a: int, b: int, time: float) -> void:
	if rapid:
		return
	var motion := create_tween().set_parallel(true)
	var offset: Vector2 = tiles[b].position - tiles[a].position
	for index: int in [a, b]:
		var jewel: TextureRect = gems[index]
		jewel.z_index = 2 if index == a else 1
		var travel := offset if index == a else -offset
		motion.tween_property(jewel, "position", Vector2.ONE * GEM_PAD + travel, time * 1.25).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await motion.finished
	gems[a].z_index = 0
	gems[b].z_index = 0


func resolve(step: Dictionary, spend_turn: bool = false, from_swap: bool = false, double_power: bool = false) -> void:
	var round := 0
	var crafted := 0
	var cleared_honey := false
	while board.has_effect(step) and round < Board.MAX_CASCADE:
		var removed: Dictionary = step.removed
		var goal_tokens := {}
		for creation in step.creations:
			crafted = int(creation.kind)
		for index: int in removed:
			var fruit := str(board.cells[index])
			if int(goals.get(fruit, 0)) > 0 and not goal_tokens.has(fruit):
				goal_tokens[fruit] = index
		var crate_hits := {}
		var honey_hits: Array[int] = []
		for index: int in step.hits:
			var hit_kind: String = board.obstacles.get(index, {}).get("kind", "")
			if hit_kind == "crate":
				crate_hits[index] = removed.has(index)
			elif hit_kind == "honey":
				honey_hits.append(index)
		cleared_honey = cleared_honey or not honey_hits.is_empty()
		var iced_count := {}
		for cell: int in step.get("thawed", {}):
			iced_count[cell] = 1
		var powers := {}
		var candy_cells: Array[int] = []
		for cell: int in removed:
			if board.frost[cell] > 0:
				iced_count[cell] = int(board.frost[cell])
			if board.specials[cell] > 0:
				powers[cell] = int(board.specials[cell])
			if board.cells[cell] >= 0 and not board.obstacles.has(cell) and not iced_count.has(cell) and not powers.has(cell):
				candy_cells.append(cell)
		for creation: Dictionary in step.creations:
			if board.frost[creation.index] > 0:
				iced_count[creation.index] = int(board.frost[creation.index])
		board.apply_round(step, goals)
		var sand_spread: Array[int] = board.last_sand_spread.duplicate()
		round += 1
		score += removed.size() * 10 * round
		render_board()
		if not rapid:
			var full_blast: bool = step.get("full_blast", false)
			var legacy_kind := "mega" if full_blast else ("power" if not powers.is_empty() else ("chain" if round > 1 else "match"))
			if is_instance_valid(foley):
				# Keep existing haptics, not the old generic tone on top of foley.
				play_audio(legacy_kind, true)
			else:
				play_audio(legacy_kind)
			for cell: int in honey_hits:
				palace_flash("burst", tile_center(cell), Color("#ffb338"), 29, .30)
			var impact_delay := play_boosters(removed, step.kite_destinations, crate_hits, full_blast, step)
			if round > 1 and not removed.is_empty():
				palace_flash("combo", tile_center(int(removed.keys()[0])), GOLD, 42.0 + minf(round, 5)*7.0, .38)
			var kite_hits: Array = step.kite_destinations.values()
			for fruit: String in goal_tokens:
				var source_index: int = goal_tokens[fruit]
				toss_to_goal(int(fruit), source_index, impact_delay.get(source_index, 0.0))
			var burst := create_tween().set_parallel(true)
			var sounds := SfxPlan.events(step, powers, crate_hits, iced_count, impact_delay, candy_cells, round)
			for effect: Dictionary in sounds:
				burst.tween_callback(play_round_foley.bind(effect)).set_delay(effect.time)
			for cell: int in iced_count:
				palace_flash("match_snap", tile_center(cell), Color("#a5eaff"), 25, .26, impact_delay.get(cell, 0.0))
			for cell: int in sand_spread:
				sand_layers[cell].modulate.a = 0.0
				burst.tween_property(sand_layers[cell], "modulate:a", 1.0, .15).set_delay(impact_delay.get(cell, 0.0) + .025)
			for index: int in crate_hits:
				var broken: bool = crate_hits[index]
				var jewel: TextureRect = gems[index]
				var wait_time: float = impact_delay.get(index, 0.0)
				palace_flash("crate_shatter" if broken else "crate_crack", tile_center(index), Color("#e6aa66"), 48 if broken else 29, .45, wait_time)
				if not broken:
					jewel.texture = texture_asset("obstacle-crate.svg")
					burst.tween_callback(func(): jewel.texture = texture_asset("obstacle-crate-cracked.svg")).set_delay(wait_time + .05)
					burst.tween_property(jewel, "scale", Vector2(1.11, 1.11), .06).set_delay(wait_time)
					burst.tween_property(jewel, "scale", Vector2.ONE, .12).from(Vector2(1.11, 1.11)).set_delay(wait_time + .06)
			var chip_budget := 15 if round == 1 else 10
			for index: int in removed:
				var jewel: TextureRect = gems[index]
				var wait_time: float = impact_delay.get(index, 0.0)
				if crate_hits.has(index):
					# Keep the separate intact → crack → wood-shard treatment.
					burst.tween_property(jewel, "scale", Vector2(1.14, 1.14), .06).set_delay(wait_time).set_trans(Tween.TRANS_SINE)
					burst.tween_property(jewel, "scale", Vector2(.23, .23), .13).from(Vector2(1.14, 1.14)).set_delay(wait_time + .06).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
					burst.tween_property(jewel, "modulate:a", .0, .13).set_delay(wait_time + .05)
					continue
				var armed: bool = board.specials[index] > 0
				var candy_pose := Vector2(1.16, 1.16) if armed else Vector2(1.15, 1.22)
				var snap_time := .045 if round < 3 else .033
				var dissolve_time := .095 if armed else .087
				burst.tween_property(jewel, "scale", candy_pose, snap_time).set_delay(wait_time).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
				burst.tween_property(jewel, "scale", Vector2(.19, .16), dissolve_time).from(candy_pose).set_delay(wait_time + snap_time).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
				burst.tween_property(jewel, "modulate:a", .0, dissolve_time).set_delay(wait_time + snap_time)
				if chip_budget > 0:
					chip_budget -= 1
					var style := candy_style(board.cells[index], active_level)
					var hit_tint: Color = POWER_INK[board.specials[index]] if armed else PIECE_FLASH[style]
					var reach := 32.0 if kite_hits.has(index) or armed else 24.0
					palace_flash("match_snap", tile_center(index), hit_tint, reach, .24, wait_time + snap_time * .75)

			if not removed.is_empty() or not crate_hits.is_empty():
				await burst.finished
			else:
				burst.kill()
		var falls: Dictionary = board.collapse(removed)
		if step.get("combo_kind", "") == "kite_bomb":
			for source: int in step.get("combo_sources", []):
				gems[source].show()
		render_board()
		if not rapid and not falls.is_empty():
			# Do not cover the recorded transients with the old falling tone.
			if not is_instance_valid(foley):
				play_audio("fall")
			var fall := create_tween().set_parallel(true)
			for index: int in falls:
				var distance: int = falls[index].rows
				var fresh: bool = falls[index].fresh
				var flight_time := clampf(.09 + sqrt(float(distance)) * (.099 if round == 1 else .082), .17, .39)
				var lane_delay := float(index % Board.COLS) * .004
				var jewel: TextureRect = gems[index]
				var lift := float(distance) * STEP + (12.0 if fresh else 0.0)
				jewel.position.y = GEM_PAD - lift
				jewel.scale = Vector2(.94, 1.09)
				if fresh:
					jewel.modulate.a = .0
					fall.tween_property(jewel, "modulate:a", 1.0, .077).set_delay(lane_delay + .015)
				fall.tween_property(jewel, "position:y", GEM_PAD, flight_time).set_delay(lane_delay).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
				# A short contact squash, then one small recoil, with no row drift.
				var hit_time := lane_delay + flight_time
				var squash := Vector2(1.07, .94) if distance >= 3 else Vector2(1.04, .97)
				var bounce_height := clampf(float(distance) * 1.18, 1.0, 2.5)
				fall.tween_property(jewel, "scale", squash, .026).set_delay(hit_time).set_trans(Tween.TRANS_SINE)
				fall.tween_property(jewel, "scale", Vector2.ONE, .088).from(squash).set_delay(hit_time + .026).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
				fall.tween_property(jewel, "position:y", GEM_PAD - bounce_height, .047).from(GEM_PAD).set_delay(hit_time + .017).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
				fall.tween_property(jewel, "position:y", GEM_PAD, .046).from(GEM_PAD - bounce_height).set_delay(hit_time + .064).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
			await fall.finished
		if not rapid and not step.creations.is_empty():
			var spawn_fx: Tween
			for creation in step.creations:
				var destination: int = creation.index
				for target: int in falls:
					if not falls[target].fresh and target - int(falls[target].rows) * Board.COLS == creation.index:
						destination = target
						break
				if board.specials[destination] == creation.kind:
					if spawn_fx == null:
						spawn_fx = create_tween().set_parallel(true)
					palace_flash("power_charge", tile_center(destination), POWER_INK[int(creation.kind)], 35, .29)
					var jewel: TextureRect = gems[destination]
					jewel.scale = Vector2(.74, .74)
					spawn_fx.tween_property(jewel, "scale", Vector2(1.12, 1.12), .063).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
					spawn_fx.tween_property(jewel, "scale", Vector2.ONE, .087).from(Vector2(1.12, 1.12)).set_delay(.063).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			if spawn_fx != null:
				await spawn_fx.finished

		step = board.plan([], [], goals)
	if board.has_effect(step):
		board.shuffle()
	var grown := -1
	if spend_turn and not cleared_honey and moves > 0 and round > 0:
		grown = board.spread_honey()
	if grown >= 0:
		render_board()
		if not rapid:
			play_audio("honey")
			palace_flash("power_charge", tile_center(grown), Color("#ffc85a"), 23, .36)
	busy = false
	if from_swap and round > 0 and (double_power or round >= 3):
		maybe_award_combo_power()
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
		if grown >= 0:
			message("عسل پخش شد! روی خانه‌های عسلی جور کن.")
			return
		message("«" + POWER_NAMES[crafted] + "» ساختی. آن را جابه‌جا کن تا فعال شود." if crafted else
			("ترکیب زنجیره‌ای × " + fa(round) if round > 1 else "هدف‌ها سمت چپن."))

func maybe_award_combo_power() -> int:
	# A frontier stage can pay out once, even after losing or reopening it.
	if active_level != int(progress.level) or active_level <= int(progress.combo_awarded_through):
		return 0
	progress.combo_awarded_through = active_level
	stage_combo_reward = PowerBank.grant(progress.power_bank)
	if stage_combo_reward > 0 and not rapid:
		var notice_chip := hud_inset(sugar_layer, Rect2(270, 7, 360, 32), Color("#482558"), Color("#ddac64"), 8)
		notice_chip.z_index = 12
		picture(notice_chip, Rect2(8, 2, 28, 28), POWER_FILES[stage_combo_reward])
		label(notice_chip, Rect2(31, 0, 326, 32), "جایزهٔ کمبو: " + starter_power_name(stage_combo_reward), 14, CREAM)
		var fade := notice_chip.create_tween()
		fade.tween_interval(1.40)
		fade.tween_property(notice_chip, "modulate:a", 0.0, .24)
		fade.tween_callback(notice_chip.queue_free)
	return stage_combo_reward

func confirm_leave_stage() -> void:
	if busy or done:
		return
	show_dialog("خروج از مرحله", "با انصراف یک جان از دست می‌دهی.", "انصراف از مرحله", func(): leave_failed(false), close_dialog)

func leave_failed(retry: bool) -> void:
	if not life_charged:
		sync_rewards()
		Rewards.lose_life(progress.events, int(Time.get_unix_time_from_system()))
		life_charged = true
	if active_level == int(progress.level):
		PowerBank.reset_streak(progress.power_bank)
		checkpoint.clear()
	save_progress()
	go_home()
	if retry:
		stage_brief(int(progress.level))

func puzzle_market() -> void:
	var card := show_dialog("بازارچه", "", "", Callable(), Callable(), 381, 512)
	label(card, Rect2(22, 53, 468, 27), "خرید بسته‌ها بعد از اتصال به پولکی بازار فعال می‌شه.", 14, INK)
	PuzzleMenu.market_shelf(self, card, Rect2(22, 94, 227, 195), true)
	PuzzleMenu.market_shelf(self, card, Rect2(263, 94, 227, 195), false)
	label(card, Rect2(22, 304, 468, 27), "سکه برای حرکت اضافه‌ست؛ با الماس می‌تونی مرحله رو رد کنی.", 14, INK)
	button(card, Rect2(127, 338, 258, 32), "بازگشت به منو", close_dialog)

func can_skip_stage(index: int, from_failure: bool) -> bool:
	if loading or busy or index != int(progress.level) or int(progress.diamonds) < DIAMOND_SKIP_COST:
		return false
	if from_failure:
		return screen == "board" and active_level == index and done and moves == 0 and not board.won(goals)
	return screen == "home"

func confirm_stage_skip(index: int, from_failure: bool) -> void:
	if not can_skip_stage(index, from_failure):
		return
	var back := func():
		if from_failure:
			show_out_of_moves()
		else:
			puzzle_levels()
	var card := show_dialog("مرحله رو رد می‌کنی؟", "", "رد کردن با ۱ الماس",
		func(): spend_diamond_to_skip(index, from_failure), back, 267, 418)
	label(card, Rect2(16, 61, 386, 31), "مرحلهٔ "+fa(index+1)+"  ·  موجودی: "+fa(int(progress.diamonds))+" الماس", 16, INK)
	label(card, Rect2(16, 97, 386, 31), "مرحلهٔ ردشده سکه یا ستاره نمی‌ده.", 14, INK)
	button(card, Rect2(59, 140, 300, 41), "نه، همین مرحله", close_dialog)

func spend_diamond_to_skip(index: int, from_failure: bool) -> void:
	if not can_skip_stage(index, from_failure):
		return
	progress.diamonds -= DIAMOND_SKIP_COST
	progress.level += 1
	PowerBank.reset_streak(progress.power_bank)
	checkpoint.clear()
	save_progress()
	go_home()
	stage_brief(int(progress.level))

func show_out_of_moves() -> void:
	var can_buy := int(progress.coins) >= extra_price
	var card := show_dialog("حرکت‌ها تمام شد", "", "تلاش دوباره", func(): leave_failed(true), func(): leave_failed(false), 366)
	label(card, Rect2(16, 58, 340, 36), "مرحلهٔ "+fa(active_level+1)+"  ·  امتیاز "+fa(score), 17)
	label(card, Rect2(16, 94, 340, 36), "موجودی "+fa(int(progress.coins))+" سکه", 15)
	var buy := button(card, Rect2(28, 140, 316, 51), "۵ حرکت اضافه · "+fa(extra_price)+" سکه", buy_extra_moves, true)
	buy.disabled = not can_buy
	var skip := button(card, Rect2(28, 197, 316, 39), "رد کردن مرحله · ۱ الماس",
		func(): confirm_stage_skip(active_level, true))
	skip.name = "PuzzleFailureSkip"
	skip.disabled = not can_skip_stage(active_level, true)
	button(card, Rect2(28, 244, 316, 39), "بازگشت به منو", func(): leave_failed(false))

func buy_extra_moves() -> void:
	if screen != "board" or active_level != int(progress.level) or busy or not done or moves != 0 or board.won(goals) or int(progress.coins) < extra_price:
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
	if screen != "home":
		return
	var before := int(progress.events.lives)
	sync_rewards()
	var lives := int(progress.events.lives)
	var remaining := clampi(Rewards.REFILL_SECONDS - (int(Time.get_unix_time_from_system()) - int(progress.events.life_clock)), 0, Rewards.REFILL_SECONDS)
	if is_instance_valid(life_label):
		var timer := fa(remaining / 60).pad_zeros(2).replace("0", "۰") + ":" + fa(remaining % 60).pad_zeros(2).replace("0", "۰")
		life_label.text = fa(lives) + " جان"
		life_label.tooltip_text = "جان کامل" if lives == Rewards.MAX_LIVES else "جان بعدی: " + timer
	if lives != before:
		save_progress()

func _process(delta: float) -> void:
	var game_speed := 0.5 if not rapid and screen == "board" and not done and not is_instance_valid(overlay) else 1.0
	var elapsed := delta / Engine.time_scale
	Engine.time_scale = game_speed
	life_refresh += elapsed
	if life_refresh >= 1.0:
		life_refresh = 0.0
		refresh_life_display()
	if (screen != "board" or loading or busy or done or is_instance_valid(overlay) or hammer_active
			or not tool_mode.is_empty() or down_cell >= 0
			or hint_mouse_held or not hint_screen_touches.is_empty()):
		_reset_hint_idle()
		return
	idle_time += elapsed
	if idle_time >= HINT_IDLE_DELAY:
		_reset_hint_idle()
		_animate_hint()

func toss_to_goal(kind: int,index: int, delay: float = 0.0) -> void:
	var origin := tile_center(index) - Vector2(14, 14)
	var keys := goals.keys()
	var goal_slot := keys.find(str(kind))
	if goal_slot < 0 or not is_instance_valid(target_strip) or goal_slot >= target_strip.get_child_count():
		return
	var target := target_strip.get_child(goal_slot) as Control
	if target == null:
		return
	var marker_global := target.get_global_transform() * Vector2(14, 11)
	var finish := sugar_layer.get_global_transform().affine_inverse() * marker_global - Vector2(14, 14)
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
	if active_level == int(progress.level):
		checkpoint.clear()
	sync_rewards()
	progress.events.wins = int(progress.events.wins) + 1
	play_audio("win")
	var first := active_level == int(progress.level)
	var streak_reward := 0
	if first:
		streak_reward = PowerBank.finish_frontier(progress.power_bank)
		progress.level += 1
		progress.coins += reward(active_level) + maxi(0, moves)*MOVE_REWARD
	var stars := 1 + int(moves >= 3) + int(moves >= 7)
	progress.stars[active_level] = maxi(stars, int(progress.stars.get(active_level, 0)))
	progress.scores[active_level] = maxi(score, int(progress.scores.get(active_level, 0)))
	save_progress()
	update_wallet()
	render_board()
	var card := show_dialog("", "", "مرحلهٔ بعد" if first else "بازگشت به مراحل",
		func():
			if first:
				stage_brief(int(progress.level))
			else:
				go_home()
				puzzle_levels(),
		go_home, 343, 500)
	var badge := panel(card, Rect2(52, 42, 396, 111), Color.TRANSPARENT, Color.TRANSPARENT, 18)
	for slot in 3:
		var earned := slot < stars
		var span := 94.0 if slot == 1 else 77.0
		var star := garden_art(badge, Rect2(79 + slot * 119 - span * .5, (111 - span) * .5, span, span), preload("res://assets/night-star.webp"))
		if not earned:
			star.modulate = Color(.39, .48, .54, .7)
		star.pivot_offset = star.size * .5
		if earned and not rapid:
			star.scale = Vector2.ONE * .05
			var reveal := star.create_tween()
			reveal.tween_interval(.18 + slot * .21)
			reveal.tween_property(star,"scale",Vector2.ONE,.42).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	garden_art(card, Rect2(146, 151, 208, 43), preload("res://assets/velvet-title.webp"))
	label(card, Rect2(145, 161, 210, 26), "پیروزی!", 22, GOLD)
	label(card, Rect2(20, 194, 460, 24), "امتیاز " + fa(score) + "  ·  حرکت مانده " + fa(moves), 16)
	var details := fa(reward(active_level) + maxi(0, moves)*MOVE_REWARD) + " سکه گرفتی." if first else "بهترین امتیازت ذخیره شد."
	label(card, Rect2(24, 216, 452, 22), details, 15, GOLD)
	var prizes: Array[int] = []
	if first and stage_combo_reward > 0:
		prizes.append(stage_combo_reward)
	if streak_reward > 0:
		prizes.append(streak_reward)
	if not prizes.is_empty():
		var prize := hud_inset(card, Rect2(38, 240, 424, 28), Color("#ebd1a5"), Color("#b68a50"), 8)
		for i in prizes.size():
			picture(prize, Rect2(6 + i * 31, 1, 29, 29), POWER_FILES[prizes[i]])
		label(prize, Rect2(70, 0, 354, 30), "جایزه برای شروع مرحلهٔ بعد", 13, INK)
	var home := album_button(card, Rect2(9, 17, 39, 39), "", go_home, "house")
	home.accessibility_name = "بازگشت به منوی اصلی"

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

func ignite_removed_cells(hits: Dictionary, fire_origin: Vector2 = Vector2.INF) -> void:
	if not hits.is_empty():
		CellFire.new().play(sugar_layer, Vector2(GRID_X, GRID_Y), Board.COLS, Board.ROWS, STEP, TILE_SIZE, hits, fire_origin)

func play_boosters(removed: Dictionary, kite_destinations: Dictionary, crate_hits: Dictionary = {},
		full_blast: bool = false, combo: Dictionary = {}) -> Dictionary:
	var impacts := {}
	var fire_hits := {}
	var affected := removed.duplicate()
	affected.merge(crate_hits)
	if full_blast:
		var middle := Vector2(GRID_X, GRID_Y) + Vector2(GRID_WIDTH, GRID_HEIGHT) * .5
		for index: int in affected:
			impacts[index] = .045 + tile_center(index).distance_to(middle) * .00068
			if removed.has(index) and not board.blocked.has(index):
				fire_hits[index] = impacts[index]
			if board.specials[index] == 3:
				set_tile_fuse(index, false)
		# A wave of ignition times, not an airborne flame. The only active
		# cells are from the removal plan, so damaged crates and holes stay clear.
		ignite_removed_cells(fire_hits, middle)
		return impacts
	var combo_kind: String = combo.get("combo_kind", "")
	var combo_target: int = combo.get("combo_target", -1)
	var combo_cells: Dictionary = combo.get("combo_cells", {})
	var combo_sources: Array = combo.get("combo_sources", [])
	var combine := combo_target >= 0 and combo_target < Board.COUNT and combo_kind in ["rocket_cross", "triple_cross", "kite_bomb"]
	var blast_origin := Vector2.INF
	if combine:
		var center := tile_center(combo_target)
		for source: int in combo_sources:
			if board.specials[source] == 3:
				set_tile_fuse(source, false)
		if combo_kind == "kite_bomb":
			blast_origin = center
			for cell: int in combo_cells:
				if not affected.has(cell):
					continue
				impacts[cell] = .075 + tile_center(cell).distance_to(center) * .00078
				if removed.has(cell) and not board.blocked.has(cell):
					fire_hits[cell] = impacts[cell]
		else:
			var radius := 1 if combo_kind == "triple_cross" else 0
			ComboMotion.rocket_cross(sugar_layer, texture_asset(POWER_FILES[1]), center,
				Vector2(GRID_X, GRID_Y), Vector2(GRID_WIDTH, GRID_HEIGHT), STEP, GEM_SIZE, radius)
			for cell: int in combo_cells:
				if not affected.has(cell):
					continue
				var offset := (tile_center(cell) - center).abs()
				var nearest := minf(offset.x, offset.y) if offset.x <= radius * STEP + .5 and offset.y <= radius * STEP + .5 else maxf(offset.x, offset.y)
				impacts[cell] = .095 + nearest * .00058
	# Independently chained regular bombs still use their original animation.
	var classic_group := removed.keys().any(func(cell):
		return board.specials[cell] == 3 and not (combine and combo_sources.has(cell)))
	var active_count := 0
	var link_budget := 9
	var hero := Vector2.ZERO
	for index: int in removed:
		var kind: int = board.specials[index]
		if kind == 0 or (combine and combo_sources.has(index)):
			continue
		var center := tile_center(index)
		if active_count == 0:
			hero = center
		active_count += 1
		var major_fx := active_count <= 10
		if major_fx and kind != 3:
			palace_flash("power_charge", center, POWER_INK[kind], 40, .24)
		if kind <= 2:
			var axis := Vector2.RIGHT if kind == 1 else Vector2.DOWN
			var offset_from_board: Vector2 = center - Vector2(GRID_X, GRID_Y)
			var along: float = offset_from_board.x if kind == 1 else offset_from_board.y
			var edge := GRID_WIDTH if kind == 1 else GRID_HEIGHT
			if major_fx:
				for distance: float in [edge - along, -along]:
					var span := axis * distance
					if not classic_group:
						# Every tile bursts at .095 + distance*.00058. The visible
						# split candy rockets and wake pass that tile at the same instant.
						PowerMotion.new().play(sugar_layer, "rocket_trail", texture_asset("rocket.svg"),
							center, center + span, span.length() * .00058, GEM_SIZE, .095)
						continue
					var duration := .07 + span.length() * .00058
					palace_flash("rocket_trail", center, Color("#ffb85b"), 24.0, duration, .04, span)
					var half_size := Vector2.ONE * (22.0 * TILE_ART_SCALE)
					var rocket := picture(sugar_layer, Rect2(center - half_size, half_size * 2.0), "rocket.svg")
					rocket.z_index = 5
					rocket.pivot_offset = half_size
					rocket.rotation = span.angle()
					var flight := rocket.create_tween()
					flight.tween_interval(.04)
					flight.tween_property(rocket, "position", center + span - half_size, duration)
					flight.tween_property(rocket, "modulate:a", 0.0, .07)
					flight.tween_callback(rocket.queue_free)
			for target: int in affected:
				var delta := tile_center(target) - center
				if absf(delta.cross(axis)) < 1:
					impacts[target] = maxf(impacts.get(target, 0.0), .095 + absf(delta.dot(axis)) * .00058)
		elif kind == 3:
			set_tile_fuse(index, false)
			if not blast_origin.is_finite():
				blast_origin = center
			for target: int in affected:
				var distance := tile_center(target).distance_to(center)
				if distance < STEP * 1.5:
					impacts[target] = maxf(impacts.get(target, 0.0), .075 + distance * .00078)
					if removed.has(target) and not board.blocked.has(target):
						fire_hits[target] = 0.0
		elif kind == 5:
			if major_fx:
				palace_flash("spectrum_ring" if classic_group else "spectrum_crown", center, POWER_INK[kind], 140, .58, .08)
			var destinations: Array[int] = []
			for target: int in affected:
				if target != index:
					destinations.append(target)
				impacts[target] = maxf(impacts.get(target, 0.0), .105 + tile_center(target).distance_to(center) * .00046)
			var count := mini(link_budget, destinations.size())
			if major_fx:
				for n in count:
					var picked := destinations[int(n * destinations.size() / count)]
					var target_kind: int = board.cells[picked]
					var color: Color = PIECE_FLASH[candy_style(target_kind, active_level)] if target_kind >= 0 else POWER_INK[kind]
					var link_span := tile_center(picked) - center
					if classic_group:
						palace_flash("color_link", center, color, 33, .32, .073 + n * .013, link_span)
					else:
						var link_wait := .046 + n * .004
						var hit_at := .105 + link_span.length() * .00046
						palace_flash("spectrum_tether", center, color, 33, (hit_at - link_wait) / .72, link_wait, link_span)
				link_budget -= count
		elif kite_destinations.has(index):
			var target: int = kite_destinations[index]
			var destination := tile_center(target)
			var duration := .43
			impacts[target] = maxf(impacts.get(target, 0.0), duration)
			if not major_fx:
				continue
			if not classic_group:
				PowerMotion.new().play(sugar_layer, "kite_trail", texture_asset("kite.webp"),
					center, destination, duration, GEM_SIZE)
				palace_flash("kite_prism_impact", destination, POWER_INK[kind], 58, .28, duration)
				continue
			var half_size := Vector2.ONE * (24.0 * TILE_ART_SCALE)
			var kite := picture(sugar_layer, Rect2(center - half_size, half_size * 2.0), "kite.webp")
			kite.z_index = 5
			kite.pivot_offset = half_size
			var flight := kite.create_tween()
			var vector := destination - center
			flight.tween_method(func(t: float):
				kite.position = center + vector * t + Vector2.UP * (sin(PI*t)*67.0) - half_size
				kite.rotation = clampf((vector + Vector2.UP * (cos(PI*t)*PI*67.0)).angle(), -PI, PI) * .28,
				0.0, 1.0, duration)
			palace_flash("kite_trail", center, POWER_INK[kind], 32, duration, 0, vector)
			palace_flash("kite_impact", destination, POWER_INK[kind], 70, .31, duration)
			flight.tween_callback(kite.queue_free)
	if active_count > 1:
		palace_flash("combo", hero, GOLD, 108, .52, .12)
	for cell: int in fire_hits:
		fire_hits[cell] = impacts[cell]
	ignite_removed_cells(fire_hits, blast_origin)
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
	if local.x < 0 or local.y < 0 or local.x >= GRID_WIDTH or local.y >= GRID_HEIGHT:
		return -1
	var index := int(local.y / STEP) * Board.COLS + int(local.x / STEP)
	return index if not board.blocked.has(index) else -1

func toggle_fullscreen() -> void:
	var window := get_window()
	if window == null:
		return
	if window.mode == Window.MODE_WINDOWED or window.mode == Window.MODE_MAXIMIZED:
		window.mode = Window.MODE_FULLSCREEN
	else:
		window.mode = Window.MODE_WINDOWED
		if DisplayServer.get_name() != "headless":
			window.size = Vector2i(900, 500)
			window.move_to_center()
	progress.options["fullscreen"] = window.mode != Window.MODE_WINDOWED
	save_progress()
	layout_screen()

func is_fullscreen() -> bool:
	var window := get_window()
	return window != null and window.mode != Window.MODE_WINDOWED and window.mode != Window.MODE_MAXIMIZED

func apply_window_mode() -> void:
	# project.godot boots full screen; a player who turned it off keeps that choice.
	if DisplayServer.get_name() == "headless":
		return
	var window := get_window()
	if window == null:
		return
	var wants_full: bool = bool(progress.options.get("fullscreen", true))
	window.mode = Window.MODE_FULLSCREEN if wants_full else Window.MODE_WINDOWED

func _record_hint_activity(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			hint_screen_touches[event.index] = true
		else:
			hint_screen_touches.erase(event.index)
	elif event is InputEventMouseButton:
		if event.device != InputEvent.DEVICE_ID_EMULATION and event.button_index == MOUSE_BUTTON_LEFT:
			hint_mouse_held = event.pressed
	elif event is InputEventMouseMotion:
		if event.relative.is_zero_approx():
			return
	elif event is InputEventKey or event is InputEventJoypadButton:
		if not event.pressed:
			return
	elif not event is InputEventScreenDrag:
		return
	_reset_hint_idle()

func _input(event: InputEvent) -> void:
	_record_hint_activity(event)
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_F11 or (event.keycode == KEY_ENTER and event.alt_pressed):
			toggle_fullscreen()
			get_viewport().set_input_as_handled()
			return
	if event.is_action_pressed("ui_cancel") and not OS.has_feature("mobile"):
		handle_back()
		get_viewport().set_input_as_handled()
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
				var horizontal := absf(delta.x) > absf(delta.y)
				var target := from + (signi(int(delta.x)) if horizontal else signi(int(delta.y)) * Board.COLS)
				if target >= 0 and target < Board.COUNT and Board.adjacent(from, target):
					exchange(from, target)

const EXIT_REPORT := "user://last-exit.txt"
const SESSION_REPORT := "user://last-session.txt"
var back_deadline := 0
var exiting_game := false

func write_report(path: String, report: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file != null:
		file.store_string(report)
		file.close()

func _exit_tree() -> void:
	Engine.time_scale = 1.0

func record_exit(reason: String) -> void:
	if test_mode:
		return
	var version := str(ProjectSettings.get_setting("application/config/version", "24"))
	write_report(SESSION_REPORT, "Saina %s | %s\n%s | %s\nScreen: %s | Stage: %d | Busy: %s\nMusic: %s | SFX: %s\n" % [
		version, Time.get_datetime_string_from_system(), OS.get_name(), reason, screen,
		int(progress.level) + 1, str(busy), str(audio_enabled("music")), str(audio_enabled("sound"))])

func show_exit_report() -> void:
	var report := FileAccess.get_file_as_string(EXIT_REPORT) if FileAccess.file_exists(EXIT_REPORT) else ""
	var card := show_dialog("گزارش آخرین خروج", "", "", Callable(), Callable(), 310, 460)
	if report.is_empty():
		wrap_label(card, Rect2(25,75,410,110), "یک بار از بازی خارج شو و دوباره این بخش را باز کن.", 17, INK)
		return
	wrap_label(card, Rect2(25,68,410,134), report, 15, INK)
	var copy := button(card, Rect2(65,218,330,46), "کپی گزارش", Callable(), true)
	copy.pressed.connect(func():
		DisplayServer.clipboard_set(report)
		copy.text = "گزارش کپی شد")

func _notification(what: int) -> void:
	if what in [NOTIFICATION_WM_WINDOW_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED]:
		hint_screen_touches.clear()
		hint_mouse_held = false
		down_cell = -1
		_reset_hint_idle()
	if what == NOTIFICATION_APPLICATION_PAUSED:
		back_deadline = 0
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		handle_back()
	elif what == NOTIFICATION_WM_CLOSE_REQUEST:
		save_progress()
		record_exit("close")
		get_tree().quit()
	elif what == NOTIFICATION_APPLICATION_PAUSED:
		save_progress()
		if not exiting_game:
			record_exit("background")

func handle_back() -> void:
	if loading:
		return
	if is_instance_valid(overlay):
		close_dialog()
	elif screen == "board" and not busy:
		confirm_leave_stage()

	elif screen == "home" and OS.has_feature("mobile"):
		var now := Time.get_ticks_msec()
		if now < back_deadline:
			save_progress()
			exiting_game = true
			record_exit("quit")
			get_tree().quit()
			return
		back_deadline = now + 2500
		var toast := label(view, Rect2(245,450,410,40), "برای خروج دوباره برگشت را بزن", 17)
		toast.z_index = 20
		toast.add_theme_stylebox_override("normal", box(Color("#261733"), Color("#e6bc7e"), 12))
		get_tree().create_timer(2.5).timeout.connect(toast.queue_free)
