shader_type canvas_item;
// FIRE KE BAAD GARAM BARREL: chhota aur halka shader, sirf jab tak barrel garam hai
uniform float glow = 0.0;           // 1 -> 0
uniform float tip = 500.0;          // barrel ki lambai
varying float along;

void vertex() {
	along = VERTEX.x;
}

void fragment() {
	float hot = glow * smoothstep(tip * (0.75 - 0.6 * glow), tip, along);
	COLOR.rgb = mix(COLOR.rgb, COLOR.rgb * 0.55, hot * 0.6) + mix(vec3(0.75, 0.10, 0.01), vec3(1.0, 0.52, 0.16), hot) * hot * 0.95;
}
