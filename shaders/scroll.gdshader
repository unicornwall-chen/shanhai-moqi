shader_type spatial;
render_mode cull_disabled, specular_disabled;
// 畫卷展開：只畫出兩支卷軸之間的範圍
uniform sampler2D tex : source_color, filter_linear_mipmap;
uniform float reveal = 13.0;
uniform float gain = 1.0;
varying float wx;
void vertex() { wx = VERTEX.x; }
void fragment() {
	if (abs(wx) > reveal) discard;
	float curl = smoothstep(reveal - 1.6, reveal, abs(wx));
	ALBEDO = texture(tex, UV).rgb * gain * (1.0 - curl * 0.45);
	ROUGHNESS = 1.0;
}
