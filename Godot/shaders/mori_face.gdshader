// Port de FaceShader.shadergraph (URP Lit): la cara de Mori se compone multiplicando
// las texturas de cejas, ojos y boca, y encima las pupilas (verdes) recortadas a la zona
// blanca de los ojos. _R_Rot/_L_Rot mueven cada pupila (MoveEyes en ClausController).
// Se trabaja en UV y colores como en Unity (V invertida y valores sRGB de las texturas).
shader_type spatial;

uniform sampler2D eyes : filter_linear, repeat_enable;
uniform sampler2D eyebrows : filter_linear, repeat_enable;
uniform sampler2D mouth : filter_linear, repeat_enable;
uniform sampler2D pupils : filter_linear, repeat_enable;
uniform float r_rot = -0.48;
uniform float l_rot = 1.19;
uniform bool custom_eye_color = false;
uniform vec4 eye_color : source_color = vec4(0.0, 0.0, 0.0, 1.0);

vec2 rotate_uv(vec2 uv, vec2 center, float r) {
	uv -= center;
	float s = sin(r);
	float c = cos(r);
	return vec2(uv.x * c + uv.y * s, -uv.x * s + uv.y * c) + center;
}

vec3 tex(sampler2D t, vec2 unity_uv) {
	return texture(t, vec2(unity_uv.x, 1.0 - unity_uv.y)).rgb;
}

vec3 replace_color(vec3 col, vec3 from, vec3 to, float range) {
	return distance(from, col) <= range ? to : col;
}

void fragment() {
	vec2 uv = vec2(UV.x, 1.0 - UV.y);
	vec3 face = tex(eyebrows, uv) * tex(eyes, uv) * tex(mouth, uv);

	vec2 uv_r = rotate_uv(uv, vec2(0.0), 0.01 * r_rot);
	vec2 offset = vec2(1.6, 16.7) * 0.01;
	vec2 uv_l = rotate_uv(uv, vec2(0.33, 0.38), 1.48) + offset;
	uv_l = rotate_uv(uv_l, offset, -0.01 * l_rot);
	vec3 pup = tex(pupils, uv_r) * tex(pupils, uv_l);
	pup = replace_color(pup, vec3(0.0), vec3(1.0), 0.29);

	float mask = distance(vec3(0.80784, 0.79608, 0.80784), face) <= 0.13 ? 1.0 : 0.0;
	vec3 eye_layer = replace_color(mask * pup, vec3(0.0), vec3(1.0), 0.0);
	if (custom_eye_color) {
		eye_layer = replace_color(eye_layer, vec3(0.4902, 0.99608, 0.54902), eye_color.rgb, 0.8);
	}
	vec3 srgb = face * eye_layer;
	// Las texturas se leen en sRGB; se pasan a lineal para la iluminación.
	ALBEDO = mix(srgb / 12.92, pow((srgb + 0.055) / 1.055, vec3(2.4)), step(0.04045, srgb));
	ROUGHNESS = 0.5;
	METALLIC = 0.0;
}
