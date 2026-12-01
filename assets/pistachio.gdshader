shader_type canvas_item;
varying vec4 tint;
void vertex() {
	tint = COLOR;
}
void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	// Change only pink frosting. Preserve pastry, sprinkles, highlights and alpha.
	float pink = smoothstep(0.035, 0.19, min(tex.r - tex.g, tex.b - tex.g));
	vec3 pistachio = vec3(tex.b * 0.76, tex.r, tex.g * 0.85);
	COLOR = vec4(mix(tex.rgb, pistachio, pink), tex.a) * tint;
}
