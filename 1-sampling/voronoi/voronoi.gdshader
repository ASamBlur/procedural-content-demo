shader_type canvas_item;

// Shader for creating a Voronoi diagram.

uniform int option: hint_enum("Gray Scale", "Color", "Texture");
uniform vec2 sites[2048];// Note that there's a limit to the array size.
uniform int site_count = 0;// You can use this to animate progression
uniform int site_mode: hint_enum("Hide", "Show", "Only Sites");
uniform vec4 site_color: source_color;
uniform float site_radius: hint_range(0.0, 0.01, 0.001);
uniform float intensity: hint_range(0.0, 1.0, 0.001) = 1.0;// How strong the effect is
// Animation settings (optional)
uniform bool animated_radius = false;
uniform float speed_multiplier: hint_range(0.01, 2.0, 0.01) = 1.0;
uniform float animation_max_radius: hint_range(0.01, 1.44, 0.01) = 1.44;// More sites → Max radius can be smaller

// Finds the nearest site
vec2 voronoi(vec2 uv) {
	float minimum_dist = 1.5;// Assuming all sites are inside the region
	vec2 nearest_site;
	
	for (int i = 0; i < site_count; i++) {
		vec2 site = sites[i];
		vec2 diff = site - uv;
		float dist = length(diff);
		//float dist = abs(diff.x) + abs(diff.y);// Manhattan distance
		
		if (dist < minimum_dist) {
			minimum_dist = dist;
			nearest_site = site;
		}
	}
	return nearest_site;
}

// Helper function to determine region color
vec3 get_color_from_option(vec2 site, sampler2D tex) {
	if (option == 0) {
		return vec3(site.x * 0.8);// Voronoi diagram (gray scale)
	}
	else if (option == 1) {
		return vec3(site, 0.5);// Voronoi diagram (red-green)
	}
	else {
		// Sample the texture at the site uv.
		// NOTE: does not account for transparent pixels.
		return texture(tex, site).rgb;
	}
}

void fragment() {
	vec2 nearest_site = voronoi(UV);
	vec3 color;
	
	if (site_count <= 0) {
		discard;// No sites
	}
	
	float nearest_distance = length(nearest_site - UV);
	if (site_mode == 1 && nearest_distance < site_radius) {
		color = site_color.rgb;// Show site markers
	}
	else if (site_mode == 2 && nearest_distance > site_radius) {
		discard;// Discard non-site pixels (only showing sites)
	}
	else if (animated_radius && site_mode != 2 && (nearest_distance > fract(TIME * speed_multiplier) * animation_max_radius)) {
		discard;// Discard non-site pixels (farther than the current animated radius)
	}
	else {
		color = get_color_from_option(nearest_site, TEXTURE);
	}
	
	COLOR = vec4(mix(COLOR.rgb, color, intensity), 1.0);
}
