shader_type canvas_item;
render_mode unshaded;

uniform sampler2D heat_grid : filter_nearest, repeat_disable;
uniform vec2 grid_count = vec2(10.0, 9.0);
uniform vec2 board_px = vec2(457.5, 411.5);
uniform float cell_step = 46.0;
uniform float tile_px = 43.5;
uniform float elapsed = 0.0;
uniform float delay_range = 1.0;
uniform float burn_seconds = 0.36;

// Cheap two-octave turbulence; evaluated only inside a currently heated cell.
float hash2(vec2 point) {
	vec3 p = fract(vec3(point.xyx) * 0.1031);
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

float noise2(vec2 p) {
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	vec2 i = floor(p);
	return mix(mix(hash2(i), hash2(i + vec2(1.0, 0.0)), f.x),
		mix(hash2(i + vec2(0.0, 1.0)), hash2(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec2 p = UV * board_px;
	vec2 address = floor(p / cell_step);
	vec2 offset = p - address * cell_step;
	// Explicit early discard even in an enabled cell's interval: the 2.5 px
	// spacing is not part of that cell and must remain unpainted.
	if (any(greaterThanEqual(address, grid_count)) ||
			any(greaterThanEqual(offset, vec2(tile_px)))) {
		discard;
	}
	vec4 hit = texture(heat_grid, (address + 0.5) / grid_count);
	float t = (elapsed - hit.g * delay_range) / burn_seconds;
	if (hit.r < .5 || t <= 0.0 || t >= 1.0) {
		discard;
	}

	vec2 box = offset / tile_px;
	// Round to the silhouette of the game's tile border. This is purely an
	// inward feather; it does not extend into a gutter or another cell.
	vec2 q = abs(box - 0.5) - 0.385;
	float rounded = length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - 0.115;
	if (rounded >= 0.0) {
		discard;
	}
	float edge = 1.0 - smoothstep(-0.027, 0.0, rounded);
	float rise = smoothstep(0.0, 0.135, t);
	float falloff = 1.0 - smoothstep(0.65, 1.0, t);
	float hot = rise * (1.0 - smoothstep(0.55, 0.94, t));
	float living = rise * falloff;
	float h = 1.0 - box.y;
	float column = box.x;
	float seed = hit.b * 17.0;
	float flicker_time = elapsed * 18.0 + seed;
	// Flame tips and interior have independently upward scrolling noise.
	float tremor = noise2(vec2(column * 6.5 + seed, -h * 5.2 + flicker_time));
	float lick = noise2(vec2(column * 13.5 + seed * 0.7, -h * 9.0 + flicker_time * 1.28));
	float lane = 0.5 + 0.5 * sin(column * 22.0 + seed + tremor * 4.1);
	float peak = (0.33 + 0.31 * lane + 0.30 * tremor) * (0.46 + 0.49 * hot);
	float veil = peak + (lick - 0.51) * 0.17;
	float flame = 1.0 - smoothstep(veil - 0.15, veil + 0.035, h);
	float inner = 1.0 - smoothstep(veil * 0.28, veil * 0.97, h + (1.0 - lick) * 0.082);
	float bars = smoothstep(0.35, 0.84, tremor * 0.46 + lick * 0.54);

	vec3 lower = mix(vec3(0.25, 0.095, 0.045), vec3(0.63, 0.20, 0.057), bars);
	float foundation = (1.0 - smoothstep(0.045, 0.34 + tremor * .064, h)) * living;
	float magma = (1.0 - smoothstep(0.009, 0.067, abs(h - .060 - tremor * .024))) * hot;
	float altitude_smoke = smoothstep(0.29, 0.61, h) * (1.0 - smoothstep(0.79, 0.99, h));
	float smoke = altitude_smoke * smoothstep(0.34, 0.86, tremor * .72 + lick * .28) *
		smoothstep(0.15, 0.37, t) * falloff * 0.44;
	vec3 smoke_rgb = mix(vec3(0.24, 0.18, 0.24), vec3(0.44, 0.34, 0.34), tremor);
	vec3 orange = mix(vec3(0.78, 0.125, 0.026), vec3(1.0, 0.44, 0.082), 0.25 + .75 * inner);
	vec3 flame_rgb = mix(orange, vec3(1.0, 0.91, 0.59), pow(inner, 2.45) * .96);
	float burn = hot * flame * (.68 + inner * .30 + bars * .095);
	float ember = smoothstep(0.83, 0.96, lick) * smoothstep(.17, .37, h) *
		(1.0 - smoothstep(.58, .86, h)) * (.24 + hot * 0.42) * living;
	vec3 color = mix(lower, smoke_rgb, smoke * (1.0 - foundation));
	color = mix(color, flame_rgb, burn);
	color = mix(color, vec3(1.0, .83, .48), clamp(magma * .63 + ember, 0.0, 1.0));
	float opacity = max(smoke, max(foundation * .70, max(burn, ember)));
	COLOR = vec4(color, edge * opacity);
}
