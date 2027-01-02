shader_type spatial;
// Paints a cat's markings flat on its fur, so none of them bulge.

uniform vec3 fur : source_color;
uniform vec3 marks : source_color;
uniform vec3 pale : source_color;
// Looks.PATTERNS: 2 stripes, 3 patches, 5 tabby, 6 tuxedo, 7 sialata.
uniform int pattern;
// 0 body, 1 head, 2 tail, 3 back leg, 4 front leg, 5 muzzle.
uniform int part;

varying vec3 at;

void vertex() {
	at = VERTEX;
}

// A stroke from a to b that thins out at both ends.
float stroke(vec3 p, vec3 a, vec3 b, float width) {
	a = normalize(a);
	b = normalize(b);
	float along = clamp(dot(p - a, b - a) / dot(b - a, b - a), 0.0, 1.0);
	float thick = width * sqrt(max(4.0 * along * (1.0 - along), 0.0));
	return 1.0 - smoothstep(thick - 0.012, thick + 0.012, distance(p, normalize(mix(a, b, along))));
}

// A patch with a wavy edge.
float patch_at(vec3 p, vec3 middle, float size) {
	float wave = sin(p.x * 31.0 + p.y * 23.0) + sin(p.z * 37.0 - p.y * 29.0);
	return 1.0 - smoothstep(-0.003, 0.003, distance(p, middle) - size - wave * 0.006);
}

vec3 body() {
	// The pill lies on its side: y runs from tail to head, -z is up.
	float around = atan(at.x, -at.z);
	float down = abs(around);
	float side = sign(around);
	if (pattern == 3) {
		float spot = max(patch_at(at, vec3(0.1, -0.12, -0.1), 0.115), patch_at(at, vec3(-0.11, 0.07, -0.08), 0.1));
		return mix(fur, marks, max(spot, patch_at(at, vec3(-0.06, -0.24, -0.06), 0.06)));
	}
	if (pattern == 2) {
		// Three that start on the back and thin out down the sides.
		float band = abs(mod(at.y + 0.16 + 0.02 * sin(down * 2.0), 0.11) - 0.055);
		float thick = 0.022 * (1.0 - smoothstep(0.5, 2.0, down));
		float there = step(-0.16, at.y) * step(at.y, 0.17) * step(0.001, thick);
		return mix(fur, marks, there * (1.0 - smoothstep(thick - 0.003, thick + 0.003, band)));
	}
	if (pattern == 6) {
		// White from below, climbing toward the chest, and a warm tinge above it.
		float edge = 1.95 - 0.75 * smoothstep(0.0, 0.24, at.y) + 0.13 * sin(at.y * 24.0 + side) + 0.06 * sin(at.y * 51.0);
		float warm = smoothstep(0.7, 1.7, down) * (1.0 - smoothstep(-0.1, 0.12, at.y));
		return mix(fur + vec3(0.07, 0.03, 0.008) * warm, marks, smoothstep(edge - 0.05, edge + 0.05, down));
	}
	if (pattern == 7) {
		// White, with a big patch over the left of the back and another on the right hip.
		float ragged = 0.1 * sin(around * 5.0 + at.y * 30.0) + 0.025 * sin(around * 19.0 - at.y * 60.0);
		float left = length(vec2((around - 0.85) / 1.2, (at.y + 0.1) / 0.18));
		float right = length(vec2((around + 1.3) / 0.8, (at.y + 0.17) / 0.14));
		float dark = 1.0 - smoothstep(0.96, 1.04, min(left, right) + ragged);
		// A white lick across the left thigh.
		float lick = abs(around - 1.6 - 3.5 * (at.y + 0.17)) / 0.1 + pow((at.y + 0.17) / 0.07, 2.0);
		dark *= smoothstep(0.8, 1.2, lick);
		return mix(pale, mix(fur, marks, 0.45 * (1.0 - smoothstep(0.0, 1.4, down))), dark);
	}
	vec3 color = mix(pale, fur, 1.0 - 0.5 * smoothstep(1.7, 2.8, down));
	// Wandering lines, different on each side, broken up where a slow wave dips.
	float drift = at.y + 0.022 * sin(down * 2.6 + at.y * 17.0 + side) - 0.03 * down + 0.02 * side;
	float line = sin(drift * 82.0 + 0.9 * sin(at.y * 23.0 + side * 2.0));
	float gaps = sin(down * 4.3 + at.y * 27.0 + side * 1.3);
	float low = smoothstep(1.5, 2.6, down);
	color = mix(color, marks, 0.8 * smoothstep(0.1, 0.55, line + 0.45 * gaps - 0.2 - 1.2 * low));
	return mix(color, marks, 0.6 * (1.0 - smoothstep(0.15, 1.0, down)));
}

