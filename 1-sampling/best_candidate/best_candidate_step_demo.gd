extends Control

## Simple animated demo of Mitchell's algorithm steps.

@export var enabled := false
@export var auto_step := false:## Manual steps with space/enter key
	set(v):
		auto_step = v
		if not is_node_ready():
			await ready
		if v and enabled:
			step()
@export var k := 5## Number of candidates
@export var animation_speed_scale := 1.0
@export var best_line_color := Color.DARK_GREEN
@export var best_point_color := Color.BROWN

var width := 1100
var height := 600
var samples := [] as Array[Vector2]
var candidates := []# candidate → nearest sample
var best_candidate: Variant# Vector2 / null
var current_index := 0# Index of the current candidate
var tween: Tween
var line_progress := 0.0:
	set(v):
		line_progress = v
		queue_redraw()
var rejected_progress := 0.0:
	set(v):
		rejected_progress = v
		queue_redraw()
var best_dist := 0.0

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	width = int(get_parent_area_size().x)
	height = int(get_parent_area_size().y)
	samples.append(_get_random_point())
	if enabled:
		queue_redraw()

func step() -> void:
	if tween and tween.is_running():
		push_warning("Already in a step")
		return
	best_dist = 0
	rejected_progress = 0
	best_candidate = null
	candidates.clear()
	for i in range(k):
		var p := _get_random_point()
		var n := _find_nearest_sample(p)
		var c := {
			"point": p,
			"nearest": n
		}
		var dist := p.distance_to(n)
		_reset_tween()
		# Draw candidate
		tween.tween_callback(candidates.append.bind(c)).set_delay(0.5)
		tween.tween_callback(func() -> void: current_index = i)
		# Draw line to nearest sample
		tween.tween_property(self, "line_progress", 1.0, 1.0).from(0.0)
		# Determine current best and highlight it
		tween.tween_callback(
				func() -> void:
					if dist > best_dist:
						best_dist = dist
						best_candidate = c
						queue_redraw()
		)
		await tween.finished
	_reset_tween()
	# Fade out rejected candidates and lines
	tween.tween_property(self, "rejected_progress", 1.0, 2.0).from(0.0).set_delay(0.5)
	await tween.finished
	# The chosen candidate becomes a new sample
	samples.append(best_candidate["point"])
	queue_redraw()
	if auto_step:
		step()

func _draw() -> void:
	if not enabled:
		return
	var col := Color.DIM_GRAY
	col.a = 1.0 - rejected_progress
	for c: Variant in candidates:
		if c == best_candidate:# Best candidate is drawn last
			continue
		if c == candidates[current_index]:# Current candidate
			# Animate dashed line
			var line_end := lerp(c["point"], c["nearest"], line_progress) as Vector2
			draw_dashed_line(c["point"], line_end, col, 5, 10, false)
		else:# Previous candidate
			draw_dashed_line(c["point"], c["nearest"], col, 5, 10, false)
		draw_circle(c["point"], 7, col)
	
	# Draw the best candidate (so far)
	if best_candidate:
		draw_line(best_candidate["point"], best_candidate["nearest"], Color(best_line_color, col.a), 5)
		draw_circle(best_candidate["point"], 10, best_point_color)
	
	# Draw the samples
	for s in samples:
		draw_circle(s, 10, Color.BLACK)

func _unhandled_input(event: InputEvent) -> void:
	if enabled and event.is_action_released("ui_accept"):
		step()

## Helper methods

func _reset_tween() -> void:
	if tween and tween.is_running():
		tween.kill()
	tween = create_tween().set_trans(Tween.TRANS_CUBIC)
	tween.set_speed_scale(animation_speed_scale)

func _get_random_point() -> Vector2:
	return Vector2(randf() * width, randf() * height)

func _find_nearest_sample(c: Vector2) -> Vector2:
	var sqr_dists := samples.map(func(point: Vector2) -> float: return c.distance_squared_to(point))
	return samples[sqr_dists.find(sqr_dists.min())]
