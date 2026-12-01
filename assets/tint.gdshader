shader_type canvas_item;
uniform float angle = 0.0;
void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	vec3 axis = normalize(vec3(1.0));
	vec3 shifted = tex.rgb * cos(angle) + cross(axis, tex.rgb) * sin(angle) + axis * dot(axis, tex.rgb) * (1.0 - cos(angle));
	COLOR = vec4(clamp(shifted, vec3(0.0), vec3(1.0)), COLOR.a);
}
