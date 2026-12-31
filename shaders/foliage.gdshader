shader_type spatial;
render_mode cull_disabled;
// Leaf and grass cards: soft normals, wind and vertex-colour shading.
uniform sampler2D tex : source_color, repeat_disable, filter_linear_mipmap;
uniform vec3 tint : source_color = vec3(1.0);
uniform float sway = 0.06;
varying vec3 soft_normal;

void vertex() {
	vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float bend = sway * UV2.x;
	VERTEX.x += sin(TIME * 1.6 + at.x * 0.35 + at.z * 0.2) * bend;
	VERTEX.z += sin(TIME * 1.1 + at.z * 0.4) * bend * 0.7;
	soft_normal = normalize((MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec4 c = texture(tex, UV);
	ALBEDO = c.rgb * tint * COLOR.rgb;
	ALPHA = clamp(c.a * 1.5, 0.0, 1.0);
	ALPHA_SCISSOR_THRESHOLD = 0.45;
	NORMAL = soft_normal;
	ROUGHNESS = 0.9;
	SPECULAR = 0.1;
}
