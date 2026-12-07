shader_type canvas_item;
render_mode unshaded;
// Adapted from xxidbr9, Balatro Background Shader (Godot Shaders).
// https://godotshaders.com/shader/balatro-background-shader/
// Source page identifies Shadertoy / CC BY-NC-SA 3.0 provenance. See pixel-ui README.
uniform vec4 colour_1 : source_color = vec4(0.25, 0.11, 0.37, 1.0);
uniform vec4 colour_2 : source_color = vec4(0.05, 0.26, 0.32, 1.0);
uniform vec4 colour_3 : source_color = vec4(0.025, 0.035, 0.07, 1.0);
uniform float move_speed : hint_range(0.0, 10.0) = 1.4;
uniform float spin_amount = 0.25;
uniform float contrast = 3.5;
uniform float pixel_filter = 420.0;
void fragment() {
    vec2 screen_size = 1.0 / SCREEN_PIXEL_SIZE;
    float pixel_size = max(1.0, length(screen_size) / pixel_filter);
    vec2 uv = (floor(SCREEN_UV * screen_size / pixel_size) * pixel_size - 0.5 * screen_size) / length(screen_size);
    float radius = length(uv);
    float angle = atan(uv.y, uv.x) + 302.6 - 20.0 * (spin_amount * radius + 1.0 - spin_amount);
    uv = vec2(radius * cos(angle), radius * sin(angle)) * 30.0;
    vec2 flow = vec2(uv.x + uv.y);
    float speed = TIME * move_speed;
    for (int i = 0; i < 5; i++) {
        flow += sin(max(uv.x, uv.y)) + uv;
        uv += 0.5 * vec2(cos(5.1123314 + 0.353 * flow.y + speed * 0.131121), sin(flow.x - 0.113 * speed));
        uv -= cos(uv.x + uv.y) - sin(uv.x * 0.711 - uv.y);
    }
    float mix_contrast = 0.25 * contrast + 0.5 * spin_amount + 1.2;
    float paint = clamp(length(uv) * 0.035 * mix_contrast, 0.0, 2.0);
    float first = max(0.0, 1.0 - mix_contrast * abs(1.0 - paint));
    float second = max(0.0, 1.0 - mix_contrast * abs(paint));
    float third = 1.0 - min(1.0, first + second);
    vec3 ink = (0.3 / contrast) * colour_1.rgb + (1.0 - 0.3 / contrast) * (colour_1.rgb * first + colour_2.rgb * second + colour_3.rgb * third);
    float vignette = smoothstep(0.2, 0.72, length((SCREEN_UV - 0.5) * vec2(1.0, 0.8)));
    COLOR = vec4(ink * (1.0 - 0.5 * vignette), 1.0) * COLOR;
}
