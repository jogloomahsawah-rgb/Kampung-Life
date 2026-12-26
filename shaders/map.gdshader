shader_type canvas_item;
// Peta digambar dari data jarak permukaan tanah yang sama dengan dunia 3D.
uniform sampler2D map_a : filter_linear, repeat_disable;
uniform sampler2D map_b : filter_linear, repeat_disable;
uniform vec2 center = vec2(0.0);
uniform vec2 span = vec2(80.0);
uniform vec2 forward = vec2(0.0, -1.0);
uniform float round_mask = 0.0;
void fragment() {
	vec2 q = UV - 0.5;
	vec2 p = center + vec2(-forward.y, forward.x) * q.x * span.x - forward * q.y * span.y;
	vec2 uv = p / vec2(288.0, 192.0) + 0.5;
	vec4 a = (texture(map_a, uv) - 0.5) * 6.0;
	vec4 b = (texture(map_b, uv) - 0.5) * 6.0;
	float w = max(fwidth(p.x) + fwidth(p.y), 0.05) * 0.7;
	vec3 col = mix(vec3(0.150, 0.205, 0.195), vec3(0.165, 0.195, 0.240), smoothstep(1.0, -1.0, b.b));
	col = mix(vec3(0.225, 0.290, 0.205), col, smoothstep(-w, w, b.g));
	col = mix(vec3(0.275, 0.320, 0.385), col, smoothstep(-w, w, b.r));
	col = mix(vec3(0.330, 0.375, 0.430), col, smoothstep(-w, w, a.a));
	col = mix(vec3(0.185, 0.400, 0.560), col, smoothstep(-w, w, a.b));
	col = mix(vec3(0.520, 0.490, 0.420), col, smoothstep(-w, w, a.r));
	col = mix(vec3(0.690, 0.735, 0.790), col, smoothstep(-w, w, a.g));
	col = mix(vec3(0.10, 0.13, 0.16), col, step(max(abs(uv.x - 0.5), abs(uv.y - 0.5)), 0.5));
	float d = length(q) * 2.0;
	float edge = fwidth(d);
	float ring = smoothstep(0.945 - edge, 0.945, d);
	vec3 rim = mix(col, vec3(0.93, 0.94, 0.96), ring * round_mask);
	COLOR = vec4(rim, mix(1.0, 0.94 * (1.0 - smoothstep(1.0 - edge * 1.5, 1.0, d)), round_mask));
}
