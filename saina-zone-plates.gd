extends RefCounted

## Fixed-angle, room-local art behind the live estate actor and purchased props.
const PATHS := [
	"res://assets/zone-plates/courtyard.webp",
	"res://assets/zone-plates/reception.webp",
]
const YAW := 0.52
const PITCH := 0.78
## The anchor is the ground point at the center of each authored floor, not
## the center of the crop. Width is the floor's share of the whole art width.
const FLOOR_ANCHORS := [Vector2(0.50, 0.65), Vector2(0.50, 0.59)]
const FLOOR_WIDTHS := [0.93, 0.94]
const SIDE_RAIL_ALLOWANCE := 324.0

static func path_for(room: int) -> String:
	return PATHS[room] if room >= 0 and room < PATHS.size() else ""

static func anchor_for(room: int) -> Vector2:
	var index := clampi(room, 0, FLOOR_ANCHORS.size() - 1)
	return FLOOR_ANCHORS[index]

static func world_size(texture_size: Vector2, floor_size: float, room: int) -> Vector2:
	if texture_size.x <= 0.0 or texture_size.y <= 0.0:
		return Vector2.ZERO
	var width := floor_size * (cos(YAW) + sin(YAW)) / float(FLOOR_WIDTHS[clampi(room, 0, FLOOR_WIDTHS.size() - 1)])
	return Vector2(width, width * texture_size.y / texture_size.x)

static func fit_ortho(art_size: Vector2, viewport_size: Vector2) -> float:
	var usable_width := maxf(viewport_size.x - SIDE_RAIL_ALLOWANCE, viewport_size.x * 0.55)
	var reference_height := maxf(viewport_size.y, 1.0)
	return maxf(art_size.y / 0.88, art_size.x * reference_height / maxf(usable_width, 1.0))

static func draw_rect(floor_pixels: Vector2, art_size: Vector2, pixel_scale: Vector2, room: int) -> Rect2:
	var rect_size := art_size * pixel_scale
	return Rect2(floor_pixels - rect_size * anchor_for(room), rect_size)

# Hand-placed from the actual rendered floor, rather than the legacy 3D grid.
# Every slot is an artwork ground contact point in the fixed view.
const SLOT_PLACEMENT := [
	[Vector2(.22,.59), Vector2(.54,.74), Vector2(.81,.59), Vector2(.26,.745), Vector2(.73,.805)],
	[Vector2(.51,.68), Vector2(.62,.585), Vector2(.80,.63), Vector2(.50,.73), Vector2(.22,.63)]
]
const ACTOR_PLACEMENT := [Vector2(.41,.81), Vector2(.67,.67)]
const HERO_ACTOR_SCALE := .63

static func ground_offset(uv: Vector2, art_size: Vector2, room: int) -> Vector3:
	var delta := (uv - anchor_for(room)) * art_size
	var right := Vector3(cos(YAW), 0, -sin(YAW))
	var near := Vector3(sin(YAW), 0, cos(YAW))
	return right * delta.x + near * delta.y / sin(PITCH)

static func slot_offset(slot: int, art_size: Vector2, room: int) -> Vector3:
	var placements: Array = SLOT_PLACEMENT[room]
	return ground_offset(placements[clampi(slot, 0, placements.size()-1)], art_size, room)

static func avatar_offset(art_size: Vector2, room: int) -> Vector3:
	return ground_offset(ACTOR_PLACEMENT[room], art_size, room)
