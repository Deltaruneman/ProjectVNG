shader_type canvas_item;
render_mode unshaded;
uniform vec3 dust : source_color = vec3(0.3,0.14,0.45);
uniform float frenzy = 0.;
float hash(vec2 p) {
	return fract(sin(dot(p,vec2(127.1,311.7))) * 43758.5);
}
void fragment(){
	vec2 p = (UV-0.5)*vec2(SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x,1.);
	float r = length(p);
	float a = atan(p.y,p.x + 0.0001);
	float swirl = a*4. - TIME*0.3 + 10.*r + 1.25*sin(a*6. + TIME*0.24);
	vec3 col = vec3(0.012,0.004,0.034) + dust * (0.22 + 0.14 * sin(swirl) + 0.05 * sin(4.0*swirl));
	for(int i=1; i<=2; i++){
		vec2 q = p * (40.0 * float(i)) + vec2(0.,TIME*0.4*float(i));
		float n = hash(floor(q));
		float s = max(0.,1.-length(fract(q)-0.5)*10.);
		col += step(0.85,n)*s*(0.6+0.4*sin(TIME*3.+n*119.))*vec3(0.92,0.76,1.0);
	}
	col += frenzy * vec3(0.35,0.05,0.12)*pow(max(0.,sin(35.*r - TIME*2.4 + sin(swirl))),4.);
	COLOR=vec4(col,1.);
}
