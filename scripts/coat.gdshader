shader_type spatial;
// Paints a cat's markings flat on its fur, so none of them bulge.

uniform vec3 fur : source_color;
uniform vec3 marks : source_color;
uniform vec3 pale : source_color;
// Looks.PATTERNS: 2 stripes, 3 patches, 5 tabby.
uniform int pattern;
// 0 body, 1 head, 2 tail, 3 leg.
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
	} else {
		color = mix(fur, marks, 0.7 * smoothstep(0.1, 0.5, sin(at.y * 110.0 + at.x * 12.0 + 1.0)) * step(-0.03, at.y));
	}
	ALBEDO = color;
	ROUGHNESS = 0.85;
}
