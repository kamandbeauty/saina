extends RefCounted

const COLS = 10
const ROWS = 9
const COUNT = COLS * ROWS
const TYPES = 5
const Obstacles = preload("res://obstacles.gd")
const TRAY = -3
const MAX_HONEY_GROWTH := 4
var obstacles: Dictionary = {}
var _honey_seeds: Array[int] = []
var trays: Dictionary = {}
var sand: Dictionary = {}
var last_sand_spread: Array[int] = []
var _sand_seeds: Array[int] = []

var cells: Array[int] = []
var specials: Array[int] = []
var frost: Array[int] = []
var blocked: Dictionary = {}
var bricks: Dictionary = {}
var rng = RandomNumberGenerator.new()

func _init() -> void:
	rng.randomize()

func create(level: Dictionary) -> void:
	blocked.clear()
	bricks.clear()
	obstacles = Obstacles.initial(level)
	_honey_seeds = _honey_seeds_for(obstacles)
	trays.clear()
	for index in obstacles.keys():
		var kind: String = obstacles[index].kind
		if kind in Obstacles.BLOCKERS:
			bricks[index] = true
		elif kind == "tray":
			trays[index] = true
			obstacles.erase(index)
	for index in level.get("holes", []):
		blocked[int(index)] = true
	for index in level.get("bricks", []):
		if not blocked.has(int(index)):
			bricks[int(index)] = true
	_sand_seeds = _sand_origins(level, blocked)
	sand.clear()
	last_sand_spread.clear()
	for index: int in _sand_seeds:
		sand[index] = true
	specials.resize(COUNT)
	specials.fill(0)
	frost.resize(COUNT)
	frost.fill(0)
	for i in range(level.get("ice", []).size()):
		var index: int = level.ice[i]
		if index >= 0 and index < COUNT and not blocked.has(index) and not bricks.has(index) and not trays.has(index):
			frost[index] = 2 if i < int(level.get("hard", 0)) else 1
	shuffle()
	_plant_starter_powers(level.get("starter_powers", {}))

func _plant_starter_powers(raw: Variant) -> void:
	if not raw is Dictionary:
		return
	for key in raw:
		if not key is int and not (key is String and key.is_valid_int()):
			continue
		var cell := int(key)
		var value = raw[key]
		if cell < 0 or cell >= COUNT or cells[cell] < 0 or not (value is int or value is float):
			continue
		if value >= 1 and value <= 5 and value == int(value):
			specials[cell] = int(value)

func shuffle() -> void:
	# Preserve earned powers during reshuffles.
	cells.resize(COUNT)
	for index in COUNT:
		if blocked.has(index) or bricks.has(index) or trays.has(index):
			specials[index] = 0
	for _attempt in 200:
		cells.fill(-1)
		for index in COUNT:
			if bricks.has(index):
				cells[index] = -2
				continue
			if blocked.has(index):
				continue
			if trays.has(index):
				cells[index] = TRAY
				continue
			var allowed: Array[int] = [0, 1, 2, 3, 4]
			if index % COLS >= 2 and cells[index - 1] == cells[index - 2]:
				allowed.erase(cells[index - 1])
			if index >= 2 * COLS and cells[index - COLS] == cells[index - 2 * COLS]:
				allowed.erase(cells[index - COLS])
			if index % COLS > 0 and index >= COLS and cells[index-1] == cells[index-COLS] and cells[index-1] == cells[index-COLS-1]:
				allowed.erase(cells[index-1])
			cells[index] = allowed[rng.randi_range(0, allowed.size() - 1)]
		if runs().is_empty():
			if not hint().is_empty() or _first_swappable_pair().is_empty():
				return
	# If no ordinary match is possible, make a usable power rather than
	# suggesting a frozen candy or changing the authored ice overlay.
	var rescue := _first_swappable_pair()
	if rescue.size() == 2 and specials[rescue[0]] == 0:
		specials[rescue[0]] = 1

func swappable(index: int) -> bool:
	return index >= 0 and index < cells.size() and index < frost.size() and cells[index] >= 0 and frost[index] == 0

