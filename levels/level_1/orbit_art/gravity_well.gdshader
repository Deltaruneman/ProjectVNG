shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

// Gravitational lensing & black-hole accretion halo behind Orbit.
uniform float clock = 0.0;
uniform float opacity = 1.0;
uniform float awakening : hint_range(0.0, 1.0) = 0.0;
uniform float surge : hint_range(0.0, 1.0) = 0.0;

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1],
			INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}

void fragment() {
	vec2 p = (floor(UV * 160.0) + 0.5) / 80.0 - 1.0;
	p /= 0.48 + 0.42 * awakening + 0.12 * surge;
	float r = length(p);
	if (r > 1.12) discard;

	float a = atan(p.y, p.x);
	float spin = a + clock * (0.72 + 0.55 * awakening);
	float rim = 0.46 + 0.015 * sin(5.0 * spin) + 0.008 * cos(19.0 * a - clock * 2.4);
	float dist = abs(r - rim);

	vec3 grav_violet = mix(vec3(0.42, 0.30, 0.98), vec3(0.82, 0.20, 0.98), awakening);
	vec3 grav_edge = mix(vec3(0.33, 0.86, 0.98), vec3(1.0, 0.72, 0.28), awakening);
	float ripples = sin(9.0 * spin - 38.0 * r) * 0.035 + sin(15.0 * spin + 50.0 * r) * 0.022;
	float halo = 1.0 - smoothstep(0.012, 0.15 + ripples + 0.14 * surge, dist);
	float core = 1.0 - smoothstep(rim - 0.045, rim, r);

	vec3 color = mix(vec3(0.02, 0.005, 0.06), grav_violet, halo * halo);
	color += grav_edge * (1.0 - smoothstep(0.01, 0.038, dist));
	float alpha = max(core * 0.86, halo);

	// Dual tilted planetary orbital rings
	vec2 q1 = mat2(vec2(0.92, 0.39), vec2(-0.39, 0.92)) * p;
	q1.y *= 4.4;
	float o1 = length(q1);
	float b1 = 0.5 + 0.5 * sin(o1 * 78.0 + sin(atan(q1.y, q1.x) * 4.0 + clock * 1.8) * 1.6);
	float ring1 = (1.0 - smoothstep(0.022, 0.18, abs(o1 - 0.76))) * (0.45 + 0.55 * b1) * step(0.44, r);

	vec2 q2 = mat2(vec2(0.92, -0.39), vec2(0.39, 0.92)) * p;
	q2.y *= 4.8;
	float o2 = length(q2);
	float ring2 = (1.0 - smoothstep(0.018, 0.13, abs(o2 - 0.88))) * (0.35 + 0.65 * awakening) * step(0.46, r);

	float rays = pow(max(0.0, cos(6.0 * spin)), 20.0) * (1.0 - smoothstep(0.48, 0.88, r)) * step(0.46, r);
	color += mix(grav_violet, grav_edge, b1) * (ring1 + ring2 * 0.85) + grav_edge * rays * (0.65 + 0.35 * surge);
	alpha = max(alpha, max(max(ring1, ring2), rays));

	ALBEDO = color;
	ALPHA = alpha * opacity * (0.66 + 0.20 * awakening + 0.14 * surge);
}
