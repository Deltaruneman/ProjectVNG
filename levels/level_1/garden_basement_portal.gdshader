shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never;

uniform float activation : hint_range(0.0, 1.0) = 0.0;
uniform float panel_height = 4.15;

void vertex() {
	// Same camera-facing plane and bottom anchor as the illustrated bower.
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1],
			INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	VERTEX.y += panel_height * 0.5;
	VERTEX.z -= 0.025;
}

void fragment() {
	// Follow the opening in the 274 x 250 bower artwork. Its ivy and trim
	// render over this plane, so no change to the original pixels is needed.
	vec2 texel = floor(UV * vec2(137.0, 125.0)) * 2.0 + 1.0;
	float y = texel.y;
	float left = y < 108.0 ? mix(132.0, 116.0, smoothstep(65.0, 82.0, y)) : 81.0;
	float right = y < 116.0 ? mix(151.0, 191.0, smoothstep(65.0, 113.0, y)) : 201.0;
	float opening = step(66.0, y) * step(left, texel.x) * step(texel.x, right);
	if (opening * activation < 0.015) {
		discard;
	}

	vec2 p = (texel - vec2(141.0, 163.0)) / vec2(60.0, 87.0);
	float pulse = TIME * 0.58;
	float path = 0.37 * sin(p.y * 4.2 - pulse) + 0.13 * cos(p.y * 8.0 + pulse);
	float distance_to_path = abs(p.x - path);
	float mist = (1.0 - smoothstep(0.10, 0.50, distance_to_path)) * (0.53 + 0.23 * p.y);
	float core = (1.0 - smoothstep(0.02, 0.12, distance_to_path)) * (0.57 + 0.3 * sin(p.y * 8.4 - pulse));

	vec2 cell = floor(texel / 10.0);
	float random = fract(sin(dot(cell, vec2(33.17, 97.41))) * 43758.5453);
	vec2 mote_pos = abs(mod(texel, 10.0) - vec2(5.0));
	float mote = step(0.93, random) * step(max(mote_pos.x, mote_pos.y), 1.2)
			* (0.45 + 0.35 * sin(TIME * 1.3 + random * 45.0));
	vec3 shade = vec3(0.018, 0.024, 0.063);
	vec3 teal = vec3(0.036, 0.25, 0.30);
	ALBEDO = mix(shade, teal, mist) + vec3(0.055, 0.24, 0.27) * core + vec3(0.22, 0.62, 0.66) * mote;
	ALPHA = activation;
}
