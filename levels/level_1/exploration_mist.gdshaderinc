// Continuous world-space clouds avoid seams between authored floor tiles.
float exploration_hash(vec2 point) {
	return fract(sin(dot(point, vec2(127.1, 311.7))) * 43758.5453);
}
float exploration_noise(vec2 point) {
	vec2 cell = floor(point);
	vec2 blend = fract(point);
	blend = blend * blend * (3.0 - 2.0 * blend);
	return mix(mix(exploration_hash(cell), exploration_hash(cell + vec2(1.0, 0.0)), blend.x),
		mix(exploration_hash(cell + vec2(0.0, 1.0)), exploration_hash(cell + vec2(1.0)), blend.x), blend.y);
}
float exploration_cloud(vec2 point) {
	vec2 drift = vec2(TIME * 0.055, TIME * -0.035);
	float cloud = exploration_noise(point * 0.22 + drift) * 0.65
		+ exploration_noise(point * 0.6 - drift * 0.7) * 0.35;
	return smoothstep(0.22, 0.78, cloud);
}
