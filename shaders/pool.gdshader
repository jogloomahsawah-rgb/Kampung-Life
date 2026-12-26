shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled;
// Kolam cahaya di bawah lampu jalan: murah, tanpa OmniLight.
uniform float night = 0.0;
void fragment() {
	float d = length(UV - 0.5) * 2.0;
	ALBEDO = vec3(1.0, 0.62, 0.26) * pow(max(0.0, 1.0 - d), 1.8) * night * 0.55;
}
