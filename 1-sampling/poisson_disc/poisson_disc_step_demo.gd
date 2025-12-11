extends Control

## Simple animated demo of Bridson's algorithm steps.

@export var enabled := false
@export var auto_step := false:## Manual steps with space/enter key
	set(v):
		auto_step = v
		if not is_node_ready():
			await ready
		if v and enabled:
			step()
@export var r := 50.0## The minimum distance requirement.
@export var k := 5## Number of candidates before rejection.
@export var animation_speed_scale := 1.0
@export_group("Colors")
@export var active_color := Color.LIME_GREEN
@export var inactive_color := Color.DARK_RED
@export var current_sample_color := Color.YELLOW
@export var current_candidate_color := Color.CADET_BLUE
@export var rejected_color := Color.DARK_GRAY
@export var near_sample_color := Color.RED
@export var ring_color := Color.DEEP_SKY_BLUE

var width := 1100
var height := 600
var sampling_area: Rect2
var cell_size: float
var cols: int
var rows: int
var samples := [] as Array[Vector2]
var active := []
var current_sample: Vector2
var candidates := []
var grid := [] as Array[int]
var tween: Tween
var line_progress := 0.0:
	set(v):
		line_progress = v
		queue_redraw()
var rejected_progress := 0.0:
	set(v):
		rejected_progress = v
		queue_redraw()

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	width = int(get_parent_area_size().x)
	height = int(get_parent_area_size().y)
	sampling_area = Rect2(0, 0, width, height)
	cell_size = r / sqrt(2)
	cols = ceili(width / cell_size)
	rows = ceili(height / cell_size)
	grid.resize(cols * rows)
	grid.fill(-1)
	_add_sample(_get_random_point())
	
	if enabled:
		queue_redraw()

func step() -> void:
	candidates.clear()
	if active.is_empty():
		print("No more active samples! (finished)")
		return
	
	# Highlight selected active sample
	current_sample = active.pick_random()
	var candidate_accepted := false
	queue_redraw()
	
	# k attempts before rejection
	var i := 0
	while i < k:
		i += 1
		# Pick random point at distance [r, 2r]
		var angle := randf_range(0, TAU)
		var radius := randf_range(r, 2 * r)
		var point := current_sample + radius * Vector2.from_angle(angle)
		if not sampling_area.has_point(point):# Outside of area
			i -= 1# Show k candidate points in the area
			continue
		
		# Show new candidate
		rejected_progress = 0.0
		_reset_tween()
		tween.tween_callback(queue_redraw).set_delay(0.5)
		tween.tween_callback(candidates.append.bind(point))
		tween.tween_callback(queue_redraw).set_delay(0.5)
		await tween.finished
		
		# Search around the point for existing samples
		if _is_valid(point, r):
			# Add the candidate point
			candidate_accepted = true
			_add_sample(point)
			# Fade out rejected candidates
			_reset_tween()
			tween.tween_interval(0.5)
			if candidates.size() > 1:
				tween.tween_property(self, "rejected_progress", 1.0, 1.0).from(0.0)
			await tween.finished
			break
		
	if not candidate_accepted:# Rejected all candidates
		# Fade out rejected candidates
		_reset_tween()
		tween.tween_property(self, "rejected_progress", 1.0, 1.0).from(0.0).set_delay(0.5)
		await tween.finished
		active.erase(current_sample)
	
	# Deselect the active sample
	_reset_tween()
	tween.tween_callback(func() -> void: 
		current_sample = Vector2.INF
		queue_redraw())
	await tween.finished
	
	if auto_step:
		step()

func _draw() -> void:
	if not enabled:
		return
	_draw_grid()
	var col := rejected_color
	col.a = 1.0 - rejected_progress
	var current_candidate
	for c: Vector2 in candidates:
		if c in samples:# Already accepted
			continue
		elif c == candidates[-1] and rejected_progress == 0:# The current candidate
			current_candidate = c
			draw_circle(c, r, Color.from_hsv(0, 0, 0.5, 0.25))# Draw radius
			draw_circle(c, 10, current_candidate_color)
		else:# Previous (rejected) candidates
			draw_circle(c, 7, col)
	
	for s in samples:
		if s == current_sample:# The selected active sample
			draw_circle(s, 1.5 * r, ring_color, false, r)# Trick for drawing a ring [r, 2r]
			draw_circle(s, 15, Color.BLACK)
			draw_circle(s, 12, current_sample_color)
		else:
			if current_candidate and s.distance_to(current_candidate) < r:
				# Highlight sample too close to current candidate
				draw_circle(s, 15, Color.WHITE)
				draw_circle(s, 12, near_sample_color)
			elif s in active:# Active sample
				draw_circle(s, 12, active_color)
			else:# Inactive sample
				draw_circle(s, 10, inactive_color)

func _unhandled_input(event: InputEvent) -> void:
	if enabled and event.is_action_released("ui_accept"):
		step()

## Helper methods

func _draw_grid() -> void:
	var col := Color(Color.WEB_GRAY, 0.5)
	for i in range(0, width, cell_size):
		draw_line(Vector2(i, 0), Vector2(i, height), col, 2)
	for j in range(0, height, cell_size):
		draw_line(Vector2(0, j), Vector2(width, j), col, 2)

func _reset_tween() -> void:
	if tween and tween.is_running():
		tween.kill()
	tween = create_tween().set_trans(Tween.TRANS_CUBIC)
	tween.set_speed_scale(animation_speed_scale)

func _add_sample(s: Vector2) -> void:
	grid[_get_grid_index(_point_to_grid(s))] = samples.size()
	samples.append(s)
	active.append(s)

func _get_random_point() -> Vector2:
	return Vector2(randf() * width, randf() * height)

func _get_grid_index(grid_coord: Vector2i) -> int:
	return cols * grid_coord.y + grid_coord.x

func _point_to_grid(point: Vector2) -> Vector2i:
	return Vector2i(point / cell_size)

# Checks if pt is at least min_dist away from all (nearby) samples.
func _is_valid(pt: Vector2, min_dist: float) -> bool:
	# Grid coordinates of the point
	var gc := _point_to_grid(pt)
	
	# Search neighboring cells in 5X5 block
	for y in range(max(gc.y - 2, 0), min(gc.y + 2, rows - 1) + 1):
		for x in range(max(gc.x - 2, 0), min(gc.x + 2, cols - 1) + 1):
			var idx := grid[y * cols + x]
			if idx != -1:
				if samples[idx].distance_to(pt) < min_dist:
					return false
	return true
