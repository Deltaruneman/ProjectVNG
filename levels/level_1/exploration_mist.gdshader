shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;
#include "res://levels/level_1/exploration_mist.gdshaderinc"
uniform sampler2D visibility_mask : filter_linear, repeat_disable;
uniform vec2 mask_origin;
uniform vec2 mask_size;
varying vec3 world_position;
void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec2 cell = floor(world_position.xz / 2.0) - mask_origin;
	bool inside = all(greaterThanEqual(cell, vec2(0.0))) && all(lessThan(cell, mask_size));
	float shown = inside ? texture(visibility_mask, (world_position.xz / 2.0 - mask_origin) / mask_size).r : 1.0;
	float cloud = exploration_cloud(world_position.xz + vec2(world_position.y * 1.9, -world_position.y * 0.8));
	ALBEDO = mix(vec3(0.88, 0.92, 0.96), vec3(1.0), cloud);
	ALPHA = (1.0 - smoothstep(0.05, 0.95, shown)) * mix(0.025, 0.42, cloud);
}
