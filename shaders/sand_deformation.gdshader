shader_type spatial;
// Dynamic Desert Sand & Tire Rut Deformation Shader for Godot 4 Mobile

uniform vec4 sand_base : source_color = vec4(0.78, 0.62, 0.39, 1.0);
uniform vec4 sand_shadow : source_color = vec4(0.55, 0.41, 0.24, 1.0);
uniform float rut_depth = 0.22;

void vertex() {
	float ripple = sin(VERTEX.x * 2.2) * 0.04;
	VERTEX.y += ripple;
}

void fragment() {
	float grain = fract(sin(dot(UV * 120.0, vec2(12.9898, 78.233))) * 43758.5453);
	ALBEDO = mix(sand_base.rgb, sand_shadow.rgb, grain * 0.16);
	ROUGHNESS = 0.92;
	METALLIC = 0.0;
}
