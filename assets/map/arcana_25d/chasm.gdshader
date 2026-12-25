shader_type spatial;
render_mode unshaded, cull_disabled;

uniform vec3 lip : source_color = vec3(0.24, 0.26, 0.33);
uniform vec3 abyss : source_color = vec3(0.022, 0.018, 0.042);
uniform vec3 mist : source_color = vec3(0.075, 0.070, 0.135);
uniform float floor_y;
uniform bool mask_ascent;
uniform vec2 sky_x_bounds;
uniform float sky_start_z;
uniform bool corner;
varying vec3 world;

float grain(vec2 p) {
	vec3 h = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	h += dot(h, h.yzx + 33.33);
	return fract((h.x + h.y) * h.z);
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// Resolve perpendicular corner overlaps consistently.
	VERTEX.y += abs(MODEL_MATRIX[0].z) * 0.008;
}

void fragment() {
	if (abs(world.y - floor_y) > 0.25 ||
			(mask_ascent && world.x >= sky_x_bounds.x && world.x <= sky_x_bounds.y && world.z < sky_start_z)) {
		discard;
	}
	vec2 p = floor(world.xz * 16.0) / 16.0;
	float fleck = grain(p);
	float stone = grain(floor(p * 1.65));
	float edge = abs(UV.y - 0.5) * 2.0;
	if (corner) {
		edge = min(edge, abs(UV.x - 0.5) * 2.0);
	}
	float d = edge + (stone - 0.5) * 0.135 + (fleck - 0.5) * 0.043;
	float haze = sin(p.x * 1.8 + p.y * 2.2 + TIME * 0.42) * 0.12 + 0.2;
	vec3 color = mix(abyss, mist, haze + edge * 0.25);
	// Recessed rock face, fractured cap and ink outline.
	if (d > 0.36) color = mix(color, lip * (0.24 + stone * 0.26), smoothstep(0.36, 0.76, d));
	if (d > 0.68) color = abyss;
	if (d > 0.73) color = lip * (0.62 + stone * 0.28);
	if (d > 0.78) color = lip * (0.39 + stone * 0.29 + fleck * 0.08);
	if (d > 0.91) color = lip * 0.23;
	if (d > 0.94) discard;
	if (d < 0.32 && fleck > 0.998) color = lip * (0.65 + 0.35 * sin(TIME * 2.0 + p.y));
	ALBEDO = color;
}
