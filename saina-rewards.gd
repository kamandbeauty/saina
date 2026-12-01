extends RefCounted

const MAX_LIVES = 5
const REFILL_SECONDS = 1800
const TOOL_PRICE = 75
const DAILY_WINS = 3

static func synchronize(state: Dictionary, now: int, date: String) -> void:
	if date > str(state.get("date", "")):
		state.date = date
		state.wins = 0
		state.daily = false
		state.mission = false
		state.chest = false
	var anchor := int(state.get("life_clock", now))
	var lives := clampi(int(state.get("lives", MAX_LIVES)), 0, MAX_LIVES)
	if now < anchor:
		# Clock rollback must not grant lives or reset the refill anchor.
		state.lives = lives
		return
	var replenished := maxi(0, now - anchor) / REFILL_SECONDS
	state.lives = mini(MAX_LIVES, lives + replenished)
	state.life_clock = now if state.lives == MAX_LIVES else anchor + replenished * REFILL_SECONDS

static func lose_life(state: Dictionary, now: int) -> void:
	if state.lives == MAX_LIVES:
		state.life_clock = now
	state.lives = maxi(0, int(state.lives) - 1)

static func claim(state: Dictionary, kind: String) -> int:
	match kind:
		"daily":
			if not state.daily:
				state.daily = true
				return 50
		"mission":
			if not state.mission and state.wins >= DAILY_WINS:
				state.mission = true
				return 90
		"chest":
			if state.daily and state.mission and not state.chest:
				state.chest = true
				state.stock = int(state.get("stock", 0)) + 1
				return 120
	return 0
