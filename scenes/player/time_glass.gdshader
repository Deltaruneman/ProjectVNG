shader_type canvas_item;
render_mode unshaded;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear, repeat_disable;
uniform float elapsed = 0.0;
uniform float strength = 1.0;
uniform vec2 origin = vec2(0.5);
float hash(vec2 p) { return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }
void fragment() {
	vec2 aspect=vec2(SCREEN_PIXEL_SIZE.y/SCREEN_PIXEL_SIZE.x,1.0);
	vec2 dp=(SCREEN_UV-origin)*aspect;
	// Angular wedges crossed by irregular rings produce splinter-like panes.
	float angle=atan(dp.y,dp.x);
	float sector=floor((angle+3.141593)*3.82);
	float radial=length(dp);
	float band=floor(radial*5.5+hash(vec2(sector,2.0))*0.6);
	float random=hash(vec2(sector,band));
	float motion=max(0.0,elapsed-0.08);
	vec2 drift=normalize(dp+vec2(0.0001))*(0.025+random*0.09)*motion;
	drift.y-=motion*motion*(0.2+random*0.6);
	vec2 uv=SCREEN_UV-drift/aspect;
	float split=motion*(0.006+random*0.018);
	vec3 col=vec3(texture(screen_tex,uv+vec2(split,0)).r,texture(screen_tex,uv).g,texture(screen_tex,uv-vec2(split,0)).b);
	float spoke=abs(fract((angle+3.141593)*3.82)-0.5);
	float ring=abs(fract(radial*5.5+hash(vec2(sector,2.0))*0.6)-0.5);
	float edge=min(spoke*max(radial,0.04),ring*0.12);
	float crack=1.0-smoothstep(0.001,0.005,edge);
	float gleam=1.0-smoothstep(0.004,0.012,edge);
	float flash=max(0.0,1.0-elapsed/0.07);
	col=mix(col,col*vec3(0.74,0.92,1.18)+vec3(0.025,0.045,0.08),0.45);
	col+=vec3(0.65,0.86,1.0)*gleam*0.6+vec3(1.0,0.87,0.57)*crack*0.8;
	col=mix(col,vec3(0.9,0.97,1.0),flash*0.58);
	float alpha=(1.0-smoothstep(0.24+random*0.12,0.7,elapsed))*strength;
	alpha*=smoothstep(0.0,0.001+motion*0.045,edge);
	COLOR=vec4(col,alpha);
}
