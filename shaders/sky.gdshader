shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Kubah langit yang mengikuti kamera: gradasi, awan, matahari, bintang, gunung di barat, gedung kota di timur.
uniform sampler2D noise_map : filter_linear_mipmap, repeat_enable;
uniform vec3 top : source_color = vec3(0.2, 0.42, 0.75);
uniform vec3 horizon : source_color = vec3(0.75, 0.85, 0.93);
uniform vec3 sun_color : source_color = vec3(1.0, 0.93, 0.8);
uniform vec3 sun_dir = vec3(0.4, 0.7, 0.5);
uniform float night = 0.0;
uniform float cloudy = 0.0;
// Kaki langit tiap kota: sisi kota (1 timur, -1 barat), tinggi gunung, tinggi gedung, laut di utara.
uniform float side = 1.0;
uniform float peaks = 1.0;
uniform float towers = 1.0;
uniform float sea = 0.0;
varying vec3 dir;
float hash(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5453); }
void vertex() { dir = VERTEX; }
void fragment() {
	vec3 d = normalize(dir);
	float h = max(d.y, 0.0);
	vec3 col = mix(horizon, top, pow(smoothstep(0.0, 0.75, h), 0.65));
	float toward = max(dot(d, normalize(sun_dir)), 0.0);
	col += sun_color * (pow(toward, 900.0) * 3.0 + pow(toward, 14.0) * 0.16) * (1.0 - cloudy * 0.8) * (1.0 - night * 0.6);
	vec2 q = d.xz / (h + 0.13);
	float n1 = texture(noise_map, q * 0.055 + vec2(TIME * 0.0008, 0.0)).r;
	float n2 = texture(noise_map, q * 0.16 + vec2(TIME * 0.0013, 0.1)).g;
	float n3 = texture(noise_map, q * 0.5).g;
	float density = n1 * 0.62 + n2 * 0.28 + n3 * 0.10;
	float cloud = smoothstep(mix(0.50, 0.30, cloudy), mix(0.72, 0.52, cloudy), density) * smoothstep(0.01, 0.14, d.y);
	vec3 lit = mix(vec3(1.0), sun_color, 0.35) * mix(1.0, 0.62, cloudy);
	vec3 shade = mix(horizon * 0.78, lit, smoothstep(0.78, 0.50, density) * 0.75 + 0.2);
	col = mix(col, shade * mix(1.0, 0.10, night), cloud * mix(0.92, 0.5, night));
	float star = step(0.9972, hash(floor(d.xz / (d.y + 0.35) * 170.0))) * smoothstep(0.08, 0.4, d.y) * (1.0 - cloud) * night;
	col += star * 0.8;
	float angle = atan(d.x, -d.z); // 0 utara, + timur
	float ridge = texture(noise_map, vec2(angle * 0.21, 0.13)).g * 0.10 + texture(noise_map, vec2(angle * 0.9, 0.5)).g * 0.025;
	float turn = angle * side;
	float cone = 0.235 * peaks - abs(turn + 1.15) * 0.42; // gunung
	cone = max(cone, 0.15 * peaks - abs(turn + 1.75) * 0.40);
	float hill = max(ridge - 0.02, cone + (texture(noise_map, vec2(angle * 2.5, 0.8)).g - 0.5) * 0.02);
	float coast = sea * smoothstep(1.25, 0.95, abs(angle));
	hill = mix(hill, 0.012, coast);
	vec3 far = mix(horizon, mix(vec3(0.20, 0.31, 0.38), vec3(0.10, 0.34, 0.48), coast) * mix(1.0, 0.06, night), 0.62 + coast * 0.3);
	col = mix(col, mix(horizon, far, smoothstep(-0.02, 0.12, d.y)), smoothstep(0.004, -0.004, d.y - hill));
	// Siluet gedung di arah timur.
	float block = floor(angle * 42.0);
	float tall = (0.03 + hash(vec2(block, 3.0)) * 0.10 + step(0.86, hash(vec2(block, 9.0))) * 0.07) * towers * smoothstep(0.35, 0.9, turn) * smoothstep(3.1, 2.4, turn);
	float inside = smoothstep(0.002, -0.002, d.y - tall);
	vec3 tower = mix(horizon, vec3(0.32, 0.38, 0.44) * mix(1.0, 0.08, night), 0.40);
	vec2 cell = vec2(floor(angle * 336.0), floor(d.y * 230.0));
	tower += vec3(1.0, 0.75, 0.42) * step(0.68, hash(cell)) * night * 0.55;
	col = mix(col, tower, inside);
	ALBEDO = col;
}
