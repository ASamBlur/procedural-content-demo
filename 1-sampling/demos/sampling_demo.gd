class_name SamplingDemo
extends Control

## Point sampling algorithms
## NOTE: the samplers in this demo are static.
## If you intend to use multiple instances, code should be adjusted acccordingly.

enum SampleMethod {
	NONE,## You can use this mode to disable the main demo while enabling one of the step by step demos.
	UNIFORM,
	JITTER,
	BEST_CANDIDATE,## Mitchell's algorithm
	POISSON_DISC,## Bridson's algorithm
}
enum DrawMode {
	DOTS,
	VORONOI,
}
enum MinDist {
	CENTER_CLUSTER,
	TOP_CLUSTER,
	STRIPE_CLUSTER,
	DIAGONAL_STRIPE_CLUSTER,
	RINGS,
	CHECKERBOARD,
	SPIRAL,
	NOISE_CLUSTERS,
	TEXTURE_VALUE,
}

## Choose a sampling method.
@export var sampling_method: SampleMethod
@export var sample_size := 1296
@export var width := 1100
@export var height := 600
@export var repeat := false## Resample when animation ends

@export_category("Drawing Settings")
@export var draw_mode: DrawMode
@export var dots_radius := 3.0
@export var black_dots := false
@export var animation_time := 2.0## How long animations should be
@export var animation_transition: Tween.TransitionType

@export_group("Uniform", "uniform")
@export_range(0.0, 1.0, 0.001) var uniform_progress := 0.0:## Controls the animation progress. You shouldn't change this value while the animation is playing.
	set(v):
		uniform_progress = v
		if sampling_method != SampleMethod.UNIFORM:
			return
		_progress_update(v)
@export_group("Jitter", "jitter")
@export_range(0.0, 1.0, 0.001) var jitter_progress := 0.0:## Controls the animation progress. You shouldn't change this value while the animation is playing.
	set(v):
		jitter_progress = v
		if sampling_method != SampleMethod.JITTER:
			return
		match draw_mode:
			DrawMode.DOTS:
				queue_redraw()
			DrawMode.VORONOI:
				if not is_node_ready():
					await ready
				var img_size := voronoi_diagram.texture.get_size()
				var normalized := []
				# Update all sites of the Voronoi diagram
				for y in range(JitterSampler.rows):
					for x in range(JitterSampler.cols):
						var origin := Vector2(x, y) * JitterSampler.spacing
						var target := samples[y * JitterSampler.cols + x]
						var current := lerp(origin, target, jitter_progress) as Vector2
						current.x = wrapf(current.x, 0, JitterSampler.width) / img_size.x
						current.y = wrapf(current.y, 0, JitterSampler.height) / img_size.y
						normalized.append(current)
				voronoi_diagram.material.set_shader_parameter("sites", normalized)
@export_range(0.0, 1.0, 0.01) var jitter_strength := 0.7
@export_group("Best Candidate", "best_candidate")
@export_range(0.0, 1.0, 0.001) var best_candidate_progress := 0.0:## Controls the animation progress. You shouldn't change this value while the animation is playing.
	set(v):
		best_candidate_progress = v
		if sampling_method != SampleMethod.BEST_CANDIDATE:
			return
		_progress_update(v)
@export var best_candidate_candidates_limit := 10
@export_subgroup("Circles Variation", "circles_variation")
@export var circles_variation_enabled := false## Requires Dots draw mode
@export var circles_variation_highlight := false## Adds black outline to the circles
@export var circles_variation_overlap_enabled := false## If true, max radius and padding settings will be ignored.
@export_subgroup("Circles Variation/No Overlap Settings", "circles_variation")
@export var circles_variation_max_radius := 50.0## Initial circle radius (if overlap is disabled)
@export var circles_variation_padding := 1.0## Adds gaps between circles (if overlap is disabled)
@export var circles_variation_bounds_padding := false## Adds gaps from the area bounds (if overlap is disabled)
@export_group("Poisson Disc", "poisson")
@export_range(0.0, 1.0, 0.001) var poisson_progress := 0.0:## Controls the animation progress. You shouldn't change this value while the animation is playing.
	set(v):
		poisson_progress = v
		if sampling_method != SampleMethod.POISSON_DISC:
			return
		_progress_update(v)
