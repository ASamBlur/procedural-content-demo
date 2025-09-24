shader_type canvas_item;

uniform bool disabled = false;
uniform vec2 scroll_speed1 = vec2(0.1);
uniform vec2 scroll_speed2 = vec2(0.2);
uniform float fire_base: hint_range(0.0, 1.0, 0.01) = 0.2;
uniform sampler2D color_gradient;
uniform sampler2D noise1: repeat_enable;// Important to have the noise texture repeat!
uniform sampler2D noise2: repeat_enable;// Important to have the noise texture repeat!
// When creating the noise textures enable the seamless property.
// Also, you should use different seeds for the noise textures.

void fragment() {
	if (disabled){
		discard;
	}
	vec4 texture_color1 = texture(noise1, UV + scroll_speed1 * TIME);
	vec4 texture_color2 = texture(noise2, UV + scroll_speed2 * TIME);
	float energy = texture_color1.r * texture_color2.r;
	energy -= 1.0 - (fire_base + UV.y);
	vec4 color = texture(color_gradient, vec2(energy));
	COLOR = color;
}