func _first_swappable_pair() -> Array[int]:
	for a in COUNT:
		if not swappable(a):
			continue
		for b: int in [a + 1, a + COLS]:
			if adjacent(a, b) and swappable(b):
				return [a, b]
	return []

static func adjacent(a: int, b: int) -> bool:
	return a >= 0 and b >= 0 and a < COUNT and b < COUNT and abs(a % COLS - b % COLS) + abs((a / COLS) - (b / COLS)) == 1

func swap_cells(a: int, b: int) -> void:
	var value: int = cells[a]
	cells[a] = cells[b]
	cells[b] = value
	value = specials[a]
	specials[a] = specials[b]
	specials[b] = value

func runs() -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for step: int in [1, COLS]:
		for i in COUNT:
			var before: bool = (i % COLS != 0) if step == 1 else (i >= COLS)
			if cells[i] < 0 or (before and cells[i] == cells[i - step]):
				continue
			var room: int = COLS - (i % COLS) if step == 1 else ROWS - (i / COLS)
			var length := 1
			while length < room and cells[i + length * step] == cells[i]:
				length += 1
			if length >= 3:
				var indices: Array[int] = []
				for j in length:
					indices.append(i + j * step)
				found.append({"step": step, "indices": indices})
	for row in ROWS - 1:
		for col in COLS - 1:
			var index: int = row * COLS + col
			var gem: int = cells[index]
			if gem >= 0 and cells[index + 1] == gem and cells[index + COLS] == gem and cells[index + COLS + 1] == gem:
				found.append({"step": 0, "indices": [index, index + 1, index + COLS, index + COLS + 1]})
	return found

func hint() -> Array[int]:
	for a in COUNT:
		if not swappable(a):
			continue
		for b: int in [a + 1 if a % COLS < COLS - 1 else -1, a + COLS]:
			if not swappable(b):
				continue
			if specials[a] > 0 or specials[b] > 0:
				return [a, b]
			if cells[a] == cells[b]:
				continue
			swap_cells(a, b)
			var found := not runs().is_empty()
			swap_cells(a, b)
			if found:
				return [a, b]
	return []

# Evaluate the immediate outcomes of normal swaps instead of showing the first
# valid move. The inexpensive hint() still serves board generation and checks.
func hint_for_goals(goals: Dictionary) -> Array[int]:
	var best: Array[int] = []
	var best_rank := -1
	for a in COUNT:
		if not swappable(a):
			continue
		for b: int in [a + 1 if a % COLS < COLS - 1 else -1, a + COLS]:
			if not swappable(b):
				continue
			if specials[a] == 0 and specials[b] == 0 and cells[a] == cells[b]:
				continue
			swap_cells(a, b)
			var forced: Array[int] = []
			for index: int in [a, b]:
				if specials[index] > 0:
					forced.append(index)
			var preview := plan(forced, [b, a], goals)
			if has_effect(preview):
				var rank := _hint_rank(preview, goals)
				if rank > best_rank:
					best_rank = rank
					best = [a, b]
			swap_cells(a, b)
	return best

func _hint_rank(preview: Dictionary, goals: Dictionary) -> int:
	var rank := 0
	var collected: Dictionary = {}
	for index: int in preview.removed:
		if cells[index] >= 0:
			rank += 1
			var color := str(cells[index])
			var already_counted := int(collected.get(color, 0))
			if already_counted < int(goals.get(color, 0)):
				collected[color] = already_counted + 1
				rank += 6
		if frost[index] > 0:
			rank += 20
		if bricks.has(index) and not preview.hits.has(index):
			rank += 16
	for index: int in preview.hits:
		var kind: String = obstacles[index].kind
		if kind == "honey":
			rank += 24
		elif kind == "key" or kind == "lock":
			rank += 22
		else:
			rank += 14 if obstacles[index].hp == 1 else 10
	for creation: Dictionary in preview.creations:
		var kind := int(creation.kind)
		rank += 11 if kind == 5 else (8 if kind == 3 or kind == 4 else 6)
		if frost[creation.index] > 0:
			rank += 20
	if not _sand_seeds.is_empty():
		rank += 22 * _sand_extensions(preview.removed).size()
	return rank

