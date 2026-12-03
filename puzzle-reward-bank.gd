extends RefCounted

## Persistent inventory for pre-level power-ups. Eligibility (frontier only,
## first combo or first clear) belongs to the stage runner, not the bank.
const KINDS := [1, 2, 3, 4, 5]
const STOCK_CAP := 9
const WELCOME_STOCK := 1

static func normalize(raw: Variant) -> Dictionary:
	# A missing bank means a new save or first version upgrade. A populated
	# bank with depleted or invalid stock never gets a second welcome grant.
	var fresh: bool = raw == null or (raw is Dictionary and raw.is_empty())
	var source: Dictionary = raw if raw is Dictionary else {}
	var saved_stock: Variant = source.get("stock", {})
	var stock: Dictionary = {}
	for kind: int in KINDS:
		var key := str(kind)
		var count: Variant = saved_stock.get(key, saved_stock.get(kind, 0)) if saved_stock is Dictionary else 0
		stock[key] = WELCOME_STOCK if fresh else _bounded_integer(count, 0, STOCK_CAP)
	var cursor := _kind_id(source.get("cursor", 1))
	return {
		"stock": stock,
		"cursor": cursor if cursor > 0 else 1,
		"streak": _bounded_integer(source.get("streak", 0), 0, 1),
	}

static func remaining(bank: Dictionary, requested_kind: Variant) -> int:
	var kind := _kind_id(requested_kind)
	return int(normalize(bank).stock[str(kind)]) if kind > 0 else 0

static func grant(bank: Dictionary) -> int:
	_prepare(bank)
	return _grant_next(bank)

static func finish_frontier(bank: Dictionary) -> int:
	_prepare(bank)
	if int(bank.streak) == 0:
		bank.streak = 1
		return 0
	bank.streak = 0
	return _grant_next(bank)

static func reset_streak(bank: Dictionary) -> void:
	_prepare(bank)
	bank.streak = 0

static func redeem(bank: Dictionary, requested: Array) -> Array[int]:
	_prepare(bank)
	var redeemed: Array[int] = []
	var stock: Dictionary = bank.stock
	for requested_kind: Variant in requested:
		var kind := _kind_id(requested_kind)
		if kind == 0 or redeemed.has(kind):
			continue
		var key := str(kind)
		if int(stock[key]) > 0:
			stock[key] -= 1
			redeemed.append(kind)
	return redeemed

static func _grant_next(bank: Dictionary) -> int:
	var stock: Dictionary = bank.stock
	var cursor: int = bank.cursor
	for offset in KINDS.size():
		var kind: int = KINDS[(cursor - 1 + offset) % KINDS.size()]
		var key := str(kind)
		if int(stock[key]) >= STOCK_CAP:
			continue
		stock[key] += 1
		bank.cursor = KINDS[kind % KINDS.size()]
		return kind
	# At full capacity there is no misleading grant and no cursor movement.
	return 0

static func _prepare(bank: Dictionary) -> void:
	var safe := normalize(bank)
	bank.merge(safe, true)

static func _kind_id(value: Variant) -> int:
	if (value is int or value is float) and value >= 1 and value <= KINDS.size() and value == int(value):
		return int(value)
	if value is String:
		for kind: int in KINDS:
			if value == str(kind):
				return kind
	return 0

static func _bounded_integer(value: Variant, lower: int, upper: int) -> int:
	if value is int:
		return clampi(value, lower, upper)
	if value is float and is_finite(value) and value == floor(value):
		return int(clampf(value, float(lower), float(upper)))
	return lower
