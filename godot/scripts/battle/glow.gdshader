shader_type canvas_item;
// 外圍光暈（等同網頁版黑雲魔物的 drop-shadow）：依圖片邊緣往外擴散兩層紫光

uniform vec4 inner_color : source_color = vec4(0.706, 0.549, 1.0, 1.0);
uniform vec4 outer_color : source_color = vec4(0.478, 0.31, 0.839, 0.67);
uniform float inner_radius = 12.0; // 單位：圖片像素
uniform float outer_radius = 28.0;

varying float fade; // 節點本身的透明度（淡入淡出用）

void vertex() {
	fade = COLOR.a;
}

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	vec2 sum = vec2(c.a); // x＝內層、y＝外層
	float weight = 1.0;
	for (int r = 1; r <= 4; r++) {
		float d = float(r) * 0.5;
		float w = exp(-0.5 * d * d) * d;
		for (int i = 0; i < 12; i++) {
			float a = (float(i) + 0.5 * float(r)) * 0.5236;
			vec2 dir = vec2(cos(a), sin(a)) * d * TEXTURE_PIXEL_SIZE;
			vec2 p = UV + dir * inner_radius;
			vec2 q = UV + dir * outer_radius;
			vec2 pin = step(vec2(0.0), p) * step(p, vec2(1.0));
			vec2 qin = step(vec2(0.0), q) * step(q, vec2(1.0));
			sum.x += textureLod(TEXTURE, p, 0.0).a * w * pin.x * pin.y;
			sum.y += textureLod(TEXTURE, q, 0.0).a * w * qin.x * qin.y;
			weight += w;
		}
	}
	float inner = sum.x / weight * inner_color.a;
	float outer = sum.y / weight * outer_color.a;
	float glow = inner + outer * (1.0 - inner);
	vec3 glow_color = mix(outer_color.rgb, inner_color.rgb, inner / max(glow, 0.001));
	float alpha = c.a + glow * (1.0 - c.a);
	COLOR = vec4(mix(glow_color, c.rgb, c.a / max(alpha, 0.001)), alpha * fade);
}
