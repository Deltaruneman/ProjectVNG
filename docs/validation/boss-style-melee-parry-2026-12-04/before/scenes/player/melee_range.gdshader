shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform sampler2D slash_sheet : source_color, filter_nearest, repeat_disable;
uniform vec4 frame_rect = vec4(0.0, 0.0, 1.0, 1.0);
uniform vec4 range_tint : source_color = vec4(1.0);
uniform float strength : hint_range(0.0, 1.0) = 0.0;
uniform bool reverse_sweep = false;

void fragment() {
	// A single animated, transparent blade on the horizontal hitbox plane.
	vec2 art_uv = vec2(UV.y, reverse_sweep ? UV.x : 1.0 - UV.x);
	vec4 slash = texture(slash_sheet, frame_rect.xy + art_uv * frame_rect.zw);
	// Recolor the blue source body instead of merely multiplying it (which
	// would leave fire/lighting slashes blue). Preserve its bright white core.
	float lightness = dot(slash.rgb, vec3(0.2126, 0.7152, 0.0722));
	float core = smoothstep(0.82, 0.98, min(slash.r, min(slash.g, slash.b)));
	ALBEDO = mix(range_tint.rgb * (0.45 + 0.55 * lightness), vec3(1.0), core * 0.9);
	ALPHA = slash.a * strength;
}