func plan(forced: Array = [], preferred: Array = [], goals: Dictionary = {}) -> Dictionary:
	var removed := {}
	var matched := {}
	var creations: Array[Dictionary] = []
	var groups: Array[Dictionary] = []
	for index: int in forced:
		if not blocked.has(index) and not trays.has(index):
			removed[index] = true
	for run in runs():
		var members := {}
		for index: int in run.indices:
			removed[index] = true
			matched[index] = true
			members[index] = true
		var group := {"members": members, "runs": [run]}
		for i in range(groups.size()-1, -1, -1):
			var other: Dictionary = groups[i]
			var overlaps := false
			for index in other.members:
				if members.has(index):
					overlaps = true
					break
			if overlaps:
				members.merge(other.members)
				group.runs.append_array(other.runs)
				groups.remove_at(i)
		groups.append(group)
	for group in groups:
		var best: Dictionary = {}
		var crossings := {}
		for run in group.runs:
			if run.step != 0:
				for index in run.indices:
					crossings[index] = int(crossings.get(index, 0)) + 1
			if run.indices.size() >= 4 and (best.is_empty() or run.indices.size() > best.indices.size()):
				best = run
		var spawn := -1
		var kind := 0
		for index: int in crossings:
			if crossings[index] >= 2 and specials[index] == 0 and not forced.has(index):
				spawn = index
				kind = 3
				break
		if kind == 0 and not best.is_empty():
			kind = 4 if best.step == 0 else (5 if best.indices.size() >= 5 else (1 if best.step == 1 else 2))
			var candidates: Array = preferred.duplicate()
			candidates.append(best.indices[1])
			candidates.append_array(best.indices)
			for index: int in candidates:
				if best.indices.has(index) and specials[index] == 0 and not forced.has(index):
					spawn = index
					break
		if spawn >= 0:
			creations.append({"index":spawn, "kind":kind})
	# Adjacent specials combine after an exchange; a color bomb adopts the
	# exchanged candy color, or the largest outstanding color when chained.
	var color_targets := {}
	var combo_kind := ""
	var combo_target := -1
	var combo_cells := {}
	var combo_sources := {}
	var direct := {}
	var full_blast := false
	if preferred.size() == 2 and adjacent(preferred[0], preferred[1]):
		var a: int = preferred[0] # The first preferred cell is the swap destination.
		var b: int = preferred[1]
		var ka: int = specials[a]
		var kb: int = specials[b]
		if ka == 5:
			color_targets[a] = cells[b]
		if kb == 5:
			color_targets[b] = cells[a]
		if ka > 0 and kb > 0:
			creations.clear()
			if swappable(a) and swappable(b):
				combo_kind = _paired_effect(ka, kb)
			if not combo_kind.is_empty():
				combo_sources[a] = true
				combo_sources[b] = true
				combo_target = _kite_bomb_destination(a, b, goals, removed) if combo_kind == "kite_bomb" else a
				combo_cells = _paired_footprint(combo_kind, combo_target)
				full_blast = combo_kind == "mega_bomb"
				removed[a] = true
				removed[b] = true
				removed.merge(combo_cells)
				direct.merge(combo_cells)
			else:
				_legacy_pair(ka, kb, a, b, direct, goals)
				removed.merge(direct)
	var thawed := {}
	var queue := removed.keys()
	var kite_destinations := {}
	var cursor := 0
	while cursor < queue.size():
		var origin: int = queue[cursor]
		cursor += 1
		# The two ingredients are consumed, not separately activated.
		if combo_sources.has(origin):
			continue
		if direct.has(origin) and frost[origin] > 0:
			continue
		var kind: int = specials[origin]
		if kind == 0:
			continue
		if kind == 5:
			var color: int = color_targets.get(origin, cells[origin])
			if not color_targets.has(origin):
				for candidate in TYPES:
					if int(goals.get(str(candidate), 0)) > int(goals.get(str(color), 0)):
						color = candidate
			for i in COUNT:
				if cells[i] == color:
					direct[i] = true
				if cells[i] == color and not removed.has(i):
					removed[i] = true
					queue.append(i)
			continue
		if kind == 4:
			var target := kite_target(removed, goals)
			if target >= 0:
				direct[target] = true
				kite_destinations[origin] = target
				removed[target] = true
				queue.append(target)
			continue
		for index in COUNT:
			if (cells[index] < 0 and not bricks.has(index)):
				continue
			var dx: int = abs(index % COLS - origin % COLS)
			var dy: int = abs((index / COLS) - (origin / COLS))
			if (kind == 1 and dy == 0) or (kind == 2 and dx == 0) or (kind == 3 and dx <= 1 and dy <= 1):
				direct[index] = true
				if not removed.has(index):
					removed[index] = true
					queue.append(index)
	for cell in direct:
		if frost[cell] > 0:
			thawed[cell] = true
			removed.erase(cell)
	creations = creations.filter(func(c): return not thawed.has(c.index))
	var converted := {}
	for creation in creations:
		converted[creation.index] = true
		removed.erase(creation.index)
	for index: int in removed.keys():
		# Contact damage comes from real matches and ordinary chains. A named
		# paired effect doesn't silently extend its exact footprint to neighbors.
		if not matched.has(index) and (combo_sources.has(index) or combo_cells.has(index)):
			continue
		for offset: int in [-COLS, COLS, -1, 1]:
			var neighbor := index + offset
			if cells[index] >= 0 and adjacent(index, neighbor) and bricks.has(neighbor):
				removed[neighbor] = true
	for index in trays:
		removed.erase(index)
	var hits := {}
	var keys_hit := false
	for index in obstacles:
		if not removed.has(index) and not converted.has(index):
			continue
		var obstacle: Dictionary = obstacles[index]
		if obstacle.kind == "lock":
			removed.erase(index)
			continue
		hits[index] = true
		if obstacle.kind == "key":
			keys_hit = true
		if obstacle.kind in Obstacles.BLOCKERS and obstacle.hp > 1 and not (obstacle.kind == "crate" and direct.has(index)):
			removed.erase(index)
	if keys_hit:
		var remaining_keys := 0
		for index in obstacles:
			if obstacles[index].kind == "key" and not hits.has(index):
				remaining_keys += 1
		if remaining_keys == 0:
			for index in obstacles:
				if obstacles[index].kind == "lock":
					hits[index] = true
					removed[index] = true
	return {
		"direct":direct, "thawed":thawed, "hits":hits, "removed":removed, "creations":creations,
		"creation":creations[0] if not creations.is_empty() else {},
		"kite_destinations":kite_destinations, "full_blast":full_blast,
		"combo_kind":combo_kind, "combo_target":combo_target, "combo_cells":combo_cells,
	}

