extends SceneTree
## Integration check: win -> restore current room, with an isolated user profile.

func _initialize() -> void:
	call_deferred("run")

func find_button(node: Node, prefix: String) -> Button:
	if node is Button and node.text.begins_with(prefix):
		return node
	for child in node.get_children():
		var found := find_button(child, prefix)
		if found != null:
			return found
	return null

func run() -> void:
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.progress.level = 0
	game.progress.room = 0
	game.progress.coins = 0
	game.progress.fixed.clear()
	game.progress.cleared.clear()
	game.start_level(0, 0, false)
	game.moves = 8
	game.complete_stage()
	var restore := find_button(game.overlay, "ادامهٔ مرمت")
	var home := find_button(game.overlay, "برگشت به عمارت")
	if restore == null or home == null or int(game.progress.level) != 1 or int(game.progress.coins) < 60:
		fail("First win must reward coins and offer restoration without hiding the home button.")
		return
	var before := int(game.progress.coins)
	restore.pressed.emit()
	for i in 5:
		await process_frame
	if game.screen != "home" or not is_instance_valid(game.overlay) or find_button(game.overlay, "شروع تعمیر") == null:
		fail("Restoration shortcut must open the current room's repair scene.")
		return
	if int(game.progress.coins) != before:
		fail("Opening repair must not spend any coins.")
		return
	game.close_dialog(false)
	game.start_level(0, 0, false)
	game.complete_stage()
	if find_button(game.overlay, "ادامهٔ مرمت") != null or int(game.progress.coins) != before:
		fail("A replay may not grant the first-win reward or restoration shortcut.")
		return
	# When the last required puzzle opens the next room, its story is one tap
	# away. No next-room shortcut exists before all five objects are placed.
	game.close_dialog(false)
	game.progress.fixed[0] = true
	game.progress.cleared[0] = true
	for item in game.room_items(0):
		game.progress.items[item] = 0
	var threshold: int = game.ROOM_UNLOCK[1]
	game.progress.level = threshold - 1
	game.start_level(threshold - 1, 0, false)
	game.complete_stage()
	var chapter := find_button(game.overlay, "ادامهٔ داستان")
	if chapter == null or not game.room_unlocked(1):
		fail("The puzzle that unlocks the room should offer the next story.")
		return
	chapter.pressed.emit()
	for i in 8:
		await process_frame
	if game.current_room() != 1 or not game.progress.visited.has(1) or find_button(game.overlay, "ادامهٔ داستان") == null:
		fail("The story shortcut must open the newly unlocked chapter.")
		return
	print("RESTORATION LOOP PASS")
	quit()

func fail(reason: String) -> void:
	push_error(reason)
	quit(1)
