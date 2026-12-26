shader_type canvas_item;
uniform vec2 drift;
uniform bool pocket;
uniform float eclipse = 0.0;
float hash(vec2 p) {
	return fract(sin(dot(p, vec2(39.24, 73.66))) * 4875.34);
}
float haze(vec2 p) {
	vec2 f = smoothstep(vec2(0.0), vec2(1.0), fract(p));
	vec2 i = floor(p);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.0),f.x),f.y);
}
void fragment() {
	vec2 p = floor((UV / SCREEN_PIXEL_SIZE + drift) * 0.68) / 0.68;
	vec2 s = p * 0.0055;
	float noise = haze(s) * 0.58 + haze(s * 2.5 + 3.1) * 0.28 + haze(s * 6.4) * 0.14;
	float mist = smoothstep(0.32, 0.88, noise);
	vec3 col = vec3(0.011, 0.010, 0.024) + mist * (pocket ? vec3(0.15, 0.022, 0.095) : vec3(0.068, 0.038, 0.105));
	col += vec3(0.012, 0.056, 0.082) * smoothstep(0.56, 0.74, haze(s * 0.58 + 7.2)) * mist;
	// Subtle distant eclipsed astrolabe arc in the deep cosmic void
	vec2 vp = (UV - vec2(0.5, 0.44)) * vec2(1.78, 1.0) + drift * 0.00018;
	float ring_r = length(vp);
	float arc = smoothstep(0.0045, 0.0, abs(ring_r - 0.34)) + smoothstep(0.003, 0.0, abs(ring_r - 0.52)) * 0.55;
	col += (pocket ? vec3(0.14, 0.04, 0.09) : vec3(0.08, 0.065, 0.045)) * arc * 0.42;
	for (int i = 0; i < 2; i++) {
		float cell = i == 0 ? 28.0 : 62.0;
		vec2 g = (p + drift * float(i) * 0.65) / cell;
		float id = hash(floor(g));
		vec2 d = abs(fract(g) - vec2(0.2 + id * 0.6, 0.2 + fract(id * 82.0) * 0.6)) * cell;
		float a = i == 0 ? 0.78 : 1.35;
		bool speck = max(d.x, d.y) < a || (id > 0.945 && min(d.x, d.y) < 0.78 && max(d.x, d.y) < 4.2);
		if (speck && id > 0.52) {
			vec3 star_tint = id > 0.86 ? vec3(0.68, 0.60, 0.44) : vec3(0.46, 0.58, 0.72);
			col += star_tint * (0.38 + 0.26 * sin(TIME * 1.8 + id * 110.0));
		}
	}
	col += eclipse * vec3(0.29, 0.013, 0.095) * (0.22 + mist);
	COLOR = vec4(col, 1.0);
}
