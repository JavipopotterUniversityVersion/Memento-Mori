// Port de CanvasFog.shadergraph: niebla de ruido que se mueve con tiempo no escalado (funciona en pausa).
shader_type canvas_item;

uniform float speed = 0.05;
uniform float scale = 6.0;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), u.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), u.x), u.y);
}

void fragment() {
	vec2 uv = SCREEN_UV * scale + vec2(TIME * speed, TIME * speed * 0.3);
	float n = noise(uv) * 0.6 + noise(uv * 2.1 - TIME * speed) * 0.4;
	COLOR = vec4(COLOR.rgb * (0.6 + n * 0.8), COLOR.a);
}
