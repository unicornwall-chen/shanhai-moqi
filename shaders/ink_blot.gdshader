shader_type canvas_item;
// 墨滴落紙的墨暈：炸開、長出細鬚、再被紙吸進去；k 0→1
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform float k = 0.0; uniform float seed = 0.0;
void fragment() {
	vec2 p = (UV - 0.5) * 2.0; float d = length(p), a = atan(p.y, p.x);
	vec2 c = vec2(cos(a), sin(a));
	float lobe = texture(grain, c * 0.16 + seed).r, hair = texture(grain, c * 1.1 + seed * 2.0).r, n = texture(grain, p * 0.7 + seed).r;
	float grow = 1.0 - pow(1.0 - clamp(k / 0.42, 0.0, 1.0), 3.0);
	float r = grow * (0.34 + 0.26 * lobe + 0.20 * pow(hair, 3.0) * smoothstep(0.05, 0.4, k)) + 0.05 * clamp(k * 8.0, 0.0, 1.0);
	float dry = smoothstep(0.10, 0.60, k);      // 墨被紙吸走：中間先淡，邊緣留一圈水痕再化開
	float body = smoothstep(r, r - mix(0.045, 0.34, dry), d + (n - 0.5) * mix(0.10, 0.26, dry));
	float rim = smoothstep(r - 0.22, r - 0.05, d) * body;
	float al = body * mix(0.97, 0.0, smoothstep(0.08, 0.46, k + (n - 0.5) * 0.16)) + rim * 0.16 * dry * (1.0 - smoothstep(0.55, 0.95, k));
	float halo = smoothstep(r + 0.42 * grow, r - 0.25, d) * 0.13 * (1.0 - smoothstep(0.45, 1.0, k));      // 外圈淡淡的水痕
	COLOR = vec4(0.075, 0.06, 0.08, max(al, halo) * smoothstep(1.0, 0.82, d));
}
