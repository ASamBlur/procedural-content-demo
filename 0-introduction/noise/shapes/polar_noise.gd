extends ColorRect

## Generate shapes from noise using polar coordinates.

@export var noise_detail := 50.0# Radius of traversal on the noise domain
@export var animate := false:
	set(val):
		animate = val
		if not is_node_ready():
			await ready
		set_process(val)
@export var time_scale := 10.0## Controls the speed of animation

var noise := FastNoiseLite.new()
var center := size / 2
var time := 0.0# Optional: animate shapes in time

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	set_process(animate)

func _process(delta: float) -> void:
	time += delta * time_scale
	queue_redraw()

func _draw() -> void:
	var points := []
	for i in range(360):
		# Traverse the noise in a circle (cylinder if animated)
		var angle := deg_to_rad(i)
		var x := noise_detail * cos(angle)
		var y := noise_detail * sin(angle)
		var noise_val := noise.get_noise_3d(x, y, time)
		# Use the noise value to determine the radius of the shape
		var radius := remap(noise_val, -1, 1, 0, size.x / 2)
		var point := center + Vector2.from_angle(angle) * radius
		points.append(point)
	draw_colored_polygon(points, Color.BLACK)
	#draw_circle(center, 0.5, Color.WHITE)# Center point
	draw_line(center - Vector2.UP * 5, center - Vector2.DOWN * 5, Color.CRIMSON)
	draw_line(center - Vector2.LEFT * 5, center - Vector2.RIGHT * 5, Color.CRIMSON)


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_accept"):
		#noise.seed += 1
		noise.seed = randi()
		queue_redraw()
