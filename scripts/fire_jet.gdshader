shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
// AAG KA LAMBA SHOLA: neeche patla aur safed garam, upar chaura, phat'ta hua aur laal
uniform float t = 0.0;
uniform float power = 1.0;          // lambai 0..1
uniform float aspect = 3.0;         // lambai / chaurai
uniform float seed = 0.0;
uniform float neck = 0.13;          // muh kitna chaura
uniform float gain = 1.0;
uniform sampler2D noise : filter_linear, repeat_enable;      // r = barik lehrein, g = narm lehrein (tasveer se: phone par halka)
float fbm(vec2 p) { return textureLod(noise, p / 16.0, 0.0).r; }
float vn(vec2 p) { return textureLod(noise, p / 16.0, 0.0).g; }
vec3 hotness(float k) {           // 0 = kaala, 1 = safed garam
	vec3 c = mix(vec3(0.10, 0.02, 0.01), vec3(0.72, 0.13, 0.02), smoothstep(0.0, 0.22, k));
	c = mix(c, vec3(1.0, 0.40, 0.05), smoothstep(0.18, 0.42, k));
	c = mix(c, vec3(1.0, 0.76, 0.20), smoothstep(0.40, 0.66, k));
	return mix(c, vec3(1.0, 0.98, 0.84), smoothstep(0.64, 0.95, k));
}

void fragment() {
	float up = 1.0 - UV.y;
	float y = up / max(power, 0.02);
	float Y = up * aspect;
	float x = UV.x * 2.0 - 1.0;
	x += (vn(vec2(Y * 1.1 - t * 2.6, seed)) - 0.5) * 0.42 * smoothstep(0.10, 1.0, y);
	x += (vn(vec2(Y * 4.0 - t * 9.0, seed + 9.0)) - 0.5) * 0.15 * smoothstep(0.02, 0.4, y);
	float w = (neck + (0.62 - neck) * pow(smoothstep(0.0, 0.85, y), 0.8)) * mix(0.62, 1.0, power);
	vec2 q = vec2(x * 3.0 + seed, Y * 2.5 - t * 8.6);
	float warp = fbm(q * 0.7 + 3.7);
	float n = fbm(q + vec2(warp * 1.9 - 0.9, warp * 1.3));
	float n2 = fbm(q * vec2(1.9, 1.3) + vec2(4.0, -t * 2.0));
	float streak = fbm(vec2(x * 9.0 / (0.30 + w), Y * 1.1 - t * 10.0) + seed);
	float edge = 1.0 - abs(x) / w;
	float b = up * aspect * 2.0; float nk = neck * mix(0.62, 1.0, power);
	if (b < nk) edge = min(edge, 1.0 - length(vec2(x, b - nk)) / nk);      // jar gol, kata hua nahi
	float top = smoothstep(0.42, 1.08, y);
	float d = edge * 1.15 + (n - 0.52) * mix(0.6, 3.1, smoothstep(0.0, 0.8, y)) + (n2 - 0.5) * 0.9 * y - top * 1.35;
	float a = smoothstep(0.0, 0.16, d) * smoothstep(0.0, 0.02, up) * (1.0 - smoothstep(0.98, 1.16, y));
	float k = clamp(d * 0.62 + 0.30 - y * 0.26 + (streak - 0.5) * 0.95 + (n - 0.5) * 0.5, 0.0, 1.0) * gain;
	k = max(k, (1.0 - smoothstep(0.05, 0.62, y)) * smoothstep(0.05, 0.85, edge) * (0.72 + 0.55 * streak));
	vec3 c = hotness(clamp(k, 0.0, 1.0));
	float solid = a * mix(0.62, 1.0, smoothstep(0.10, 0.4, k));
	COLOR = vec4(c * a * (0.98 + 0.30 * k), solid);
}
