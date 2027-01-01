shader_type spatial;
render_mode diffuse_burley;
// Tanah, rumput, aspal, konblok, dan sawah dalam satu permukaan; tepinya dibuat organik dengan noise.
uniform float city_x = 21.0;
uniform float city_side = 1.0;
uniform sampler2D map_a : filter_linear, repeat_disable;
uniform sampler2D map_b : filter_linear, repeat_disable;
uniform sampler2D noise_map : filter_linear_mipmap, repeat_enable;
uniform sampler2D tex_asphalt : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_paving : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_grass : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_soil : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D mirror : filter_linear, repeat_disable;
uniform float mirror_on = 0.0;
uniform float rain = 0.0;
uniform vec2 area = vec2(288.0, 192.0);
uniform vec3 sky_color : source_color = vec3(0.6, 0.75, 0.9);
varying vec3 wp;

vec3 lin(vec3 c) { return pow(c, vec3(2.1)); }
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = wp.xz;
	vec2 uv = p / area + 0.5;
	vec4 a = (texture(map_a, uv) - 0.5) * 6.0;
	vec4 b = (texture(map_b, uv) - 0.5) * 6.0;
	vec4 broad = texture(noise_map, p * 0.011);
	vec4 fine = texture(noise_map, p * 0.083);
	float wob = (fine.g - 0.5) * 1.1 + (fine.a - 0.5) * 0.5;

	vec4 t = texture(tex_grass, p * 0.31);
	vec3 col = mix(lin(vec3(0.33, 0.42, 0.17)), lin(vec3(0.52, 0.57, 0.27)), smoothstep(0.3, 0.7, broad.g)) * (0.45 + t.b * 1.1);
	vec4 s = texture(tex_soil, p * 0.29);
	vec3 soil = mix(lin(vec3(0.46, 0.35, 0.24)), lin(vec3(0.62, 0.50, 0.36)), fine.r) * (0.45 + s.b * 1.1);
	// Rumput menipis jadi tanah di dekat rumah, pohon, dan sebagian halaman.
	float bare = max(smoothstep(0.62, 0.74, fine.g * 0.5 + broad.b * 0.5), smoothstep(1.3, 0.2, b.r + wob));
	col = mix(col, soil, bare * 0.75);
	vec2 bump = mix(t.rg, s.rg, bare) - 0.5;
	float rough = 0.95;
	float wet = 0.0;

	float paddy = smoothstep(0.05, -0.12, b.g);
	col = mix(col, soil * 0.85, smoothstep(0.75, 0.35, b.g + wob * 0.2));
	col = mix(col, lin(vec3(0.30, 0.27, 0.19)), paddy);
	wet = max(wet, paddy * 0.75);

	float dirt = a.r + wob * 0.75;
	float k = smoothstep(0.25, -0.15, dirt);
	col = mix(col, soil * 1.08, k);
	bump = mix(bump, s.rg - 0.5, k);
	float rut = k * smoothstep(0.60, 0.70, fine.a * 0.5 + broad.a * 0.5);
	wet = max(wet, rut * mix(0.25, 1.0, rain));

	// Lantai kota: beton kusam dengan sambungan.
	float town = smoothstep(0.4, -0.4, b.b + wob * 1.5);
	vec4 g = texture(tex_asphalt, p * 0.17 + 0.3);
	vec3 slab = lin(vec3(0.60, 0.585, 0.55)) * (0.55 + g.b * 0.85) * mix(0.82, 1.08, broad.r);
	vec2 joint = abs(fract(p / 3.0) - 0.5);
	slab *= 1.0 - 0.35 * smoothstep(0.488, 0.497, max(joint.x, joint.y));
	col = mix(col, slab, town);
	bump = mix(bump, (g.rg - 0.5) * 0.5, town);

	k = smoothstep(0.06, -0.02, a.a + (fine.a - 0.5) * 0.25);
	vec4 v = texture(tex_paving, p * 0.36);
	vec3 brick = mix(lin(vec3(0.62, 0.55, 0.50)), lin(vec3(0.66, 0.42, 0.34)), smoothstep(0.45, 0.6, broad.b)) * (0.42 + v.b * 1.05);
	col = mix(col, brick, k);
	bump = mix(bump, v.rg - 0.5, k);
	rough = mix(rough, 0.8, k);
	wet = mix(wet, 0.0, k);

	// Aspal: butiran, tambalan, retak, tepi berpasir, dan genangan.
	float edge = (p.x - city_x) * city_side > 0.0 ? 0.0 : (fine.a - 0.5) * 0.7;
	k = smoothstep(0.05, -0.03, a.g + edge);
	col = mix(col, soil * 0.9, smoothstep(0.7, 0.1, a.g + edge) * (1.0 - k) * (1.0 - town));
	vec4 r = texture(tex_asphalt, p * 0.21);
	vec4 r2 = texture(tex_asphalt, p.yx * 0.063 + 0.37);
	vec3 tar = lin(vec3(0.44, 0.445, 0.46)) * (0.30 + r.b * 1.0 + (r2.b - 0.5) * 0.7);
	tar *= mix(1.0, 0.86, smoothstep(0.35, 0.65, broad.r));
	tar = mix(tar, soil * 0.6, smoothstep(-0.7, 0.0, a.g) * 0.35 * fine.g);
	col = mix(col, tar, k);
	bump = mix(bump, (r.rg - 0.5) * 0.8, k);
	rough = mix(rough, 0.78, k);
	float low = broad.a * 0.55 + fine.r * 0.35 + r2.b * 0.10; // cekungan
	float pool = k * smoothstep(mix(0.615, 0.47, rain), mix(0.655, 0.55, rain), low);
	float damp = k * smoothstep(mix(0.555, 0.30, rain), mix(0.61, 0.45, rain), low);
	wet = max(wet, pool);

	// Bayangan kontak lembut di sekitar bangunan & pohon, lalu dasar sungai.
	col *= mix(0.5, 1.0, smoothstep(-0.2, 1.1, b.r));
	float bank = smoothstep(1.0, 0.0, a.b + wob * 0.6);
	col = mix(col, soil * 0.62, bank * step(a.g, 9.0));
	wet *= 1.0 - bank;
	col = mix(col, col * vec3(0.35, 0.45, 0.42), smoothstep(-0.4, -1.4, wp.y));

	damp = max(damp, rain * 0.55);
	col *= mix(1.0, 0.55, max(damp, wet));
	rough = mix(rough, 0.45, damp);
	vec3 n = normalize(vec3(bump.x, 0.55, -bump.y));
	n = normalize(mix(n, vec3(0.0, 1.0, 0.0), wet));
	float ring = rain * wet * sin(length(fract(p * 1.3 + fine.rg) - 0.5) * 40.0 - TIME * 14.0) * 0.05;
	n = normalize(n + vec3(ring, 0.0, ring));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	vec3 view = normalize(CAMERA_POSITION_WORLD - wp);
	float fresnel = 0.10 + 0.90 * pow(1.0 - max(view.y, 0.0), 3.5);
	vec3 reflected = mix(sky_color * 0.55, sky_color, clamp(view.y * 2.5, 0.0, 1.0));
	if (mirror_on > 0.5) reflected = texture(mirror, vec2(SCREEN_UV.x, 1.0 - SCREEN_UV.y) + (r.rg - 0.5) * 0.010 + ring * 0.1).rgb;
	float shine = clamp(wet + damp * 0.16, 0.0, 1.0) * fresnel;
	ALBEDO = col * (1.0 - shine);
	EMISSION = reflected * shine * 0.85;
	ROUGHNESS = mix(rough, 0.08, wet);
	SPECULAR = mix(0.35, 0.6, max(wet, damp));
}
