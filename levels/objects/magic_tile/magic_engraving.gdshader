shader_type spatial;

uniform sampler2D stone_albedo : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D stone_normal : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D stone_roughness : filter_linear_mipmap_anisotropic;
uniform float rune_glow : hint_range(0.0, 2.0) = 0.0;

varying vec2 tile_position;
varying float face_up;

float stroke(vec2 p, vec2 a, vec2 b) {
	vec2 v = b - a;
	return length(p - a - v * clamp(dot(p - a, v) / dot(v, v), 0.0, 1.0));
}

float engraving(vec2 p) {
	float radius = length(p);
	float circles = min(abs(radius - 0.715), min(abs(radius - 0.519), abs(radius - 0.145)));
	vec2 q = abs(p);
	float diamond = stroke(q, vec2(0.0, 0.421), vec2(0.421, 0.0));
	float square_edge = abs(max(q.x, q.y) - 0.285);
	float sector = floor(atan(p.y, p.x) / 0.78539816 + 0.5) * 0.78539816;
	vec2 radial = vec2(cos(sector), sin(sector));
	vec2 glyph = vec2(dot(p, radial), abs(dot(p, vec2(-radial.y, radial.x))));
	float chevron = stroke(glyph, vec2(0.565, 0.0), vec2(0.659, 0.079));
	float stem = stroke(glyph, vec2(0.562, 0.0), vec2(0.674, 0.0));
	return min(circles, min(min(diamond, square_edge), min(chevron, stem)));
}

void vertex() {
	tile_position = VERTEX.xz;
	face_up = NORMAL.y;
}

void fragment() {
	vec3 stone = texture(stone_albedo, UV).rgb;
	NORMAL_MAP = texture(stone_normal, UV).rgb;
	ROUGHNESS = texture(stone_roughness, UV).g;

	float cut = engraving(tile_position);
	float aa = clamp(fwidth(cut) * 0.6, 0.002, 0.009);
	float top = smoothstep(0.8, 0.98, face_up);
	float groove = (1.0 - smoothstep(0.012 - aa, 0.012 + aa, cut)) * top;
	float rim = (1.0 - smoothstep(0.033 - aa, 0.033 + aa, cut)) * top;
	// The offset distinguishes the light-catching lip from the shadowed wall.
	float lip = smoothstep(-0.014, 0.014, engraving(tile_position + vec2(-0.012, 0.015)) - cut);
	vec3 bevel = mix(stone * 0.38, stone * 1.53 + vec3(0.035), lip);
	ALBEDO = mix(mix(stone, bevel, rim), stone * 0.14 + vec3(0.006, 0.009, 0.012), groove);
	float core = (1.0 - smoothstep(0.010 - aa, 0.010 + aa, cut)) * top;
	float spill = (1.0 - smoothstep(0.01, 0.043, cut)) * top;
	EMISSION = rune_glow * (vec3(0.12, 0.72, 1.0) * core + vec3(0.006, 0.085, 0.2) * spill);
}
