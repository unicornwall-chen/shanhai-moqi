shader_type canvas_item;
// 墨染轉場：p 0→1 墨色鋪滿畫面，1→2 從中央散去
uniform sampler2D noise : repeat_enable, filter_linear;
uniform float p = 0.0;
uniform float aspect = 1.78;
void fragment() {
	vec2 u = (UV - 0.5) * vec2(aspect, 1.0);
	float n = texture(noise, UV * vec2(aspect, 1.0) * 0.7).r * 0.62 + texture(noise, UV * vec2(aspect, 1.0) * 2.2).g * 0.22;
	float r = length(u) + (n - 0.42) * 0.95;
	float a = p <= 1.0 ? 1.0 - smoothstep(p * 1.75 - 0.22, p * 1.75 - 0.16, r) : smoothstep((p - 1.0) * 1.75 - 0.22, (p - 1.0) * 1.75 - 0.16, r);
	COLOR = vec4(vec3(0.045, 0.043, 0.062), a);
}
