shader_type canvas_item;
render_mode unshaded;

// Keep the paper grain fixed to the leaf when the player drags or scales the book.
uniform bool portrait = false;
uniform bool turning = false;
varying vec2 point;

void vertex() {
	point = VERTEX;
}

float hash(vec2 p) {
	vec3 q = fract(p.xyx * vec3(0.1031, 0.1030, 0.0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float wash(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(vec2(0.0), vec2(1.0), fract(p));
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x),
		mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	vec3 base = COLOR.rgb;
	float grain = hash(floor(point)) - 0.5;
	if (base.b > base.r) {
		// Dyed leather under the stacked pages.
		COLOR.rgb = vec3(0.55, 0.235, 0.155) * base.b + grain * 0.055;
	} else if (base.r > 0.64 && base.g > 0.48) {
		vec2 edge = portrait ? vec2(224.0, 508.0) - abs(point - vec2(224.0, 508.0))
			: vec2(234.0, 326.0) - abs(vec2(abs(point.x - 544.0) - 234.0, point.y - 676.0));
		float cloud = wash(point / 74.0);
		float tide = wash(point / 19.0) * 0.62 + wash(point / 5.5) * 0.38;
		float d = min(edge.x, edge.y) + (tide - 0.5) * 36.0 + (cloud - 0.5) * 41.0;
		float wear = turning ? 0.1 : 1.0 - smoothstep(0.0, 66.0, d);
		float fiber = hash(floor(point * vec2(0.17, 1.0))) - 0.5;
		float foxing = smoothstep(0.73, 0.9, tide) * (0.6 + wear);
		float age = 0.17 * wear + 0.15 * foxing + 0.1 * (0.65 - cloud) + 0.09 * (0.5 - tide);
		COLOR.rgb = base * vec3(1.04, 0.96, 0.86) - vec3(0.65, 1.0, 0.92) * age
			+ grain * 0.072 + fiber * 0.041;
	}
}
