shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform int shape = 3;
uniform vec2 span;
uniform float progress = 0.;
uniform vec3 hue : source_color;
varying vec2 pos;
void vertex() {
	pos = (MODEL_MATRIX*vec4(VERTEX,1.)).xz;
}
void fragment() {
	if(max(abs(pos.x), abs(pos.y))>9.) discard;
	vec2 p = (UV-0.5)*span;
	vec2 edge = 0.5*span - abs(p);
	float border = min(edge.x,edge.y);
	float rim = 1.-smoothstep(0.03,0.085,border);
	float countdown = 1.-smoothstep(0.,0.09,abs(border - 0.5*span.y*(1.-progress)));
	float path = span.x > 20. ? abs(p.y) : abs(length(p)-2.55);
	float ray = exp(-path*7.);
	float diamond = abs(fract((p.x+0.5)*0.5)-0.5)*2.+path;
	float gem = 1.-smoothstep(0.12,0.19,diamond);
	float heat = progress*progress;
	ALBEDO = hue * (0.52+0.47*heat+rim+ray) + vec3(1.,0.64,0.26)*(rim*0.5+gem+0.3*countdown);
	ALPHA = min(1.,0.18+0.18*heat+rim*0.6+countdown*0.29+ray*0.64+gem);
}
