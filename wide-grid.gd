extends RefCounted

const Board = preload("res://board.gd")
const OLD_SIDE := 7
const OLD_COUNT := OLD_SIDE * OLD_SIDE
const NEW_COLS := Board.COLS
const NEW_ROWS := Board.ROWS
const NEW_COUNT := Board.COUNT
const LEFT := (NEW_COLS - OLD_SIDE) / 2
const TOP := NEW_ROWS - OLD_SIDE

static func cell(old_index: int) -> int:
	# The original bottom row stays at the bottom, including tray exits.
	return (old_index / OLD_SIDE + TOP) * NEW_COLS + old_index % OLD_SIDE + LEFT

static func map_cells(values: Array) -> Array[int]:
	var result: Array[int] = []
	for value in values:
		var index := int(value)
		if index >= 0 and index < OLD_COUNT:
			result.append(cell(index))
	return result

static func expand_level(authored: Dictionary) -> Dictionary:
	var wide := authored.duplicate(true)
	var old_holes := {}
	for value in authored.get("holes", []):
		old_holes[int(value)] = true
	var holes: Array[int] = []
	for i in NEW_COUNT:
		var x := clampi(i % NEW_COLS - LEFT, 0, OLD_SIDE - 1)
		var y := clampi(i / NEW_COLS - TOP, 0, OLD_SIDE - 1)
		# Carry the original silhouette through the new margins rather than fill
		# cut-out edges with unrelated tiles. Interior holes still map 1:1.
		if old_holes.has(y * OLD_SIDE + x):
			holes.append(i)
	if not holes.is_empty():
		wide.holes = holes
	for key: String in ["bricks", "ice"]:
		if authored.has(key):
			wide[key] = map_cells(authored[key])
	if authored.has("obstacle"):
		var obstacle: Dictionary = wide.obstacle
		for key: String in ["cells", "keys"]:
			if obstacle.has(key):
				obstacle[key] = map_cells(obstacle[key])
	return wide

static func _has_match(cells: Array, index: int, kind: int) -> bool:
	var x := index % NEW_COLS
	var y := index / NEW_COLS
	for axis: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN]:
		var here := Vector2i(x, y)
		var consecutive := 1
		for sign_value: int in [-1, 1]:
			for distance in range(1, 3):
				var at := here + axis * sign_value * distance
				if at.x < 0 or at.x >= NEW_COLS or at.y < 0 or at.y >= NEW_ROWS:
					break
				if cells[at.y * NEW_COLS + at.x] != kind:
					break
				consecutive += 1
		if consecutive >= 3:
			return true
	for yy in range(maxi(0, y - 1), mini(NEW_ROWS - 1, y + 1)):
		for xx in range(maxi(0, x - 1), mini(NEW_COLS - 1, x + 1)):
			var corner := yy * NEW_COLS + xx
			var same := true
			for member: int in [corner, corner + 1, corner + NEW_COLS, corner + NEW_COLS + 1]:
				if member != index and cells[member] != kind:
					same = false
					break
			if same:
				return true
	return false

static func expand_checkpoint(source: Dictionary, level: Dictionary) -> Dictionary:
	for key: String in ["cells", "specials", "frost"]:
		if not source.get(key) is Array or source[key].size() != OLD_COUNT:
			return {}
	if not source.get("rng") is int:
		return {}
	var expanded := {"cells": [], "specials": [], "frost": [], "blocked": {}, "bricks": {}, "obstacles": {}, "trays": {}, "rng":source.rng}
	for key: String in ["cells", "specials", "frost"]:
		expanded[key].resize(NEW_COUNT)
		expanded[key].fill(-9 if key == "cells" else 0)
	for hole: int in level.get("holes", []):
		expanded.blocked[hole] = true
		expanded.cells[hole] = -1
	for key: String in ["bricks", "obstacles", "trays"]:
		var original = source.get(key, {})
		if not original is Dictionary:
			return {}
		for index in original:
			if not index is int or index < 0 or index >= OLD_COUNT:
				return {}
			expanded[key][cell(index)] = original[index]
	for i in OLD_COUNT:
		var to := cell(i)
		for key: String in ["cells", "specials", "frost"]:
			if not source[key][i] is int:
				return {}
			expanded[key][to] = source[key][i]
	var border: Array[int] = []
	for i in NEW_COUNT:
		if expanded.cells[i] == -9:
			border.append(i)
	# Lay in only the new border tiles, avoiding immediate matches. Old tiles,
	# powers, first-hit damage and cleared objectives are not changed.
	var rng := RandomNumberGenerator.new()
	rng.state = source.rng
	for _attempt in 32:
		for i: int in border:
			expanded.cells[i] = -9
		var ok := true
		for i: int in border:
			var first := rng.randi_range(0, Board.TYPES - 1)
			var filled := false
			for offset in Board.TYPES:
				var chosen := (first + offset) % Board.TYPES
				if not _has_match(expanded.cells, i, chosen):
					expanded.cells[i] = chosen
					filled = true
					break
			if not filled:
				ok = false
				break
		if ok:
			return expanded
	return {}
