shader_type canvas_item;
// 標題背景：畫裡的霧緩緩流動，三層雲由遠到近飄過。mist 是霧區遮罩，雲在霧裡濃、碰到山就被山擋住
uniform sampler2D cloud : repeat_enable, filter_linear_mipmap;
uniform sampler2D mist : filter_linear;
vec4 layer(vec2 uv, float y, float size, float speed, float seed) {
	float h = size * 0.4444;      // 雲圖 4:1，畫面 16:9
	vec2 q = vec2(uv.x / size + TIME * speed + seed, (uv.y - y) / h);
	q.y += sin(uv.x * 7.0 + TIME * 0.21 + seed * 9.0) * 0.035;
	vec4 c = textureLod(cloud, q, 0.0);
	return vec4(c.rgb, c.a * step(0.0, q.y) * step(q.y, 1.0));
}
void fragment() {
	float m = texture(mist, UV).r;
	vec2 fl = vec2(0.020, 0.0025 * sin(UV.x * 21.0 + UV.y * 13.0)) * m;      // 兩個相位交替，看不出重播
	float a = fract(TIME * 0.07), b = fract(TIME * 0.07 + 0.5);
	vec3 col = mix(texture(TEXTURE, UV - fl * (a - 0.5)).rgb, texture(TEXTURE, UV - fl * (b - 0.5)).rgb, abs(a - 0.5) * 2.0);
	vec4 c = layer(UV, 0.09, 0.72, -0.0105, 0.13); col = mix(col, pow(c.rgb, vec3(2.3, 1.9, 2.0)), c.a * 0.78 * m);      // 雲底加深，白雲在白霧上才看得出在動
	c = layer(UV, 0.21, 1.05, -0.0150, 0.52); col = mix(col, pow(c.rgb, vec3(2.0, 1.6, 1.7)), c.a * 0.88 * max(m, 0.12));
	c = layer(UV, 0.40, 1.45, -0.0180, 0.81); col = mix(col, pow(c.rgb, vec3(1.6, 1.35, 1.4)), c.a * 0.85 * max(m, 0.20));
	col += (fract(sin(dot(floor(FRAGCOORD.xy), vec2(12.9898, 78.233))) * 43758.5453) - 0.5) * 0.012;      // 紙的顆粒，也避免色階斷層
	COLOR = vec4(col, 1.0);
}
