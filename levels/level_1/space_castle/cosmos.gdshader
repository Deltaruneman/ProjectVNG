shader_type canvas_item;
uniform vec2 drift;
uniform bool pocket;
float hash(vec2 p) {
	return fract(sin(dot(p, vec2(39.24, 73.66))) * 4875.34);
}
float haze(vec2 p) {
	vec2 f = smoothstep(vec2(0.0), vec2(1.0), fract(p));
	vec2 i = floor(p);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.0),f.x),f.y);
}
void fragment() {
	vec2 p = floor((UV / SCREEN_PIXEL_SIZE + drift) * 0.68) / 0.68;
	vec2 s = p * 0.006;
	float noise = haze(s) * 0.6 + haze(s * 2.6) * 0.27 + haze(s * 6.9) * 0.13;
	float mist = smoothstep(0.26, 0.86, noise);
	vec3 col = vec3(0.025, 0.021, 0.105) + mist * (pocket ? vec3(0.36,0.035,0.27) : vec3(0.18,0.073,0.29));
	col += vec3(0.01,0.12,0.19) * smoothstep(0.54,0.71,haze(s * 0.56)) * mist;
	for (int i=0; i<2; i++) {
		float cell = i == 0 ? 22.0 : 53.0;
		vec2 g = (p + drift * float(i) * 0.75) / cell;
		float id = hash(floor(g));
		vec2 d = abs(fract(g) - vec2(0.2 + id*0.6,0.2+fract(id*82.0)*0.6))*cell;
		float a = i==0 ? 0.85 : 1.55;
		bool speck = max(d.x,d.y) < a || (id > 0.92 && min(d.x,d.y) < 0.85 && max(d.x,d.y)<4.8);
		if(speck && id>0.4) col += vec3(0.66,0.85,1.0)*(0.58+0.34*sin(TIME*2.2+id*110.0));
	}
	COLOR = vec4(col,1.0);
}
