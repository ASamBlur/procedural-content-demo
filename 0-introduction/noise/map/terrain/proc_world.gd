extends Node2D

## Procedurally generated tilemap based on noise. (simple prototype)

## NOTE:
## If (un)loaded chunks are not immediately visible on screen you can (un)load them in a few steps
## (or use threads to do it in parallel)

# NOTE: the noise is not normalized, adjust the level parameters accordingly!
@export_range(-1, 1, 0.01) var water_level: float 
@export_range(-1, 1, 0.01) var sand_level : float
@export_range(-1, 1, 0.01) var grass_level: float 
@export_range(-1, 1, 0.01) var dirt_level : float
# INFO: any value higher than dirt_level will be used as a stone tile

@export var player_speed := 500
enum Options {
	AREA,## Load an area around the player
	CHUNKS,## Loads 3X3 chunks around the player (unused chunks are unloaded)
}
@export var terrain_mode: Options
@export var terrain_chunk_size := 32## Amount of tiles in a single chunk (both axis)
@export var terrain_area_size := 32## Amount of tiles in a single area (both axis)
@export var noise: FastNoiseLite

var previous_chunk: Vector2i # last loaded chunk (for _load_chunks method)
var cached_chunks: Array[Vector2i]

@onready var map: TileMapLayer = $TileMapLayer
@onready var player: Sprite2D = $Player

func _ready() -> void:
	noise.seed = randi()
	print("Seed: %s" % noise.seed)
	match terrain_mode:# Initial tiles
		Options.AREA:
			_update_cells(Vector2i(0, 0))
		Options.CHUNKS:
			_load_chunks(Vector2i.ZERO, terrain_chunk_size)

func _process(delta: float) -> void:
	# Basic movement
	var direction := Vector2(
		Input.get_axis("ui_left", "ui_right"),
		Input.get_axis("ui_up", "ui_down")
		)
	if direction.length() > 0:
		player.global_position += player_speed * delta * direction
		match terrain_mode:
			Options.AREA:
				_update_cells(map.local_to_map(player.position), terrain_area_size)
			Options.CHUNKS:
				_load_chunks(map.local_to_map(player.position), terrain_chunk_size)

## Loads an area of cells around the player (doesn't remove previous cells).
## Example: if size is 32, loads 32X32 tiles around the player coord.
func _update_cells(coord: Vector2i, size: int = 32) -> void:
	for i in range(-size / 2.0, size / 2.0):
		var x := coord.x + i
		for j in range(-size / 2.0, size / 2.0):
			var y := coord.y + j
			var cell := Vector2i(x, y)
			if map.get_cell_source_id(cell) >= 0:
				# Already generated this tile
				continue
			_update_cell(cell)

## Set the tile's texture based on the noise value.
func _update_cell(cell: Vector2i) -> void:
	var value := noise.get_noise_2d(cell.x, cell.y)
	# Map value to a tile from the atlas.
	if value < water_level:
		map.set_cell(cell, 0, Vector2i(0, 0))
	elif value < sand_level:
		map.set_cell(cell, 0, Vector2i(1, 0))
	elif value < grass_level:
		map.set_cell(cell, 0, Vector2i(2, 0))
	elif value < dirt_level:
		map.set_cell(cell, 0, Vector2i(3, 0))
	else:# Stone
		map.set_cell(cell, 0, Vector2i(4, 0))

# Loading 9 chunks surrounding the coordinate
func _load_chunks(coord: Vector2i, chunk_size: int = 32):
	var current_chunk := ceil(coord / float(chunk_size)) as Vector2i
	if current_chunk == previous_chunk and !cached_chunks.is_empty():
		# Same chunk as before, nothing to update
		return
	var old_chunks := cached_chunks.duplicate()
	cached_chunks.clear()
	for i in range(-1, 2):
		for j in range(-1, 2):
			var chunk = current_chunk + Vector2i(i, j)
			cached_chunks.append(chunk)
			if chunk in old_chunks:
				old_chunks.erase(chunk)
				continue
			# New chunk (isn't loaded)
			_load_chunk(chunk, chunk_size)
	_unload_chunks(old_chunks, chunk_size)
	previous_chunk = current_chunk

func _load_chunk(chunk: Vector2i, chunk_size: int = 32):
	for x in range((chunk.x - 1) * chunk_size, chunk.x * chunk_size):
		for y in range((chunk.y - 1) * chunk_size, chunk.y * chunk_size):
			_update_cell(Vector2i(x, y))

func _unload_chunks(chunks: Array[Vector2i], chunk_size: int = 32):
	# Unloaded chunks should be out of view.
	for chunk in chunks:
		_unload_chunk(chunk, chunk_size)

func _unload_chunk(chunk: Vector2i, chunk_size: int = 32):
	for x in range((chunk.x - 1) * chunk_size, chunk.x * chunk_size):
		for y in range((chunk.y - 1) * chunk_size, chunk.y * chunk_size):
			map.set_cell(Vector2i(x, y))# Erase the cell
