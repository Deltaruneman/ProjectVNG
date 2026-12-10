shader_type spatial;

uniform vec4 stone_tint : source_color = vec4(0.49, 0.41, 0.34, 1.0);
uniform vec4 day_tint : source_color = vec4(0.47, 0.39, 0.33, 1.0);
uniform vec4 night_tint : source_color = vec4(0.25, 0.27, 0.41, 1.0);
uniform vec2 clock_normal = vec2(1.0, 0.0);
uniform float chaos_amount = 0.0;
varying vec2 floor_uv;

void vertex() {
	floor_uv = VERTEX.xz;
}

void fragment() {
	vec2 row = floor_uv / vec2(1.55, 0.94);
	row.x += mod(floor(row.y), 2.0) * 0.5;
	vec2 tile = floor(row);
	vec2 edge = abs(fract(row) - 0.5);
	float seam = smoothstep(0.454, 0.488, max(edge.x, edge.y));
	float variation = fract(sin(dot(tile, vec2(127.1, 311.7))) * 43758.5453);
	float radius = length(floor_uv);
	float half_space = dot(floor_uv, clock_normal);
	float day_side = smoothstep(-0.045, 0.045, half_space);
	vec3 tint = mix(stone_tint.rgb, mix(night_tint.rgb, day_tint.rgb, day_side), chaos_amount);
	float inlay = smoothstep(0.92, 1.0, cos(radius * 3.5)) * 0.05;
	float edge_band = smoothstep(9.65, 9.8, radius) * 0.15;
	float border = 1.0 - smoothstep(0.055, 0.12, abs(half_space));
	ALBEDO = tint * (0.93 + variation * 0.16 + inlay - seam * 0.16 - edge_band);
	ALBEDO += vec3(0.25, 0.18, 0.08) * border * chaos_amount;
	ROUGHNESS = 0.92;
}
