extends Node

const RATE = 16000
const NOTES = [0, 2, 3, 5, 7, 8, 11, 12]
const MOTIF = [0, 2, 3, 4, 3, 2, 1, 0, 2, 4, 5, 4, 3, 2, 1, 0]
const EFFECTS = {"match":[440.0,.10], "fall":[208.0,.07], "chain":[660.0,.17], "honey":[245.0,.15], "mega":[106.0,.43], "power":[92.0,.25], "work":[523.0,.23], "win":[659.0,.28]}

var music := AudioStreamPlayer.new()
var effects := AudioStreamPlayer.new()
var bank := {}
var custom_soundtrack: AudioStream = null

func _ready() -> void:
	add_child(music)
	add_child(effects)
	music.volume_db = -20
	effects.volume_db = -12
	effects.max_polyphony = 4

func settings(options: Dictionary) -> void:
	# Standalone puzzle supplies its own track, with opt-in playback.
	if options.get("music", custom_soundtrack == null):
		if music.stream == null:
			music.stream = custom_soundtrack if custom_soundtrack != null else compose()
		if not music.playing:
			music.play()
	else:
		music.stop()
	if not options.get("sound", true):
		effects.stop()

func cue(kind: String, options: Dictionary, haptic_only: bool = false) -> void:
	if not haptic_only and options.get("sound", true) and EFFECTS.has(kind):
		if not bank.has(kind):
			var tone: Array = EFFECTS[kind]
			bank[kind] = polished_cue(kind, tone[0], tone[1]) if kind in ["chain", "honey", "mega"] else pluck(tone[0], tone[1], kind == "power")
		effects.stream = bank[kind]
		effects.play()
	if kind in ["power", "chain", "mega", "win"] and options.get("haptic", true) and OS.has_feature("mobile"):
		Input.vibrate_handheld(int({"power":35, "chain":18, "mega":57, "win":60}[kind]))

func pcm(data: PackedByteArray, loop: bool = false) -> AudioStreamWAV:
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.data = data
	if loop:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_end = data.size() / 2
	return stream

func pluck(frequency: float, length: float, low: bool) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(int(length * RATE) * 2)
	for i in data.size() / 2:
		var t := float(i) / RATE
		var decay := sin(PI * minf(1, t / .012) * .5) * pow(1.0 - t / length, 2)
		var phase := TAU * frequency * t
		var value := sin(phase) + .32 * sin(phase * (1.51 if low else 2.01))
		data.encode_s16(i*2, int(value * decay * 16000))
	return pcm(data)

func polished_cue(kind: String, frequency: float, length: float) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(int(RATE * length) * 2)
	for i in data.size() / 2:
		var t := float(i) / RATE
		var progress := t / length
		var envelope := minf(1.0, t * 170.0) * pow(1.0 - progress, 2.3)
		var sample: float
		if kind == "chain":
			var chord := TAU * frequency * t
			var echo := maxf(0.0, t - .047)
			sample = .62 * sin(chord) + .27 * sin(chord * 1.50)
			sample += .31 * minf(1.0, echo * 140.0) * sin(TAU * frequency * 2.0 * echo)
		elif kind == "mega":
			var low := TAU * frequency * (.54 * t + .052 * (1.0 - exp(-t / .052)))
			var crackle := sin(float(i) * 132.17 + sin(float(i) * .925) * 7.3) * .16 * exp(-t / .09)
			sample = .73 * sin(low) + .17 * sin(low * 1.91) + crackle
		else:
			var phase := TAU * frequency * t * (1.0 - progress * .30)
			sample = .73 * sin(phase) + .19 * sin(phase * 2.02)
		data.encode_s16(i * 2, roundi(sample * envelope * 15000))
	return pcm(data)

func compose() -> AudioStreamWAV:
	var data := PackedByteArray()
	var beat := RATE / 2
	data.resize(MOTIF.size() * beat * 2)
	for i in data.size() / 2:
		var note := i / beat
		var t := float(i % beat) / RATE
		var semitone: int = NOTES[MOTIF[note]]
		var pitch := 261.63 * pow(2.0, semitone / 12.0)
		var phase := TAU * pitch * t
		var envelope := minf(1.0, t * 90.0) * pow(1.0 - t * 2.0, 2)
		var sample := sin(phase) + .30 * sin(phase * 2.003) + .18 * sin(phase * 3.01)
		var drone := sin(TAU * 130.815 * float(i) / RATE) * sin(PI * float(i) / (data.size()/2.0))
		data.encode_s16(i*2, int(sample * envelope * 8500 + drone * 1500))
	return pcm(data, true)