@export var poisson_candidates_limit := 30
@export var poisson_draw_radius := false## Actually, drawing half the radius (looks better).
@export var poisson_draw_grid := false
@export_subgroup("Basic", "poisson")
@export var poisson_auto_distance := false## Estimate the minimum distance to generate [i]approximately[/i] [member sample_size] samples.
@export var poisson_min_distance := 50.0
@export_subgroup("Variable Density", "poisson_custom")
@export var poisson_custom_enabled := false
@export var poisson_custom_sample_limit := 5000## Use this as a hard limit.[br]([member sample_size] is ignored)
@export var poisson_custom_min_radius := 5.0
@export var poisson_custom_max_radius := 50.0
## Determines the minimum distance requirement priority between a candidate and a sample.
@export var poisson_custom_distance_requirement: VariableDensityPoissonDiscSampler.Distance_Requirement
@export var poisson_custom_mode: MinDist## Determines the method used to calculate the distance requirement for a given position.
@export var poisson_custom_min_grid_color := Color(0.231, 0.55, 0.545, 0.588):## [member poisson_draw_grid] needs to be enabled.
	set(v):
		poisson_custom_min_grid_color = v
		queue_redraw()
@export var poisson_custom_max_grid_color := Color(0.55, 0.231, 0.236, 0.588):## [member poisson_draw_grid] needs to be enabled.
	set(v):
		poisson_custom_max_grid_color = v
		queue_redraw()
@export_subgroup("Variable Density/Extra", "poisson_custom")
@export var poisson_custom_noise: FastNoiseLite## Requires mode to be set to 'Noise Clusters'
@export var poisson_custom_texture: Texture2D## Requires mode to be set to 'Texture Value'

var samples := [] as Array[Vector2]
var circles := [] as Array[Dictionary]
var _animation_tween: Tween

@onready var voronoi_diagram: TextureRect = $VoronoiDiagram
@onready var video_stream_player: VideoStreamPlayer = $VideoSubViewport/VideoStreamPlayer
@onready var text_label: Label = $TextSubViewport/Label

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	if sampling_method == SampleMethod.NONE:
		return
	await RenderingServer.frame_post_draw
	if draw_mode == DrawMode.VORONOI:
		_set_size_from_texture()
	_update_sample_area()
	sample()

