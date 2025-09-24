extends HBoxContainer

## Simple dice using a random number generator

@export var sides := 6

var rng := RandomNumberGenerator.new()
var tween: Tween

@onready var rng_seed: SpinBox = $Seed
@onready var value: Label = $Value
@onready var timer: Timer = $Timer

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	_update_seed(rng_seed.value)
	rng_seed.value_changed.connect(_update_seed)
	timer.timeout.connect(_update_value)

func _update_seed(new_seed):
	rng.seed = new_seed

func _update_value():
	var val := rng.randi() % sides + 1# 1-6 by default (dice)
	value.text = str(val)
	# Animate the label
	if tween and tween.is_running():
		tween.kill()
	tween = create_tween().set_trans(Tween.TRANS_CIRC).set_ease(Tween.EASE_OUT)
	tween.tween_property(value, "modulate", Color.WHITE, timer.wait_time / 2).from(Color.YELLOW)
	tween.parallel().tween_property(value, "theme_override_font_sizes/font_size", 20, timer.wait_time / 2).from(30)
