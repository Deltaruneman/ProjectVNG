shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D engraving : source_color, filter_nearest;
uniform vec2 axis = vec2(0.,1.);
uniform bool crossed = false;
uniform float split = 0.;
uniform float ascend = 0.;

float fissure(float across, float along) {
	float t = floor(along * 16.) / 16.;
	float seam = sin(3.3*t)*0.12 + sin(8.*t)*0.076 + sin(17.*t)*0.05;
	float branch = fract(t * 0.37);
	float fork = (0.32 - branch) * (sin(floor(t*0.37)*14.)*4.8);
	float core = across - seam;
	float spur = abs(core - fork) - 0.085 * branch;
	return min(abs(core) - 0.31 - seam*0.65, branch < 0.32 ? spur : 5.);
}

void fragment() {
	vec2 p = (UV - 0.5) * 18.;
	vec2 tangent = vec2(axis.y,-axis.x);
	float x = dot(p, tangent);
	float y = dot(p, axis);
	vec2 displacement = sign(y)*axis;
	if (crossed) displacement += sign(x)*tangent;
	vec3 stone = texture(engraving,UV - 0.018 * split * displacement).rgb;
	vec3 col = stone * (0.74 + 0.24 * ascend);
	col += vec3(0.14,0.016,0.08)*ascend*pow(max(0.,cos(2.5*length(p)-TIME*3.)),14.);
	if (split > 0.001) {
		float d = fissure(y,x);
		if (crossed) d = min(d,fissure(x,-y));
		vec3 abyss = vec3(0.009,0.002,0.025);
		vec3 fire = vec3(1.6,0.21,0.025);
		vec3 rim = vec3(1.5,0.97,0.52);
		vec3 edge = fire*exp(-abs(d)*8.) + rim*(1.-smoothstep(0.022,0.068,abs(d)));
		vec3 halo = vec3(0.64,0.024,0.27)*exp(-abs(d)*2.8);
		col = mix(col, (d < 0. ? abyss : col+halo) + edge,split);
		float strike = crossed ? min(abs(x),abs(y)) : abs(y);
		col += vec3(2.,1.8,1.2)*exp(-strike*16.)*smoothstep(0.4,1.0,split);
	}
	ALBEDO = col;
}
