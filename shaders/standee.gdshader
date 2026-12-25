shader_type spatial;
render_mode unshaded, cull_disabled, depth_prepass_alpha;
// 2.5D 紙片立牌：p=0 完整、p=1 完全化墨；ghost 用於半透明
uniform sampler2D tex : source_color, filter_linear_mipmap;
uniform sampler2D noise : repeat_enable, filter_linear;
uniform float p = 0.0;
uniform float flash = 0.0;
uniform float sway = 1.0;
uniform vec3 ecol : source_color = vec3(0.1);
void vertex() {
	float h = 1.0 - UV.y;
	VERTEX.x += sin(TIME * 1.6 + NODE_POSITION_WORLD.x * 2.0) * 0.035 * h * sway;
	VERTEX.y *= 1.0 + sin(TIME * 2.1 + NODE_POSITION_WORLD.z) * 0.012 * sway;
}
void fragment() {
	vec4 c = texture(tex, UV);
	float n = texture(noise, UV * 1.3).r * 0.7 + texture(noise, UV * 3.0).g * 0.3;
	float d = n * 0.75 + UV.y * 0.25 - p * 1.15 + 0.02;
	float a = p <= 0.001 ? 1.0 : smoothstep(0.0, 0.05, d);
	vec3 col = mix(mix(vec3(0.06, 0.05, 0.07), ecol, 0.5), c.rgb, p <= 0.001 ? 1.0 : smoothstep(0.03, 0.2, d));
	ALBEDO = mix(col, vec3(1.0), flash);
	ALPHA = c.a * a;
}
