shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
// AAG KA GOLA: phailta hai, thanda ho kar kaala dhuan ban jata hai
uniform float age = 0.0;            // 0 = abhi phata, 1 = khatam
uniform float seed = 0.0;
uniform float cool = 1.0;           // kitni jaldi thanda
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
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	vec2 q = p * (2.3 - age * 0.7) + seed;
	float warp = fbm(q * 1.2 + vec2(0.0, age * 1.6));
	float n = fbm(q + vec2(warp * 1.7, warp * 1.3 + age * 1.1));
	float n2 = fbm(q + vec2(warp * 1.7 - 0.13, warp * 1.3 + age * 1.1 + 0.22));
	float body = smoothstep(0.0, 0.16, 0.80 - r + (n - 0.5) * 0.95 * smoothstep(0.1, 0.8, r));
	float k = 1.18 - r * 0.62 + (n - 0.5) * 1.5 - age * 2.6 * cool;
	float smoke = 0.13 + 0.20 * clamp((n - n2) * 3.2 + 0.42, 0.0, 1.0);
	vec3 soot = vec3(smoke * 1.02, smoke * 0.95, smoke * 0.90) + vec3(0.30, 0.09, 0.01) * clamp(0.75 - age * 1.7, 0.0, 1.0) * n;
	float hot = smoothstep(0.04, 0.30, k);
	vec3 c = mix(soot, hotness(clamp(k, 0.0, 1.0)) * 1.08, hot);
	float a = body * (1.0 - smoothstep(0.45, 1.0, age + (0.5 - n) * 0.35)) * mix(0.86, 1.0, hot);
	COLOR = vec4(c * a, a);
}
