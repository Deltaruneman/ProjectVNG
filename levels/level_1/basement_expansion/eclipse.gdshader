shader_type canvas_item;
render_mode unshaded;

uniform vec2 hunter;
uniform vec2 focus = vec2(0.5);
uniform float amount : hint_range(0.0, 1.0);

void fragment() {
	vec2 p = (UV - focus) * vec2(SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x, 1.0);
	float edge = length(p) + 0.018 * sin(atan(p.y, p.x + 0.0001) * 7.0 + TIME * 2.2);
	float distance_to_hunter = length((UV - hunter) * vec2(SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x, 1.0));
	float shade = smoothstep(0.11, 0.42, edge) * smoothstep(0.045, 0.18, distance_to_hunter);
	vec3 tint = mix(vec3(0.16, 0.035, 0.24), vec3(0.016, 0.004, 0.043), shade);
	COLOR = vec4(tint, amount * mix(0.08, 0.93, shade));
}
