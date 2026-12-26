shader_type spatial;
render_mode diffuse_burley;
// Satu shader untuk semua benda; "kind" memilih pola permukaan.
// 0 polos, 1 genteng, 2 tembok, 3 kayu, 4 daun, 5 orang/hewan, 6 lampu, 7 jendela
uniform int kind = 0;
uniform sampler2D noise_map : filter_linear_mipmap, repeat_enable;
uniform float night = 0.0;
varying vec3 lp;
varying vec3 ln;

void vertex() {
	lp = VERTEX;
	ln = NORMAL;
	if (kind == 4) {
		float lift = clamp(VERTEX.y - 0.1, 0.0, 4.0);
		float t = TIME * 1.5 + VERTEX.x * 0.55 + VERTEX.z * 0.4;
		VERTEX.x += (sin(t) + 0.4 * sin(t * 2.7)) * 0.028 * lift;
		VERTEX.z += cos(t * 0.8) * 0.018 * lift;
	}
}
void fragment() {
	vec3 col = pow(COLOR.rgb, vec3(1.75));
	vec3 n = normalize(ln);
	float up = n.y * 0.5 + 0.5;
	// Ambil bidang proyeksi yang paling menghadap permukaan.
	vec2 uv = abs(n.x) > abs(n.z) ? lp.zy : lp.xy;
	if (abs(n.y) > 0.75) uv = lp.xz;
	float grain = texture(noise_map, uv * 0.35).g;
	float rough = 0.9;
	if (kind == 1) {
		if (abs(n.y) > 0.3) {
			float along = abs(n.z) > abs(n.x) ? lp.x : lp.z;
			float v = lp.y * 3.6 / max(0.35, length(n.xz)) ;
			float row = floor(v);
			float f = fract(v);
			float u = along * 2.3 + mod(row, 2.0) * 0.5;
			float hump = abs(fract(u) - 0.5) * 2.0;
			col *= mix(1.12, 0.66, smoothstep(0.62, 1.0, hump));
			col *= mix(0.6, 1.0, smoothstep(0.0, 0.2, f)) * (1.0 + (1.0 - f) * 0.1);
			col *= 0.86 + 0.28 * fract(sin(dot(vec2(floor(u), row), vec2(12.9, 78.2))) * 437.5);
			rough = 0.75;
		} else {
			col *= 0.9;
		}
	} else if (kind == 2) {
		col *= 0.9 + grain * 0.2;
		col *= mix(1.0, 0.86, smoothstep(0.55, 0.75, texture(noise_map, uv * 0.12).r));
	} else if (kind == 3) {
		float plank = fract(uv.x * 3.0);
		col *= 0.8 + 0.4 * texture(noise_map, uv * vec2(0.9, 0.1)).g;
		col *= mix(0.72, 1.0, smoothstep(0.0, 0.08, min(plank, 1.0 - plank)));
	} else if (kind == 4) {
		col *= mix(0.52, 1.2, smoothstep(0.1, 0.95, up));
		float leaf = mix(texture(noise_map, uv * 0.4).g, texture(noise_map, lp.xz * 0.5 + 0.3).g, 0.4);
		col *= 0.62 + 0.76 * smoothstep(0.3, 0.72, leaf);
		col = mix(col, col * vec3(1.25, 1.12, 0.7), smoothstep(0.55, 0.8, leaf) * up);
	} else if (kind == 5) {
		float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
		col *= mix(0.78, 1.06, up);
		col += col * rim * 0.45;
	} else if (kind == 0) {
		col *= 0.93 + grain * 0.14;
	}
	if (kind < 4) col *= mix(0.68, 1.0, smoothstep(0.0, 0.75, lp.y));
	if (kind == 6) EMISSION = vec3(1.0, 0.74, 0.36) * night * 2.6;
	if (kind == 7) {
		rough = 0.12;
		col += 0.16 * smoothstep(0.42, 0.5, fract((uv.x + uv.y) * 0.9)) * smoothstep(0.75, 0.6, fract((uv.x + uv.y) * 0.9));
		EMISSION = vec3(1.0, 0.63, 0.24) * night * 1.15;
	}
	ALBEDO = col;
	ROUGHNESS = rough;
	SPECULAR = kind == 7 ? 0.6 : 0.2;
}
