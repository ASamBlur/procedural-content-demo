# Procedural generation
Exploring a variety of procedural content generation topics in [Godot](https://godotengine.org/). (WIP)
> **Note:** This project is mostly intended as a learning resource, but if you find bugs or have suggestions feel free to submit an issue or pull request.

## Chapters

- **Randomness and Noise** (introduction)
	- Simple color scheme generator (example)
	- Using a `RandomNumberGenerator`
	- Randomness as white noise
	- Using `FastNoiseLite`
	- Noise usage examples:
		- Simple animated movement
		- Procedural shapes
		- Shader effects
		- Procedural textures
		- Terrain generation (with a tilemap)
- **Sampling and Object Scattering**
	- Uniform Sampling
	- Jitter Sampling
	- Best-Candidate Sampling (Mitchell's algorithm)
		- Step-by-step demo
		> +Alternative visualization with circles
	- Poisson Disc Sampling (Bridson's algorithm) 
		- Cells demo
		- Step-by-step demo
		> +Alternative version with a variable density (determined via a `Callable`)
	- Shader to create a Voronoi diagram from samples
