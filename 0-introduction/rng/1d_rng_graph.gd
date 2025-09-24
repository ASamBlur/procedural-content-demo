extends ColorRect

## Shows a simple graph of random values.

@export var x_scale := 3## Affects graph's density (think of it as zoom/density)
@export var process_updates := false
@export var interpolate_values := false## Blend the initial random values

var point_cache: Array[Vector2] = []## Cache updating points

## Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	if process_updates:
		queue_redraw()

func _draw() -> void:
	var points := []
	if interpolate_values and point_cache:# Blend y values
		for i in point_cache.size():
			if i == 0:
				points.append(point_cache[0])
				continue
			var smoothed_y := lerpf(point_cache[i].y, point_cache[i-1].y, get_process_delta_time())
			points.append(Vector2(point_cache[i].x, smoothed_y))
	else:# New random values
		var domain := range(int(size.x / x_scale))
		for x in domain:
			var y := randi_range(0, size.y)
			var p := Vector2(x * x_scale, y)
			points.append(p)
	draw_polyline(points, Color.BLACK)
	point_cache.assign(points)
