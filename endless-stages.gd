extends RefCounted

const Board = preload("res://board.gd")

const FIRST_PROCEDURAL := 150
const SAND_LESSON := 5
const REVISION := 13
const DIFFICULTIES := ["easy", "normal", "hard", "expert"]

const BAG_SIZE := 5
const INTRO_MOVES := [3, 0, -1, -2]
const AUTHORED_MOVES := [5, 2, 0, -1]
const GENERATED_MOVES := [7, 5, 3, 1]

# Each weighted bag is drawn with no equal neighbors. Both seam ratings can be
# computed directly by index, so even stage 20,000 needs no preceding history.
static func challenge(index: int, start_at: int = 20) -> int:
	var position := maxi(0, index)
	@warning_ignore("integer_division")
	var block := position / BAG_SIZE
	var first := _seam_rating(block, start_at)
	var next_first := _seam_rating(block + 1, start_at)
	var counts: Array[int] = [0, 0, 0, 0]
	for kind: int in _weighted_ratings(block, start_at):
		counts[kind] += 1
	counts[first] -= 1
	var sequence: Array[int] = [first]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("saina-difficulty-v14/bag/%d/%d" % [start_at, block])
	_fill_bag(sequence, counts, next_first, rng)
	return sequence[position % BAG_SIZE]

static func _weighted_ratings(block: int, start_at: int) -> Array[int]:
	var offset := block * BAG_SIZE - start_at
	if offset < 65:
		return [0, 0, 1, 1, 2]
	if offset < 180:
		return [0, 1, 1, 2, 2]
	return [0, 1, 2, 2, 3]

static func _seam_rating(block: int, start_at: int) -> int:
	if block == 0:
		return 0 # Start the teaching campaign gently.
	var variants: Array[int] = []
	for kind: int in _weighted_ratings(block, start_at):
		if not variants.has(kind):
			variants.append(kind)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("saina-difficulty-v14/seam/%d/%d" % [start_at, block])
	return variants[rng.randi_range(0, variants.size() - 1)]

static func _fill_bag(sequence: Array[int], counts: Array[int], next_first: int, rng: RandomNumberGenerator) -> bool:
	if sequence.size() == BAG_SIZE:
		return true
	var candidates := _allowed_ratings(sequence, counts, next_first)
	while not candidates.is_empty():
		var roll := rng.randi_range(0, candidates.size() - 1)
		var choice: int = candidates[roll]
		candidates.remove_at(roll)
		sequence.append(choice)
		counts[choice] -= 1
		if _fill_bag(sequence, counts, next_first, rng):
			return true
		counts[choice] += 1
		sequence.pop_back()
	return false

static func _allowed_ratings(sequence: Array[int], counts: Array[int], next_first: int) -> Array[int]:
	var candidates: Array[int] = []
	for kind in DIFFICULTIES.size():
		if counts[kind] <= 0 or kind == sequence.back():
			continue
		if sequence.size() == BAG_SIZE - 1 and kind == next_first:
			continue
		candidates.append(kind)
	return candidates

# v13 used this rating for generated board shapes, RNG and goal counts.
# Keep it for those decisions so a returning player's in-progress board still
# matches its original level definition.
static func _legacy_challenge(index: int, start_at: int = 20) -> int:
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

static func with_intro_variation(original: Dictionary, index: int) -> Dictionary:
	var result := original.duplicate(true)
	var rating := challenge(index)
	result.difficulty = DIFFICULTIES[rating]
	result.previous_moves = maxi(int(original.moves), int(original.get("previous_moves", 0)))
	result.moves = maxi(20, int(original.moves) + int(INTRO_MOVES[rating]))
	return result

static func with_variation(original: Dictionary, index: int) -> Dictionary:
	if index < 20:
		return with_intro_variation(original, index)
	var result := original.duplicate(true)
	var rating := challenge(index)
	result.difficulty = DIFFICULTIES[rating]
	# A generated board can still use this template's exact v13 move baseline.
	result.legacy_moves = maxi(20, int(original.moves) + int(AUTHORED_MOVES[_legacy_challenge(index)]))
	result.previous_moves = maxi(maxi(int(original.moves), int(result.legacy_moves)), int(original.get("previous_moves", 0)))
	# Only the move budget changes, never the authored shape or goal quotas.
	result.moves = maxi(20, int(original.moves) + int(AUTHORED_MOVES[rating]))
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
	return with_intro_variation(config, SAND_LESSON)

static func generated(authored: Array, index: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("saina-endless-v13/%d" % index)
	var rating := challenge(index)
	var legacy_rating := _legacy_challenge(index)
	var legacy_moves: int
	var data: Dictionary
	if posmod(index, 9) in [2, 7]:
		var w := 6 + int(legacy_rating >= 2 and rng.randi_range(0, 1) == 1)
		var h := 5 + int(legacy_rating >= 2)
		data = _sand_layout(w, h)
		data.goals = {str(rng.randi_range(0, Board.TYPES - 1)): 11 + legacy_rating * 3}
		data.intro = "کنار شن سیاه مهره حذف کن تا همهٔ برد رو بپوشونه."
		var move_roll := rng.randi_range(0, 3)
		legacy_moves = 39 - legacy_rating * 2 + move_roll
		data.moves = 39 - rating * 2 + move_roll
		data.starter_powers = {"44": 1 + rng.randi_range(0, 3), "45": 2 + rng.randi_range(0, 2)}
	else:
		var template := rng.randi_range(30, authored.size() - 1)
		data = authored[template].duplicate(true)
		# Use the same old geometry and quotas to resume an active v13 game.
		for color in data.goals:
			data.goals[color] = clampi(int(data.goals[color]) + rng.randi_range(-2, 2) + legacy_rating, 8, 29)
		var move_roll := rng.randi_range(0, 3)
		var legacy_template_moves := int(data.get("legacy_moves", data.moves))
		legacy_moves = clampi(legacy_template_moves + int(GENERATED_MOVES[legacy_rating]) + move_roll, 24, 45)
		data.moves = clampi(legacy_template_moves + int(GENERATED_MOVES[rating]) + move_roll, 24, 45)
		data.erase("legacy_moves")
	data.previous_moves = maxi(legacy_moves, int(data.get("previous_moves", 0)))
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