func sample() -> void:
	if _animation_tween and _animation_tween.is_running():
		_animation_tween.kill()
	samples.clear()
	queue_redraw()
	await RenderingServer.frame_post_draw# Redraw before (re)starting
	print("Sampling...(%s)" % SampleMethod.keys().get(sampling_method))
	match sampling_method:
		SampleMethod.UNIFORM:
			samples.assign(UniformSampler.sample(sample_size))
			_cache_voronoi_sites()
			_start_animation("uniform_progress")
		SampleMethod.JITTER:
			if draw_mode == DrawMode.VORONOI:
				# Find the largest sample size possible for the voronoi map
				var options := JitterSampler.get_valid_amounts_in_range(2, 2048)
				if options.is_empty():
					push_error("Couldn't find a valid sample amount for the texture's size..")
					return
				sample_size = options[-1]
				voronoi_diagram.material.set_shader_parameter("site_count", sample_size)
			
			samples.assign(JitterSampler.sample(sample_size, jitter_strength))
			_start_animation("jitter_progress")
		SampleMethod.BEST_CANDIDATE:
			if circles_variation_enabled and draw_mode == DrawMode.DOTS:
				if circles_variation_overlap_enabled:
					circles.assign(BestCandidateSampler.sample_circles_with_overlap(sample_size, best_candidate_candidates_limit))
				else:
					circles.assign(BestCandidateSampler.sample_circles(
							sample_size,
							circles_variation_max_radius,
							circles_variation_padding,
							best_candidate_candidates_limit,
							circles_variation_bounds_padding
					))
			else:
				samples.assign(BestCandidateSampler.sample(sample_size, best_candidate_candidates_limit))
				_cache_voronoi_sites()
			_start_animation("best_candidate_progress")
		SampleMethod.POISSON_DISC:
			if poisson_custom_enabled:
				_init_poisson_custom()
				samples.assign(VariableDensityPoissonDiscSampler.sample(poisson_custom_min_radius, poisson_custom_max_radius, poisson_candidates_limit))
			else:
				if poisson_auto_distance:
					# Rough estimate of the minimum distance required to generate the requested amount of samples
					poisson_min_distance = sqrt(width * height / float(sample_size)) * 0.8
					print("Estimated minimum distance: %s" % poisson_min_distance)
				samples.assign(PoissonDiscSampler.sample(poisson_min_distance, poisson_candidates_limit))
			_cache_voronoi_sites()
			_start_animation("poisson_progress")
	if draw_mode == DrawMode.VORONOI and samples.size() > 2048:
		printerr("Too many samples for the Voronoi shader! (limit is 2048)")

## Setup methods

# Cache the Voronoi sites (animating the amount shown)
func _cache_voronoi_sites()-> void:
	# Translate positions to uv coordinates
	var samples_uv := samples.map(func(p: Vector2) -> Vector2: return Vector2(p.x / width, p.y / height))
	voronoi_diagram.material.set_shader_parameter("sites", samples_uv)

# Variable density sampler setup
func _init_poisson_custom() -> void:
	var mn := poisson_custom_min_radius
	var mx := poisson_custom_max_radius
	var center := Vector2(width, height) / 2
	VariableDensityPoissonDiscSampler.sample_limit = poisson_custom_sample_limit
	VariableDensityPoissonDiscSampler.distance_requirement = poisson_custom_distance_requirement
	match poisson_custom_mode:
		MinDist.CENTER_CLUSTER:
			VariableDensityPoissonDiscSampler.get_min_dist = func(p: Vector2) -> float: return clampf(sqrt(p.distance_to(center)), mn, mx)
		MinDist.TOP_CLUSTER:
			VariableDensityPoissonDiscSampler.get_min_dist = func(p: Vector2) -> float: return lerpf(mn, mx, p.y / height)
		MinDist.STRIPE_CLUSTER:
			VariableDensityPoissonDiscSampler.get_min_dist = func(p: Vector2) -> float: return remap((sin(5 * TAU * p.x / width)), -1, 1, mn, mx)
		MinDist.DIAGONAL_STRIPE_CLUSTER:
			VariableDensityPoissonDiscSampler.get_min_dist = func(p: Vector2) -> float: return remap((sin(5 * TAU * p.x / width + 5 * TAU * p.y / height)), -1, 1, mn, mx)
		MinDist.RINGS:
			VariableDensityPoissonDiscSampler.get_min_dist = func(p: Vector2) -> float: return remap((sin(5 * TAU * p.distance_to(center) / width)), -1, 1, mn, mx)
		MinDist.CHECKERBOARD:
			VariableDensityPoissonDiscSampler.get_min_dist = func(p: Vector2) -> float: return remap(ceilf(sin(5 * TAU * p.x / width) * sin(5 * TAU * p.y / height)), 0, 1, mn, mx)
		MinDist.SPIRAL:
			VariableDensityPoissonDiscSampler.get_min_dist = (
					func(p: Vector2) -> float: 
						# INFO: The spiral equation is r(θ) = a * θ
						var a := 25.0
						var r := p.distance_to(center)
						var θ := wrapf(center.angle_to_point(p), 0, TAU)
						var k := maxi(roundi((r / a - θ) / TAU), 0)# Nearest spiral branch
						θ += k * TAU# The angle at the nearest spiral branch
						var spiral_r := a * θ
						var dist := absf(r - spiral_r)# Distance to the nearest branch
						var f := int(dist > maxf(θ, mn))# 0 near the spiral branch
						return lerpf(mn, mx, f)
			)
		MinDist.NOISE_CLUSTERS:
			if not poisson_custom_noise:
				push_error("Missing noise setup!")
				return
			VariableDensityPoissonDiscSampler.get_min_dist = func(p: Vector2) -> float: return remap(poisson_custom_noise.get_noise_2d(p.x, p.y), -1, 1, mn, mx)
		MinDist.TEXTURE_VALUE:
			if not poisson_custom_texture:
				push_error("Missing texture setup!")
				return
			var img := poisson_custom_texture.get_image()
			if img.is_compressed():
				var err := img.decompress()
				if err:
					push_error("Failed to decompress the texture.")
					return
			VariableDensityPoissonDiscSampler.get_min_dist = (
					func(p: Vector2) -> float:
						# Convert p to texture coordinates
						p.x *= img.get_width() / float(width)
						p.y *= img.get_height() / float(height)
						return lerp(mn, mx, img.get_pixelv(p).v)
			)

