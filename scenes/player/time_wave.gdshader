shader_type canvas_item;
render_mode unshaded;
uniform sampler2D screen_tex : hint_screen_texture, filter_nearest, repeat_disable;
uniform vec2 origin = vec2(0.5);
uniform float elapsed = 0.0;

void fragment() {
	vec2 aspect = vec2(SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x, 1.0);
	vec2 dp = (SCREEN_UV - origin) * aspect;
	float radius = length(dp);
	float t = min(elapsed, 5.0 - elapsed);
	float front = smoothstep(0.0, 0.57, t) * 2.4;
	float band = 1.0 - smoothstep(0.0, 0.10, abs(radius-front));
	float inside = 1.0 - smoothstep(front - 0.03, front + 0.03, radius);
	vec2 uv = SCREEN_UV - dp / aspect * band * 0.12;
	vec3 col = textureLod(screen_tex, uv, 0.0).rgb;
	float l = dot(col,vec3(0.299,0.587,0.114));
	vec3 still = mix(vec3(0.035,0.04,0.125), vec3(0.76,0.95,1.0), l);
	still = mix(still,col,0.20) * (1.03 - 0.25 * smoothstep(0.35,1.1,radius));
	vec3 frozen = mix(col,still,inside);
	float a = atan(dp.y,dp.x + 0.00001);
	float ticks = step(0.92,cos(60.0*a)) * smoothstep(0.35,0.39,radius) * (1.0-smoothstep(0.40,0.41,radius));
	vec3 gold = vec3(1.0,0.79,0.33);
	frozen += gold * ticks * 0.36 * inside;
	COLOR = vec4(mix(frozen,1.0-col.bgr,band*0.78) + gold * pow(band,5.0)*0.8, 1.0);
}
