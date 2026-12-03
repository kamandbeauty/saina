extends RefCounted

const Board = preload("res://board.gd")

const FIRST_PROCEDURAL := 150
const SAND_LESSON := 5
const REVISION := 13
const DIFFICULTIES := ["easy", "normal", "hard", "expert"]

# Every deterministic five-stage bag includes a breather. More demanding
# boards become common, never mandatory every time. No stage count is capped.
static func challenge(index: int, start_at: int = 20) -> int:
	var position := maxi(0, index - start_at)
	@warning_ignore("integer_division")
	var block := position / 5
	var ratings: Array[int]
	if position < 65:
		ratings = [0, 0, 1, 1, 2]
	elif position < 180:
		ratings = [0, 1, 1, 2, 2]
	else:
		ratings = [0, 1, 2, 2, 3]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("five-challenges/%d" % block)
	for i in range(4, 0, -1):
		var j := rng.randi_range(0, i)
		var prev := ratings[i]
		ratings[i] = ratings[j]
		ratings[j] = prev
	return ratings[position % 5]

static func with_variation(original: Dictionary, index: int) -> Dictionary:
	if index < 20:
		return original
	var result := original.duplicate(true)
	var rating := challenge(index)
	result.difficulty = DIFFICULTIES[rating]
	result.previous_moves = int(original.moves)
	# Keep authored geometry and targets; use a conservative range for moves.
	# Higher difficulty can actually be followed by an easier stage.
	var budget_shift: int = [5, 2, 0, -1][rating]
	result.moves = maxi(20, int(original.moves) + budget_shift)
	return result

static func sand_lesson() -> Dictionary:
	var config := _sand_layout(6, 5)
	config.title = "ردّ شن سیاه"
	config.intro = "کنار شن سیاه مهره بترکون تا همهٔ خونه‌ها پوشیده بشن."
	config.moves = 34
	config.goals = {"0":10}
	config.difficulty = "normal"
	config.starter_powers = {"44":4, "45":1}
	config.layout_revision = REVISION
	config.heritage_chapter = 0
	return config

static func generated(authored: Array, index: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("saina-endless-v13/%d" % index)
	var rating := challenge(index)
	var data: Dictionary
	if posmod(index, 9) in [2, 7]:
		var w := 6 + int(rating >= 2 and rng.randi_range(0, 1) == 1)
		var h := 5 + int(rating >= 2)
		data = _sand_layout(w, h)
		data.goals = {str(rng.randi_range(0, Board.TYPES - 1)): 11 + rating * 3}
		data.intro = "کنار شن سیاه مهره حذف کن تا همهٔ برد رو بپوشونه."
		data.moves = 39 - rating * 2 + rng.randi_range(0, 3)
		data.starter_powers = {"44": 1 + rng.randi_range(0, 3), "45": 2 + rng.randi_range(0, 2)}
	else:
		var template := rng.randi_range(30, authored.size() - 1)
		data = authored[template].duplicate(true)
		# Vary the quota modestly while respecting the shape and achievable goals.
		for color in data.goals:
			data.goals[color] = clampi(int(data.goals[color]) + rng.randi_range(-2, 2) + rating, 8, 29)
		data.moves = clampi(int(data.moves) + [7,5,3,1][rating] + rng.randi_range(0, 3), 24, 45)
	data.difficulty = DIFFICULTIES[rating]
	data.layout_revision = REVISION
	return data

static func _sand_layout(width: int, height: int) -> Dictionary:
	@warning_ignore("integer_division")
	var left := (Board.COLS - width) / 2
	@warning_ignore("integer_division")
	var top := (Board.ROWS - height) / 2
	var holes: Array[int] = []
	for row in Board.ROWS:
		for col in Board.COLS:
			if row < top or row >= top + height or col < left or col >= left + width:
				holes.append(row * Board.COLS + col)
	var nw := top * Board.COLS + left
	var se := (top + height - 1) * Board.COLS + left + width - 1
	return {"holes":holes, "sand":[nw, nw + width - 1, se - width + 1, se]}
