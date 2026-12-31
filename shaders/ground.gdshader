shader_type spatial;
// World-aligned surface with broken-up tiling and optional patches of a second texture.
uniform sampler2D tex : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D tex_n : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D tex2 : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec3 tint : source_color = vec3(1.0);
uniform float scale = 4.0;
uniform float patches = 0.0;
uniform float vary = 0.35;
uniform float rough = 0.95;
varying vec2 w;

void vertex() {
	w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	float big = texture(noise, w / 130.0).r;
	float mid = texture(noise, w / 31.0).r;
	vec3 c = mix(texture(tex, w / scale).rgb, texture(tex, w.yx / (scale * 2.7)).rgb, 0.2 + 0.4 * mid);
	float k = smoothstep(0.58, 0.8, big * 0.6 + mid * 0.45) * patches;
	c = mix(c, texture(tex2, w / 3.3).rgb * vec3(0.78, 0.76, 0.74), k);
	ALBEDO = c * tint * (1.0 - vary * 0.5 + vary * mid);
	NORMAL_MAP = texture(tex_n, w / scale).rgb;
	NORMAL_MAP_DEPTH = 0.8;
	ROUGHNESS = rough;
	SPECULAR = 0.25;
}