func _paired_effect(first: int, second: int) -> String:
	var first_rocket := first in [1, 2]
	var second_rocket := second in [1, 2]
	if first_rocket and second_rocket:
		return "rocket_cross"
	if (first == 3 and second_rocket) or (second == 3 and first_rocket):
		return "triple_cross"
	if first == 3 and second == 3:
		return "mega_bomb"
	if first == 4 or second == 4:
		return "kite_bomb"
	return ""

func _paired_footprint(kind: String, center: int) -> Dictionary:
	var effect := {}
	if center < 0:
		return effect
	for i in COUNT:
		if blocked.has(i) or trays.has(i):
			continue
		@warning_ignore("integer_division")
		var dy: int = absi(i / COLS - center / COLS)
		var dx := absi(i % COLS - center % COLS)
		if (kind == "mega_bomb" or (kind == "rocket_cross" and (dx == 0 or dy == 0))
				or (kind == "triple_cross" and (dx <= 1 or dy <= 1))
				or (kind == "kite_bomb" and dx <= 1 and dy <= 1)):
			effect[i] = true
	return effect

func _kite_bomb_destination(a: int, b: int, goals: Dictionary, already_removed: Dictionary) -> int:
	var pending: Array[int] = []
	var hit_goal: Array[int] = []
	var fallback: Array[int] = []
	var hit_fallback: Array[int] = []
	var sand_active := sand_count() < sand_goal()
	for i in COUNT:
		if i == a or i == b or blocked.has(i) or trays.has(i):
			continue
		var obstacle: Dictionary = obstacles.get(i, {})
		# A lock is immune to this burst. A key, on the other hand, is useful.
		if obstacle.get("kind") == "lock" or (cells[i] < 0 and not bricks.has(i)):
			continue
		var needs_hit := (
			int(goals.get(str(cells[i]), 0)) > 0 or frost[i] > 0 or bricks.has(i)
			or int(obstacle.get("hp", 0)) > 0 or _under_tray(i)
			or (sand_active and _sand_frontier(i)))
		if needs_hit:
			if already_removed.has(i):
				hit_goal.append(i)
			else:
				pending.append(i)
		elif cells[i] >= 0:
			if already_removed.has(i):
				hit_fallback.append(i)
			else:
				fallback.append(i)
	for choices: Array[int] in [pending, hit_goal, fallback, hit_fallback]:
		if not choices.is_empty():
			# Stable for hint/preview/commit of the same swap without advancing
			# the board RNG (which is reserved for fills and committed moves).
			var pick := RandomNumberGenerator.new()
			pick.seed = hash("saina-kite-bomb/%d/%d/%d" % [rng.state, a, b])
			return choices[pick.randi_range(0, choices.size() - 1)]
	return a # Valid destination is always a safe last resort on tiny boards.

