extends ColorRect
## One transient overlay for a proven set of removed cells. The input mask is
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
		step: float, tile_size: float, hits: Dictionary) -> void:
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
	for key in delays:
		var col := int(key) % width
		@warning_ignore("integer_division")
		var row := int(key) / width
		var phase := float(posmod(int(key) * 73 + 29, 251)) / 250.0
		buffer.set_pixel(col,row,Color(1.0,float(delays[key])/range_seconds,phase,1.0))
	_shader = ShaderMaterial.new()
	_shader.shader = CELL_SHADER
	_shader.set_shader_parameter(&"heat_grid",ImageTexture.create_from_image(buffer))
	_shader.set_shader_parameter(&"grid_count",Vector2(width,height))
	_shader.set_shader_parameter(&"board_px",Vector2((width - 1) * step + pixel_size,(height - 1) * step + pixel_size))
	_shader.set_shader_parameter(&"cell_step",step)
	_shader.set_shader_parameter(&"tile_px",pixel_size)
	_shader.set_shader_parameter(&"delay_range",range_seconds)
	_shader.set_shader_parameter(&"burn_seconds",BURN_SECONDS)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	position = origin
	size = Vector2((width - 1) * step + pixel_size,(height - 1) * step + pixel_size)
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
