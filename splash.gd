extends TextureRect

@onready var progress: ProgressBar = $Loading

func _ready() -> void:
	var entrance := create_tween()
	entrance.tween_property(progress, "value", 65.0, .22)
	await entrance.finished
	var game := load("res://main.tscn") as PackedScene
	var finish := create_tween()
	finish.tween_property(progress, "value", 100.0, .12)
	await finish.finished
	get_tree().change_scene_to_packed(game)