func _sand_frontier(index: int) -> bool:
	if sand.has(index) or cells[index] < 0:
		return false
	for near: int in [index - COLS, index + COLS, index - 1, index + 1]:
		if adjacent(index, near) and sand.has(near):
			return true
	return false

func _under_tray(index: int) -> bool:
	if trays.is_empty() or cells[index] < 0:
		return false
	# A tray above an immutable gap cannot fall through it, and its own cell
	# cannot be removed by any blast. Target reachable supports instead.
	for above in range(index - COLS, -1, -COLS):
		if blocked.has(above) or bricks.has(above):
			return false
		if trays.has(above):
			return true
	return false

func _legacy_pair(ka: int, kb: int, a: int, b: int, removed: Dictionary, goals: Dictionary) -> void:
	# Leave the kite+kite and color-special combinations as they were.
	if ka == 4 or kb == 4:
		var partner_kind := kb if ka == 4 else ka
		for _flight in (3 if partner_kind == 4 else 1):
			var target := kite_target(removed, goals)
			if target < 0:
				break
			removed[target] = true
	for i in COUNT:
		if blocked.has(i):
			continue
		if ka == 5 and kb == 5:
			removed[i] = true
		elif (ka == 5 or kb == 5) and cells[i] >= 0 and cells[i] == (cells[b] if ka == 5 else cells[a]):
			removed[i] = true
			var partner := kb if ka == 5 else ka
			if partner <= 2:
				for j in COUNT:
					@warning_ignore("integer_division")
					var same_row := j / COLS == i / COLS
					if not blocked.has(j) and ((partner == 1 and same_row) or (partner == 2 and j % COLS == i % COLS)):
						removed[j] = true
			elif partner == 3:
				for j in COUNT:
					@warning_ignore("integer_division")
					var dy: int = absi(j / COLS - i / COLS)
					if not blocked.has(j) and absi(j % COLS - i % COLS) <= 1 and dy <= 1:
						removed[j] = true

func kite_target(removed: Dictionary, goals: Dictionary) -> int:
	var best := -1
	var priority := -1
	for index in COUNT:
		if (cells[index] < 0 and not bricks.has(index)) or removed.has(index):
			continue
		var rank := (frost[index] + int(obstacles.has(index) or bricks.has(index))) * 100 + mini(99, int(goals.get(str(cells[index]), 0)))
		if rank > priority:
			best = index
			priority = rank
	return best

func collapse(removed: Dictionary) -> Dictionary:
	var falls: Dictionary = {}
	for index: int in removed:
		bricks.erase(index)
		if obstacles.has(index) and obstacles[index].hp <= 0:
			obstacles.erase(index)
	trays.clear()
	for col in COLS:
		var positions: Array[int] = []
		for row in range(ROWS - 1, -1, -1):
			var index: int = row * COLS + col
			if blocked.has(index) or bricks.has(index):
				settle_segment(positions,removed,falls)
				positions.clear()
			else:
				positions.append(index)
		settle_segment(positions,removed,falls)
	return falls

