class_name Sampler
extends Object

## Base class for the different point sampling algorithms

static var width := 1100.0
static var height := 600.0

static func sample() -> Array[Vector2]:
	push_error("MISSING IMPLEMENTATION")
	return []

static func set_sampling_area(size: Vector2) -> void:
	width = size.x
	height = size.y
