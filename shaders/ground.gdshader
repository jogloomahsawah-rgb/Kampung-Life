shader_type spatial;
render_mode diffuse_burley;
// Rumput, jalan, dan air dalam satu permukaan; tepinya dibuat organik dengan noise.
uniform sampler2D ground_map : filter_linear, repeat_disable;
uniform sampler2D noise_map : filter_linear_mipmap, repeat_enable;
uniform float rain = 0.0;
varying vec3 wp;

vec3 lin(vec3 c) { return pow(c, vec3(1.9)); }
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = wp.xz;
	vec4 m = (texture(ground_map, p / vec2(136.0, 48.0) + 0.5) - 0.5) * 4.0;
	float broad = texture(noise_map, p * 0.018).r;
	float fine = texture(noise_map, p * 0.11).g;
	float grain = texture(noise_map, p * 0.45).g;
	float wob = (fine - 0.5) * 0.42 + (grain - 0.5) * 0.16;

	vec3 grass = mix(lin(vec3(0.36, 0.56, 0.24)), lin(vec3(0.58, 0.74, 0.34)), smoothstep(0.25, 0.75, broad));
	grass = mix(grass, lin(vec3(0.66, 0.74, 0.36)), smoothstep(0.58, 0.78, fine) * 0.35);
	grass *= 0.88 + grain * 0.26;
	vec3 col = grass;
	float rough = 0.95;

	float dirt = m.r + wob;
	vec3 soil = mix(lin(vec3(0.70, 0.55, 0.37)), lin(vec3(0.84, 0.71, 0.51)), fine);
	soil *= 0.86 + grain * 0.28;
	soil = mix(soil, soil * 0.72, smoothstep(0.62, 0.7, texture(noise_map, p * 0.9).g) * 0.6);
	col = mix(col, mix(grass * 0.72, soil, 0.45), smoothstep(0.22, 0.04, dirt));
	col = mix(col, soil, smoothstep(0.04, -0.1, dirt));

	float tar = m.g + wob * 0.18;
	vec3 stone = lin(vec3(0.71, 0.68, 0.61)) * (0.85 + grain * 0.3);
	col = mix(col, stone, smoothstep(0.2, 0.15, tar));
	vec3 asphalt = lin(vec3(0.37, 0.38, 0.40)) * (0.82 + grain * 0.36);
	asphalt = mix(asphalt, asphalt * 1.22, smoothstep(0.35, 0.7, broad) * 0.5);
	col = mix(col, asphalt, smoothstep(0.05, 0.0, tar));

	// Bayangan kontak lembut di sekitar bangunan & pohon.
	col *= mix(0.6, 1.0, smoothstep(-0.3, 0.85, m.a));

	float water = m.b + wob * 0.55;
	vec3 sand = lin(vec3(0.83, 0.74, 0.52)) * (0.86 + grain * 0.25);
	col = mix(col, sand, smoothstep(0.5, 0.3, water));
	col = mix(col, sand * 0.66, smoothstep(0.14, 0.0, water));
	float wet = smoothstep(0.03, -0.03, water);
	if (wet > 0.0) {
		float a = texture(noise_map, p * vec2(0.09, 0.14) + vec2(TIME * 0.018, TIME * 0.006)).g;
		float b = texture(noise_map, p * vec2(0.13, 0.1) - vec2(TIME * 0.012, -TIME * 0.01)).g;
		float ripple = a + b;
		vec3 deep = lin(vec3(0.13, 0.42, 0.52));
		vec3 shallow = lin(vec3(0.36, 0.70, 0.68));
		vec3 w = mix(shallow, deep, smoothstep(0.0, -0.75, water + (ripple - 1.0) * 0.4));
		w += vec3(0.55, 0.68, 0.7) * smoothstep(0.035, 0.0, abs(ripple - 1.08)) * 0.32;
		float foam = smoothstep(0.075, 0.0, abs(water + 0.12 + sin(TIME * 1.3 + p.x * 0.8) * 0.05 + (a - 0.5) * 0.16));
		w = mix(w, vec3(0.86, 0.94, 0.92), foam * 0.6);
		col = mix(col, w, wet);
		rough = mix(rough, 0.12, wet);
	}
	// Bayangan awan bergerak pelan.
	float cloud = texture(noise_map, p * 0.0065 + vec2(TIME * 0.0022, TIME * 0.0011)).r;
	col *= mix(0.80, 1.0, smoothstep(0.40, 0.56, cloud));
	float puddle = rain * smoothstep(0.55, 0.62, fine) * (1.0 - wet);
	ALBEDO = col * mix(1.0, 0.78, rain * (1.0 - wet)) ;
	ROUGHNESS = mix(rough, 0.2, puddle);
	SPECULAR = 0.35;
}
