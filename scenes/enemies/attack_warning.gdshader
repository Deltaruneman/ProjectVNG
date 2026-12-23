shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform sampler2D marks : source_color, filter_nearest, repeat_disable;
uniform vec4 tint : source_color = vec4(1.0,0.3,0.12,1.0);
uniform vec2 span = vec2(2.0);
uniform int shape = 0; // Ring, sector, forward lane, sideways lane, barrier
uniform float half_angle = 3.141593;
uniform float progress : hint_range(0,1) = 0.0;

vec4 emblem(vec2 uv, vec2 cell) {
	if (max(abs(uv.x),abs(uv.y)) > 0.5) return vec4(0.0);
	return texture(marks, (uv + vec2(0.5) + cell) * 0.5);
}

void fragment() {
	vec2 p = (UV - 0.5) * span;
	float late = smoothstep(0.72,1.0,progress);
	float beat = sin(progress * 16.0);
	float edge;
	float charge;
	float ticks;
	vec4 icon = vec4(0.0);
	if (shape < 2) {
		float r = span.x * 0.5;
		float dist = length(p);
		float a = atan(p.x,p.y + 0.00001);
		edge = r - dist;
		if (shape == 1) edge = min(edge,(half_angle - abs(a))*dist);
		if (edge < 0.0) discard;
		float sectors = clamp(floor(r*10.0),16.0,60.0);
		ticks = step(0.76,cos(a*sectors)) * step(edge,0.26);
		charge = dist/r;
		float ring = abs(dist-r*(1.0-progress));
		ticks = max(ticks,0.65*(1.0-smoothstep(0.02,0.075,ring)));
		float width = min(1.75,r*0.94);
		if (shape == 0) {
			icon = emblem((p - vec2(0.0,min(0.85, r*0.38))) / width, progress > 0.75 ? vec2(1.0,1.0) : vec2(0.0,1.0));
		} else {
			icon = emblem((p-vec2(0.0,r*0.62)) / (width*0.76), vec2(0.0));
		}
	} else {
		vec2 q = shape == 3 ? p.yx : p;
		vec2 dims = shape == 3 ? span.yx : span;
		edge = min(dims.x*0.5-abs(q.x),dims.y*0.5-abs(q.y));
		float along = q.y/dims.y+0.5;
		charge = along;
		ticks = step(0.77,cos(q.y*9.0))*step(edge,0.16);
		if (shape != 4) {
			float count = clamp(floor(dims.y / dims.x),1.0,6.0);
			float band = fract(along*count-0.32*progress);
			icon = emblem(vec2(q.x/dims.x,0.5-band),vec2(1.0,0.0));
		}
	}
	float rim = 1.0-smoothstep(0.035,0.085,edge);
	float sweep = 1.0-smoothstep(0.0,0.035,abs(charge-progress));
	float ready = step(charge,progress);
	vec3 ember = mix(vec3(0.91,0.022,0.055),tint.rgb,0.36);
	vec3 light = mix(vec3(1.0,0.39,0.1),vec3(1.0,0.93,0.58),late);
	float ink = max(rim,max(ticks,sweep*0.68));
	vec3 base = mix(ember, light, ink);
	float alpha = max(ink,0.12+0.14*ready+0.12*late+0.024*beat);
	if (shape < 2 && span.x > 10.0) alpha *= 0.68;
	ALBEDO = mix(base, icon.rgb * (1.0 + 0.4*late),icon.a);
	ALPHA = max(alpha,icon.a*0.97);
}