func settle_segment(positions: Array[int], removed: Dictionary, falls: Dictionary) -> void:
	if positions.is_empty():
		return
	var write := 0
	for origin in positions:
		if removed.has(origin):
			continue
		var target := positions[write]
		if cells[origin] == TRAY:
			if target / COLS == ROWS - 1:
				continue
			trays[target] = true
		cells[target] = cells[origin]
		specials[target] = specials[origin]
		if target!=origin:
			falls[target] = {"rows":(target-origin)/COLS,"fresh":false}
		write+=1
	for i in range(write,positions.size()):
		var target := positions[i]
		cells[target] = rng.randi_range(0,TYPES-1)
		specials[target] = 0
		falls[target] = {"rows":positions.size()-i-1,"fresh":true}

func ice_left() -> int:
	var total := 0
	for depth in frost:
		if depth > 0:
			total += 1
	return total

# Main decides whether the completed move is allowed to spread. The layer
# belongs to the board slot, not the candy: the candy falls and swaps normally.
func spread_honey() -> int:
	if _honey_seeds.is_empty():
		return -1
	var count := obstacle_count("honey")
	if count == 0 or count >= _honey_seeds.size() + MAX_HONEY_GROWTH:
		return -1
	var destinations: Dictionary = {}
	for index: int in obstacles:
		if obstacles[index].kind != "honey":
			continue
		for other: int in [index - COLS, index + COLS, index - 1, index + 1]:
			if (not adjacent(index, other) or cells[other] < 0 or blocked.has(other)
					or bricks.has(other) or trays.has(other) or obstacles.has(other)):
				continue
			destinations[other] = true
	if destinations.is_empty():
		return -1
	# Sorting keeps the RNG result independent of dictionary insertion order.
	var candidates := destinations.keys()
	candidates.sort()
	var grown: int = candidates[rng.randi_range(0, candidates.size() - 1)]
	obstacles[grown] = {"kind":"honey", "hp":1}
	return grown

func _honey_seeds_for(initial: Dictionary) -> Array[int]:
	var seeds: Array[int] = []
	for index: int in initial.keys():
		if initial[index].kind != "honey":
			continue
		if index < 0 or index >= COUNT:
			initial.erase(index)
			continue
		seeds.append(index)
	seeds.sort()
	return seeds

func _honey_reachable(seeds: Array[int], holes: Dictionary) -> Dictionary:
	var reachable: Dictionary = {}
	var queue := seeds.duplicate()
	for index: int in seeds:
		reachable[index] = true
	var cursor := 0
	while cursor < queue.size():
		var index: int = queue[cursor]
		cursor += 1
		# Crates and trays may have cleared before this save, but holes cannot.
		for other: int in [index - COLS, index + COLS, index - 1, index + 1]:
			if adjacent(index, other) and not holes.has(other) and not reachable.has(other):
				reachable[other] = true
				queue.append(other)
	return reachable

func sand_count() -> int:
	return sand.size()

func sand_goal() -> int:
	return 0 if _sand_seeds.is_empty() else COUNT - blocked.size()

func _sand_origins(level: Dictionary, holes: Dictionary) -> Array[int]:
	var seeds: Array[int] = []
	var authored: Variant = level.get("sand", [])
	if not authored is Array:
		return seeds
	for value: Variant in authored:
		if not (value is int or value is float) or not (value >= 0 and value < COUNT) or value != int(value):
			continue
		var cell := int(value)
		if not holes.has(cell) and not seeds.has(cell):
			seeds.append(cell)
	seeds.sort()
	return seeds

func _sand_coverage(origins: Array[int], permitted: Dictionary) -> Array[int]:
	var visited: Dictionary = {}
	var queue := origins.duplicate()
	for index: int in origins:
		visited[index] = true
	var cursor := 0
	while cursor < queue.size():
		var origin: int = queue[cursor]
		cursor += 1
		for index: int in [origin - COLS, origin + COLS, origin - 1, origin + 1]:
			if adjacent(origin, index) and permitted.has(index) and not visited.has(index):
				visited[index] = true
				queue.append(index)
	return queue

