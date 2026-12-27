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
// ---- tabahi ke liye: dahakti dararein, aag ki roshni, kaalak, do tukre
uniform vec2 ro = vec2(0.0);
uniform vec2 rx = vec2(1.0, 0.0);
uniform vec2 ry = vec2(0.0, 1.0);
uniform vec4 ember[4];              // rig mein x, y, ghera, taqat
uniform int embers = 0;
uniform float now = 0.0;
uniform float soot = 0.0;
uniform vec3 lamp = vec3(0.0);      // rig mein x, y, taqat
uniform vec3 cut = vec3(0.0);       // x, taraf (-1 / 1), dahak
uniform sampler2D noise : filter_linear, repeat_enable;      // r barik, g narm, b = lohay ki darar se doori
uniform sampler2D plates : filter_linear, repeat_enable;     // plate ka number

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
	vec2 r = ro + rx * lp.x + ry * lp.y;
	float gr = textureLod(noise, r * 0.0035, 0.0).r;
	gr = clamp((gr - 0.5) * 1.5 + 0.5, 0.0, 1.0);
	float black = clamp(soot * 1.55 - gr * 0.8, 0.0, 1.0);
	c.rgb = mix(c.rgb, c.rgb * 0.16 + vec3(0.035, 0.030, 0.028), black * 0.92);
	if (lamp.z > 0.0) {
		float far = length((r - lamp.xy) * vec2(1.0, 1.25)) / 620.0;
		float li = lamp.z * exp(-far * far * 2.6);
		c.rgb = c.rgb * (1.0 + li * vec3(1.5, 0.75, 0.25)) + vec3(0.30, 0.10, 0.02) * li * 0.55;
	}
	for (int i = 0; i < embers; i++) {
		float d = length((r - ember[i].xy) * vec2(1.0, 1.1)) / max(ember[i].z, 1.0);
		if (d < 1.25 && ember[i].w > 0.0) {
			vec2 at = (r * 0.0185 + (textureLod(noise, r * 0.0013, 0.0).rg - 0.5) * 0.9) / 16.0;
			vec2 pl = vec2(textureLod(noise, at, 0.0).b * 0.5, textureLod(plates, at, 0.0).r);
			float fall = clamp(1.15 - d, 0.0, 1.0);
			float wide = 0.105 * fall * fall * ember[i].w + 0.006;
			float line = (1.0 - smoothstep(wide * 0.45, wide, pl.x)) * smoothstep(0.12, 0.55, fall) * min(ember[i].w * 2.0, 1.0) * smoothstep(0.30, 0.52, textureLod(noise, r * 0.0009 + 0.25, 0.0).g + fall * 0.35);
			float hole = step(pl.y, (0.46 - d) * 1.5 * ember[i].w) * smoothstep(0.0, 0.06, pl.x + wide);
			float lava = clamp((textureLod(noise, r * 0.0030 + vec2(now * 0.06, now * 0.11), 0.0).r - 0.5) * 1.7 + 0.5, 0.0, 1.0);
			vec3 hc = mix(vec3(0.62, 0.09, 0.01), vec3(1.0, 0.44, 0.06), smoothstep(0.20, 0.62, lava + fall * 0.22 - 0.06)); hc = mix(hc, vec3(1.0, 0.80, 0.32), smoothstep(0.62, 1.0, lava + fall * 0.30));
			c.rgb *= 1.0 - 0.62 * fall * min(ember[i].w * 1.6, 1.0);
			c.rgb += vec3(0.95, 0.30, 0.04) * exp(-pl.x * 10.0) * fall * fall * ember[i].w * 0.60;
			c.rgb = mix(c.rgb, hc * 1.12, max(line, hole));
			c.rgb = mix(c.rgb, vec3(0.05, 0.035, 0.03), (1.0 - smoothstep(0.0, 0.05, abs(pl.x - wide * 1.25))) * (1.0 - max(line, hole)) * fall * 0.7);
		}
	}
	if (cut.y != 0.0) {
		float zig = abs(fract(r.y * 0.021) - 0.5) * 56.0 + abs(fract(r.y * 0.053 + 0.3) - 0.5) * 34.0 - 22.0;
		float s = (r.x - cut.x - zig) * cut.y;
		c.a *= smoothstep(-1.5, 1.5, s);
		c.rgb = mix(vec3(0.05, 0.04, 0.035), c.rgb, smoothstep(5.0, 34.0, s + gr * 10.0));
		c.rgb += vec3(1.0, 0.42, 0.07) * cut.z * (1.0 - smoothstep(0.0, 15.0 + 12.0 * gr, s));
	}
	COLOR = c;
}
