// Port de Outline.shadergraph (SpriteOutlineMat) para Sprite3D con region.
// mori_sprite.gd asigna sprite_texture cada vez que cambia el frame.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_prepass_alpha;

uniform sampler2D sprite_texture : source_color, filter_linear_mipmap;
uniform vec4 _Color : source_color = vec4(1.0);
uniform float _Thickness = 0.0015;
uniform float _Mult = 2.68;

void fragment() {
	vec4 base = texture(sprite_texture, UV);
	float a = 0.0;
	vec2 o = vec2(_Thickness, _Thickness * float(textureSize(sprite_texture, 0).x) / float(textureSize(sprite_texture, 0).y));
	a += texture(sprite_texture, UV + vec2(o.x, 0.0)).a;
	a += texture(sprite_texture, UV - vec2(o.x, 0.0)).a;
	a += texture(sprite_texture, UV + vec2(0.0, o.y)).a;
	a += texture(sprite_texture, UV - vec2(0.0, o.y)).a;
	float outline = clamp(a, 0.0, 1.0) * (1.0 - base.a);
	vec3 col = mix(base.rgb * COLOR.rgb, _Color.rgb * _Mult, outline);
	ALBEDO = col;
	ALPHA = max(base.a, outline) * COLOR.a;
	ALPHA_SCISSOR_THRESHOLD = 0.1;
}