func _sand_extensions(removed: Dictionary) -> Array[int]:
	if sand.is_empty() or sand.size() >= sand_goal() or removed.is_empty():
		return []
	var permitted: Dictionary = {}
	for index: int in removed:
		if index >= 0 and index < COUNT and not blocked.has(index) and not sand.has(index):
			permitted[index] = true
	if permitted.is_empty():
		return []
	var sources: Array[int] = []
	sources.assign(sand.keys())
	sources.sort()
	# Only removed slots can carry the frontier through this wave. Untouched
	# cells and holes break the connection, even if a nearby cell was cleared.
	return _sand_coverage(sources, permitted).slice(sources.size())

func snapshot() -> Dictionary:
	var data := {"cells":cells.duplicate(), "specials":specials.duplicate(), "frost":frost.duplicate(), "blocked":blocked.duplicate(), "bricks":bricks.duplicate(), "obstacles":obstacles.duplicate(true), "trays":trays.duplicate(), "rng":rng.state}
	if not _honey_seeds.is_empty():
		# The static layout distinguishes two honey levels with identical holes,
		# including when every original honey tile has already been cleared.
		data["honey_seeds"] = _honey_seeds.duplicate()
	if not _sand_seeds.is_empty():
		data["sand_seeds"] = _sand_seeds.duplicate()
		data["sand"] = sand.duplicate()
	return data

func restore(data: Dictionary, level: Dictionary) -> bool:
	for key in ["cells", "specials", "frost"]:
		if not data.get(key) is Array or data[key].size() != COUNT:
			return false
	if not data.get("blocked") is Dictionary or not data.get("bricks") is Dictionary or not data.get("rng") is int:
		return false
	var sand_seeds := _sand_origins(level, data.blocked)
	var saved_sand_seeds: Variant = data.get("sand_seeds", [])
	var saved_sand: Variant = data.get("sand", {})
	if not saved_sand_seeds is Array or saved_sand_seeds != sand_seeds or not saved_sand is Dictionary:
		return false
	if not sand_seeds.is_empty() and not data.has("sand"):
		return false
	for index: Variant in saved_sand:
		if (not index is int or index < 0 or index >= COUNT or data.blocked.has(index)
				or not saved_sand[index] is bool or not saved_sand[index]):
			return false
	for index: int in sand_seeds:
		if not saved_sand.has(index):
			return false
	if _sand_coverage(sand_seeds, saved_sand).size() != saved_sand.size():
		return false
	var initial := Obstacles.initial(level)
	var honey_seeds := _honey_seeds_for(initial)
	var saved_honey_seeds = data.get("honey_seeds", [])
	if not saved_honey_seeds is Array or saved_honey_seeds != honey_seeds:
		return false
	var honey_reachable := _honey_reachable(honey_seeds, data.blocked)
	var saved_honey_count := 0
	var saved_obstacles = data.get("obstacles", {})
	var saved_trays = data.get("trays", {})
	if not saved_obstacles is Dictionary or not saved_trays is Dictionary:
		return false
	if not initial.is_empty() and not data.has("obstacles"):
		return false
	# Upgrade older checkpoints without reviving already cleared blockers.
	saved_obstacles = saved_obstacles.duplicate(true)
	for index in initial:
		if initial[index].kind == "crate" and data.bricks.has(index):
			if not saved_obstacles.has(index):
				saved_obstacles[index] = {"kind":"crate", "hp":2}
			elif saved_obstacles[index] is Dictionary and saved_obstacles[index].get("kind") == "crate" and saved_obstacles[index].get("hp") is int:
				saved_obstacles[index].hp = mini(2, saved_obstacles[index].hp)
	var allowed_tray_columns := {}
	for index in initial:
		if initial[index].kind == "tray":
			allowed_tray_columns[index % COLS] = index
	for index in saved_obstacles:
		if not index is int or index < 0 or index >= COUNT:
			return false
		var entry = saved_obstacles[index]
		if not entry is Dictionary or not entry.get("hp") is int or entry.hp < 1:
			return false
		if entry.get("kind") == "honey":
			if (entry.hp != 1 or not honey_reachable.has(index) or data.blocked.has(index)
					or data.bricks.has(index) or saved_trays.has(index)
					or not data.cells[index] is int or data.cells[index] < 0):
				return false
			saved_honey_count += 1
		elif (not initial.has(index) or initial[index].kind in ["tray", "honey"]
				or entry.get("kind") != initial[index].kind or entry.hp > initial[index].hp):
			return false
	if saved_honey_count > honey_seeds.size() + MAX_HONEY_GROWTH:
		return false
	for index in saved_trays:
		if not index is int or index < 0 or index >= (ROWS - 1) * COLS or not allowed_tray_columns.has(index % COLS) or index < allowed_tray_columns[index % COLS]:
			return false
	var holes: Array[int] = []
	var walls: Array[int] = []
	var ice_cells: Array[int] = []
	for index in level.get("holes", []):
		holes.append(int(index))
	for index in level.get("bricks", []):
		walls.append(int(index))
	for index in level.get("ice", []):
		ice_cells.append(int(index))
	if data.blocked.size() != holes.size():
		return false
	for i in COUNT:
		var c = data.cells[i]
		var power = data.specials[i]
		var ice = data.frost[i]
		if not c is int or not power is int or not ice is int or c < TRAY or c >= TYPES or power < 0 or power > 5 or ice < 0 or ice > 2:
			return false
		if data.blocked.has(i) != holes.has(i) or (c == -1) != data.blocked.has(i) or (c == -2) != data.bricks.has(i):
			return false
		if (c == TRAY) != saved_trays.has(i) or (saved_obstacles.has(i) and saved_obstacles[i].kind in Obstacles.BLOCKERS and c != -2):
			return false
		if data.bricks.has(i) and not walls.has(i) and not saved_obstacles.has(i):
			return false
		if c < 0 and (power != 0 or ice != 0):
			return false
		if ice > 0 and not ice_cells.has(i):
			return false
	cells.assign(data.cells)
	specials.assign(data.specials)
	frost.assign(data.frost)
	blocked = data.blocked.duplicate()
	bricks = data.bricks.duplicate()
	obstacles = saved_obstacles.duplicate(true)
	trays = saved_trays.duplicate()
	_honey_seeds = honey_seeds
	_sand_seeds = sand_seeds
	sand = saved_sand.duplicate()
	last_sand_spread.clear()
	rng.state = data.rng
	return runs().is_empty() and not hint().is_empty()

