shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
// 戰鬥用卡片。四邊形是卡片的兩倍大，碎片與墨滴可以飛出卡框。
// mode：0 無（墨散留白）1 火（焚燒）2 水（沖刷流墨）3 木（化葉）4 金（斬裂）5 土（崩沙）
uniform sampler2D face : source_color, filter_linear;
uniform sampler2D back : source_color, filter_linear;
uniform sampler2D noise : repeat_enable, filter_linear;
uniform int mode = 0;
uniform float p = 0.0;
uniform float flash = 0.0;
uniform float shade = 1.0;
uniform vec3 fcol : source_color = vec3(1.0);

float box(vec2 c) {
	vec2 d = abs(c - 0.5) * vec2(1.0, 1.4) - vec2(0.5, 0.7) + 0.035;
	return 1.0 - smoothstep(0.030, 0.036, length(max(d, 0.0)));
}
float hash(vec2 v) { return fract(sin(dot(v, vec2(41.3, 289.1))) * 43758.5453); }

void fragment() {
	vec2 c = (UV - 0.5) * 2.0 + 0.5;
	bool front = FRONT_FACING;
	if (!front) c.x = 1.0 - c.x;
	vec2 s = c;
	float a = 1.0;
	vec3 add = vec3(0.0);
	float ink = 0.0;
	vec3 inkc = vec3(0.05, 0.05, 0.07);
	if (p > 0.001) {
		float n1 = texture(noise, c * 0.9).r;
		float n2 = texture(noise, c * 2.6).g;
		if (mode == 1) {                                   // 火：由下往上焚燒，邊緣焦黑發光
			float f = (1.0 - c.y) * 0.62 + (n1 * 0.6 + n2 * 0.4) * 0.5 - p * 1.22 + 0.02;
			a = smoothstep(0.0, 0.012, f);
			float e = 1.0 - smoothstep(0.0, 0.055, f);
			add = mix(vec3(1.0, 0.28, 0.03), vec3(1.0, 0.86, 0.35), e) * e * 1.5;
			ink = 1.0 - smoothstep(0.03, 0.19, f);
			s.x += sin(c.y * 30.0 - TIME * 14.0) * 0.012 * p;
		} else if (mode == 2) {                            // 水：墨被沖開往下流
			float k = texture(noise, vec2(c.x * 0.9, 0.13)).r * 0.7 + texture(noise, vec2(c.x * 4.0, 0.5)).g * 0.3;
			float run = p * p * (0.35 + 2.1 * k);
			s.y = c.y - run * smoothstep(-0.1, 1.0, c.y + p * 0.6);
			s.x += sin(c.y * 14.0 + TIME * 5.0) * 0.03 * p;
			float f = 1.0 - p * 1.3 + (k - 0.4) * 0.7;
			a = smoothstep(0.0, 0.25, f);
			ink = p * 0.75; inkc = vec3(0.10, 0.27, 0.44);
		} else if (mode == 3) {                            // 木：裂成葉片，一片片縮小飛走
			vec2 g = vec2(9.0, 12.0);
			vec2 id = floor(s * g);
			float t = clamp(p * 2.0 - hash(id) * 0.55 - (1.0 - id.x / g.x) * 0.45, 0.0, 1.0);
			vec2 l = fract(s * g) - 0.5;
			float an = t * 2.4 * (hash(id + 3.0) - 0.3);
			l = mat2(vec2(cos(an), sin(an)), vec2(-sin(an), cos(an))) * l;
			float leaf = length(vec2(l.x * (1.0 + t * 2.2), l.y)) ;
			float lim = mix(0.75, 0.0, t);
			a = t <= 0.0 ? 1.0 : 1.0 - smoothstep(lim - 0.03, lim, leaf);
			ink = smoothstep(0.0, 0.5, t) * 0.85; inkc = mix(vec3(0.16, 0.36, 0.13), vec3(0.55, 0.62, 0.2), hash(id + 7.0));
		} else if (mode == 4) {                            // 金：斜切五刀，沿刀口滑開
			vec2 dir = normalize(vec2(1.0, -0.62));
			vec2 nor = vec2(-dir.y, dir.x);
			float q = dot(c - 0.5, nor) * 4.6 + 20.0;
			float b = floor(q);
			float sg = mod(b, 2.0) < 0.5 ? 1.0 : -1.0;
			float t = smoothstep(0.12, 1.0, p);
			s = c - dir * sg * t * t * (0.55 + 0.35 * hash(vec2(b, 1.0)));
			s.y -= t * t * 0.18;
			float e = abs(fract(q) - 0.5) * 2.0;
			float cut = smoothstep(0.93, 0.99, e) * (1.0 - smoothstep(0.35, 0.9, p));
			add = vec3(1.0, 0.9, 0.55) * cut * 1.6;
			a = 1.0 - smoothstep(0.62, 1.0, p + n2 * 0.12);
		} else if (mode == 5) {                            // 土：由上往下崩成沙粒
			vec2 g = vec2(54.0, 76.0);
			vec2 id = floor(c * g) / g;
			float h = hash(id);
			float t = clamp(p * 1.9 - id.y * 0.55 - n1 * 0.4, 0.0, 1.0);
			float cx = hash(vec2(floor(c.x * 54.0), 2.0));
			s.y = c.y - t * t * (0.25 + cx * 0.8);
			s.x = c.x + (h - 0.5) * 0.14 * t;
			a = step(t * 1.05, h + 0.001);
			ink = t * 0.8; inkc = vec3(0.55, 0.40, 0.22);
		} else {                                           // 無：墨色由中心褪成留白
			float r = length((c - 0.5) * vec2(1.0, 1.4));
			float f = r * 0.75 + (n1 * 0.6 + n2 * 0.4) * 0.6 - p * 1.35 + 0.05;
			a = smoothstep(0.0, 0.05, f);
			add = vec3(0.95, 0.92, 0.85) * (1.0 - smoothstep(0.02, 0.1, f)) * 0.9;
			ink = 1.0 - smoothstep(0.05, 0.28, f);
		}
	}
	float inb = box(s);
	vec4 t = front ? texture(face, clamp(s, 0.0, 1.0)) : texture(back, clamp(s, 0.0, 1.0));
	vec3 col = mix(t.rgb, inkc, clamp(ink, 0.0, 1.0)) + add;
	ALBEDO = mix(col * shade, fcol, flash);
	ALPHA = inb * a;
}
