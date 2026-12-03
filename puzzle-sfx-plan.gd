extends RefCounted
## Pure plan: same round, material states and visual impact clocks -> same cues.
## No RNG, timers, audio devices or gameplay mutations here.

static func events(step: Dictionary, powers: Dictionary, wood: Dictionary, ice: Dictionary,
		impact: Dictionary, candy_cells: Array[int], cascade: int) -> Array[Dictionary]:
	var groups := {}
	var combo: String = step.get("combo_kind", "")
	var sources: Array = step.get("combo_sources", [])
	var target: int = step.get("combo_target", -1)
	if step.get("full_blast", false):
		var first := .15
		for delta: float in impact.values():
			first = minf(first, delta)
		_mark(groups, "mega-bomb", first)
	else:
		var has_bomb := combo == "kite_bomb"
		if has_bomb:
			_mark(groups, "bomb", impact.get(target, .075))
		if combo in ["rocket_cross", "triple_cross"]:
			_mark(groups, "rocket", .095)
		for index: int in powers:
			if not combo.is_empty() and sources.has(index):
				continue
			if powers[index] == 3:
				_mark(groups, "bomb", impact.get(index, .075))
				has_bomb = true
		for index: int in powers:
			if not combo.is_empty() and sources.has(index):
				continue
			if powers[index] in [1, 2]:
				_mark(groups, "rocket", .04 if has_bomb else .095)

	for cell: int in wood:
		_mark(groups, "wood-shatter" if wood[cell] else "wood-crack", impact.get(cell, .0))
	for cell: int in ice:
		_mark(groups, "ice-shatter" if ice[cell] == 1 else "ice-crack", impact.get(cell, .0))

	# Aggregate candy into one tactile snap for a full match; not 90 copies
	# under a full-board clear. Mix below the material / power foreground.
	if not candy_cells.is_empty() and not groups.has("mega-bomb"):
		var first_candy := .3
		for cell: int in candy_cells:
			first_candy = minf(first_candy, float(impact.get(cell, .0)))
		_mark(groups, "candy-break", first_candy)
		groups["candy-break"].count = candy_cells.size()

	var result: Array[Dictionary] = []
	for kind: String in groups:
		var event: Dictionary = groups[kind]
		event.pitch = 1.0 + minf(.16, maxf(0, cascade - 1) * .037) if kind == "candy-break" else 1.0
		event.gain = minf(1.7, maxf(0.0, float(event.count - 1) * .46))
		if kind == "candy-break" and groups.size() > 1:
			event.gain -= 2.8
		if groups.has("mega-bomb") and kind != "mega-bomb":
			event.gain -= 5.5
		result.append(event)
	result.sort_custom(func(a, b): return a.kind < b.kind if a.time == b.time else a.time < b.time)
	return result

static func _mark(groups: Dictionary, kind: String, when: float) -> void:
	when = clampf(when, .0, .45)
	if groups.has(kind):
		groups[kind].count += 1
		groups[kind].time = minf(groups[kind].time, when)
	else:
		groups[kind] = {"kind":kind, "time":when, "count":1}
