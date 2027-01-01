shader_type spatial;
render_mode diffuse_burley;
// Satu shader untuk semua benda padat. UV2.x = lapis tekstur (-1 polos), UV2.y = sifat bahan (KLMeshKit.FX).
uniform sampler2DArray layers : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D atlas : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D city_signs : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform bool city_on = false;
uniform float night = 0.0;
uniform float wet = 0.0;
uniform vec3 sky_color : source_color = vec3(0.55, 0.72, 0.9);
varying flat vec2 skin;
varying vec3 wp;
varying vec3 wn;

void vertex() {
	skin = UV2;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
}
float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
	vec3 col = pow(COLOR.rgb, vec3(2.0));
	int fx = int(skin.y + 0.5);
	float rough = 0.85;
	float spec = 0.3;
	vec3 glow = vec3(0.0);
	vec3 view = normalize(CAMERA_POSITION_WORLD - wp);
	if (skin.x > -0.5) {
		// Ubin berbeda untuk tiap lapis: genteng dan konblok lebih rapat.
		float scale = skin.x > 6.5 ? 0.42 : (skin.x > 1.5 && skin.x < 2.5 ? 0.36 : (skin.x > 5.5 ? 0.9 : 0.4));
		vec4 t = texture(layers, vec3(UV * scale, skin.x));
		col *= t.b * 1.45;
		rough = t.a;
		vec2 n = (t.rg - 0.5) * 2.0;
		// Rangka singgung dari turunan layar: tidak perlu menyimpan tangent di mesh.
		vec3 dx = dFdx(VERTEX), dy = dFdy(VERTEX);
		vec2 ux = dFdx(UV), uy = dFdy(UV);
		float det = ux.x * uy.y - ux.y * uy.x;
		if (abs(det) > 1e-12) {
			vec3 tang = normalize((dx * uy.y - dy * ux.y) * sign(det));
			vec3 bita = normalize((dy * ux.x - dx * uy.x) * sign(det));
			NORMAL = normalize(NORMAL + tang * n.x * 0.9 - bita * n.y * 0.9);
		}
		// Kusam dekat tanah dan di bawah tritisan.
		if (skin.x < 1.5) col *= mix(vec3(0.74, 0.70, 0.64), vec3(1.0), smoothstep(0.0, 0.7, wp.y + (t.b - 0.7) * 1.5));
	}
	vec3 r = reflect(-view, normalize(wn));
	vec3 mirror = mix(vec3(0.10, 0.10, 0.11), sky_color, smoothstep(-0.05, 0.35, r.y + sin(wp.x * 0.7 + wp.z * 0.9) * 0.06));
	float fresnel = pow(1.0 - clamp(dot(view, normalize(wn)), 0.0, 1.0), 4.0);
	if (fx == 1) { glow = col * mix(0.15, 2.6, night); rough = 0.4; }
	else if (fx == 2) {
		float lit = step(0.42, hash(floor(wp.xz * 0.21) + floor(wp.y * 0.34)));
		col = mix(col * 0.35, mirror, 0.30 + fresnel * 0.5);
		glow = vec3(1.0, 0.72, 0.38) * lit * night * 0.85;
		rough = 0.12;
	}
	else if (fx == 3) { col = mix(col, mirror, 0.07 + fresnel * 0.55); rough = 0.28; spec = 0.6; }
	else if (fx == 4) { col = mix(col, mirror, 0.28 + fresnel * 0.6); rough = 0.12; spec = 0.7; }
	else if (fx == 5) { glow = col * mix(0.1, 1.8, night); rough = 0.25; }
	else if (fx == 6) { glow = col * mix(0.1, 2.4, night); rough = 0.2; }
	else if (fx == 7 || fx == 8) {
		vec2 px = UV * 2048.0;
		vec2 to = vec2(-1.0);
		if (city_on) { // tujuh papan punya nama kota, jadi diambil dari gambar kota yang ditempati
			if (px.y < 128.0 && px.x >= 512.0 && px.x < 1536.0) to = px - vec2(512.0, 0.0);
			else if (px.y >= 128.0 && px.y < 256.0 && px.x >= 1024.0) to = px - vec2(1024.0, 0.0);
			else if (px.y >= 256.0 && px.y < 384.0 && px.x >= 512.0 && px.x < 1024.0) to = px + vec2(-512.0, 256.0);
			else if (px.x < 512.0 && px.y >= 1536.0 && px.y < 1792.0) to = px - vec2(0.0, 1280.0);
			else if (px.x >= 512.0 && px.x < 1024.0 && px.y >= 1792.0) to = px - vec2(0.0, 1536.0);
		}
		vec2 gx = dFdx(px) / 2048.0, gy = dFdy(px) / 2048.0;
		if (to.x >= 0.0) col = textureGrad(city_signs, to / vec2(1024.0, 640.0), gx * vec2(2.0, 3.2), gy * vec2(2.0, 3.2)).rgb * COLOR.rgb;
		else col = textureGrad(atlas, UV, gx, gy).rgb * COLOR.rgb;
		glow = col * night * (fx == 8 ? 1.5 : 0.35);
		rough = 0.5;
		if (UV.y > 0.5 && UV.y < 0.75) { // etalase: kaca memantulkan langit, lampu toko menyala malam hari
			col = mix(col * 0.75, mirror, 0.10 + fresnel * 0.55);
			glow *= 1.0;
			rough = 0.15;
		}
	}
	float damp = wet * smoothstep(0.4, 0.9, wn.y);
	ALBEDO = col * mix(1.0, 0.62, damp);
	ROUGHNESS = mix(rough, 0.25, damp);
	SPECULAR = spec;
	EMISSION = glow;
}
