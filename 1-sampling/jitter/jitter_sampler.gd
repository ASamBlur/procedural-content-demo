class_name JitterSampler
extends Sampler

## Jitter sampler (random perturbations from initial grid pattern)

static var spacing: float## Initial grid spacing (depends on area size and sample count)
static var rows: int
static var cols: int

# jitter determines how 'strong' the randomness is (if jitter >= 1 samples might overlap)
static func sample(amount := 100, jitter := 0.5) -> Array:
	_cache_grid_data(amount)
	var samples := []
	
	for y in range(rows):
		for x in range(cols):
			var offset := jitter * Vector2(randf() - 0.5, randf() - 0.5)
			var p := (Vector2(x, y) + offset) * spacing
			# Wrap around the sample area (optional)
			#p.x = wrap(p.x, 0, width)
			#p.y = wrap(p.y, 0, height)
			samples.append(p)
	return samples

# Enforce same spacing in both axes while also fitting in the area
# NOTE: you could make a variation with a different spacing for each axis
static func is_valid_grid(n: int) -> bool:
	var s := sqrt(float(height * width) / n)
	# Rows and Columns must be integers
	if step_decimals(height / s) == 0 and step_decimals(width / s) == 0:
		return true
	return false

# If you struggle to find valid options, try changing the width and height of the sample area.
# NOTE: you could make a variation with a different spacing for each axis
static func get_valid_amounts_in_range(min_n: int, max_n: int) -> Array:
	var options := []
	for i in range(min_n, max_n):
		if is_valid_grid(i):
			options.append(i)
	return options

# Calculates rows, columns and spacing for the given samples amount
static func _cache_grid_data(n: int) -> void:
	if not is_valid_grid(n):
		push_error("Can't build a valid grid with %s samples." % n)
		return
	spacing = sqrt(float(height * width) / n)
	rows = floori(height / spacing)
	cols = floori(width / spacing)
