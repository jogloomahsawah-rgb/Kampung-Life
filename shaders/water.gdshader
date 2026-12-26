shader_type spatial;
render_mode specular_schlick_ggx;
// Air sungai dan embung.
uniform sampler2D noise_map : filter_linear_mipmap, repeat_enable;
uniform sampler2D map_a : filter_linear, repeat_disable;
uniform vec3 sky_color : source_color = vec3(0.6, 0.75, 0.9);
uniform vec2 area = vec2(288.0, 192.0);
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = wp.xz;
	float a = texture(noise_map, p * vec2(0.055, 0.035) + vec2(TIME * 0.004, -TIME * 0.022)).g;
	float b = texture(noise_map, p * vec2(0.09, 0.07) - vec2(TIME * 0.011, TIME * 0.016)).g;
	float a2 = texture(noise_map, (p + vec2(0.35, 0.0)) * vec2(0.055, 0.035) + vec2(TIME * 0.004, -TIME * 0.022)).g;
	float b2 = texture(noise_map, (p + vec2(0.0, 0.35)) * vec2(0.09, 0.07) - vec2(TIME * 0.011, TIME * 0.016)).g;
	vec3 n = normalize(vec3((a - a2) * 1.6, 1.0, (b - b2) * 1.6));
	float depth = -(texture(map_a, p / area + 0.5).b - 0.5) * 6.0;
	vec3 view = normalize(CAMERA_POSITION_WORLD - wp);
	float fresnel = 0.06 + 0.94 * pow(1.0 - max(dot(view, n), 0.0), 4.0);
	vec3 col = mix(vec3(0.17, 0.15, 0.08), vec3(0.055, 0.095, 0.06), smoothstep(0.0, 2.2, depth));
	float foam = smoothstep(0.75, 0.45, depth + (a - 0.5) * 1.2) * smoothstep(0.5, 0.62, b);
	col = mix(col, vec3(0.55, 0.56, 0.5), foam * 0.4);
	ALBEDO = col * (1.0 - fresnel);
	EMISSION = sky_color * fresnel * 0.75;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	ROUGHNESS = 0.12;
	SPECULAR = 0.5;
}
