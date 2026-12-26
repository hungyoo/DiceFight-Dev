shader_type canvas_item;
// 沒在說話的角色變暗（等同網頁版 brightness(.55) saturate(.8)）：dim 0＝正常、1＝變暗

uniform float dim : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	float gray = dot(COLOR.rgb, vec3(0.213, 0.715, 0.072));
	COLOR.rgb = mix(COLOR.rgb, mix(vec3(gray), COLOR.rgb, 0.8) * 0.55, dim);
}
