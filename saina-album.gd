extends RefCounted

const PAPER := Color("#f3e5ca")
const LINEN := Color("#fbf0d9")
const INK := Color("#382824")
const MUTED := Color("#77563e")
const BRASS := Color("#b68c57")
const WALNUT := Color("#372823")
const BERRY := Color("#783d45")
const TEAL := Color("#255b54")

class Corners extends Control:
	func _draw() -> void:
		for x in [0, 1]:
			for y in [0, 1]:
				var direction := Vector2(1 - 2 * x, 1 - 2 * y)
				var point := Vector2(8 if x == 0 else size.x - 8, 8 if y == 0 else size.y - 8)
				draw_polyline(PackedVector2Array([point + direction * Vector2(0, 15), point, point + direction * Vector2(15, 0)]), BRASS, 1.15, true)
				draw_circle(point + direction * Vector2(4, 4), 1.35, BRASS, true, -1, true)

class Emblem extends Control:
	var kind: String
	var ink := Color("#eacba0")

	func stroke(points: Array, color := ink, width := 1.5) -> void:
		draw_polyline(PackedVector2Array(points), color, width, true)

	func _draw() -> void:
		draw_set_transform(size * .5 - Vector2(12, 12))
		var enamel := Color("#82b5a6") if ink.r > .6 else Color("#29746c")
		match kind:
			"book":
				stroke([Vector2(12, 19), Vector2(7, 16), Vector2(2, 17), Vector2(2, 5), Vector2(7, 4), Vector2(12, 7), Vector2(17, 4), Vector2(22, 5), Vector2(22, 17), Vector2(17, 16), Vector2(12, 19), Vector2(12, 7)])
				stroke([Vector2(5, 9), Vector2(8, 9), Vector2(10, 10)], enamel)
				stroke([Vector2(14, 10), Vector2(17, 9), Vector2(19, 9)], enamel)
			"house":
				stroke([Vector2(3, 21), Vector2(3, 10), Vector2(12, 3), Vector2(21, 10), Vector2(21, 21), Vector2(3, 21)])
				stroke([Vector2(8, 21), Vector2(8, 14), Vector2(12, 10), Vector2(16, 14), Vector2(16, 21)], enamel)
			"play":
				draw_colored_polygon(PackedVector2Array([Vector2(8, 4), Vector2(20, 12), Vector2(8, 20)]), ink)
				stroke([Vector2(5, 7), Vector2(5, 17)], enamel)
			"key":
				draw_arc(Vector2(8, 8), 4, 0, TAU, 22, ink, 1.6, true)
				stroke([Vector2(11, 11), Vector2(20, 20), Vector2(22, 18)])
				stroke([Vector2(17, 17), Vector2(19, 15)], enamel)
			"gift":
				draw_rect(Rect2(4, 9, 16, 12), ink, false, 1.5, true)
				stroke([Vector2(3, 12), Vector2(21, 12)])
				stroke([Vector2(12, 21), Vector2(12, 9), Vector2(6, 8), Vector2(6, 4), Vector2(10, 4), Vector2(12, 9), Vector2(14, 4), Vector2(18, 4), Vector2(18, 8), Vector2(12, 9)], enamel)
			"settings":
				for y in [6, 12, 18]:
					stroke([Vector2(3, y), Vector2(21, y)])
					draw_circle(Vector2(8 if y == 12 else 15, y), 2.3, enamel, true, -1, true)
			"help":
				draw_arc(Vector2(12, 12), 9, 0, TAU, 32, ink, 1.4, true)
				stroke([Vector2(9, 9), Vector2(10, 7), Vector2(14, 7), Vector2(15, 9), Vector2(12, 12), Vector2(12, 14)], enamel)
				draw_circle(Vector2(12, 17), 1.1, ink, true, -1, true)
			"view":
				stroke([Vector2(7, 4), Vector2(3, 4), Vector2(3, 9)])
				stroke([Vector2(17, 4), Vector2(21, 4), Vector2(21, 9)])
				stroke([Vector2(3, 15), Vector2(3, 20), Vector2(7, 20)])
				stroke([Vector2(21, 15), Vector2(21, 20), Vector2(17, 20)])
				draw_arc(Vector2(12, 12), 4, 0, TAU, 20, enamel, 1.4, true)
			"close":
				stroke([Vector2(6, 6), Vector2(18, 18)])
				stroke([Vector2(18, 6), Vector2(6, 18)])
