shader_type canvas_item;

varying vec4 canvas_tint;

void vertex() {
	canvas_tint = COLOR;
}

void fragment() {
	vec4 cocoa = texture(TEXTURE, UV);
	// The raised filling is magenta; the warm cocoa cast and white shine stay intact.
	float magenta = smoothstep(-0.02, 0.18, cocoa.b - cocoa.g)
		* smoothstep(0.06, 0.26, cocoa.r - cocoa.g);
	vec3 cherry = vec3(min(1.0, cocoa.r * 1.08), cocoa.g * 0.40, cocoa.b * 0.27);
	COLOR = vec4(mix(cocoa.rgb, cherry, magenta), cocoa.a) * canvas_tint;
}
