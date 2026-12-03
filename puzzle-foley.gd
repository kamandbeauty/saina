extends Node
## A small independent voice pool. A sound never changes the stream of a voice
## already playing unless a more important hit has to take that voice.

signal started(kind: String, stream_path: String)
const VOICES := 7
const BUS := &"PuzzleFoley"
const CUES := {
	"candy-break":[preload("res://assets/sfx-v21/candy-break-1.ogg"),preload("res://assets/sfx-v21/candy-break-2.ogg"),preload("res://assets/sfx-v21/candy-break-3.ogg")],
	"wood-crack":[preload("res://assets/sfx-v21/wood-crack-1.ogg"),preload("res://assets/sfx-v21/wood-crack-2.ogg")],
	"wood-shatter":[preload("res://assets/sfx-v21/wood-shatter-1.ogg"),preload("res://assets/sfx-v21/wood-shatter-2.ogg")],
	"ice-crack":[preload("res://assets/sfx-v21/ice-crack-1.ogg"),preload("res://assets/sfx-v21/ice-crack-2.ogg")],
	"ice-shatter":[preload("res://assets/sfx-v21/ice-shatter-1.ogg"),preload("res://assets/sfx-v21/ice-shatter-2.ogg")],
	"rocket":[preload("res://assets/sfx-v21/rocket-1.ogg"),preload("res://assets/sfx-v21/rocket-2.ogg")],
	"bomb":[preload("res://assets/sfx-v21/bomb-1.ogg"),preload("res://assets/sfx-v21/bomb-2.ogg")],
	"mega-bomb":[preload("res://assets/sfx-v21/mega-bomb-1.ogg"),preload("res://assets/sfx-v21/mega-bomb-2.ogg")],
}
const MIX_DB := {"candy-break":-13.0, "wood-crack":-10.0, "wood-shatter":-8.5,
	"ice-crack":-13.0, "ice-shatter":-11.0, "rocket":-10.0, "bomb":-6.0, "mega-bomb":-5.0}
const PRIORITY := {"candy-break":0, "wood-crack":1, "wood-shatter":2,
	"ice-crack":1, "ice-shatter":2, "rocket":3, "bomb":4, "mega-bomb":5}
var players: Array[AudioStreamPlayer] = []
var ages: Array[int] = []
var slots: Array[int] = []
var last := {}
var ordinal := 0

func _ready() -> void:
	var bus_index := AudioServer.get_bus_index(BUS)
	if bus_index < 0:
		AudioServer.add_bus()
		bus_index = AudioServer.bus_count - 1
		AudioServer.set_bus_name(bus_index, BUS)
		var limiter := AudioEffectHardLimiter.new()
		limiter.ceiling_db = -3.0
		AudioServer.add_bus_effect(bus_index, limiter)
	for i in VOICES:
		var player := AudioStreamPlayer.new()
		player.bus = BUS
		add_child(player)
		players.append(player)
		ages.append(-1)
		slots.append(-1)

func cue(kind: String, gain: float = .0, pitch: float = 1.0) -> void:
	if not CUES.has(kind):
		return
	var priority: int = PRIORITY[kind]
	var index := _available(priority)
	if index < 0:
		return
	var options: Array = CUES[kind]
	var variant := (int(last.get(kind, -1)) + 1) % options.size()
	last[kind] = variant
	var player := players[index]
	if player.playing:
		player.stop()
	player.stream = options[variant]
	player.volume_db = float(MIX_DB[kind]) + clampf(gain, -12.0, 2.0)
	player.pitch_scale = clampf(pitch * [1.0, .976, 1.021][variant % 3], .83, 1.23)
	ordinal += 1
	slots[index] = priority
	ages[index] = ordinal
	player.play()
	started.emit(kind, player.stream.resource_path)

func stop_all() -> void:
	for player in players:
		player.stop()

func _exit_tree() -> void:
	stop_all()
	for player in players:
		if is_instance_valid(player):
			player.stream = null

func _available(priority: int) -> int:
	var candidate := -1
	for i in players.size():
		if not players[i].playing:
			return i
		if slots[i] > priority:
			continue
		if candidate < 0 or slots[i] < slots[candidate] or (slots[i] == slots[candidate] and ages[i] < ages[candidate]):
			candidate = i
	return candidate
