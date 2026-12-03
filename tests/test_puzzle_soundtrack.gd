extends SceneTree

var failed := false
func _initialize() -> void:
	call_deferred("_run")

func require(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		push_error(message)

func _run() -> void:
	if "--saina-test" not in OS.get_cmdline_user_args():
		quit(1)
		return
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.install_puzzle_audio()
	var track := game.audio.custom_soundtrack as AudioStreamMP3
	var original := load("res://lofi rain.mp3") as AudioStreamMP3
	require(track != null and track.loop and track.data == original.data and track.get_length() > 200.0,
		"The owner's real root MP3 is loaded unchanged and loops")
	require(not game.audio_enabled("music") and game.audio_enabled("sound") and not game.audio.music.playing,
		"Music is opt-in and SFX stay on by default")
	var menu_music: Button = game.view.find_child("PuzzleMusicToggle", true, false)
	var menu_sfx: Button = game.view.find_child("PuzzleSfxToggle", true, false)
	require(menu_music != null and menu_sfx != null and menu_music.text == "" and menu_sfx.text == "",
		"Menu controls are two icon-only buttons")
	require(menu_music.accessibility_name.contains("خاموش") and menu_sfx.accessibility_name.contains("روشن"),
		"Accessible states match the initially crossed-out music and enabled speaker")
	menu_music.pressed.emit()
	require(game.audio_enabled("music") and game.audio.music.playing and menu_music.accessibility_name.contains("روشن"),
		"Music starts through the main-menu icon")
	menu_sfx.pressed.emit()
	require(not game.audio_enabled("sound") and game.audio.music.playing and menu_sfx.accessibility_name.contains("خاموش"),
		"Muting SFX does not mute the soundtrack")
	var player: AudioStreamPlayer = game.audio.music
	player.seek(32.0)
	game.start_level(0, [], false)
	await create_timer(.11).timeout
	require(game.audio.music == player and player.playing and player.stream == track and player.get_playback_position() > 25.0,
		"Playback continues through the transition into the board without restarting")
	var board_music: Button = game.view.find_child("PuzzleMusicToggle", true, false)
	var board_sfx: Button = game.view.find_child("PuzzleSfxToggle", true, false)
	require(board_music.accessibility_name.contains("روشن") and board_sfx.accessibility_name.contains("خاموش"),
		"Board shows the same two independent states")
	board_music.pressed.emit()
	require(not player.playing and not game.audio_enabled("music"),"Board music off stops playback and draws the slash")
	game.audio_menu()
	var settings_sfx: Button = game.overlay.find_child("PuzzleSfxToggle", true, false)
	settings_sfx.pressed.emit()
	require(game.audio_enabled("sound") and board_sfx.accessibility_name.contains("روشن") and not player.playing,
		"Settings and board update together and SFX can be on with music off")
	game.test_mode = false
	game.save_progress()
	game.test_mode = true
	require(FileAccess.file_exists(game.SAVE_PATH), "The options were saved in the isolated test profile")
	game.progress.options = {}
	game.load_progress()
	require(game.progress.options.get("music", true) == false and game.progress.options.get("sound", false) == true,
		"Both user-selected states survive save and reload")
	for suffix in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(game.SAVE_PATH + suffix))
	game.queue_free()
	await process_frame
	await create_timer(.15).timeout
	if not failed:
		print("PUZZLE SOUNDTRACK PASS: owner's exact MP3 and loop, default muted music, real icon signals, uninterrupted board transition, independent saved settings")
	quit(1 if failed else 0)
