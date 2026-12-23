shader_type canvas_item;
render_mode unshaded;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear, repeat_disable;
uniform float elapsed = 0.0;
uniform float strength = 0.7;
uniform vec2 origin = vec2(0.5);
void fragment() {
	float fade = pow(max(0.0,1.0-elapsed/0.34),2.0)*strength;
	vec2 dp = SCREEN_UV-origin;
	vec2 uv = origin+dp*(1.0-0.085*fade);
	vec2 chroma = normalize(dp+vec2(0.0001))*0.007*fade;
	vec3 col = vec3(texture(screen_tex,uv+chroma).r,texture(screen_tex,uv).g,texture(screen_tex,uv-chroma).b);
	vec2 aspect = vec2(SCREEN_PIXEL_SIZE.y/SCREEN_PIXEL_SIZE.x,1.0);
	vec2 p = dp*aspect;
	float a = atan(p.y,p.x);
	float lines = pow(max(0.0,sin(a*67.0+sin(a*19.0)*3.0)),22.0)*smoothstep(0.16,0.65,length(p));
	col=mix(col,vec3(0.09,0.015,0.17),lines*fade*0.6);
	float flash = max(0.0,1.0-elapsed/0.055)*strength;
	col=mix(col,vec3(0.88,0.96,1.0),flash*0.34);
	col+=vec3(0.055,0.012,0.085)*fade;
	COLOR=vec4(col,1.0);
}
