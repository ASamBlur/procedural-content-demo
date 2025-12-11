class_name VariableDensityPoissonDiscSampler
extends Sampler

## Poisson Disc Sampling with a variable density.
## NOTE: this variation is slower.

## Used to determine whether a candidate should be accepted
enum Distance_Requirement {
	LOCAL,## Only considering the candidate's requirement.
	MIN,## Less likely to miss sample areas.
	MAX,## Very strict, use carefully!
}

static var cell_size: float
static var rows: int
static var cols: int
static var sample_limit := 5000
static var min_radius := 5.0
static var max_radius := 50.0
static var get_min_dist: Callable = func() -> void: push_error("You must provide a callable to get the minimum distance.") 
static var distance_requirement: Distance_Requirement

## min_r and max_r is the range of minimum distance between samples, 
## k is the limit of candidates before rejection (typically k = 30).
static func sample(min_r := 5.0, max_r := 50.0, k := 30) -> Array:
	# Setup
	_cache_grid_data(min_r, max_r)
	var sampling_area := Rect2(0, 0, width, height)# Using a Rect for simple boundary check
	var samples := [] as Array[Vector2]
	var grid := [] as Array[int]
	grid.resize(cols * rows)
	grid.fill(-1)
	# Start with a random sample
	var start_point := Vector2(randf() * width, randf() * height)
	samples.append(start_point)
	var active_samples := [0]# NOTE: either save the sample or its index in the array
	var grid_coord := Vector2i(start_point / cell_size)
	grid[cols * grid_coord.y + grid_coord.x] = 0
	
	# Generate candidates as long as there are active samples
	while not active_samples.is_empty():
		if samples.size() >= sample_limit:
			# Prevent very long calculation time
			push_error("Sample limit reached! aborting...")
			return samples
		var sample_idx := active_samples.pick_random() as int
		var candidate_accepted := false
		var r := clampf(get_min_dist.call(samples[sample_idx]), min_r, max_r)# The sample's requirement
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
			if _is_valid(samples, candidate, grid, grid_coord):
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

# Calculates rows, columns and cell size for the given range of minimum distances.
# NOTE: the grid is built based on min_r and therefore each cell contains at most one sample.
static func _cache_grid_data(min_r: float, max_r: float) -> void:
	if min_r <= 0:
		push_error("Minimum radius must be bigger than 0!")
		return
	min_radius = min_r
	max_radius = max_r
	cell_size = min_r / sqrt(2)# 2-dimensional cells
	cols = ceili(width / cell_size)
	rows = ceili(height / cell_size)

# Checks if pt is following the minimum distance contraint of nearby samples.
static func _is_valid(samples: Array, pt: Vector2, grid: Array[int], gc: Vector2i) -> bool:
	# Distance requirement of the candidate
	var local_r := clampf(get_min_dist.call(pt), min_radius, max_radius)
	
	# Cells are smaller so we need to check more of them
	var span := ceili((5 * max_radius / min_radius - 1) / 2)
	# NOTE: in the original version max_radius = min_radius → span = 2
	
	# Search neighboring cells
	for y in range(max(gc.y - span, 0), min(gc.y + span, rows - 1) + 1):
		for x in range(max(gc.x - span, 0), min(gc.x + span, cols - 1) + 1):
			var idx := grid[y * cols + x]
			if idx != -1:
				var required_distance: float
				# A few approaches: (which one works best likely depends on the situation)
				match distance_requirement:
					Distance_Requirement.LOCAL:# Only considering the candidate's requirement
						required_distance = local_r
					Distance_Requirement.MIN:# Less likely to miss sample areas
						required_distance = minf(local_r, get_min_dist.call(samples[idx]))
					Distance_Requirement.MAX:# Very strict, use carefully!
						required_distance = maxf(local_r, get_min_dist.call(samples[idx]))
						# NOTE: samples with large requirements prevent accepting candidates nearby.
						# Something to consider is prioritizing active samples with smaller distance requirements.
				if samples[idx].distance_to(pt) < required_distance:
					return false
	return true
