class_name BestCandidateSampler
extends Sampler

## A simple approximation for Poisson disc sampling known as Mitchell’s best-candidate algorithm.
## NOTE this is a naive solution O(n^2) so be careful of having a big sample size!

static func sample(amount := 100, num_candidates := 10) -> Array:
	var samples := []
	# Start with a random sample
	samples.append(Vector2(randf() * width, randf() * height))
	while samples.size() < amount:
		var best_candidate: Vector2
		var best_distance := -1.0
		# NOTE: more candidates → better sampling quality but more calculation time
		for i in range(num_candidates):
			var candidate := Vector2(randf() * width, randf() * height)
			var dist := _get_minimum_distance(candidate, samples)
			# Keep the best candidate (furthest away from all previous samples)
			if dist > best_distance:
				best_distance = dist
				best_candidate = candidate
		samples.append(best_candidate)
	return samples

# A Variation that tracks the best distance for each selected candidate
# NOTE the amount of samples might be smaller than expected (depends on max_radius and padding)
static func sample_circles(amount := 100, max_radius := 50.0, padding := 1.0, k := 10, bounds_constraint := false) -> Array:
	var circles := []
	var failed_attempts := 0
	
	while circles.size() < amount:
		var best_candidate: Vector2
		var best_radius := -1.0
		
		# Try k candidates and keep the one farthest away from previous samples
		for i in range(k):
			var candidate := Vector2(randf() * width, randf() * height)
			# Calculate the candidate's circle radius (if valid)
			var radius := _get_valid_circle_radius(candidate, circles, padding, bounds_constraint)
			if radius > best_radius:
				best_radius = radius
				best_candidate = candidate
		
		if best_radius <= 0:# No room for a new circle
			failed_attempts += 1
			if failed_attempts >= 500:# NOTE: you can adjust the tolerance.
				push_warning("Too many (consecutive) failed attempts... aborting at %s circles" % circles.size())
				break
			continue# Try again
		
		var selected := {
			"center": best_candidate,
			"radius": min(best_radius, max_radius)
		}
		circles.append(selected)
		failed_attempts = 0# Reset after success
	
	return circles

# A Variation that tracks the best distance for each selected candidate
# NOTE the amount of samples might be smaller than expected (depends on max_radius and padding)
static func sample_circles_with_overlap(amount := 100, k := 10) -> Array:
	var circles := []
	
	while circles.size() < amount:
		var best_candidate: Vector2
		var best_radius := -1.0
		
		# Try k candidates and keep the one farthest away from previous samples
		for i in range(k):
			var min_distance := INF
			var candidate := Vector2(randf() * width, randf() * height)
			
			# Calculate the candidate's circle radius.
			# NOTE: here there's no padding requirements, all candidates are valid!
			for c: Dictionary in circles:
				var d := candidate.distance_to(c["center"])
				if d < min_distance:
					min_distance = d
			
			if min_distance > best_radius:
				best_radius = min_distance
				best_candidate = candidate
		
		var selected := {
			"center": best_candidate,
			"radius": best_radius
		}
		circles.append(selected)
	
	return circles

## Helper methods

# A simpler version of get_valid_circle_radius to calculate the distance to the nearest neighbor
static func _get_minimum_distance(c: Vector2, points: Array) -> float:
	if points.is_empty():
		return INF
	var sqr_dists := points.map(func(point: Vector2) -> float: return c.distance_squared_to(point))
	return sqrt(sqr_dists.min())

## Returns the candidate's circle radius. If invalid returns -1.
static func _get_valid_circle_radius(candidate: Vector2, circles: Array, padding: float, bounds_constraint := false) -> float:
	var min_dist := INF
	
	if bounds_constraint:# Optionally apply padding from the area bounds
		var bound_dists := [
			candidate.x,
			candidate.y,
			width - candidate.x,
			height - candidate.y,
		]
		var bound_d := bound_dists.min() - padding as float
		if bound_d <= 0:
			return -1 
		min_dist = bound_d
	
	for c: Dictionary in circles:
		# Determine the radius which avoids overlap with the other circle
		var d := candidate.distance_to(c["center"]) - c["radius"] - padding as float
		if d <= 0:# Too close to existing circle (no room for padding or inside the other circle)
			return -1
		if d < min_dist:
			min_dist = d
	return min_dist
