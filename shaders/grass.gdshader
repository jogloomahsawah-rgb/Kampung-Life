shader_type spatial;
render_mode cull_disabled, diffuse_burley;
varying float tip;
void vertex() {
	tip = VERTEX.y / 0.34;
	vec3 at = MODEL_MATRIX[3].xyz;
	float t = TIME * 1.8 + at.x * 0.5 + at.z * 0.35;
	VERTEX.x += (sin(t) + 0.5 * sin(t * 2.3)) * 0.05 * tip * tip;
	NORMAL = vec3(0.0, 1.0, 0.0);
}
void fragment() {
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	ALBEDO = pow(COLOR.rgb, vec3(1.9)) * mix(0.62, 1.25, tip);
	ROUGHNESS = 0.95;
	SPECULAR = 0.05;
}
