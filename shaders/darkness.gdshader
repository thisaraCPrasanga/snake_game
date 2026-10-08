shader_type canvas_item;
// Radial vision mask used by the DARKNESS shift. One texture-free fullscreen pass.

uniform vec2 area_size = vec2(640.0, 832.0);
uniform vec2 center = vec2(320.0, 416.0);
uniform float radius = 180.0;
uniform float softness = 90.0;
uniform float strength = 0.0;

void fragment() {
	float d = distance(UV * area_size, center);
	float mask = smoothstep(radius, radius + softness, d);
	COLOR = vec4(0.0, 0.0, 0.025, mask * strength * 0.97);
}
