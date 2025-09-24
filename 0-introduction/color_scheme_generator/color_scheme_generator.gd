extends Control

## Procedurally generate a color scheme.
## NOTE: This is purely algorithmic, there's no randomness involved!

enum ColorScheme {
	MONOCHROME,
	COMPLEMENTARY,
	ANALAGOUS,
	EVENLY_SPACED,
	SPLIT_COMPLEMENTARY,
}

@export var scheme: ColorScheme = ColorScheme.MONOCHROME : set = _update_scheme
@onready var scheme_option_button: OptionButton = $SchemeOptionButton
@onready var hue_slider: HSlider = $HueSlider
@onready var colors: HBoxContainer = $Colors

var num_colors := 4 # How many colors we want our scheme to have

func _ready() -> void:
	for i in range(ColorScheme.size()):
		scheme_option_button.add_item(ColorScheme.keys()[i], i)
	_update_scheme(scheme)

func _generate_scheme(h: float = hue_slider.value) -> void:
	match scheme:
		ColorScheme.MONOCHROME:
			for i in range(num_colors):
				# NOTE: we only change the value here, saturation isn't changed.
				var v := (1.0 / num_colors) * (i + 1)
				_set_slot(i, Color.from_hsv(h, 1, v))
		ColorScheme.COMPLEMENTARY:
			# Colors from opposite sides of the color wheel
			_set_slot(0, Color.from_hsv(h, 1, 1))
			var h2 := fmod(h + 0.5, 1.0)
			_set_slot(1, Color.from_hsv(h2, 1, 1))
		ColorScheme.ANALAGOUS:
			_set_slot(1, Color.from_hsv(h, 1, 1))
			var span := 0.125# How similar the colors should be
			# Positive direction
			var h2 := wrapf(h + (span/2), 0, 1)
			_set_slot(0, Color.from_hsv(h2, 1, 1))
			# Negative direction
			var h3 := wrapf(h - (span/2), 0, 1)
			_set_slot(2, Color.from_hsv(h3, 1, 1))
		ColorScheme.EVENLY_SPACED:
			var num := maxi(num_colors, 3)# At least 3 colors
			var step := 1.0 / num
			for i in range(num):
				var hue := wrapf(h + i * step, 0, 1)
				_set_slot(i, Color.from_hsv(hue, 1, 1))
		ColorScheme.SPLIT_COMPLEMENTARY:
			_set_slot(1, Color.from_hsv(h, 1, 1))
			var split := 0.125
			var h2 := wrapf(h + 0.5 + split, 0, 1)
			_set_slot(0, Color.from_hsv(h2, 1, 1))
			var h3 := wrapf(h + 0.5 - split, 0, 1)
			_set_slot(2, Color.from_hsv(h3, 1, 1))

func _on_hue_slider_value_changed(value: float) -> void:
	_generate_scheme()

func _set_color_slots(slot_amount := num_colors) -> void:
	if colors.get_child_count() == slot_amount:
		return
	while colors.get_child_count() > slot_amount:
		var ch := colors.get_child(-1)
		colors.remove_child(ch)
		ch.queue_free()
	while colors.get_child_count() < slot_amount:
		var ch := ColorRect.new()
		ch.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		colors.add_child(ch)

func _set_slot(slot_index: int, slot_color: Color) -> void:
	(colors.get_child(slot_index) as ColorRect).color = slot_color

func _update_scheme(value: ColorScheme) -> void:
	if not is_node_ready():
		await ready
	
	scheme = value
	scheme_option_button.select(value)
	
	match scheme:
		ColorScheme.MONOCHROME:
			_set_color_slots(num_colors)
		ColorScheme.COMPLEMENTARY:
			_set_color_slots(2)
		ColorScheme.ANALAGOUS:
			_set_color_slots(3)
		ColorScheme.EVENLY_SPACED:
			_set_color_slots(maxi(num_colors, 3))
		ColorScheme.SPLIT_COMPLEMENTARY:
			_set_color_slots(3)
	_generate_scheme()

## Randomize input hue and scheme
func _on_generate_button_pressed() -> void:
	hue_slider.set_value_no_signal(randf())
	scheme = randi_range(0, ColorScheme.size() - 1)
	# NOTE: setting the scheme triggers the generation method
