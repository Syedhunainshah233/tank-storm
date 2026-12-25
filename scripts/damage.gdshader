shader_type canvas_item;
// TANK KA NUQSAAN: surakh, dent, jala hua rang aur darar hit ki jagah par chhapte hain.
// Sab kuch part ki apni shakal ke andar rehta hai. CPU par koi bojh nahi.
uniform sampler2D decals : source_color, filter_linear_mipmap, repeat_disable;
uniform int count = 0;
uniform vec4 spot[12];              // x, y, ghumao, size (manfi size = tukra gayab)
uniform vec4 pic[12];               // decal sheet mein jagah (pixels)
uniform float burnt = 0.0;          // 0 = saaf, 1 = koyla
uniform float heat = 0.0;           // tapta hua laal
uniform float glow = 0.0;            // fire ke baad garam barrel (1 -> 0)
uniform float tip = 500.0;          // barrel ki lambai
uniform vec2 shift = vec2(0.0);
varying vec2 lp;

float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float grain(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	lp = VERTEX + shift;
}

void fragment() {
	vec4 c = COLOR;
	float lod = max(log2(max(length(dFdx(lp)), length(dFdy(lp)))), 0.0);
	vec2 sheet = vec2(textureSize(decals, 0));
	float g = grain(lp * 0.035) * 0.6 + grain(lp * 0.11) * 0.4;
	float grime = clamp(burnt * 1.5 - g * 0.75, 0.0, 0.85);
	c.rgb = mix(c.rgb, vec3(0.10, 0.085, 0.075), grime);
	for (int i = 0; i < count; i++) {
		float size = abs(spot[i].w);
		vec2 d = (lp - spot[i].xy) / size;
		float s = sin(spot[i].z);
		float k = cos(spot[i].z);
		d = vec2(d.x * k + d.y * s, d.y * k - d.x * s) + pic[i].zw * 0.5;
		if (d.x > 1.0 && d.y > 1.0 && d.x < pic[i].z - 1.0 && d.y < pic[i].w - 1.0) {
			vec4 t = textureLod(decals, (pic[i].xy + d) / sheet, min(lod - log2(size), 3.0));
			if (spot[i].w < 0.0) {
				c.a *= 1.0 - smoothstep(0.35, 0.6, t.a);
			} else {
				c.rgb = mix(c.rgb, t.rgb, t.a);
			}
		}
	}
	c.rgb += vec3(0.9, 0.28, 0.04) * heat * (0.35 + 0.65 * g) * (0.75 + 0.25 * sin(TIME * 7.0 + lp.x * 0.05));
	float hot = glow * smoothstep(tip * (0.75 - 0.6 * glow), tip, lp.x);
	c.rgb = mix(c.rgb, c.rgb * 0.55, hot * 0.6) + mix(vec3(0.75, 0.10, 0.01), vec3(1.0, 0.52, 0.16), hot) * hot * (0.8 + 0.3 * g);
	COLOR = c;
}