vec3 head() {
	vec3 p = normalize(at);
	vec3 half_face = vec3(abs(p.x), p.yz);
	if (pattern == 3) {
		return mix(fur, marks, patch_at(at, vec3(0.09, 0.08, 0.11), 0.085));
	}
	if (pattern == 6) {
		// Chin, whisker pads and cheeks; the nose stays dark.
		float cheeks = 0.02 - 0.5 * half_face.x + 0.03 * sin(p.x * 14.0);
		float white = (1.0 - smoothstep(cheeks - 0.03, cheeks + 0.03, p.y)) * smoothstep(0.05, 0.2, p.z);
		return mix(fur, marks, white * smoothstep(0.16, 0.2, distance(p, normalize(vec3(0.03, 0.02, 1.0)))));
	}
	if (pattern == 7) {
		// A dark mask, brown between the ears and at the back of the head.
		float brown = 0.7 - 0.7 * smoothstep(0.1, 0.95, distance(half_face, normalize(vec3(0.0, 0.9, 0.35))));
		vec3 color = mix(marks, fur, max(brown, 0.8 * smoothstep(0.0, 0.8, -p.z)));
		// White under the jaw and on the whisker pads, more of it on the left.
		float jaw = -0.12 - 0.75 * half_face.x + 0.12 * smoothstep(0.0, 0.2, p.x) + 0.025 * sin(p.x * 17.0);
		float white = 1.0 - smoothstep(jaw - 0.03, jaw + 0.03, p.y);
		// The streak that climbs past the nose to the left eye.
		white = max(white, stroke(p, vec3(0.3, -0.25, 0.92), vec3(0.13, 0.5, 0.86), 0.075));
		return mix(color, pale, white);
	}
	float lines = stroke(p, vec3(0.0, 0.95, 0.32), vec3(0.0, 0.6, 0.8), 0.05);
	lines = max(lines, stroke(half_face, vec3(0.3, 0.93, 0.25), vec3(0.14, 0.58, 0.8), 0.05));
	if (pattern == 2) {
		return mix(fur, marks, lines);
	}
	vec3 color = mix(fur, pale, 0.75 * (1.0 - smoothstep(0.3, 0.42, distance(half_face, normalize(vec3(0.43, 0.25, 0.87))))));
	color = mix(color, pale, 0.4 * (1.0 - smoothstep(0.3, 0.6, distance(p, normalize(vec3(0.0, -0.35, 0.94))))));
	// The dark back carries on over the crown.
	color = mix(color, marks, 0.6 * smoothstep(0.75, 0.98, dot(p, normalize(vec3(0.0, 0.75, -0.65)))));
	lines = max(lines, stroke(half_face, vec3(0.52, 0.8, 0.35), vec3(0.34, 0.56, 0.76), 0.04));
	lines = max(lines, stroke(half_face, vec3(0.66, 0.2, 0.72), vec3(0.98, 0.2, 0.0), 0.05));
	lines = max(lines, stroke(half_face, vec3(0.62, -0.12, 0.77), vec3(0.95, -0.25, 0.15), 0.045));
	return mix(color, marks, 0.85 * lines);
}

vec3 tail() {
	if (pattern == 7) {
		return mix(mix(fur, marks, 0.5), marks, smoothstep(-0.2, 0.0, at.y));
	}
	float dark = smoothstep(0.145, 0.155, at.y);
	if (pattern == 5) {
		dark = max(dark, smoothstep(0.1, 0.4, sin(at.y * 88.0)) * 0.85);
	}
	return mix(fur, marks, dark);
}

void fragment() {
	vec3 color;
	if (part == 0) {
		color = body();
	} else if (part == 1) {
		color = head();
	} else if (part == 2) {
		color = tail();
	} else if (part == 5) {
		// The black of the nose runs down over the right of the muzzle.
		float nose = distance(at.xy, vec2(-0.016, 0.045)) + 0.003 * sin(at.x * 120.0);
		color = mix(marks, pale, smoothstep(0.04, 0.045, nose));
	} else if (pattern == 7 && part == 4) {
		// White, but for a dark patch above the paw.
		float cuff = abs(at.y - 0.008 - 0.006 * sin(at.x * 50.0));
		color = mix(marks, pale, smoothstep(0.019, 0.023, cuff));
	} else if (pattern == 7) {
		// Brown at the thigh, dark below it, white toes.
		color = mix(marks, fur, smoothstep(0.0, 0.05, at.y));
		color = mix(pale, color, smoothstep(-0.03, -0.024, at.y + 0.006 * sin(at.x * 60.0)));
	} else if (pattern == 6) {
		float sock = (part == 4 ? 0.02 : -0.022) + 0.006 * sin(at.x * 60.0);
		color = mix(marks, fur, smoothstep(sock - 0.003, sock + 0.003, at.y));
	} else {
		color = mix(fur, marks, 0.7 * smoothstep(0.1, 0.5, sin(at.y * 110.0 + at.x * 12.0 + 1.0)) * step(-0.03, at.y));
	}
	ALBEDO = color;
	ROUGHNESS = 0.85;
}
