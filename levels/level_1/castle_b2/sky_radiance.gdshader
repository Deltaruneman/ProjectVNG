shader_type sky;
float hash21(vec2 p) { return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }
float noise2(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f*f*(3.0-2.0*f);
	return mix(mix(hash21(i),hash21(i+vec2(1,0)),f.x),mix(hash21(i+vec2(0,1)),hash21(i+vec2(1,1)),f.x),f.y);
}
void sky() {
	vec3 direction = normalize(EYEDIR);
	float height = abs(direction.y);
	vec3 blue = mix(vec3(0.76,0.87,0.98),vec3(0.20,0.43,0.78),pow(height,0.65));
	vec2 plane = direction.xz/(height+0.32)*2.2;
	float banks = noise2(plane)*0.65+noise2(plane*2.1+4.3)*0.25+noise2(plane*4.2)*0.1;
	float cloud = smoothstep(0.45,0.69,banks);
	vec3 color = mix(blue,vec3(0.97,0.98,1.0),cloud*0.85);
	float sun = pow(max(dot(direction,normalize(vec3(-0.3,0.8,-0.5))),0.0),96.0);
	COLOR = color + vec3(1.0,0.85,0.62)*sun*1.8;
}
