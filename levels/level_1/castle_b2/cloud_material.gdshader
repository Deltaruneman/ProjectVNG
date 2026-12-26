shader_type spatial;
render_mode unshaded;
uniform vec4 crest: source_color = vec4(0.22,0.23,0.31,1.0);
uniform vec4 belly: source_color = vec4(0.055,0.055,0.10,1.0);
varying vec3 cloud_normal;
void vertex() { cloud_normal = NORMAL; }
void fragment() {
	float light = smoothstep(-0.65,0.85,dot(normalize(cloud_normal),normalize(vec3(-0.25,1.0,0.2))));
	ALBEDO = mix(belly.rgb,crest.rgb,light);
}
