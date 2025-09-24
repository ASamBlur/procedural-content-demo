extends ColorRect

## Shows a graph of noise values.

@export_range(0.1, 10, 0.1, "hide_slider") var x_scale := 1.0## Affects graph's frequency (think of it as zoom/density)
@export var animate_frequency := false## Increase the frequency in time
@export var process_updates := false## Move along the x axis
@export var scale_y := false## Decrease size of higher octaves
@export var lines_amount := 1## How many different frequencies to plot
@export var octaves := 1:
	set(val):
		if not is_node_ready():
			await ready
		octaves = val
		noise.fractal_octaves = val
		if not process_updates:
			queue_redraw()

var x_off := 0.0 # Animating the graph in time (controls the progression on x axis)
var noise := FastNoiseLite.new()

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	noise.noise_type = FastNoiseLite.TYPE_PERLIN
	noise.fractal_octaves = octaves

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	if process_updates:
		if animate_frequency:
			x_scale *= 0.999
		queue_redraw()
		x_off += 2.0 / x_scale

func _draw() -> void:
	for line in lines_amount:
		_draw_noise(x_scale / (2.0 ** line))

func _draw_noise(noise_scale: float):
	var points := []
	var domain := range(int(size.x / noise_scale))
	for x in domain:
		var y := noise.get_noise_1d(x_off + x)
		y *= size.y / 2
		if scale_y:# Scale the y based on freuency
			y *= noise_scale
		var p := Vector2(x * noise_scale, size.y / 2 + y)
		points.append(p)
	draw_polyline(points, Color.BLACK)
