shader_type canvas_item;
uniform vec4 boss_tint : source_color = vec4(0.78,0.69,1.0,1.0);
varying vec4 vertex_tint;
void vertex() { vertex_tint = COLOR; }
void fragment() {
	vec4 pixel = texture(TEXTURE,UV);
	// Only the red fill of the original Fairy atlas changes; gold rim/black empty stay intact.
	float fill = step(0.32,pixel.r) * (1.0-step(0.24,pixel.g)) * (1.0-step(0.24,pixel.b));
	vec3 ink = boss_tint.rgb * (0.45+0.55*pixel.r);
	COLOR = vec4(mix(pixel.rgb,ink,fill),pixel.a) * vertex_tint;
}
