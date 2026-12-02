extends RefCounted
## The public passages match the stonework in tools/saina_graphics.py. All
## through routes stay on that public network, never through a third room.

const SPEC := preload("res://assets/3d/estate-passages.json")
const COLUMNS := int(SPEC.data["columns"])
const ROWS := int(SPEC.data["rows"])
const SPACE_SCALE := 2.5
const AUTHORED_ROOM_SIZE := float(SPEC.data["room_size"])
const CELL := float(SPEC.data["cell_size"]) * SPACE_SCALE
const ROOM_SIZE := AUTHORED_ROOM_SIZE * SPACE_SCALE
const ENTRY_DEPTH := float(SPEC.data["entry_depth"]) * SPACE_SCALE
const X_STEPS := COLUMNS * 2 - 1

var graph := AStar3D.new()

func _init() -> void:
	# Even x positions are front doors. Odd x positions are intersections
	# between room columns. A horizontal branch exists along every frontage.
	for row in ROWS:
		for x in X_STEPS:
			var id := point_id(x, row)
			graph.add_point(id, Vector3((x - (COLUMNS - 1)) * CELL * .5, 0, (row - (ROWS - 2) * .5) * CELL))
			if x > 0:
				graph.connect_points(id - 1, id)
			if row > 0 and x % 2 == 1:
				graph.connect_points(point_id(x, row - 1), id)

static func point_id(x: int, row: int) -> int:
	return row * X_STEPS + x

static func room_origin(cell: Vector2i) -> Vector3:
	return Vector3((cell.x - (COLUMNS - 1) * .5) * CELL, 0, (cell.y - (ROWS - 1) * .5) * CELL)

static func room_stop(cell: Vector2i) -> Vector3:
	var depth := ROOM_SIZE * .5 - ENTRY_DEPTH * .8
	if cell == Vector2i(2, 2):
		# The hall has an unobstructed central runner beyond its threshold.
		depth = ROOM_SIZE * .265
	return room_origin(cell) + Vector3(0, 0, depth)

func route(from: Vector2i, to: Vector2i) -> Array[Vector3]:
	var path: Array[Vector3] = [room_stop(from)]
	if from == to:
		return path
	var points := graph.get_point_path(point_id(from.x * 2, from.y), point_id(to.x * 2, to.y))
	for point in points:
		if path.size() >= 2:
			var corner := path[-1]
			if (corner - path[-2]).normalized().dot((point - corner).normalized()) > .999:
				path[-1] = point
				continue
		path.append(point)
	path.append(room_stop(to))
	return path
