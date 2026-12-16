// The cover of the Flow (D53, tcs:R9): one shader for every Transition that is only data. `progress` goes from 0
// (nothing covered) to 1 (the screen shut), and each pixel is covered when `progress` passes its place in the order of
// the mask: the "80% of the problem with 20% of the effects" of the author (2026-12-16). The masks:
//   0 none     the whole cover at once, by its opacity: the fade, and the cut (no time)
//   1 linear   a wipe that travels along `direction`
//   2 radial   from the edges to `center`: the iris (aspect 1) and the eye (a flat ellipse, aspect < 1)
//   3 split    from both ends of the axis of `direction` to the middle: the stage curtain
//   4 angle    around `center`, clockwise from twelve o'clock: the clock
//   5 pattern  `count` stripes across `direction`, each wiping on its own: the blinds
//   6 noise    cells in a seeded order: the dissolve
//   7 image    the grey of an image of the module, black first: any drawing
//   8 slide    the cover itself slides in along `direction`, its look moving with it
shader_type canvas_item;

uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform int mask = 0;
uniform vec4 tint : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform vec2 direction = vec2(-1.0, 0.0);
uniform vec2 center = vec2(0.5, 0.5);
uniform float aspect = 1.0;
uniform float edge = 0.04;
uniform float count = 8.0;
uniform float cells = 24.0;
uniform bool has_look = false;
uniform sampler2D look : hint_default_white;
uniform sampler2D grey : hint_default_black;

float noise(vec2 cell) {
	return fract(sin(dot(cell, vec2(12.9898, 78.233))) * 43758.5453);
}

// Where a pixel is in the order of the mask: 0 covered first, 1 last.
float order(vec2 uv, float ratio) {
	vec2 p = uv - 0.5;
	vec2 d = normalize(direction);
	float reach = 0.5 * (abs(d.x) + abs(d.y));
	if (mask == 1 || mask == 8) {
		return clamp((dot(p, d) / reach + 1.0) * 0.5, 0.0, 1.0);
	}
	if (mask == 2) {
		vec2 q = (uv - center) * vec2(ratio, 1.0) / vec2(1.0, max(aspect, 0.01));
		vec2 far = max(center, 1.0 - center) * vec2(ratio, 1.0) / vec2(1.0, max(aspect, 0.01));
		return clamp(1.0 - length(q) / length(far), 0.0, 1.0);
	}
	if (mask == 3) {
		return clamp(1.0 - abs(dot(p, d)) / reach, 0.0, 1.0);
	}
	if (mask == 4) {
		vec2 q = (uv - center) * vec2(ratio, 1.0);
		return mod(atan(q.x, -q.y) / 6.28318530718 + 1.0, 1.0);
	}
	if (mask == 5) {
		return fract((dot(p, d) / reach + 1.0) * 0.5 * count);
	}
	if (mask == 6) {
		return noise(floor(uv * vec2(cells * ratio, cells)));
	}
	if (mask == 7) {
		return texture(grey, uv).r;
	}
	return 0.0;
}

void fragment() {
	float ratio = SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	float shown;
	vec2 look_uv = UV;
	if (mask == 0) {
		shown = progress;
	} else if (mask == 8) {
		shown = step(order(UV, ratio), progress);
		look_uv = UV - normalize(direction) * (1.0 - progress);
	} else {
		float soft = max(edge, 0.0001);
		shown = clamp((progress * (1.0 + soft) - order(UV, ratio)) / soft, 0.0, 1.0);
	}
	vec4 color = tint;
	if (has_look) {
		color *= texture(look, look_uv);
	}
	COLOR = vec4(color.rgb, color.a * shown);
}
