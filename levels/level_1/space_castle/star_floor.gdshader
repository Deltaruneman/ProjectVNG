shader_type spatial;
uniform vec2 span;
uniform int kind;
uniform float eclipse = 0.0;
varying vec2 pos;
void vertex() {
	pos = (MODEL_MATRIX * vec4(VERTEX,1.0)).xz;
}
void fragment() {
	vec2 p = floor(pos * 24.0) / 24.0;
	vec2 cell = p * 0.58;
	vec2 edge = min(fract(cell), 1.0 - fract(cell));
	float grout = min(edge.x, edge.y);
	float noise = fract(sin(dot(floor(cell), vec2(24.02, 19.03))) * 127.43);
	float grain = fract(sin(dot(floor(p * 6.0), vec2(41.7, 17.3))) * 4375.8);
	vec3 tile = kind == 3 ? vec3(0.14, 0.068, 0.155) : vec3(0.115, 0.118, 0.178);
	vec3 c = tile * (0.86 + noise * 0.20 + (grain - 0.5) * 0.08);
	if (grout < 0.038) c *= 0.42;
	else if (grout < 0.068) c *= 1.12;
	// Subtle embedded starlight specks inside weathered obsidian tiles
	float speck = fract(sin(dot(floor(p * 12.0), vec2(91.3, 47.1))) * 9123.7);
	float d = kind > 1 ? span.x * 0.5 - length((UV - 0.5) * span) : min(min(UV.x, 1.0 - UV.x) * span.x, min(UV.y, 1.0 - UV.y) * span.y);
	if (d < 0.0) discard;
	vec3 gold = vec3(0.50, 0.36, 0.20);
	vec3 light = kind == 3 ? vec3(0.56, 0.18, 0.34) : vec3(0.19, 0.50, 0.58);
	// Only the throne disc binds the boss intensity. Keep danger lanes brighter.
	light = mix(light, vec3(0.93,0.19,0.64), eclipse);
	c = mix(c,c * vec3(1.48,0.56,1.03),eclipse);
	vec3 rune_emit = vec3(0.0);
	if (speck > 0.992 && grout > 0.08) {
		rune_emit += light * (0.28 + 0.16 * sin(TIME * 2.1 + speck * 400.0));
	}
	if (kind == 1) {
		c *= vec3(0.74, 0.68, 0.88);
		if (d > 0.32 && d < 0.46) c = gold;
	} else if (kind >= 2) {
		float r = span.x * 0.5 - d;
		float a = atan(UV.y - 0.5, UV.x - 0.5);
		if (eclipse > 0.0) {
			float split = abs(fract((a + 0.024 * sin(r*6.0) + 0.014 * sin(r*13.0)) * 1.91) - 0.5);
			float cracks = (1.0 - smoothstep(0.004,0.025,split)) * smoothstep(4.5,9.6,r);
			float wave = 1.0 - smoothstep(0.04,0.5,abs(r - 12.0 * eclipse));
			rune_emit += eclipse * light * (cracks * 0.45 + wave * 0.7);
		}
		if (abs(r - 4.25) < 0.045 || abs(r - 4.43) < 0.025 || abs(d - 1.08) < 0.04) c = gold * 0.76;
		float sp = abs(fract(a * 1.27324 + 0.5) - 0.5) * r;
		if (sp < 0.04 && d > 1.08 && r > 4.43) {
			c = mix(c, light, 0.35);
			rune_emit += light * 0.14;
		}
		if (abs(d - 1.08) + sp * 4.0 < 0.32) {
			c = light;
			rune_emit += light * 0.36;
		}
	}
	if (d < 0.53) c = vec3(0.055, 0.048, 0.115);
	if (abs(d - 0.38) < 0.048 || d < 0.085) c = gold;
	if (abs(d - 0.19) < 0.039) {
		c = light;
		rune_emit += light * 0.32;
	}
	ALBEDO = c * 0.86;
	EMISSION = c * 0.16 + rune_emit;
	ROUGHNESS = 0.96;
	SPECULAR = 0.0;
}
