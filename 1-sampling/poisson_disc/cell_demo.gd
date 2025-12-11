extends Control

## Simple demo of the cells in Bridson's algorithm

@export var radius := 50.0:## Also known as the minimum distance.
	set(val):
		radius = val
		_cell_size = radius / sqrt(2)
@export var radius_color: Color
@export var step_time := 0.5## Controls how fast the animated dot moves.

var rows: int
var cols: int
var _cell_size: float
var _point_offset := Vector2.ZERO# Animated property

@onready var width := size.x
@onready var height := size.y

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	#DisplayServer.mouse_set_mode(DisplayServer.MOUSE_MODE_HIDDEN)
	_cell_size = radius / sqrt(2)
	rows = ceili(height / _cell_size)
	cols = ceili(width / _cell_size)
	# Animate offset of p3
	var step_length := _cell_size * 0.99# Keeps p3 in the same cell
	var t := create_tween().set_loops()
	t.tween_property(self, "_point_offset", step_length * Vector2.RIGHT, step_time)
	t.tween_property(self, "_point_offset", step_length * Vector2.DOWN, step_time).as_relative()
	t.tween_property(self, "_point_offset", step_length * Vector2.LEFT, step_time).as_relative()
	t.tween_property(self, "_point_offset", step_length * Vector2.UP, step_time).as_relative()

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(_delta: float) -> void:
	queue_redraw()

# Get the position of the given cell's grid coordinate
func _get_cell_position(c: Vector2i) -> Vector2:
	return c * _cell_size

func _draw() -> void:
	# Center of a cell
	var p1 := _get_cell_position(Vector2i(floori(cols / 6.0), 5)) + _cell_size * Vector2(0.5, 0.5)
	_draw_sample(p1)
	
	# Corner of a cell
	var p2 := _get_cell_position(Vector2i(floori(cols / 2.0), 5))
	_draw_sample(p2)
	draw_line(p2, p2 + _cell_size * Vector2.ONE, Color.BROWN, 2)
	draw_char(ThemeDB.fallback_font, p2 + _cell_size * Vector2(0.5, 0.5), "r", 20, Color.BLACK)
	
	# Borders of a cell (animated)
	var p3 := _get_cell_position(Vector2i(floori(cols * (1.0 - 1.0 / 6)), 5)) + _point_offset
	_draw_sample(p3)
	
	# Custom
	var p4 := get_global_mouse_position()
	_draw_sample(p4)
	
	_draw_grid()

func _draw_sample(center: Vector2) -> void:
	_fill_cells(center)
	draw_circle(center, radius, radius_color)
	draw_circle(center, 5, Color.BLACK)

func _fill_cells(center: Vector2) -> void:
	# Find the position of the top-left cell
	var center_cell := center / _cell_size
	var tl := _get_cell_position(center_cell - 2 * Vector2.ONE)
	# Fill 5X5 cells area
	draw_rect(Rect2(tl, 5 * _cell_size * Vector2.ONE), Color.GRAY)
	# Center cell
	draw_rect(Rect2(_get_cell_position(center_cell), _cell_size * Vector2.ONE), Color.WEB_GRAY)

func _draw_grid() -> void:
	var col := Color.BLACK
	for i in range(cols):# Draw vertical lines
		draw_line(Vector2(i * _cell_size, 0), Vector2(i * _cell_size, height), col, 2)
	for j in range(rows):# Draw horizontal lines
		draw_line(Vector2(0, j * _cell_size), Vector2(width, j * _cell_size), col, 2)
