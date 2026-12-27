shader_type spatial;
render_mode unshaded, cull_disabled;

// UVs are in metres on each facet. Keep the grain attached during travel.
void fragment() {
	vec2 pixel = floor(UV * 24.0);
	float grain = fract(sin(dot(pixel, vec2(27.61, 91.17))) * 3171.123);
	vec2 edge = min(UV, UV2 - UV);
	float rim = min(edge.x, edge.y);
	vec3 tint = COLOR.rgb * (0.85 + 0.2 * grain);
	if (rim < 0.026) {
		tint *= 0.51;
	} else if (min(UV.x, UV2.y - UV.y) < 0.055) {
		tint += vec3(0.13, 0.095, 0.055);
	}
	// The seal's enamel and flame have their own steady core and soft pulse.
	if (COLOR.a < 0.5) {
		tint = COLOR.rgb * (1.15 + 0.17 * sin(TIME * 4.0));
	}
	ALBEDO = tint;
}
