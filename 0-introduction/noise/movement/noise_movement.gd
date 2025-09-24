extends Node2D

## Simple movement with noise.

@export var noise: FastNoiseLite
@export var time_scale := 5

var time := 0.0

@onready var icon: Sprite2D = $Icon
@onready var y_center = get_viewport().size.y / 2
@onready var amplitude = y_center - 50

func _process(delta: float) -> void:
	time += delta * time_scale
	for i in range(get_child_count()):
		var value := noise.get_noise_2d(time, i)
		get_child(i).global_position.y = y_center + value * amplitude
