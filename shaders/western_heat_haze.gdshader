shader_type spatial;
render_mode unshaded, cull_disabled;

// Western Heat Haze & Dust Shader
// Optimized for Godot 4.3 Spatial Rendering

uniform sampler2D screen_texture : hint_screen_texture, filter_linear_mipmap;
uniform sampler2D noise_tex : hint_default_white;
uniform float haze_intensity : hint_range(0.0, 0.05) = 0.01;
uniform float speed : hint_range(0.0, 2.0) = 0.5;
uniform vec3 dust_color : source_color = vec3(0.76, 0.61, 0.42);
uniform float dust_density : hint_range(0.0, 1.0) = 0.2;

void vertex() {
	// Ensure the quad covers the view or follows the camera plane
	POSITION = vec4(VERTEX, 1.0);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	
	// Create moving distortion based on noise
	vec2 noise_scroll = vec2(TIME * speed * 0.1, TIME * speed * 0.05);
	vec4 noise_val = texture(noise_tex, uv * 2.0 + noise_scroll);
	vec4 noise_val2 = texture(noise_tex, uv * 1.5 - noise_scroll * 1.2);
	
	// Combine noise for organic shimmering effect
	vec2 distortion = (noise_val.rg + noise_val2.rg - 1.0) * haze_intensity;
	
	// Apply distortion to screen UV
	vec3 screen_color = texture(screen_texture, uv + distortion).rgb;
	
	// Calculate dust overlay factor based on vertical position (higher dust near ground)
	float ground_factor = clamp(1.0 - uv.y * 1.5, 0.0, 1.0);
	float final_dust = dust_density * ground_factor * noise_val.b;
	
	// Mix screen with dust color for that RDR2 desert atmosphere
	vec3 final_color = mix(screen_color, dust_color, final_dust);
	
	// Subtle heat color tint
	final_color.r *= 1.02;
	final_color.g *= 0.98;
	
	ALBEDO = final_color;
	ALPHA = 1.0;
}
