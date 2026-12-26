shader_type spatial;

// The widened stair runs from z=44 on the lower deck to z=28 on the upper.
varying vec3 world;
void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float x = abs(world.x - 8.0);
	float step_edge = abs(fract(world.z) - 0.5);
	vec3 stone = mix(vec3(0.15, 0.12, 0.15), vec3(0.10, 0.11, 0.18), smoothstep(1.0, 9.0, world.y));
	vec3 brass = vec3(0.48, 0.34, 0.18);
	vec3 base = stone;
	if (x < 2.8) {
		base = vec3(0.065, 0.072, 0.13);
		if (x > 2.7 || abs(x - 2.48) < 0.047) base = brass;
		float diamond = x + abs(mod(world.z, 4.0) - 2.0);
		if (abs(diamond - 0.64) < 0.08 || diamond < 0.22) base = brass;
	} else if (x > 4.42) {
		base = x > 4.58 && x < 4.86 ? brass : stone * 0.7;
	} else if (abs(x - 3.6) < 0.025) {
		base *= 0.53;
	}
	vec3 n = mat3(INV_VIEW_MATRIX) * NORMAL;
	float light = n.y > 0.65 ? (step_edge > 0.42 ? 1.15 : 1.0) : 0.50;
	ALBEDO = base * light * 0.88;
	EMISSION = base * light * 0.14;
	ROUGHNESS = 0.96;
	SPECULAR = 0.0;
}
