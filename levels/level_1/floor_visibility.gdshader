shader_type spatial;
render_mode depth_prepass_alpha;

uniform sampler2D visibility_mask : filter_nearest, repeat_disable;
uniform vec2 mask_origin;
uniform vec2 mask_size;
uniform sampler2D floor_texture : source_color, filter_nearest, repeat_enable;
uniform bool has_floor_texture = false;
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
	vec2 sample_uv = (cell + vec2(0.5)) / mask_size;
	bool inside = all(greaterThanEqual(cell, vec2(0.0))) && all(lessThan(cell, mask_size));
	float shown = inside ? texture(visibility_mask, sample_uv).r : 0.0;
	vec4 surface = floor_tint;
	if (has_floor_texture) {
		surface *= texture(floor_texture, UV * uv_scale + uv_offset);
	}
	if (use_vertex_color) {
		surface *= COLOR;
	}
	ALBEDO = surface.rgb;
	ROUGHNESS = floor_roughness;
	METALLIC = floor_metallic;
	ALPHA = shown > 0.5 ? surface.a : 0.0;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
}
