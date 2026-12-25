shader_type spatial;
render_mode specular_disabled;
// 地格側面：每升一級多一道金線，不用另外擺模型
uniform vec4 col : source_color = vec4(0.3, 0.26, 0.28, 1.0);
uniform float lv = 0.0;
varying float wy;
void vertex() { wy = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y; }
void fragment() {
	vec3 c = col.rgb;
	float k = (wy - 0.34) / 0.17;
	float g = smoothstep(0.30, 0.36, fract(k)) * (1.0 - smoothstep(0.56, 0.62, fract(k))) * step(0.0, k) * step(k, lv);
	ALBEDO = mix(c, vec3(0.80, 0.56, 0.20), g);
	EMISSION = vec3(0.35, 0.22, 0.05) * g;
	ROUGHNESS = 0.9;
}
