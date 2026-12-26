shader_type spatial;
render_mode diffuse_burley;
// Orang: COLOR = warna bagian, UV2.x = 1 memakai tekstur kulit, UV2.y = mengilap (mata).
uniform sampler2D skin_map : source_color, filter_linear_mipmap;
varying flat vec2 kind;
void vertex() { kind = UV2; }
void fragment() {
	vec3 col = pow(COLOR.rgb, vec3(2.1));
	if (kind.x > 0.5) {
		col = mix(vec3(dot(col, vec3(0.3, 0.6, 0.1))), col, 0.80);
		col *= texture(skin_map, UV).rgb * 1.24;
		// Rona hangat di tepi, meniru cahaya yang tembus kulit.
		col += vec3(0.05, 0.012, 0.004) * pow(1.0 - max(dot(normalize(NORMAL), normalize(VIEW)), 0.0), 2.5);
	}
	ALBEDO = col;
	ROUGHNESS = kind.y > 0.5 ? 0.15 : (kind.x > 0.5 ? 0.62 : 0.9);
	SPECULAR = kind.y > 0.5 ? 0.7 : 0.3;
}
