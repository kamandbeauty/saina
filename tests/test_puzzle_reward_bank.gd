# godot --headless --path . --script res://tests/test_puzzle_reward_bank.gd
extends SceneTree

const Bank = preload("res://puzzle-reward-bank.gd")

func _initialize() -> void:
	if not (welcome_and_validation() and grants_and_cursor() and consecutive_clears() and redemption()):
		quit(1)
		return
	print("PUZZLE REWARD BANK PASS: welcome once, capped fair rotation, ConfigFile persistence, two-clear grants, validated single-type redemption")
	quit(0)

func welcome_and_validation() -> bool:
	var bank := Bank.normalize({})
	if not verify(bank == Bank.normalize(null) and bank.cursor == 1 and bank.streak == 0
			and bank.stock == {"1":1, "2":1, "3":1, "4":1, "5":1}, "New players receive one of each starter"):
		return false
	var empty: Array[int] = Bank.redeem(bank, [1, 2, 3, 4, 5])
	var file := ConfigFile.new()
	file.set_value("puzzle", "reward_bank", bank)
	var reloaded := ConfigFile.new()
	if not verify(empty == [1, 2, 3, 4, 5] and reloaded.parse(file.encode_to_text()) == OK,
			"The standard game persistence can serialize a depleted bank"):
		return false
	bank = Bank.normalize(reloaded.get_value("puzzle", "reward_bank"))
	if not verify(bank.stock == {"1":0, "2":0, "3":0, "4":0, "5":0}, "Reloading an exhausted stock does not repeat the welcome pack"):
		return false
	var malformed := {"stock":{1:12, "2":-4, "3":3.0, "4":"5", "5":4.5, "6":500}, "cursor":98, "streak":-2}
	var sanitized := Bank.normalize(malformed)
	return verify(sanitized == {"stock":{"1":9, "2":0, "3":3, "4":0, "5":0}, "cursor":1, "streak":0}
			and malformed.stock[1] == 12 and Bank.normalize({"stock":[]}).stock["1"] == 0,
			"Bad saved values are clamped or rejected without mutating inputs or recreating gifts")

func grants_and_cursor() -> bool:
	var bank := Bank.normalize({})
	for expected: int in [1, 2, 3, 4, 5, 1, 2]:
		if not verify(Bank.grant(bank) == expected, "Awards rotate across all five powers"):
			return false
	var file := ConfigFile.new()
	file.set_value("puzzle", "reward_bank", bank)
	var reload := ConfigFile.new()
	if not verify(reload.parse(file.encode_to_text()) == OK, "Save/reload the award cursor"):
		return false
	bank = Bank.normalize(reload.get_value("puzzle", "reward_bank"))
	if not verify(Bank.grant(bank) == 3, "The next power is preserved across a restart"):
		return false
	var near_full := Bank.normalize({"stock":{"1":9, "2":9, "3":9, "4":8, "5":9}, "cursor":2})
	if not verify(Bank.grant(near_full) == 4 and near_full.stock["4"] == 9 and near_full.cursor == 5,
			"Grant skips capped types without skipping the available type"):
		return false
	return verify(Bank.grant(near_full) == 0 and near_full.cursor == 5 and near_full.stock.values() == [9, 9, 9, 9, 9],
			"Full inventory yields no reward and keeps the cursor stable")

func consecutive_clears() -> bool:
	var bank := Bank.normalize(null)
	if not verify(Bank.finish_frontier(bank) == 0 and bank.streak == 1, "First frontier win advances the streak without granting"):
		return false
	if not verify(Bank.grant(bank) == 1 and Bank.finish_frontier(bank) == 2 and bank.streak == 0,
			"A separate combo grant does not consume the two-win grant"):
		return false
	if not verify(Bank.finish_frontier(bank) == 0 and bank.streak == 1, "A new two-clear cycle starts after a grant"):
		return false
	Bank.reset_streak(bank)
	return verify(bank.streak == 0 and bank.stock["2"] == 2 and Bank.finish_frontier(bank) == 0
			and Bank.finish_frontier(bank) == 3, "Breaking a streak preserves inventory and requires two new first-clears")

func redemption() -> bool:
	var bank := Bank.normalize({"stock":{"1":3, "2":1, "3":0, "4":1, "5":2}})
	var chosen := Bank.redeem(bank, [5, "5", 3, 4.0, 4, "2", 7, -1, 1.1, false, "x", 1, 1])
	if not verify(chosen == [5, 4, 2, 1] and bank.stock == {"1":2, "2":0, "3":0, "4":0, "5":1},
			"Redemption consumes each available valid kind only once in the requested selection order"):
		return false
	return verify(Bank.redeem(bank, [2,3,4]).is_empty() and Bank.remaining(bank, "2") == 0
			and Bank.remaining(bank, 5) == 1 and Bank.remaining(bank, 7) == 0,
			"Unavailable types cannot become negative; read remaining counts without changing stock")

func verify(ok: bool, message: String) -> bool:
	if not ok:
		push_error(message)
	return ok
