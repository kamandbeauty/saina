# godot --headless --path . --script res://tests/test_narrative_arc.gd -- --saina-test
extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	if not "--saina-test" in OS.get_cmdline_user_args():
		fail("Pass -- --saina-test to avoid touching a real save.")
		return
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	var content: Dictionary = game.content
	var first: Dictionary = content.chapters[0]
	if not check(content.chapters.size() == 23 and content.renovations.size() == 23
			and content.projects.size() == 115 and content.levels.size() == 150,
			"The campaign retains 23 chapters/rooms, 115 objects and 150 authored puzzles"):
		return
	if not check(content.epilogue.lines.size() == 4 and first.lines.size() == 4
			and first.lines[0].contains("شهر دیگه") and first.lines[0].contains("دانشگاه") and first.lines[0].contains("خوابگاه")
			and first.speakers[1].begins_with("مامان") and first.lines[1].contains("مامان‌بزرگ عمارت رو برای تو گذاشته")
			and first.lines[2].contains("بابابزرگ") and first.lines[3].contains("می‌مونم")
			and content.epilogue.lines[0].contains("عکس") and content.epilogue.lines[3].contains("بابابزرگ"),
			"The opening shows the actual move for university, inheritance, mom’s advice and the family reason to restore"):
		return

	var starts: Dictionary = {}
	var endings: Dictionary = {}
	for project: Dictionary in content.projects:
		var discovery := str(project.discover).strip_edges()
		var ending := str(project.line).strip_edges()
		if not check(discovery.length() >= 24 and ending.length() >= 24 and discovery != ending
				and not starts.has(discovery) and not endings.has(ending), "Every item has its own setup and payoff"):
			return
		starts[discovery] = true
		endings[ending] = true
	for project: Dictionary in content.renovations:
		if not check(str(project.name).length() >= 5 and str(project.discover).length() >= 24 and str(project.line).length() >= 24
				and str(project.cleanup.name).length() >= 5 and str(project.cleanup.discover).length() >= 24 and str(project.cleanup.line).length() >= 24,
				"Every room has authored repair and cleanup scenes"):
			return

	game.begin_intro()
	await process_frame
	if not check(game.progress.visited.has(0) and line_label(game.overlay, first.lines[0]) != null
			and button_named(game.overlay, "صفحهٔ قبل") == null, "Actual opening scene and no previous button on page one"):
		return
	click(game.overlay, "ادامهٔ داستان")
	if not check(line_label(game.overlay, first.lines[1]) != null
			and line_label(game.overlay, str(first.speakers[1]) + "  ·  " + str(first.title)) != null,
			"Mom’s phone call is shown under the correct speaker tag"):
		return
	click(game.overlay, "صفحهٔ قبل")
	if not check(line_label(game.overlay, first.lines[0]) != null, "Previous page returns to the right paragraph"):
		return
	click(game.overlay, "رد کردن")
	if not check(not is_instance_valid(game.overlay), "Skipping closes the scene without damage to progress"):
		return

	game.progress.coins = 100
	game.story_page(3)
	click(game.overlay, "ادامهٔ کار در حیاط")
	var repair: Dictionary = content.renovations[0]
	if not check(line_label(game.overlay, repair.discover) != null and line_label(game.overlay, "هزینه: ۶۰ سکه") != null,
		"End of chapter shows the authored line with a separate price notice"):
		return
	click(game.overlay, "شروع تعمیر")
	await process_frame
	if not check(game.progress.coins == 40 and game.progress.fixed.has(0)
			and line_label(game.overlay, repair.line) != null, "Repair still costs 60 and reveals the clue only on completion"):
		return
	click(game.overlay, "ادامهٔ داستان")
	if not check(line_label(game.overlay, repair.cleanup.discover) != null and line_label(game.overlay, "هزینه: ۳۰ سکه") != null,
		"Cleanup shows the conversational setup separately from the price"):
		return
	click(game.overlay, "پرداخت و جمع‌آوری")
	await process_frame
	if not check(game.progress.coins == 10 and game.progress.cleared.has(0)
			and line_label(game.overlay, repair.cleanup.line) != null, "Cleanup still costs 30 and shows the earned reveal"):
		return
	click(game.overlay, "ادامهٔ داستان")
	if not check(line_label(game.overlay, content.projects[0].discover) != null and game.next_item(0) == 0,
			"Only after cleanup is the first item story offered"):
		return
	game.close_dialog(false)

	game.epilogue_page(0)
	if not check(not is_instance_valid(game.overlay), "The epilogue is locked before final placement"):
		return
	var seen: Dictionary = {}
	var page_count := 0
	for room in content.chapters.size():
		var chapter: Dictionary = content.chapters[room]
		if not check(chapter.lines.size() >= 3 and chapter.speakers.size() == chapter.lines.size()
				and not seen.has(chapter.title), "Chapter titles are unique and attribution matches dialogue pages"):
			return
		seen[chapter.title] = true
		game.progress.visited[room] = true
		game.progress.room = room
		for page in chapter.lines.size():
			var text: String = chapter.lines[page]
			game.story_page(page)
			await process_frame
			var body := line_label(game.overlay, text)
			if not check(text.length() <= 145 and body != null and fits_card(body),
					"Localized chapter %d page %d is visible without clipping" % [room + 1, page + 1]):
				return
			page_count += 1
	game.close_dialog(false)

	var last: int = content.chapters.size() - 1
	game.progress.room = last
	for item: int in game.room_items(last):
		game.progress.items[item] = 0
	game.placement_story(last, content.projects[114].line)
	if not check(line_label(game.overlay, content.projects[114].line) != null and click(game.overlay, "خواندن پایان داستان"),
			"Final placement opens the family’s epilogue"):
		return
	for page in content.epilogue.lines.size():
		await process_frame
		var body := line_label(game.overlay, content.epilogue.lines[page])
		if not check(body != null and fits_card(body), "Epilogue page %d renders" % [page + 1]):
			return
		if page + 1 < content.epilogue.lines.size():
			click(game.overlay, "ادامهٔ داستان")
		else:
			click(game.overlay, "بازگشت به عمارت")
	if not check(not is_instance_valid(game.overlay) and game.next_item(last) == -1
			and game.progress.coins == 10, "Closing the ending preserves completion and does not spend coins"):
		return
	print("NARRATIVE ARC PASS: ", page_count, " chapter pages + 4 epilogue pages, repair/cleanup, item discovery and final placement.")
	quit(0)

func fits_card(body: Label) -> bool:
	var card := body.get_parent() as Control
	return card.get_global_rect().encloses(body.get_global_rect()) and body.get_visible_line_count() >= body.get_line_count()

func click(root_node: Node, caption: String) -> bool:
	var node := button_named(root_node, caption)
	if node == null:
		fail("Missing button: " + caption)
		return false
	node.pressed.emit()
	return true

func button_named(node: Node, caption: String) -> Button:
	if not is_instance_valid(node):
		return null
	if node is Button and node.text == caption:
		return node
	for child in node.get_children():
		var found := button_named(child, caption)
		if found != null:
			return found
	return null

func line_label(node: Node, text: String) -> Label:
	if not is_instance_valid(node):
		return null
	if node is Label and node.text == text:
		return node
	for child in node.get_children():
		var found := line_label(child, text)
		if found != null:
			return found
	return null

func check(ok: bool, description: String) -> bool:
	if not ok:
		fail(description)
	return ok

func fail(description: String) -> void:
	push_error(description)
	quit(1)
