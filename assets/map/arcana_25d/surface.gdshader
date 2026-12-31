shader_type spatial;

// Sample in world space so tile rotations never break the paving.
uniform sampler2D sheet : source_color, filter_nearest, repeat_disable;
uniform vec4 region;
uniform float repeat_metres = 5.6;
uniform bool path = false;
uniform bool soil = false;
uniform bool garden = false;
uniform int deck_theme = 0;
uniform float floor_fill = 0.0;
uniform bool crop_floor = false;
uniform vec4 playable_bounds;
uniform bool mask_ascent = false;
uniform vec2 sky_x_bounds;
uniform float sky_start_z;
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	if (crop_floor && (world.x < playable_bounds.x || world.z < playable_bounds.y ||
			world.x > playable_bounds.z || world.z > playable_bounds.w)) discard;
	if (mask_ascent && world.x >= sky_x_bounds.x && world.x <= sky_x_bounds.y && world.z < sky_start_z) {
		discard;
	}
	vec2 uv = fract(world.xz / repeat_metres);
	vec2 pixel = region.xy + uv * region.zw;
	vec3 color = texture(sheet, pixel / vec2(textureSize(sheet, 0))).rgb;
	if (deck_theme > 0) {
		bool solar = deck_theme == 1;
		color *= solar ? vec3(0.76, 0.69, 0.67) : vec3(0.58, 0.66, 0.82);
		// Paired tarnished bronze strips and small diamond rivets flank the main aisles.
		vec2 p = world.xz - vec2(90.0, 32.0);
		vec2 lane = abs(p) - vec2(3.65, 5.85);
		float border = min(abs(lane.y), abs(lane.x));
		float along = abs(lane.y) < abs(lane.x) ? p.x : p.y;
		float rivet = abs(mod(along + 1.0, 2.0) - 1.0) + border;
		vec3 brass = solar ? vec3(0.50, 0.36, 0.20) : vec3(0.28, 0.44, 0.52);
		if (rivet < 0.18) color = mix(color, brass, 0.60);
		else if (abs(border - 0.085) < 0.029) color = mix(color, brass, 0.30);
		// Graduated chapter ring around the central dial, like a weathered clock bezel.
		vec2 q = world.xz - vec2(54.0, 32.0);
		float r = length(q);
		if (r > 5.5 && r < 15.0) {
			float radius = solar ? 13.45 : 14.4;
			float arc = abs(r - radius);
			float tick = atan(q.y, q.x) * 9.549297;
			bool hour = abs(mod(tick + 2.5, 5.0) - 2.5) < 0.064;
			if (arc < 0.043 || abs(arc - 0.21) < 0.026) color = mix(color, brass, 0.36);
			if (r < radius && (hour ? arc < 0.96 : arc < 0.49 && abs(fract(tick + 0.5) - 0.5) < 0.031))
				color = mix(color, brass, hour ? 0.58 : 0.38);
			float orbit = abs(r - (solar ? 6.75 : 6.05));
			if (orbit < 0.045 || abs(orbit - 0.23) < 0.025) color = mix(color, brass, 0.40);
		}
	}
	if (garden) {
		vec2 border = vec2(32.0, 20.0) - abs(world.xz - vec2(32.0, 20.0));
		float distance_to_edge = min(border.x, border.y);
		float chip = fract(sin(dot(floor(world.xz * 3.0), vec2(44.5, 7.1))) * 1347.2);
		if (distance_to_edge < 1.36 + chip * 0.25) discard;
		color *= mix(0.44, 1.0, smoothstep(1.5, 2.15, distance_to_edge));
		// The yard sits in the shade of the orchard with an open pool of light at the centre.
		float yard = length((world.xz - vec2(32.0, 7.4)) * vec2(0.088, 0.15));
		color *= 1.04 - 0.29 * smoothstep(0.52, 1.1, yard) * (1.0 - smoothstep(1.1, 1.8, yard));
	}
	if (path || soil) {
		vec2 p = floor(world.xz * 14.0);
		float salt = fract(sin(dot(p, vec2(45.2, 21.7))) * 1771.1);
		float value = dot(color, vec3(0.25, 0.6, 0.15));
		color = vec3(1.29, 0.94, 0.58) * (value + 0.11 + salt * 0.032);
		if (soil) {
			float edge = min(min(UV.x, UV.y), min(1.0 - UV.x, 1.0 - UV.y));
			float trench = step(0.52, fract((p.y + floor(salt * 1.14)) / 7.0));
			color *= (edge < 0.066 ? 0.38 : 0.61 + trench * 0.14) * vec3(1.0, 0.83, 0.8);
			if (edge < 0.103) {
				color = vec3(0.43, 0.216, 0.119) * (0.89 + 0.13 * salt);
				if (edge < 0.023 || edge > 0.079) color *= 0.39;
				else if (edge < 0.044) color *= 1.73;
			}
			if (max(min(UV.x, 1.0 - UV.x), min(UV.y, 1.0 - UV.y)) < 0.11) {
				color = edge > 0.026 ? vec3(0.86, 0.56, 0.22) : vec3(0.23, 0.12, 0.08);
			}
		}
	}
	if (garden || soil) {
		ALBEDO = color * 0.72;
		EMISSION = color * 0.32;
	} else if (deck_theme > 0) {
		ALBEDO = color * 0.84;
		EMISSION = color * (0.14 + floor_fill);
	} else {
		ALBEDO = color * 0.80;
		EMISSION = color * (0.24 + floor_fill);
	}
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
