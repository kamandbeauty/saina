extends SceneTree

const BOARD = preload("res://board.gd")

func _initialize() -> void:
	call_deferred("run")

func require_that(value: bool, message: String) -> void:
	if not value:
		printerr("TEST FAILED: " + message)
		quit(1)
		assert(value, message)

func find_button(node: Node, text: String) -> Button:
	if node is Button and (node as Button).text == text:
		return node
	for child in node.get_children():
		var result := find_button(child, text)
		if result:
			return result
	return null

func press(node: Node, text: String) -> void:
	var target := find_button(node, text)
	require_that(is_instance_valid(target), "Button: " + text)
	target.pressed.emit()

func run() -> void:
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	require_that(game.content.levels.size() == 150, "150 stages")
	require_that(game.content.projects.size()==50, "five props per room")
	require_that(is_instance_valid(game.avatar_body.animation) and game.avatar_body.animation.has_animation("Walk"), "native 3D walk animation")
	require_that(game.old_layers.size()==3 and game.wear_layers.size()==3, "old props and light wear are present at start")
	require_that(not game.room_unlocked(1) and not game.room_unlocked(2), "later rooms start locked")
	var center: Vector2 = game.mansion_scene.size * .5
	var base_zoom: float = game.minimum_map_zoom()
	require_that(is_equal_approx(game.map_zoom, base_zoom), "initial free overview")
	game.change_map_zoom(.24)
	require_that(is_equal_approx(game.map_zoom,base_zoom+.24), "free camera zoom")
	var old_pan: Vector2 = game.map_pan
	game.pan_map(Vector2(22,0))
	require_that(game.map_pan.x > old_pan.x, "idle drag moves camera")
	var origin: Vector2 = game.avatar.position
	for point in [Vector2(207,317), Vector2(300,241), Vector2(736,215)]:
		game.place_walking_avatar(point)
		require_that((game.map_world.position + game.avatar_center_in_map() * game.map_world.scale).is_equal_approx(center), "camera follows moving Saina")
	game.place_walking_avatar(origin)
	game.restore_overview()
	var first := InputEventScreenTouch.new()
	first.pressed = true
	first.index = 0
	first.position = game.view.position + Vector2(350,218)
	game.handle_map_input(first)
	var second := InputEventScreenTouch.new()
	second.pressed = true
	second.index = 1
	second.position = game.view.position + Vector2(550,218)
	game.handle_map_input(second)
	var pinch := InputEventScreenDrag.new()
	pinch.index = 1
	pinch.position = second.position + Vector2(50,0)
	game.handle_map_input(pinch)
	require_that(is_equal_approx(game.map_zoom,base_zoom*1.25), "two fingers pinch out")
	pinch.position = second.position
	game.handle_map_input(pinch)
	require_that(is_equal_approx(game.map_zoom,base_zoom), "two fingers pinch in")
	second.pressed = false
	game.handle_map_input(second)
	game.change_map_zoom(.5)
	var pan_before_touch: Vector2 = game.map_pan
	var touch_drag := InputEventScreenDrag.new()
	touch_drag.index = 0
	touch_drag.position = first.position + Vector2(32,0)
	game.handle_map_input(touch_drag)
	require_that(is_equal_approx(game.map_pan.x, pan_before_touch.x+32), "single finger pans at zoom")
	first.pressed = false
	game.handle_map_input(first)
	var locked_pan: Vector2 = game.map_pan
	game.travelling = true
	game.pan_map(Vector2(50,0))
	game.change_map_zoom(.2)
	require_that(game.map_pan == locked_pan and is_equal_approx(game.map_zoom,base_zoom+.5), "manual camera blocked during walking")
	game.travelling = false
	game.restore_overview()
	var original_home_size: Vector2 = game.size
	game.size = Vector2(1112,500)
	game.layout_screen()
	require_that(game.mansion_scene.get_global_rect() == Rect2(0,0,1112,500), "wide screen uses a single full-size scene")
	require_that(game.left_menu.get_global_rect().position.x == 16 and game.right_menu.get_global_rect().end.x == 1096, "menus dock at viewport edges")
	require_that(not game.map_gesture_area(game.left_menu.get_global_rect().get_center()), "gestures do not intercept side menus")
	game.size = original_home_size
	game.layout_screen()
	game.restore_overview()
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[1] + "/inherited-preview.png")
	require_that(game.texture_asset("saina.webp").get_width() > 0, "portrait")
	for file in ["candy-0", "candy-1", "candy-2", "candy-3", "candy-4", "fan", "bomb", "kite", "room-1", "room-2", "prop-8"]:
		require_that(game.texture_asset(file + ".webp").get_width() > 0, "load art " + file)
	for stage in game.content.levels:
		for i in 8:
			game.board.create(stage)
			require_that(game.board.runs().is_empty(), "clean board")
			var hint: Array = game.board.hint()
			require_that(hint.size() == 2 and BOARD.adjacent(hint[0], hint[1]), "playable board")
			game.board.swap_cells(hint[0], hint[1])
			var step: Dictionary = game.board.plan()
			require_that(step.removed.size() >= 3, "hint is a match")
			game.board.collapse(step.removed)
			for index in BOARD.COUNT:
				require_that((game.board.cells[index] == -1) == game.board.blocked.has(index), "mask survives gravity")
				require_that((game.board.cells[index] == -2) == game.board.bricks.has(index), "bricks survive until broken")
	var test_board = BOARD.new()
	test_board.create({})
	test_board.cells.fill(-1)
	for index in [0, 1, 7, 8]:
		test_board.cells[index] = 0
	require_that(test_board.plan().creation.kind == 4, "square produces kite")
	test_board.cells.fill(-1)
	for index in [0, 1, 2, 3]:
		test_board.cells[index] = 0
	require_that(test_board.plan().creation.kind == 1, "line produces fan")
	test_board.cells[4] = 0
	require_that(test_board.plan().creation.kind == 5, "five produces color bomb")
	test_board.cells.fill(-1)
	test_board.cells[4] = 0
	test_board.cells[8] = 1
	test_board.cells[12] = 1
	test_board.frost[12] = 1
	test_board.specials[4] = 4
	require_that(test_board.plan([4]).removed.has(12), "kite prefers frost")
	var divided = BOARD.new()
	divided.create({"holes":[14],"bricks":[35]})
	for n: int in [0,7,21,28,42]:
		divided.cells[n]=n%5
	var top: int = divided.cells[7]
	var base: int = divided.cells[42]
	var split_falls: Dictionary = divided.collapse({28:true})
	require_that(divided.cells[7]==top and divided.cells[42]==base and divided.cells[28]==1 and split_falls[28].rows==1, "gravity stops at holes and standing bricks")
	press(game.view, "بازی  ·  مرحلهٔ ۱")
	require_that(is_instance_valid(game.overlay), "stage briefing opens")
	press(game.overlay, "شروع مرحله")
	require_that(game.screen == "board", "play button starts")
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[1] + "/board-preview.png")
	# Simulate a wide logical viewport (20:9). The board remains square and
	# centered, while the background fills the entire available area.
	var original_size: Vector2 = game.size
	game.size = Vector2(1112, 500)
	game.layout_screen()
	require_that(game.view.position.is_equal_approx(Vector2(106, 0)), "wide viewport centers layout")
	require_that(game.backdrop.size.is_equal_approx(game.size), "wide viewport background fills screen")
	require_that(game.backdrop.position.is_equal_approx(-game.view.position), "wide background starts at screen edge")
	var cell: Vector2 = game.tile_center(0)
	require_that(game.hit_cell(cell) == 0, "board local input coordinates")
	game.size = original_size
	game.layout_screen()
	var donut: TextureRect = game.picture(game.view, Rect2(0,0,20,20), "palace-piece-5.webp")
	require_that(donut.material == game.pistachio_material, "green frosting also used in target artwork")
	donut.queue_free()
	var before: int = game.moves
	var hint: Array = game.board.hint()
	await game.exchange(hint[0], hint[1])
	require_that(game.moves == before - 1 and game.score > 0, "move consumes turn and increases score")
	if DisplayServer.get_name() != "headless":
		var real_goals: Dictionary = game.goals.duplicate()
		game.goals = {"0":999}
		game.rapid = false
		for kind in [1, 2, 3, 4]:
			var old_score: int = game.score
			game.board.specials[0] = kind
			await game.exchange(0, 1)
			require_that(game.score > old_score and not game.busy, "animated power settles")
		game.rapid = true
		game.goals = real_goals
	var remaining: int = game.moves
	press(game.view, "چکش ۱")
	await game.choose(24)
	require_that(game.hammer == 0 and game.moves == remaining, "hammer uses no turn")
	game.goals.clear()
	var bricks: Array = game.board.bricks.keys()
	require_that(bricks.size()>0, "stage includes destructible brick")
	await game.resolve(game.board.plan(bricks))
	require_that(game.board.bricks.is_empty(), "brick objective clears")
	require_that(game.progress.level == 1 and game.progress.coins >= 60, "first win awards coins")
	press(game.overlay, "برگشت به عمارت")
	press(game.view, "فروشگاه")
	press(game.overlay, "بیرون بردن گلدان ترک‌خورده")
	var rendered := DisplayServer.get_name() != "headless"
	game.rapid = not rendered
	press(game.overlay, "بیرون بردن وسایل کهنه")
	if rendered:
		await create_timer(.55).timeout
	game.rapid = true
	require_that(game.cleared(0) and not game.old_layers.has(0) and game.wear_layers.has(0) and game.progress.coins>=60, "cleanup is free and does not repair")
	press(game.overlay, "ادامهٔ داستان")
	press(game.overlay, "شروع تعمیر")
	require_that(game.progress.coins >= 25 and game.progress.fixed.has(0) and not game.wear_layers.has(0), "renovation spends coins and removes wear")
	game.close_dialog(false)
	game.progress.coins = 5000
	for room in 3:
		if room > 0:
			game.progress.level = 19
			if DisplayServer.get_name() != "headless":
				game.rapid = false
				await game.pick_room(room)
				game.rapid = true
			else:
				game.pick_room(room)
			require_that(game.current_room() == room, "new room opens")
			game.close_dialog(false)
			game.cleanup_room(room)
			press(game.overlay, "بیرون بردن وسایل کهنه")
			game.close_dialog(false)
			game.repair_room(room)
			press(game.overlay, "شروع تعمیر")
			game.close_dialog(false)
		for index: int in game.ROOM_ITEMS[room]:
			var price: int = int(game.content.projects[index].cost)
			var coins: int = game.progress.coins
			game.shop_item(index)
			press(game.overlay, "انتخاب وسیله")
			game.shop_item(index,1,false)
			game.rapid = not (rendered and index==0)
			press(game.overlay, "خرید با " + game.fa(price) + " سکه")
			if rendered and index==0:
				await create_timer(.67).timeout
				require_that(is_instance_valid(game.overlay) and not game.travelling, "placement animation finishes before dialogue")
			game.rapid = true
			require_that(game.progress.coins == coins - price and game.progress.items[index] == 1, "buy and color item")
			game.close_dialog(false)
	game.shop_item(8, 0)
	var balance: int = game.progress.coins
	press(game.overlay, "ذخیرهٔ رنگ")
	require_that(game.progress.coins == balance and game.progress.items[8] == 0, "recolor existing item")
	game.close_dialog(false)
	game.story_page(0)
	press(game.overlay, "ادامهٔ داستان")
	press(game.overlay, "ادامهٔ داستان")
	press(game.overlay, "بازگشت به عمارت")
	require_that(game.screen == "home", "three dialogue pages")
	game.level_map()
	require_that(find_button(game.overlay, "۳۶").disabled, "unreached stage locked")
	game.close_dialog(false)
	for id in 15:
		game.progress.items[id]=0
	game.pick_room(0)
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[1] + "/mansion-preview.png")
		game.story_page(0)
		await create_timer(.48).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[1] + "/story-preview.png")
	print("PASS: Godot runtime, 1200 boards, 3D avatar, 5 sweets, 3 boosters, moves, victory, repair, and 15 purchases.")
	quit()

func make_mouse_button(point: Vector2, down: bool) -> InputEventMouseButton:
	var event := InputEventMouseButton.new()
	event.position=point
	event.pressed=down
	event.button_index=MOUSE_BUTTON_LEFT
	return event


