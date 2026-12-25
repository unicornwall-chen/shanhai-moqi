shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled;
// 五行攻擊特效：0 墨濺 1 火球 2 巨浪 3 藤鞭 4 劍光 5 震波 6 衝擊環
uniform sampler2D noise : repeat_enable, filter_linear;
uniform int kind = 0;
uniform float t = 0.0;
uniform vec3 c1 : source_color = vec3(1.0);
uniform vec3 c2 : source_color = vec3(0.2);
void fragment() {
	vec2 u = (UV - 0.5) * 2.0;
	float n = texture(noise, UV * 0.8 + vec2(-TIME * 0.35, TIME * 0.12)).r;
	float n2 = texture(noise, UV * 2.3 - vec2(TIME * 0.5, 0.0)).g;
	float a = 0.0; vec3 col = c1;
	if (kind == 1) {                      // 火球：右側是頭、往左拖尾
		vec2 q = u - vec2(0.42, 0.0);
		float tail = max(-q.x, 0.0);
		float w = 0.40 * (1.0 - tail * 0.72) + (n - 0.5) * 0.32 * (0.3 + tail * 1.6);
		float d = (q.x > 0.0 ? length(q) : abs(q.y)) - w;
		a = 1.0 - smoothstep(-0.05, 0.02, d);
		a *= 1.0 - smoothstep(0.9, 1.32, tail + n2 * 0.25);
		float core = 1.0 - smoothstep(-0.34, -0.06, d + tail * 0.22);
		col = mix(c2, c1, 1.0 - smoothstep(-0.16, 0.0, d)); col = mix(col, vec3(1.0, 0.95, 0.68), core);
	} else if (kind == 2) {               // 巨浪：t 為推進位置
		float x = u.x - mix(-2.1, 1.7, t);
		float crest = 0.62 * exp(-x * x * 2.2) + 0.30 * smoothstep(0.55, -1.4, x) - 0.62 + (n2 - 0.5) * 0.10;
		float y = -u.y;
		float curl = length(vec2(x - 0.40, y - 0.02)) - 0.27;
		float body = 1.0 - smoothstep(-0.01, 0.02, y - crest);
		body *= smoothstep(-0.02, 0.02, max(curl, y - 0.25)) * (1.0 - smoothstep(0.62, 0.72, x));
		float foam = (1.0 - smoothstep(0.0, 0.10, abs(y - crest + 0.03))) + (1.0 - smoothstep(0.0, 0.045, abs(curl))) * step(x, 0.62) * step(y, crest);
		float lines = smoothstep(0.72, 0.9, sin((y * 1.5 - crest + x * 0.35) * 34.0 + n * 6.0));
		col = mix(c2, c1, clamp(y + 0.9, 0.0, 1.0)); col = mix(col, vec3(0.80, 0.91, 0.95), lines * 0.4); col = mix(col, vec3(0.97, 0.99, 1.0), clamp(foam, 0.0, 1.0));
		a = body * (1.0 - smoothstep(0.86, 1.0, t)) * smoothstep(-1.0, -0.72, u.y * -1.0 + 0.12 + n * 0.1);
	} else if (kind == 3) {               // 藤鞭：由下往上生長、逐漸收細
		float y = (1.0 - UV.y);
		float grow = smoothstep(0.0, 0.55, t) * 1.1;
		float cx = sin(y * 5.2 + 0.6) * 0.34 * y;
		float w = 0.13 * (1.0 - y / max(grow, 0.01)) + 0.018;
		float d = abs(u.x - cx + (n - 0.5) * 0.05) - w;
		float knot = pow(max(0.0, sin(y * 42.0)), 10.0);
		a = (1.0 - smoothstep(0.0, 0.02, d - knot * 0.025)) * step(y, grow) * (1.0 - smoothstep(0.8, 1.0, t));
		col = mix(c2, c1, smoothstep(-0.10, 0.0, -abs(d + w * 0.6))); col = mix(col, c2 * 0.5, smoothstep(-0.03, 0.0, d));
		float th = abs(fract(y * 9.0) - 0.5);
	} else if (kind == 4) {               // 劍光：月牙斬
		float r = length(u - vec2(0.0, 0.55));
		float ang = atan(u.x, -(u.y - 0.55));
		float head = mix(-1.5, 1.5, smoothstep(0.0, 0.5, t));
		float tail = mix(-1.5, 1.5, smoothstep(0.28, 1.0, t));
		float m = smoothstep(tail - 0.05, tail + 0.5, ang) * (1.0 - smoothstep(head - 0.12, head, ang));
		float w = 0.13 * m * (0.8 + n2 * 0.5);
		float d = abs(r - 1.02) - w;
		a = (1.0 - smoothstep(-0.02, 0.012, d)) * step(0.01, m);
		col = mix(c1, vec3(1.0, 1.0, 0.94), 1.0 - smoothstep(-0.08, -0.015, d));
	} else if (kind == 5) {               // 地裂
		float gx = abs(u.x);
		float cr = (texture(noise, vec2(u.x * 0.6, 0.3)).g - 0.5) * 0.5;
		float d = abs(u.y - cr) - 0.10 * (1.0 - gx) * smoothstep(0.0, 0.3, t);
		a = (1.0 - smoothstep(0.0, 0.03, d)) * step(gx, smoothstep(0.0, 0.35, t)) * (1.0 - smoothstep(0.75, 1.0, t));
		col = mix(c2, c1, n);
	} else if (kind == 6) {               // 衝擊環
		float r = length(u); float R = mix(0.12, 0.92, sqrt(t));
		float w = 0.20 * (1.0 - t) + (n2 - 0.5) * 0.10;
		a = (1.0 - smoothstep(w * 0.5, w * 0.5 + 0.05, abs(r - R))) * (1.0 - t);
		col = mix(c1, vec3(1.0), 0.35);
	} else {                              // 墨濺
		float r = length(u); float an = atan(u.y, u.x);
		float sp = texture(noise, vec2(an * 0.45, 0.2)).g;
		float R = smoothstep(0.0, 0.35, t) * (0.34 + sp * sp * 0.75);
		a = (1.0 - smoothstep(R - 0.05, R, r + (n2 - 0.5) * 0.12)) * (1.0 - smoothstep(0.5, 1.0, t));
		col = mix(c2, c1, r);
	}
	ALBEDO = col; ALPHA = clamp(a, 0.0, 1.0);
}
