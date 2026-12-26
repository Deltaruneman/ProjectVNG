shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

// The eclipse is behind the body, with its own clock so the Time Core freezes it.
uniform float clock;
uniform float opacity = 1.0;
uniform float awakening : hint_range(0.0, 1.0);
uniform float surge : hint_range(0.0, 1.0);

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1],
			INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}

void fragment() {
	vec2 p = (floor(UV * 160.0) + 0.5) / 80.0 - 1.0;
	p /= 0.47 + 0.43 * awakening + 0.10 * surge;
	float r = length(p);
	if (r > 1.1) discard;
	float a = atan(p.y, p.x);
	float spin = a - clock * 0.54;
	float rim = 0.49 + 0.012 * sin(6.0 * spin) + 0.007 * sin(23.0 * a + clock * 2.0);
	float dist = abs(r - rim);
	vec3 plasma = mix(vec3(0.33,0.36,1.0), vec3(1.0,0.11,0.35), awakening);
	vec3 fire = mix(vec3(0.39,0.98,1.0), vec3(1.0,0.67,0.20), awakening);
	float strands = sin(11.0 * spin + 44.0 * r) * 0.04 + sin(17.0 * spin - 58.0 * r) * 0.023;
	float corona = 1.0 - smoothstep(0.01, 0.14 + strands + 0.12 * surge, dist);
	float core = 1.0 - smoothstep(rim - 0.04, rim, r);
	vec3 color = mix(vec3(0.01,0.0,0.044), plasma, corona * corona);
	color += fire * (1.0 - smoothstep(0.012,0.036,dist));
	float alpha = max(core * 0.84, corona);

	// A thin tilted accretion disc. Its far arc disappears into the dark core.
	vec2 q = mat2(vec2(0.966,0.259), vec2(-0.259,0.966)) * p;
	q.y *= 4.7;
	float orbit = length(q);
	float arc = atan(q.y,q.x) + clock * 1.35;
	float bands = 0.5 + 0.5 * sin(orbit * 93.0 + sin(arc * 5.0) * 2.0);
	float disc = (1.0 - smoothstep(0.025,0.22,abs(orbit - 0.78))) * (0.4 + 0.6 * bands);
	disc *= step(0.48,r);
	float rays = pow(max(0.0,cos(8.0 * spin)),24.0) * (1.0 - smoothstep(0.5,0.85,r)) * step(0.49,r);
	color += mix(plasma, fire, bands) * disc + fire * rays;
	alpha = max(alpha, max(disc, rays));
	ALBEDO = color;
	ALPHA = alpha * opacity * (0.68 + 0.18 * awakening + 0.14 * surge);
}
