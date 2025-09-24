shader_type canvas_item;

uniform bool disabled = false;
//uniform float progress: hint_range(0.0, 1.0, 0.01);
uniform vec3 edge_color: source_color;
uniform float edge_thickness = 0.15;
uniform sampler2D noise;

void fragment() {
	if (disabled){
		discard;
	}
	float noise_val = texture(noise, UV).r;
	// Tip: expose the progress as a uniform to animate from code
	float progress = (sin(TIME * 2.0) + 1.0) / 2.0;
	COLOR.a *= step(progress, noise_val);// Becomes transparent if noise_val < progress
	// Optionally, add a color to the edges for a burn effect
	float edge = smoothstep(max(0.0, noise_val - edge_thickness), noise_val, progress);// Goes from 0 to 1 near the edges
	COLOR.rgb = mix(COLOR.rgb, edge_color, edge);
}
