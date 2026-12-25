shader_type canvas_item;
// 介面用的立體插圖：同一張厚度圖打光，並隨時間微微轉動（視差）
uniform sampler2D relief : filter_linear;
uniform float wobble = 0.0;
void fragment() {
	float h0 = texture(relief, UV).b;
	float s = sin(TIME * 0.9);
	vec2 uv = UV + vec2(s * (h0 - 0.25), cos(TIME * 0.7) * (h0 - 0.25) * 0.4) * wobble;
	vec4 c = texture(TEXTURE, uv);
	vec3 r = texture(relief, uv).rgb;
	vec2 q = r.rg * 2.0 - 1.0;
	vec3 n = normalize(vec3(q, sqrt(max(0.06, 1.0 - dot(q, q)))));
	n.x += s * wobble * 8.0;
	float l = smoothstep(-0.30, 0.92, dot(normalize(n), normalize(vec3(-0.55, 0.62, 0.60))));
	float body = smoothstep(0.02, 0.10, r.b);
	vec3 lit = mix(vec3(0.58, 0.58, 0.70), vec3(1.13, 1.10, 1.04), l);
	float rim = pow(1.0 - clamp(n.z, 0.0, 1.0), 2.2) * smoothstep(0.0, 0.7, n.x * 0.8 + n.y * 0.35);
	COLOR = vec4(c.rgb * mix(vec3(1.0), lit, body) + vec3(1.0, 0.86, 0.62) * rim * 0.22 * body, c.a) * vec4(1.0, 1.0, 1.0, COLOR.a);
}
