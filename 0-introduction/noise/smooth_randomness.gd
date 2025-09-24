extends Control

## Smooth randomness with noise algorithms!
## If you want to use noise functions in shaders you can use a sampler2D uniform as shown in 'effects' folder
## or write your own (See: https://godotshaders.com/snippet/2d-noise/)

@export var noise := FastNoiseLite.new()
@export var octaves := 1:
	set(val):
		if not is_node_ready():
			await ready
		octaves = val
		noise.fractal_octaves = val
		smooth_noise.texture.noise.fractal_octaves = val
		noise_graph_1d.octaves = val
## The target [b]audio[/b] frequency. (Increase this number if you can't notice audio changes)
@export_range(200, 1000, 1.0) var frequency := 200.0

var time := 0.0
var mix_rate: int# Audio samples per second, usually 44100.
var playback: AudioStreamGeneratorPlayback

@onready var smooth_noise: TextureRect = $HBoxContainer/SmoothNoise
@onready var noise_graph_1d: ColorRect = $HBoxContainer/NoiseGraph1D
@onready var audio_stream_player: AudioStreamPlayer = $AudioStreamPlayer

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	noise.noise_type = FastNoiseLite.TYPE_PERLIN
	mix_rate = audio_stream_player.stream.mix_rate
	audio_stream_player.play()
	playback = audio_stream_player.get_stream_playback() as AudioStreamGeneratorPlayback

func _process(delta: float) -> void:
	var frames := int(mix_rate * delta)# Amount of audio frames to push
	_generate_noise_audio(frames)

## Perlin noise (smooth changes)
## NOTE: This is less loud than random noise so you might need to increase your volume.
func _generate_noise_audio(frames: int):
	var delta := 1.0 / mix_rate# Time step per sample
	var coord_speed := frequency / noise.frequency# Speed in the noise domain to achieve target audio frequency
	for i in range(frames):
		var sample := noise.get_noise_1d(time * coord_speed)
		playback.push_frame(Vector2(sample, sample))
		time += delta
