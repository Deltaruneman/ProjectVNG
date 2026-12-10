shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;

uniform float activation : hint_range(0.0, 1.0) = 0.0;
uniform vec4 cyan : source_color = vec4(0.12, 0.72, 0.91, 1.0);
uniform vec4 mint : source_color = vec4(0.25, 0.92, 0.66, 1.0);

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float top_round = smoothstep(0.88, 0.52, length(vec2(p.x * 0.88, max(p.y, 0.0) * 1.34)));
	float side_mask = smoothstep(1.00, 0.90, abs(p.x));
	float bottom_mask = smoothstep(-1.0, -0.91, p.y);
	float mask = top_round * side_mask * bottom_mask;
	float radius = length(p * vec2(0.95, 0.88));
	float twist = atan(p.y, p.x) + radius * 2.6;
	float flow = sin(twist * 2.4 + radius * 9.0 - TIME * 1.1);
	float second = sin(p.y * 11.0 + sin(p.x * 4.0 + TIME * 0.5) - TIME * 0.75);
	float blend_amount = smoothstep(-0.38, 0.55, 0.75 * flow + 0.25 * second);
	vec3 colour = mix(cyan.rgb, mint.rgb, blend_amount);
	float shimmer = 0.84 + 0.12 * sin(TIME * 1.3 + p.y * 4.0);
	ALBEDO = colour * shimmer;
	EMISSION = colour * (0.45 + 0.20 * blend_amount) * activation;
	ALPHA = mask * activation * 0.81;
}
