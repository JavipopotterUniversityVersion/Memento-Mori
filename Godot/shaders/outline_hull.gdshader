// Port de OutlineShader.shadergraph: contorno por "inverted hull" (se usa como next_pass).
shader_type spatial;
render_mode unshaded, cull_front;

uniform vec4 _OutlineColor : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float _Thickness = 0.02;

void vertex() {
	VERTEX += NORMAL * _Thickness;
}

void fragment() {
	ALBEDO = _OutlineColor.rgb;
}
