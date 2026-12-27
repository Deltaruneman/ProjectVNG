shader_type spatial;
render_mode unshaded;
uniform vec2 span;
uniform bool bridge;
uniform bool ferry;

float grain(vec2 cell) {
	return fract(sin(dot(cell,vec2(13.57,73.13))) * 4321.73);
}

void fragment() {
	vec2 p = floor(UV * span * 18.0) / 18.0;
	vec2 delta = p - span * 0.5;
	vec2 rim = span * 0.5 - abs(delta);

	vec2 tile = p / vec2(1.55,1.1);
	tile.x += mod(floor(tile.y),2.0)*0.5;
	vec2 f = fract(tile);
	float shade = grain(floor(tile));
	vec3 c = mix(vec3(0.245,0.19,0.36),vec3(0.39,0.31,0.52),shade);
	if (min(f.x,f.y)<0.055) c *= 0.46;
	else if (f.y<0.12 || f.x<0.10) c *= 1.24;
	if (shade<0.13 && abs(f.x - 0.35 - floor(f.y*5.0)*0.07)<0.027) c *= 0.55;
	vec3 gold = vec3(1.0,0.71,0.29);
	if (bridge) {
		float across = span.x>span.y ? rim.y : rim.x;
		if (across<0.28) c = gold*(0.62+0.38*step(0.1,f.x));
		if (across<0.08) c = vec3(0.43,0.21,0.16);
	}
	float r = length(delta);
	vec2 orbit = vec2(dot(delta,vec2(0.87,-0.5)),dot(delta,vec2(0.5,0.87))*3.5);
	if (ferry && (abs(r-1.8)<0.075 || abs(length(orbit)-3.0)<0.11)) {
		c = vec3(0.96,0.58,1.0);
	}
	ALBEDO = c;
}