func _set_size_from_texture() -> void:
	if not voronoi_diagram.texture:
		push_error("Missing a texture for the VoronoiDiagram node!")
	elif voronoi_diagram.texture is ViewportTexture:
		# Using a viewport to embed a video/scene as a texture
		var viewport_path := (voronoi_diagram.texture as ViewportTexture).viewport_path
		var svp := get_node(viewport_path) as SubViewport
		width = int(svp.size.x)
		height = int(svp.size.y)
		if svp.get_children().has(video_stream_player):
			if not video_stream_player.stream:
				push_error("VideoStreamPlayer doesn't have a video stream!")
				return
			video_stream_player.play()
	else:
		width = voronoi_diagram.texture.get_width()
		height = voronoi_diagram.texture.get_height()

# Update the sampling area for all the samplers
func _update_sample_area() -> void:
	var sample_area := Vector2(width, height)
	UniformSampler.set_sampling_area(sample_area)
	JitterSampler.set_sampling_area(sample_area)
	BestCandidateSampler.set_sampling_area(sample_area)
	PoissonDiscSampler.set_sampling_area(sample_area)
	VariableDensityPoissonDiscSampler.set_sampling_area(sample_area)

## Animation methods

func _start_animation(progress_property: String) -> void:
	_animation_tween = create_tween().set_trans(animation_transition)
	_animation_tween.tween_property(self, progress_property, 1.0, animation_time).from(0.0)
	_animation_tween.tween_callback(print.bind("Sampling finished with %s samples" % max(samples.size(), circles.size())))
	if repeat:
		#_animation_tween.tween_interval(2)# 2 seconds delay (optional)
		_animation_tween.finished.connect(sample)

# Used in setters
func _progress_update(progress: float) -> void:
	match draw_mode:
		DrawMode.DOTS:
			queue_redraw()
		DrawMode.VORONOI:
			if not is_node_ready():
				await ready
			voronoi_diagram.material.set_shader_parameter("site_count", samples.size() * progress)

## Drawing

