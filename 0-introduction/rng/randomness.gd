extends Control

## Pure randomness (white noise)

@export var play_noise := false:
	set(val):
		if not is_node_ready():
			await ready
		play_noise = val
		set_process(val)

var playback: AudioStreamGeneratorPlayback

@onready var audio_stream_player: AudioStreamPlayer = $AudioStreamPlayer
@onready var white_noise: ColorRect = $HBoxContainer/WhiteNoise

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	audio_stream_player.play()
	playback = audio_stream_player.get_stream_playback() as AudioStreamGeneratorPlayback
	set_process(play_noise)

func _process(delta: float) -> void:
	white_noise.material.set("shader_parameter/seed", randi() % 100)# "TV static"
	_generate_noise_audio()

## White noise audio
func _generate_noise_audio():
	var frames_available := playback.get_frames_available()
	
	for i in range(frames_available):
		playback.push_frame(Vector2.ONE * randf_range(-1, 1))# All the frequencies
