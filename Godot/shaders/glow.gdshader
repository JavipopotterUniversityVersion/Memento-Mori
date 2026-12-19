// Port de GlowShader.shadergraph: color HDR emisivo (la luna). Con glow activo en el WorldEnvironment da el bloom.
shader_type spatial;
render_mode unshaded;

uniform vec4 _Color : source_color = vec4(1.0);
uniform float intensity = 22.36;
uniform sampler2D _MainTex : source_color, hint_default_white;

void fragment() {
	ALBEDO = _Color.rgb * texture(_MainTex, UV).rgb * intensity;
}