func _draw() -> void:
	if draw_mode != DrawMode.DOTS:
		return
	match sampling_method:
		SampleMethod.UNIFORM:
			_draw_progress(uniform_progress)
		SampleMethod.JITTER:
			if samples.size() != JitterSampler.rows * JitterSampler.cols:
				push_warning("Samples amount doesn't match the grid size.")
				return
			var rng := RandomNumberGenerator.new()
			rng.seed = 5
			for y in range(JitterSampler.rows):
				for x in range(JitterSampler.cols):
					var origin := Vector2(x, y) * JitterSampler.spacing
					var target := samples[y * JitterSampler.cols + x]
					var current := origin.lerp(target, jitter_progress)
					# NOTE: wrapping positions here (and not in the sampler) so animation will look correct.
					current.x = wrapf(current.x, 0, width)
					current.y = wrapf(current.y, 0, height)
					var clr := Color.BLACK if black_dots else Color.from_hsv(rng.randf(), rng.randf(), 0.7)
					draw_circle(current, dots_radius, clr)
		SampleMethod.BEST_CANDIDATE:
			if circles_variation_enabled:
				if circles_variation_overlap_enabled:
					_draw_overlapping_circles()
				else:
					_draw_circles()
			else:
				_draw_progress(best_candidate_progress)
		SampleMethod.POISSON_DISC:
			if poisson_draw_grid:
				if poisson_custom_enabled:
					_draw_grid(poisson_custom_min_radius / sqrt(2), poisson_custom_min_grid_color)
					_draw_grid(poisson_custom_max_radius / sqrt(2), poisson_custom_max_grid_color)
				else:
					_draw_grid(PoissonDiscSampler.cell_size)
			_draw_progress(poisson_progress)

func _draw_progress(progress := 0.0) -> void:
	# Using a generator with specific seed so random colors are consistent between draw calls
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in range(progress * samples.size()):
		var p := samples[i]
		var col := Color.BLACK if black_dots else Color.from_hsv(rng.randf(), rng.randf(), 0.7)
		if poisson_draw_radius and sampling_method == SampleMethod.POISSON_DISC:
			if poisson_custom_enabled:
				var r := VariableDensityPoissonDiscSampler.get_min_dist.call(p) as float
				draw_circle(p, r / 2.0, Color.from_hsv(0, 0, 0.35, 0.25))
				#draw_circle(p, r, Color.from_hsv(0, 0, 0.35))# Show full radius (no alpha)
			else:
				draw_circle(p, poisson_min_distance / 2.0, Color.from_hsv(0, 0, 0.5, 0.2))
				#draw_circle(p, poisson_min_distance, Color.from_hsv(0, 0, 0.5))# Show full radius (no alpha)
		draw_circle(p, dots_radius, col)

# Non-overlapping circles
func _draw_circles() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in range(best_candidate_progress * circles.size()):
		var c := circles[i]
		if is_finite(c["radius"]):
			var col := Color.from_hsv(0, 0, rng.randf_range(0.2, 0.7)) if black_dots else Color.from_hsv(rng.randf(), 0.5, rng.randf_range(0.5, 0.7))
			draw_circle(c["center"], c["radius"], col)
			if circles_variation_highlight:
				draw_circle(c["center"], c["radius"], Color.BLACK, false)

# Overlapping circles
func _draw_overlapping_circles() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in range(best_candidate_progress * circles.size()):
		var c := circles[i]
		var current := float(i) / (best_candidate_progress * circles.size())
		# NOTE: you can randomize the hue with rng.randf()
		var col := Color.from_hsv(0, 0, current) if black_dots else Color.from_hsv(0.55, current, 0.7)
		if is_finite(c["radius"]):# NOTE: the first circle has an infinite radius
			draw_circle(c["center"], c["radius"] - dots_radius, col)
			if circles_variation_highlight:
				draw_circle(c["center"], c["radius"] - dots_radius, Color.BLACK, false)
		draw_circle(c["center"], dots_radius, Color.BLACK)

func _draw_grid(cell_size: float, col := Color(Color.WEB_GRAY, 0.5)) -> void:
	if cell_size <= 0:
		return
	var columns := ceili(width / cell_size)
	var rows := ceili(height / cell_size)
	for i in range(columns):
		var x := float(width * i) / columns
		draw_line(Vector2(x, 0), Vector2(x, height), col, 2)
	for j in range(rows):
		var y := float(height * j) / rows
		draw_line(Vector2(0, y), Vector2(width, y), col, 2)
