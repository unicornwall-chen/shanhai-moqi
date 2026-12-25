shader_type canvas_item;
// 標題字：墨從落點往外滲，滲到哪裡字就顯到哪裡；k 0→1
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform vec2 center; uniform float size = 260.0; uniform float k = 1.0; uniform float seed = 0.0;
varying vec2 p;
void vertex() { p = (VERTEX - center) / size; }
void fragment() {
	float n = texture(grain, p * 0.55 + seed).r, f = texture(grain, p * 2.3 + seed * 3.0).r;
	float d = length(p) + (n - 0.5) * 0.42 + (f - 0.5) * 0.10, r = k * 1.25;
	float on = smoothstep(r, r - 0.16, d); float wet = smoothstep(r - 0.42, r - 0.02, d) * (1.0 - smoothstep(0.75, 1.0, k));      // 滲開的前緣比較濃
	vec3 ink = mix(vec3(0.125, 0.105, 0.125), vec3(0.03, 0.025, 0.04), wet);
	float dry = mix(1.0, 0.80 + 0.20 * smoothstep(0.30, 0.62, n * 0.6 + f * 0.4), smoothstep(0.6, 1.0, k));      // 乾了以後濃淡不一
	COLOR = vec4(ink, COLOR.a * on * dry);
}
