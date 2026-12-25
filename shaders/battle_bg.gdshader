shader_type spatial;
render_mode unshaded, depth_draw_never;
uniform sampler2D tex : source_color, filter_linear;
uniform sampler2D noise : repeat_enable, filter_linear;
uniform vec3 tint : source_color = vec3(0.4);
uniform float heat = 0.0;
void fragment() {
	vec2 u = UV * vec2(0.62, 0.52) + vec2(0.10 + 0.012 * sin(TIME * 0.2), 0.10);
	vec3 c = texture(tex, u).rgb;
	float l = dot(c, vec3(0.3, 0.6, 0.1));
	float fog = texture(noise, UV * vec2(0.9, 0.6) + vec2(TIME * 0.015, 0.0)).r;
	vec3 o = mix(vec3(0.035, 0.035, 0.055), tint * 0.62, l * 0.95) + tint * fog * 0.10;
	float v = length((UV - vec2(0.5, 0.52)) * vec2(1.0, 1.2));
	o *= 1.15 - v * 1.15;
	ALBEDO = mix(o, tint * 0.9, heat * 0.35);
}
