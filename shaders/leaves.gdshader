shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;
// Kartu daun: potong alfa, bergoyang ditiup angin, sedikit tembus cahaya.
uniform sampler2D cards : source_color, filter_linear_mipmap, repeat_disable;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float t = TIME * 1.3 + w.x * 0.35 + w.z * 0.28;
	float k = UV2.x * 0.05;
	VERTEX.x += (sin(t) + 0.5 * sin(t * 2.3 + w.y)) * k;
	VERTEX.z += cos(t * 0.8 + w.y * 0.7) * k * 0.7;
}
void fragment() {
	vec4 t = texture(cards, UV);
	if (t.a < 0.42) discard;
	ALBEDO = t.rgb * COLOR.rgb * 1.25;
	NORMAL = normalize(FRONT_FACING ? NORMAL : -NORMAL);
	NORMAL = normalize(NORMAL);
	ROUGHNESS = 0.8;
	SPECULAR = 0.15;
	BACKLIGHT = vec3(0.10, 0.13, 0.03);
}
