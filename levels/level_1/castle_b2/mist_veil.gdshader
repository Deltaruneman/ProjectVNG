shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform float phase = 0.0;
uniform float opacity: hint_range(0.0,1.0) = 0.7;
float hash21(vec2 p) { return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }
float noise2(vec2 p) { vec2 i=floor(p); vec2 f=fract(p); f=f*f*(3.0-2.0*f); return mix(mix(hash21(i),hash21(i+vec2(1,0)),f.x),mix(hash21(i+vec2(0,1)),hash21(i+vec2(1,1)),f.x),f.y); }
void fragment() {
	float edge = 1.0-smoothstep(0.34,0.5,length(UV-vec2(0.5)));
	float mist = noise2(UV*6.0+vec2(phase*0.06,-phase*0.03));
	ALBEDO = mix(vec3(0.18,0.24,0.38),vec3(0.52,0.62,0.74),mist);
	ALPHA = edge*mix(0.14,0.44,mist)*opacity;
}
