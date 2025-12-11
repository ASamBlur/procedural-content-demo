class_name PoissonDiscSampler
extends Sampler

## Poisson Disc Sampling using Bridson's algorithm (in 2D)

static var cell_size: float
static var rows: int
static var cols: int

## r is the minimum distance between samples, 
## k is the limit of candidates before rejection (typically k = 30).
static func sample(r := 20.0, k := 30) -> Array:
	# Setup
	_cache_grid_data(r)
	var sampling_area := Rect2(0, 0, width, height)# Using a Rect for simple boundary check
	var samples := [] as Array[Vector2]
	var grid := [] as Array[int]
	grid.resize(cols * rows)
	grid.fill(-1)
	# Start with a random point
	var start_point := Vector2(randf() * width, randf() * height)
	samples.append(start_point)
	var active_samples := [0]# NOTE: either save the sample or its index in the array
	var grid_coord := Vector2i(start_point / cell_size)
	grid[cols * grid_coord.y + grid_coord.x] = 0

	# Generate candidates as long as there are active samples
	while not active_samples.is_empty():
		var sample_idx: int = active_samples.pick_random()
		var candidate_accepted := false
		# Try k candidates before rejection
		for i in range(k):
			# Pick random point at distance [r, 2r]
			var angle := randf_range(0, TAU)
			var radius := randf_range(r, 2 * r)
			var candidate := samples[sample_idx] + radius * Vector2.from_angle(angle)
			if not sampling_area.has_point(candidate):# Outside the sampling area
				continue
			grid_coord = Vector2i(candidate / cell_size)
			# Search the grid around the candidate for existing samples
			if _is_valid(samples, candidate, grid, grid_coord, r):
				# Add the candidate point as a new sample
				candidate_accepted = true
				var idx := samples.size()
				active_samples.append(idx)
				var grid_idx := cols * grid_coord.y + grid_coord.x
				grid[grid_idx] = idx
				samples.append(candidate)
				break
		
		if not candidate_accepted:# Rejected all candidates
			active_samples.erase(sample_idx)
	
	return samples

# Calculates rows, columns and cell size for the given minimum distance
static func _cache_grid_data(r: float) -> void:
	cell_size = r / sqrt(2)# 2-dimensional cells
	cols = ceili(width / cell_size)
	rows = ceili(height / cell_size)

# Checks if candidate is at least min_dist away from all (nearby) samples.
static func _is_valid(samples: Array, pt: Vector2, grid: Array[int], gc: Vector2i, min_dist: float) -> bool:
	# Search neighboring cells in 5X5 block
	for y in range(max(gc.y - 2, 0), min(gc.y + 2, rows - 1) + 1):
		for x in range(max(gc.x - 2, 0), min(gc.x + 2, cols - 1) + 1):
			var idx := grid[y * cols + x]
			if idx != -1:
				if samples[idx].distance_to(pt) < min_dist:
					return false
	return true
