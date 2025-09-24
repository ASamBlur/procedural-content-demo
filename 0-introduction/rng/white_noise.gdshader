shader_type canvas_item;
// White noise

uniform int seed = 0;

// Pseudo random numbers with uv coordinates input.
// Adapted from: https://godotshaders.com/snippet/random-value/
float random (vec2 uv) {
    return fract(sin(float(seed) + dot(uv.xy,
        vec2(12.9898,78.233))) * 43758.5453123);
}

void fragment() {
	// Scale the coordinate system by 100 and assign value based on integer part
	// (Results in a 100X100 grid)
	COLOR.rgb = vec3(random(floor(UV * 100.0)));
}