func has_effect(step: Dictionary) -> bool:
	return not step.removed.is_empty() or not step.hits.is_empty()

func obstacle_count(kind: String) -> int:
	if kind == "tray":
		return trays.size()
	var count := 0
	for obstacle in obstacles.values():
		if obstacle.kind == kind and obstacle.hp > 0:
			count += 1
	return count

func apply_round(step: Dictionary, goals: Dictionary) -> void:
	for cell in step.get("thawed", {}):
		frost[cell] = 0
	last_sand_spread = _sand_extensions(step.removed)
	for index: int in last_sand_spread:
		sand[index] = true
	for index in step.hits:
		if not obstacles.has(index):
			continue
		if obstacles[index].kind == "crate" and step.get("direct", {}).has(index):
			obstacles[index].hp = 0
		else:
			obstacles[index].hp -= 1
		if obstacles[index].hp <= 0 and not bricks.has(index):
			obstacles.erase(index)
	for creation in step.creations:
		specials[creation.index] = creation.kind
		# A match that turns its center into a power still strikes that ice.
		if frost[creation.index] > 0:
			frost[creation.index] -= 1
	for index: int in step.removed:
		var key := str(cells[index])
		if int(goals.get(key, 0)) > 0:
			goals[key] -= 1
		if frost[index] > 0:
			frost[index] -= 1

func won(goals: Dictionary) -> bool:
	if not bricks.is_empty() or ice_left() > 0 or not obstacles.is_empty() or not trays.is_empty():
		return false
	if sand_count() < sand_goal():
		return false
	for left in goals.values():
		if int(left) > 0:
			return false
	return true

const MAX_CASCADE = 24
