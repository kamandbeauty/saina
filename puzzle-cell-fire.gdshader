shader_type canvas_item;
render_mode unshaded, blend_mix;

// Current board mask and geometry. R = hit present; G = delay in seconds,
 // normalized by delay_range. All art below samples one continuous field.
uniform sampler2D heat_grid : filter_nearest, repeat_disable;
uniform vec2 grid_count = vec2(10.0, 9.0);
uniform vec2 paint_origin = vec2(0.0);
uniform vec2 paint_extent = vec2(457.5, 411.5);
uniform vec2 center_px = vec2(228.75,205.75);
uniform vec2 half_plume = vec2(228.75,205.75);
uniform float cell_step = 46.0;
uniform float tile_px = 43.5;
uniform float elapsed = 0.0;
uniform float delay_range = 0.001;
uniform float burn_seconds = 0.36;
uniform float radius_px = 0.0;
uniform float phase = 0.0;
uniform float wide_wave = 0.0;

float grit(vec2 p) {
	vec2 f = fract(p * vec2(124.27, 445.83));
	f += dot(f, f + 37.09);
	return fract(f.x * f.y);
}

float cells(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(grit(i), grit(i + vec2(1.0, 0.0)), f.x),
		mix(grit(i + vec2(0.0, 1.0)), grit(i + vec2(1.0)), f.x), f.y);
}

float turbulence(vec2 p) {
	mat2 turn = mat2(vec2(1.71, 1.23), vec2(-1.23, 1.71));
	float n = 0.56 * cells(p);
	p = turn * p + 12.30;
	n += 0.28 * cells(p);
	p = turn * p + 17.30;
	return n + 0.16 * cells(p);
}

float active_strength(vec2 addr) {
	if (any(greaterThanEqual(addr, grid_count)) || any(lessThan(addr, vec2(0.0)))) {
		return 0.0;
	}
	vec4 hit = texture(heat_grid, (addr + 0.5) / grid_count);
	float age = (elapsed - hit.g * delay_range) / burn_seconds;
	return step(0.5, hit.r) * smoothstep(0.0, 0.045, age) * (1.0 - smoothstep(0.82, 1.0, age));
}

void fragment() {
	vec2 pixel = paint_origin + UV * paint_extent;
	vec2 address = floor(pixel / cell_step);
	vec2 local = pixel - cell_step * address;
	float mask = active_strength(address);
	// A strip between two burning tiles is part of the one visual blast.
	// An external gutter, orphan corner or a gap at a hole may not pick up fire.
	if (local.x >= tile_px - 0.015) {
		mask = min(mask, active_strength(address + vec2(1.0,0.0)));
	}
	if (local.y >= tile_px - 0.015) {
		mask = min(mask, active_strength(address + vec2(0.0,1.0)));
	}
	if (local.x >= tile_px - 0.015 && local.y >= tile_px - 0.015) {
		mask = min(mask, active_strength(address + vec2(1.0,1.0)));
	}
	vec2 relative = pixel - center_px;
	float distance_px = length(relative);
	if (mask <= 0.001 || (radius_px > 0.0 && distance_px > radius_px)) {
		discard;
	}
	float radial_clip = radius_px > 0.0 ? 1.0 - smoothstep(radius_px - 1.5, radius_px, distance_px) : 1.0;
	vec2 p = relative / half_plume;
	// Shared phase, not per-cell turbulence. Late hits expose the same travelling
	// fire/smoke field as the rest of the blast, only their alpha opens later.
	float t = clamp(elapsed / (burn_seconds + delay_range * 0.72), 0.0, 1.0);
	float open = 1.0 - pow(1.0 - t, 3.8);
	float wave = mix(0.84, 0.90, wide_wave);
	float spread = 0.06 + wave * open;
	float vertical_lift = smoothstep(0.0, 0.8, t);
	vec2 hot_pos = p + vec2(0.0, 0.11 * vertical_lift);
	vec2 soot_pos = p + vec2(-0.035 * t, 0.24 * vertical_lift);
	float d = length(hot_pos * vec2(1.0, 1.08));
	float smoke_d = length(soot_pos * vec2(0.97, 1.03));
	float angle = atan(hot_pos.y + 0.0001, hot_pos.x);
	float warp = turbulence(vec2(phase, 0.0) + hot_pos * vec2(4.6, 3.8) + vec2(0.0, 2.7 * t));
	float curls = turbulence(vec2(0.0, phase) + hot_pos * vec2(10.0, 7.8)
		+ vec2(warp * 1.3, 5.2 * t + warp * 1.9));
	float flame_shape = spread - d + (warp - 0.51) * 0.39
		+ (curls - 0.53) * 0.18 + sin(angle * 9.0 + warp * 14.0 - t * 9.0) * 0.045;
	float lip = 1.0 - smoothstep(0.78, 0.996, max(abs(p.x), abs(p.y)));
	float early = smoothstep(0.0, 0.035, t);
	float fire_life = early * (1.0 - smoothstep(0.31, 0.82, t));
	float flames = smoothstep(-0.055, 0.14, flame_shape)
		* (0.50 + 0.50 * smoothstep(0.23, 0.65, curls));
	float hot_curve = clamp(0.54 + flame_shape * 0.62 + (curls - 0.52) * 1.56
		+ (warp - 0.55) * 0.53 - t * 0.32, 0.0, 1.0);
	float pocket = max(0.0, 0.90 - d / max(spread, 0.07));
	hot_curve = min(1.0, hot_curve + pocket * (1.0 - smoothstep(0.19, 0.38, t)) * 0.22);
	vec3 ember = vec3(0.23, 0.034, 0.022);
	vec3 red_orange = vec3(0.93, 0.184, 0.020);
	vec3 orange = vec3(1.0, 0.48, 0.048);
	vec3 yellow = vec3(1.0, 0.78, 0.23);
	vec3 cream = vec3(1.0, 0.95, 0.75);
	vec3 pigment = mix(ember, red_orange, smoothstep(0.07, 0.37, hot_curve));
	pigment = mix(pigment, orange, smoothstep(0.30, 0.66, hot_curve));
	pigment = mix(pigment, yellow, smoothstep(0.55, 0.82, hot_curve));
	pigment = mix(pigment, cream, smoothstep(0.76, 0.98, hot_curve));

	float smoke_noise = turbulence(soot_pos * 5.2 + vec2(phase * 0.71, t * 2.1));
	float puff = 0.18 + open * 0.57 - smoke_d + (smoke_noise - 0.49) * 0.42;
	float rolling_smoke = smoothstep(-0.08, 0.24, puff) * smoothstep(0.11, 0.48, smoke_noise);
	float soot_a = rolling_smoke * smoothstep(0.11, 0.34, t)
		* (1.0 - smoothstep(0.48, 1.0, t)) * mix(0.57, 0.47, wide_wave);
	vec3 soot = mix(vec3(0.14, 0.087, 0.085), vec3(0.41, 0.29, 0.25), smoothstep(0.35, 0.71, smoke_noise));
	float flame_a = flames * fire_life * mix(0.94, 0.90, wide_wave);
	float overall = flame_a + soot_a * (1.0 - flame_a);
	vec3 shaded = (pigment * flame_a + soot * soot_a * (1.0 - flame_a)) / max(overall, 0.0001);
	COLOR = vec4(shaded, overall * lip * mask * radial_clip);
}
