shader_type spatial;
uniform sampler2D surface_texture : source_color, filter_nearest, repeat_enable;
uniform vec4 base_tint : source_color = vec4(1.0);
uniform bool has_texture = true;
uniform vec2 sky_x_bounds = vec2(32.0,72.0);
uniform float sky_start_z = -24.0;
varying vec3 scene_position;
void vertex() { scene_position = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz; }
void fragment() {
	if (scene_position.x >= sky_x_bounds.x && scene_position.x <= sky_x_bounds.y && scene_position.z < sky_start_z) { discard; }
	ALBEDO = base_tint.rgb * (has_texture ? texture(surface_texture,UV).rgb : vec3(1.0));
	ROUGHNESS = 0.9;
}
