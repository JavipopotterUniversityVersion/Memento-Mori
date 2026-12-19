// Aproximación de GrassShader.shadergraph ("FogMat"): capa de ruido animado teñida, aditiva, usada como next_pass.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back;

uniform vec4 _Color : source_color = vec4(0.314, 0.547, 0.255, 1.0);
uniform float _Float = 30.0;
uniform float strength = 0.08;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), u.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), u.x), u.y);
}

void fragment() {
	vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float n = noise(wp.xz * _Float * 0.1 + vec2(TIME * 0.5, fract(TIME / _Float) * _Float));
	ALBEDO = _Color.rgb * n * strength;
}
