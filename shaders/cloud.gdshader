shader_type canvas_item;
// 腳邊的雲海：一條橫向循環的雲，緩緩飄動
uniform float speed = 26.0;      // 每秒幾像素
uniform float size = 2300.0;
uniform float seed = 0.0;
uniform float fog = 0.0;      // 越往下越濃的底霧
uniform float cut = 1.0;      // 雲帶往下多遠就淡掉（0~1）
varying vec2 p;
void vertex() { p = VERTEX; }
void fragment() {
	vec2 q = vec2(p.x / size + TIME * speed / size + seed, p.y / (size * 0.25));
	q.y += sin(p.x * 0.004 + TIME * 0.35 + seed * 6.0) * 0.02;
	vec4 c = textureLod(TEXTURE, q, 0.0); float a = c.a * (1.0 - smoothstep(cut * 0.6, cut, q.y)) * mix(1.0, smoothstep(0.18, 0.40, q.y), step(0.01, fog)), f = fog * smoothstep(0.22, 0.44, q.y + (c.a - 0.5) * 0.10);
	COLOR = vec4(mix(vec3(0.965, 0.955, 0.915), pow(c.rgb, vec3(1.35, 1.2, 1.25)), clamp(a + 1.0 - f, 0.0, 1.0)), a + f * (1.0 - a));
}
