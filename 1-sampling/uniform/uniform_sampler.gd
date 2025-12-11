class_name UniformSampler
extends Sampler

## Uniform sampler(random points)

static func sample(amount := 100) -> Array:
	var samples := []
	while samples.size() < amount:
		samples.append(Vector2(randf() * width, randf() * height))
	return samples
