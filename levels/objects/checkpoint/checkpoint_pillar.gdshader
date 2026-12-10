shader_type spatial;

uniform float active_mix : hint_range(0.0, 1.0) = 0.0;

uniform float visibility_alpha : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	vec3 glow = vec3(0.055, 0.54, 1.0);
	ALBEDO = mix(vec3(0.027, 0.034, 0.042), glow, active_mix);
	ROUGHNESS = 0.68;
	EMISSION = glow * active_mix * 1.35 * visibility_alpha;
	ALPHA = visibility_alpha;
}
