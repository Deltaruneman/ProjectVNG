shader_type spatial;
render_mode unshaded, cull_disabled;

// Cut the fixed frame and both swinging leaves out of the same illustration.
// Each leaf pivots on its actual collision hinge.
uniform sampler2D sheet : source_color, filter_nearest, repeat_disable;
uniform vec4 region;
uniform int panel;

void fragment() {
	vec2 point = UV * region.zw;
	float dx = point.x - 128.0;
	float crown = 60.0 + 49.0 * (1.0 - sqrt(max(0.0, 1.0 - dx * dx / 5776.0)));
	bool inside = abs(dx) < 76.0 && point.y > crown && point.y < 245.0;
	if (panel == 0 ? inside : (!inside || (panel == -1 ? dx >= 0.0 : dx < 0.0))) discard;
	vec4 ink = texture(sheet, (region.xy + point) / vec2(textureSize(sheet, 0)));
	if (ink.a < 0.5) discard;
	ALBEDO = ink.rgb;
}
