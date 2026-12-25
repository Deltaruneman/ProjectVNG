shader_type spatial;
render_mode unshaded;
uniform vec2 span;
uniform int kind;
varying vec2 pos;
void vertex() {
	pos = (MODEL_MATRIX * vec4(VERTEX,1.0)).xz;
}
void fragment() {
	vec2 p = floor(pos * 25.0) / 25.0;
	vec2 cell = p * 0.58;
	vec2 edge = min(fract(cell), 1.0-fract(cell));
	float grout = min(edge.x,edge.y);
	float noise = fract(sin(dot(floor(cell),vec2(24.02,19.03)))*127.43);
	vec3 tile = kind == 3 ? vec3(0.18,0.08,0.22) : vec3(0.15,0.16,0.27);
	vec3 c = tile * (0.91+noise*0.18);
	if (grout < 0.035) c *= 0.52;
	else if (grout < 0.063) c *= 1.15;
	float d = kind > 1 ? span.x*0.5 - length((UV-0.5)*span) : min(min(UV.x,1.0-UV.x)*span.x,min(UV.y,1.0-UV.y)*span.y);
	if(d < 0.0) discard;
	vec3 gold = vec3(0.64,0.47,0.25);
	vec3 light = kind == 3 ? vec3(0.74,0.25,0.48) : vec3(0.26,0.62,0.72);
	if(kind == 1) {
		c *= vec3(0.76,0.68,0.92);
		if(d > 0.32 && d < 0.46) c = gold;
	} else if (kind >= 2) {
		float r = span.x*0.5-d;
		float a = atan(UV.y-0.5,UV.x-0.5);
		if (abs(r-4.25)<0.045 || abs(r-4.43)<0.025 || abs(d-1.08)<0.04) c = gold * 0.74;
		float sp = abs(fract(a*1.27324+0.5)-0.5)*r;
		if (sp<0.04 && d>1.08 && r>4.43) c = mix(c,light,0.39);
		if (abs(d-1.08)+sp*4.0<0.32) c = light;
	}
	if(d<0.53) c = vec3(0.085,0.071,0.185);
	if(abs(d-0.38)<0.048 || d<0.085) c = gold;
	if(abs(d-0.19)<0.039) c = light;
	ALBEDO = c;
}
