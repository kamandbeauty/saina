extends ColorRect
## One continuous shock-flame field, clipped to currently removed cells. The input mask is
## an index (row * cols + col) to local start delay in seconds. No game state,
## touch targets or on-board assets are created or changed by this effect.

const CELL_SHADER := preload("res://puzzle-cell-fire.gdshader")
const BURN_SECONDS := .36
const MAX_DELAY := 2.0

var _shader: ShaderMaterial
var _age := 0.0
var _expires := 0.0
var _marked_cells: Dictionary = {}


func play(layer: Control, origin: Vector2, width: int, height: int,
		step: float, tile_size: float, hits: Dictionary, blast_center: Vector2 = Vector2.INF,
		blast_radius: float = 0.0) -> void:
	if not is_instance_valid(layer) or not layer.is_inside_tree() or width < 1 or height < 1 or step <= 0.0 or tile_size <= 0.0 or hits.is_empty():
		free()
		return
	var pixel_size := minf(tile_size, step)
	var range_seconds: float = .001
	var delays := {}
	for key in hits:
		if not key is int or int(key) < 0 or int(key) >= width * height:
			continue
		var cell_delay := clampf(float(hits[key]), 0.0, MAX_DELAY)
		delays[key] = cell_delay
		range_seconds = maxf(range_seconds, cell_delay)
	if delays.is_empty():
		free()
		return
	var buffer := Image.create_empty(width,height,false,Image.FORMAT_RGBA8)
	buffer.fill(Color(0.0,0.0,0.0,1.0))
	var first := Vector2(width - 1,height - 1)
	var last := Vector2.ZERO
	for key in delays:
		var col := int(key) % width
		@warning_ignore("integer_division")
		var row := int(key) / width
		first = first.min(Vector2(col,row))
		last = last.max(Vector2(col,row))
		buffer.set_pixel(col,row,Color(1.0,float(delays[key])/range_seconds,0.0,1.0))
	var paint_origin := first * step
	var paint_end := last * step + Vector2.ONE * pixel_size
	var extent := paint_end - paint_origin
	var center := (paint_origin + paint_end) * .5 if not blast_center.is_finite() else blast_center - origin
	var shape_half := (paint_end - center).abs().max((paint_origin - center).abs())
	var requested_radius := maxf(0.0, blast_radius)
	if requested_radius > 0.0:
		shape_half = Vector2.ONE * requested_radius
	shape_half = shape_half.max(Vector2.ONE * pixel_size * .49)
	var seed := float(posmod(roundi(center.x * 17.0 + center.y * 11.0),997)) / 997.0 * 19.0
	_shader = ShaderMaterial.new()
	_shader.shader = CELL_SHADER
	_shader.set_shader_parameter(&"heat_grid",ImageTexture.create_from_image(buffer))
	_shader.set_shader_parameter(&"grid_count",Vector2(width,height))
	_shader.set_shader_parameter(&"paint_origin",paint_origin)
	_shader.set_shader_parameter(&"paint_extent",extent)
	_shader.set_shader_parameter(&"center_px",center)
	_shader.set_shader_parameter(&"half_plume",shape_half)
	_shader.set_shader_parameter(&"radius_px",requested_radius)
	_shader.set_shader_parameter(&"phase",seed)
	_shader.set_shader_parameter(&"wide_wave",smoothstep(20.0,60.0,float(delays.size())))
	_shader.set_shader_parameter(&"cell_step",step)
	_shader.set_shader_parameter(&"tile_px",pixel_size)
	_shader.set_shader_parameter(&"delay_range",range_seconds)
	_shader.set_shader_parameter(&"burn_seconds",BURN_SECONDS)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	position = origin + paint_origin
	size = extent
	color = Color.WHITE
	material = _shader
	name = "PuzzleCellFire"
	_marked_cells = delays
	_expires = range_seconds + BURN_SECONDS
	layer.add_child(self)


func has_cell(index: int) -> bool:
	return _marked_cells.has(index)


func _process(delta: float) -> void:
	if _shader == null:
		return
	_age += delta
	if _age >= _expires:
		queue_free()
	else:
		_shader.set_shader_parameter(&"elapsed",_age)
