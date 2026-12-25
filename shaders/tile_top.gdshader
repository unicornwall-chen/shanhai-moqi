shader_type spatial;
render_mode specular_disabled;
uniform sampler2D tex : source_color, filter_linear_mipmap;
uniform vec4 owner : source_color = vec4(0.0);
uniform float pulse = 0.0;
uniform float dim = 0.0;
uniform float view = 0.0;      // 全圖時整格染色
void fragment() {
	vec3 c = texture(tex, UV).rgb;
	vec2 q = abs(UV - 0.5) * 2.0;
	float e = max(q.x, q.y);
	float band = smoothstep(0.68, 0.70, e);
	float lin = band * (1.0 - smoothstep(0.745, 0.765, e));        // 框線內側留一道白邊，和格子本身的顏色分開
	c = mix(c, owner.rgb, clamp(band + 0.10 + view * 0.62, 0.0, 1.0) * owner.a);
	c = mix(c, vec3(1.0, 0.98, 0.93), lin * owner.a);
	float w = 0.5 + 0.5 * sin(TIME * 5.0);
	c = mix(c, vec3(1.0, 0.97, 0.82), pulse * (0.22 + 0.33 * w));
	ALBEDO = c * (1.0 - dim * 0.45);
	EMISSION = vec3(1.0, 0.8, 0.35) * pulse * smoothstep(0.80, 0.82, e) * w * 0.7 + owner.rgb * owner.a * band * (1.0 - lin) * 0.16;
	ROUGHNESS = 1.0;
}
