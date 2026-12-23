shader_type spatial;
render_mode unshaded;

uniform sampler2D atlas : source_color, filter_nearest, repeat_disable;
uniform vec4 region;
uniform vec2 floor_size;
uniform float tile_size;
uniform vec3 tint : source_color;
uniform vec3 accent : source_color;

void fragment() {
	vec2 p = (UV - vec2(0.5)) * floor_size;
	vec2 cell = fract((p + vec2(10.0, 8.0)) / tile_size);
	vec2 sample_uv = (region.xy + cell * region.zw) / vec2(textureSize(atlas, 0));
	vec3 texel = texture(atlas, sample_uv).rgb;
	if (p.y < -4.45) {
		discard;
	}
	float edge = smoothstep(3.5, 8.7, length(p));
	float shadow = smoothstep(-4.4, -3.2, p.y);
	float glow = 1.0 - smoothstep(0.0, 2.8, length(vec2(abs(p.x) - 2.35, p.y + 3.2)));
	ALBEDO = (mix(texel, tint, 0.33) * (1.0 - edge * 0.76) * (0.45 + shadow * 0.55))
		+ accent * glow * 0.19;
}
