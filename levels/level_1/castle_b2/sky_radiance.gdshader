shader_type sky;
float hash21(vec2 p) { return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }
float noise2(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f*f*(3.0-2.0*f);
	return mix(mix(hash21(i),hash21(i+vec2(1,0)),f.x),mix(hash21(i+vec2(0,1)),hash21(i+vec2(1,1)),f.x),f.y);
}
void sky() {
	vec3 direction = normalize(EYEDIR);
	float height = abs(direction.y);
	vec3 void_sky = mix(vec3(0.11,0.11,0.18),vec3(0.025,0.028,0.065),pow(height,0.65));
	vec2 plane = direction.xz/(height+0.32)*2.2;
	float banks = noise2(plane)*0.65+noise2(plane*2.1+4.3)*0.25+noise2(plane*4.2)*0.1;
	float cloud = smoothstep(0.42,0.72,banks);
	vec3 color = mix(void_sky,vec3(0.20,0.22,0.30),cloud*0.78);
	float eclipse = pow(max(dot(direction,normalize(vec3(-0.3,0.8,-0.5))),0.0),72.0);
	COLOR = color + vec3(0.46,0.36,0.24)*eclipse*0.95;
}
