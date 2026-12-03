extends RefCounted

## Persistent inventory for pre-level power-ups. Rocket orientation is selected
## during delivery; a board's horizontal/vertical special IDs are still distinct.
const ROCKET := 1
const BOMB := 3
const KITE := 4
const KINDS := [ROCKET, BOMB, KITE]
const SCHEMA_VERSION := 2
const STOCK_CAP := 9
const MIGRATED_CAP := STOCK_CAP * 2
const WELCOME_STOCK := 1


static func normalize(raw: Variant) -> Dictionary:
	# A missing bank means a new save or first version upgrade. A populated
	# bank with depleted or invalid stock never gets a second welcome grant.
	var fresh: bool = raw == null or (raw is Dictionary and raw.is_empty())
	var source: Dictionary = raw if raw is Dictionary else {}
	var saved_stock: Variant = source.get("stock", {})
	var pooled := _bounded_integer(source.get("schema", 0), 0, SCHEMA_VERSION) == SCHEMA_VERSION
	var stock: Dictionary = {}
	for kind: int in KINDS:
		var cap := MIGRATED_CAP if pooled and (kind == ROCKET or kind == BOMB) else STOCK_CAP
		stock[str(kind)] = WELCOME_STOCK if fresh else _read_stock(saved_stock, kind, cap)
	if not fresh and not pooled:
		# Preserve both rocket directions, even above the normal award cap.
		stock[str(ROCKET)] += _read_stock(saved_stock, 2, STOCK_CAP)
		# The old starter-only color-bomb credit stays usable as a bomb.
		# Board-created color bombs and saved board specials are untouched.
		stock[str(BOMB)] += _read_stock(saved_stock, 5, STOCK_CAP)
	var cursor := _kind_id(source.get("cursor", ROCKET))
	return {
		"schema": SCHEMA_VERSION,
		"stock": stock,
		"cursor": cursor if cursor > 0 else ROCKET,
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
	var cursor: int = KINDS.find(int(bank.cursor))
	for offset in KINDS.size():
		var slot := (cursor + offset) % KINDS.size()
		var kind: int = KINDS[slot]
		var key := str(kind)
		if int(stock[key]) >= STOCK_CAP:
			continue
		stock[key] += 1
		bank.cursor = KINDS[(slot + 1) % KINDS.size()]
		return kind
	# At full capacity there is no misleading grant and no cursor movement.
	return 0


static func _prepare(bank: Dictionary) -> void:
	bank.merge(normalize(bank), true)


static func _kind_id(value: Variant) -> int:
	if value is int or (value is float and is_finite(value) and value == floor(value)):
		if value == 2:
			return ROCKET # Older callers may still pass the vertical board ID.
		if value in KINDS:
			return int(value)
	if value is String:
		if value == "2":
			return ROCKET
		for kind: int in KINDS:
			if value == str(kind):
				return kind
	return 0


static func _read_stock(stock: Variant, kind: int, cap: int) -> int:
	if not stock is Dictionary:
		return 0
	return _bounded_integer(stock.get(str(kind), stock.get(kind, 0)), 0, cap)


static func _bounded_integer(value: Variant, lower: int, upper: int) -> int:
	if value is int:
		return clampi(value, lower, upper)
	if value is float and is_finite(value) and value == floor(value):
		return int(clampf(value, float(lower), float(upper)))
	return lower
