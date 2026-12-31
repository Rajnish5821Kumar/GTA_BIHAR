shader_type spatial;
uniform sampler2D waves : hint_normal, repeat_enable, filter_linear_mipmap;
uniform vec3 deep : source_color = vec3(0.1, 0.15, 0.12);
uniform vec3 shallow : source_color = vec3(0.2, 0.24, 0.2);
varying vec2 w;

void vertex() {
	w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	vec2 a = texture(waves, w / 17.0 + vec2(TIME * 0.02, TIME * 0.008)).rg;
	vec2 b = texture(waves, w / 6.0 - vec2(TIME * 0.03, TIME * -0.015)).rg;
	NORMAL_MAP = vec3((a + b) * 0.5, 1.0);
	NORMAL_MAP_DEPTH = 0.7;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = mix(deep, shallow, rim);
	ROUGHNESS = 0.22;
	SPECULAR = 0.35;
}
