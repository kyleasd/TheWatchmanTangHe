shader_type canvas_item;
render_mode unshaded;

/** 简洁动态底：大块慢漂色雾，轻虚化；色差够读，又不抢棋盘。 */

uniform float soft_scale = 1.15;
uniform float drift_speed = 0.18;
uniform float blur_spread = 0.004;
uniform float contrast = 0.85;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 19.19);
	return fract(p.x * p.y);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.55;
	for (int i = 0; i < 3; i++) {
		v += a * value_noise(p);
		p *= 2.05;
		a *= 0.48;
	}
	return v;
}

vec3 soft_field(vec2 uv, float t) {
	vec2 a = vec2(t * drift_speed, -t * drift_speed * 0.5);
	vec2 b = vec2(-t * drift_speed * 0.75, t * drift_speed * 0.35);

	float n1 = fbm(uv * soft_scale + a);
	float n2 = fbm(uv * soft_scale * 1.2 + b + 4.0);

	vec3 paper = vec3(0.94, 0.91, 0.86);
	vec3 mist = vec3(0.62, 0.72, 0.76);
	vec3 shade = vec3(0.78, 0.68, 0.58);

	float w_mist = smoothstep(0.28, 0.62, n1) * contrast;
	float w_shade = smoothstep(0.32, 0.68, n2) * contrast * 0.9;

	vec3 col = paper;
	col = mix(col, mist, w_mist);
	col = mix(col, shade, w_shade);
	return col;
}

void fragment() {
	vec2 uv = UV;
	float t = TIME;
	vec2 o = vec2(blur_spread, blur_spread * 0.85);

	vec3 col = soft_field(uv, t) * 0.5;
	col += soft_field(uv + vec2(o.x, 0.0), t) * 0.125;
	col += soft_field(uv - vec2(o.x, 0.0), t) * 0.125;
	col += soft_field(uv + vec2(0.0, o.y), t) * 0.125;
	col += soft_field(uv - vec2(0.0, o.y), t) * 0.125;

	COLOR = vec4(col, 1.0);
}
