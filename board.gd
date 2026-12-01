extends RefCounted

const SIDE = 7
const COUNT = 49
const TYPES = 5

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
	for index in level.get("holes", []):
		blocked[int(index)] = true
	for index in level.get("bricks", []):
		if not blocked.has(int(index)):
			bricks[int(index)] = true
	specials.resize(COUNT)
	specials.fill(0)
	frost.resize(COUNT)
	frost.fill(0)
	for i in range(level.get("ice", []).size()):
		var index: int = level.ice[i]
		if not blocked.has(index) and not bricks.has(index):
			frost[index] = 2 if i < int(level.get("hard", 0)) else 1
	shuffle()

func shuffle() -> void:
	specials.fill(0)
	cells.resize(COUNT)
	for _attempt in 200:
		cells.fill(-1)
		for index in COUNT:
			if bricks.has(index):
				cells[index] = -2
				continue
			if blocked.has(index):
				continue
			var allowed: Array[int] = [0, 1, 2, 3, 4]
			if index % SIDE >= 2 and cells[index - 1] == cells[index - 2]:
				allowed.erase(cells[index - 1])
			if index >= 2 * SIDE and cells[index - SIDE] == cells[index - 2 * SIDE]:
				allowed.erase(cells[index - SIDE])
			cells[index] = allowed[rng.randi_range(0, allowed.size() - 1)]
		if runs().is_empty() and not hint().is_empty():
			return

static func adjacent(a: int, b: int) -> bool:
	return a >= 0 and b >= 0 and a < COUNT and b < COUNT and abs(a % SIDE - b % SIDE) + abs((a / SIDE) - (b / SIDE)) == 1

func swap_cells(a: int, b: int) -> void:
	var value: int = cells[a]
	cells[a] = cells[b]
	cells[b] = value
	value = specials[a]
	specials[a] = specials[b]
	specials[b] = value

func runs() -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for step: int in [1, SIDE]:
		for i in COUNT:
			var before: bool = (i % SIDE != 0) if step == 1 else (i >= SIDE)
			if cells[i] < 0 or (before and cells[i] == cells[i - step]):
				continue
			var room: int = SIDE - (i % SIDE) if step == 1 else SIDE - (i / SIDE)
			var length := 1
			while length < room and cells[i + length * step] == cells[i]:
				length += 1
			if length >= 3:
				var indices: Array[int] = []
				for j in length:
					indices.append(i + j * step)
				found.append({"step": step, "indices": indices})
	for row in SIDE - 1:
		for col in SIDE - 1:
			var index: int = row * SIDE + col
			var gem: int = cells[index]
			if gem >= 0 and cells[index + 1] == gem and cells[index + SIDE] == gem and cells[index + SIDE + 1] == gem:
				found.append({"step": 0, "indices": [index, index + 1, index + SIDE, index + SIDE + 1]})
	return found

func hint() -> Array[int]:
	for a in COUNT:
		if cells[a] < 0:
			continue
		for b: int in [a + 1 if a % SIDE < SIDE - 1 else -1, a + SIDE]:
			if b < 0 or b >= COUNT or cells[b] < 0:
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

func plan(forced: Array = [], preferred: Array = [], goals: Dictionary = {}) -> Dictionary:
	var removed := {}
	var crossings := {}
	var creation: Dictionary = {}
	for index: int in forced:
		removed[index] = true
	for run in runs():
		for index: int in run.indices:
			removed[index] = true
			if run.step != 0:
				crossings[index] = int(crossings.get(index, 0)) + 1
		if run.indices.size() >= 4 and (creation.is_empty() or run.indices.size() > creation.length):
			var spawn: int = int(run.indices[1])
			for index: int in preferred:
				if run.indices.has(index) and specials[index] == 0:
					spawn = index
					break
			if specials[spawn] == 0:
				var kind: int = 4 if run.step == 0 else (3 if run.indices.size() >= 5 else (1 if run.step == 1 else 2))
				creation = {"index":spawn, "kind":kind, "length":run.indices.size()}
	for index: int in crossings:
		if crossings[index] >= 2 and specials[index] == 0:
			creation = {"index":index, "kind":3, "length":5}
			break
	var queue := removed.keys()
	var kite_destinations := {}
	var cursor := 0
	while cursor < queue.size():
		var origin: int = queue[cursor]
		cursor += 1
		var kind: int = specials[origin]
		if kind == 0:
			continue
		if kind == 4:
			var target := kite_target(removed, goals)
			if target >= 0:
				kite_destinations[origin] = target
				removed[target] = true
				queue.append(target)
			continue
		for index in COUNT:
			if (cells[index] < 0 and not bricks.has(index)) or removed.has(index):
				continue
			var dx: int = abs(index % SIDE - origin % SIDE)
			var dy: int = abs((index / SIDE) - (origin / SIDE))
			if (kind == 1 and dy == 0) or (kind == 2 and dx == 0) or (kind == 3 and dx <= 1 and dy <= 1):
				removed[index] = true
				queue.append(index)
	if not creation.is_empty():
		removed.erase(creation.index)
	for index: int in removed.keys():
		for offset: int in [-SIDE, SIDE, -1, 1]:
			var neighbor := index + offset
			if adjacent(index, neighbor) and bricks.has(neighbor):
				removed[neighbor] = true
	return {"removed":removed, "creation":creation, "kite_destinations":kite_destinations}

func kite_target(removed: Dictionary, goals: Dictionary) -> int:
	var best := -1
	var priority := -1
	for index in COUNT:
		if cells[index] < 0 or removed.has(index):
			continue
		var rank := frost[index] * 100 + mini(99, int(goals.get(str(cells[index]), 0)))
		if rank > priority:
			best = index
			priority = rank
	return best

func collapse(removed: Dictionary) -> Dictionary:
	var falls: Dictionary = {}
	for index: int in removed:
		bricks.erase(index)
	for col in SIDE:
		var positions: Array[int] = []
		for row in range(SIDE - 1, -1, -1):
			var index: int = row * SIDE + col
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
		cells[target] = cells[origin]
		specials[target] = specials[origin]
		if target!=origin:
			falls[target] = {"rows":(target-origin)/SIDE,"fresh":false}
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
