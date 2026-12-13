shader_type spatial;

uniform sampler2D chest_texture : source_color, filter_nearest_mipmap;

void fragment() {
	vec3 base = texture(chest_texture, UV).rgb;
	float detail = dot(base, vec3(0.2126, 0.7152, 0.0722));
	float polish = smoothstep(0.025, 0.8, sqrt(detail));
	vec3 gold = mix(vec3(0.11, 0.044, 0.009), vec3(1.0, 0.68, 0.16), polish);
	ALBEDO = gold;
	METALLIC = 0.35;
	ROUGHNESS = 0.48;
	EMISSION = gold * (0.08 + polish * 0.16);
}
