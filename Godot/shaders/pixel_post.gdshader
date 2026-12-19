// Port de PixelShader.shadergraph (FullScreenPassRendererFeature de URP) + Volume (viñeta y aberración cromática).
// Parámetros con el mismo nombre que en Unity para que los comandos de diálogo (setMat, setMatColor...) sigan funcionando.
shader_type canvas_item;

uniform sampler2D screen_texture : hint_screen_texture, filter_nearest;
uniform float _PixelCount = 256.0;
uniform vec4 _Filter : source_color = vec4(1.0);
uniform bool _Invert = false;
uniform float _Shatter = 0.0;
uniform float vignette_intensity = 0.133;
uniform float chromatic_aberration = 0.1;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 screen = 1.0 / SCREEN_PIXEL_SIZE;
	// Bloques cuadrados: _PixelCount celdas en horizontal.
	vec2 cells = vec2(_PixelCount, _PixelCount * screen.y / screen.x);
	vec2 cell = floor(uv * cells);
	if (_Shatter > 0.0) {
		cell += floor((vec2(hash(cell + floor(TIME * 8.0)), hash(cell.yx + floor(TIME * 8.0))) - 0.5) * _Shatter);
	}
	uv = (cell + 0.5) / cells;
	vec2 ca = (uv - 0.5) * chromatic_aberration * 0.01;
	vec3 col;
	col.r = texture(screen_texture, uv + ca).r;
	col.g = texture(screen_texture, uv).g;
	col.b = texture(screen_texture, uv - ca).b;
	if (_Invert) {
		col = vec3(1.0) - col;
	}
	col *= _Filter.rgb;
	float d = distance(SCREEN_UV, vec2(0.5));
	col *= 1.0 - vignette_intensity * smoothstep(0.3, 0.85, d) * 2.0;
	COLOR = vec4(col, 1.0);
}
