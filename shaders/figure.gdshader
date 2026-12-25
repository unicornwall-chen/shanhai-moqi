shader_type spatial;
render_mode unshaded, cull_disabled, depth_prepass_alpha;
// 立體人物：用厚度圖把插圖撐成有體積的模型。side=1 是正面、-1 是背面；p 是化墨程度
uniform sampler2D tex : source_color, filter_linear_mipmap;
uniform sampler2D relief : filter_linear;
uniform sampler2D noise : repeat_enable, filter_linear;
uniform float size = 2.4;
uniform float depth = 1.0;
uniform float side = 1.0;
uniform float p = 0.0;
uniform float flash = 0.0;
uniform vec3 fcol : source_color = vec3(1.0);
uniform vec3 ecol : source_color = vec3(0.1);
uniform float breathe = 1.0;
uniform vec3 tint : source_color = vec3(1.0);
void vertex() {
	float h = textureLod(relief, UV, 0.0).b;
	VERTEX.z += h * 0.2 * size * depth * side;
	float up = 1.0 - UV.y;
	VERTEX.x += sin(TIME * 1.5 + NODE_POSITION_WORLD.x * 2.0) * 0.012 * size * up * breathe;
	VERTEX.y *= 1.0 + sin(TIME * 2.1 + NODE_POSITION_WORLD.z) * 0.012 * breathe;
	VERTEX.z *= 1.0 + sin(TIME * 2.1 + NODE_POSITION_WORLD.z) * 0.05 * breathe;
}
void fragment() {
	vec4 c = texture(tex, UV); c.rgb *= tint;
	vec3 r = texture(relief, UV).rgb;
	vec2 q = r.rg * 2.0 - 1.0;
	vec3 n = vec3(q, sqrt(max(0.06, 1.0 - dot(q, q))) * side);
	vec3 wn = normalize(mat3(MODEL_MATRIX) * n);
	vec3 L = normalize(vec3(-0.55, 0.70, 0.52));
	float l = smoothstep(-0.30, 0.92, dot(wn, L));
	vec3 vn = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);
	float body = smoothstep(0.02, 0.10, r.b);
	vec3 lit = mix(vec3(0.60, 0.60, 0.72), vec3(1.16, 1.13, 1.07), l);      // 正式圖本身已有明暗，光影只做到七成
	vec3 col = c.rgb * mix(vec3(1.0), lit, 0.35 + 0.65 * body);
	float rim = pow(1.0 - clamp(vn.z, 0.0, 1.0), 2.2) * smoothstep(-0.1, 0.7, wn.x * 0.8 + wn.y * 0.35);
	col += vec3(1.0, 0.86, 0.62) * rim * 0.42 * body * step(0.0, side);
	vec3 hv = normalize(L + normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz));
	col += vec3(1.0, 0.97, 0.9) * pow(max(dot(wn, hv), 0.0), 22.0) * 0.07 * body;
	col = max(mix(vec3(dot(col, vec3(0.3, 0.59, 0.11))), col, 1.16), vec3(0.0));
	if (side < 0.0) col *= 0.62;
	float ns = texture(noise, UV * 1.3).r * 0.7 + texture(noise, UV * 3.0).g * 0.3;
	float d = ns * 0.75 + UV.y * 0.25 - p * 1.15 + 0.02;
	float a = p <= 0.001 ? 1.0 : smoothstep(0.0, 0.05, d);
	if (p > 0.001) col = mix(mix(vec3(0.05), ecol, 0.55), col, smoothstep(0.03, 0.2, d));
	ALBEDO = mix(col, fcol, flash);
	ALPHA = c.a * a;
}
