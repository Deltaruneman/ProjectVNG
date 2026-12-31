shader_type spatial;
render_mode depth_prepass_alpha;

#include "res://levels/level_1/exploration_mist.gdshaderinc"

uniform sampler2D visibility_mask : filter_linear, repeat_disable;
uniform vec2 mask_origin;
uniform vec2 mask_size;
uniform sampler2D floor_texture : source_color, filter_nearest, repeat_enable;
uniform bool has_floor_texture = false;
uniform bool paving = false;
uniform vec4 floor_tint : source_color = vec4(1.0);
uniform vec2 uv_scale = vec2(1.0);
uniform vec2 uv_offset = vec2(0.0);
uniform float floor_roughness = 1.0;
uniform float floor_metallic = 0.0;
uniform bool use_vertex_color = false;
varying vec3 world_position;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 cell = floor(world_position.xz / 2.0) - mask_origin;
	vec2 sample_uv = (world_position.xz / 2.0 - mask_origin) / mask_size;
	bool inside = all(greaterThanEqual(cell, vec2(0.0))) && all(lessThan(cell, mask_size));
	float shown = inside ? texture(visibility_mask, sample_uv).r : 0.0;
	vec4 surface = floor_tint;
	if (paving) {
		surface.rgb = texture(floor_texture, fract(world_position.xz / 5.6) * uv_scale + uv_offset).rgb;
	} else if (has_floor_texture) {
		surface *= texture(floor_texture, UV * uv_scale + uv_offset);
	}
	if (use_vertex_color) {
		surface *= COLOR;
	}
	float covered = 1.0 - smoothstep(0.05, 0.95, shown);
	float cloud = exploration_cloud(world_position.xz);
	vec3 mist = vec3(0.68, 0.72, 0.80);
	ALBEDO = mix(surface.rgb, mist, covered * cloud * 0.08);
	EMISSION = mist * covered * cloud * 0.028;
	if (paving) {
		ALBEDO *= 0.80;
		// Keep undiscovered tiles at their original level under the mist.
		EMISSION += surface.rgb * mix(0.31, 0.24, covered);
		SPECULAR = 0.0;
	}
	ROUGHNESS = floor_roughness;
	METALLIC = floor_metallic;
	ALPHA = surface.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
}
