shader_type canvas_item;

uniform float pixel_size : hint_range(1.0, 20.0) = 5.0;
uniform float color_steps : hint_range(2.0, 32.0) = 8.0;
uniform float alpha_cutoff : hint_range(0.0, 1.0) = 0.15;

varying vec4 sprite_color;

void vertex() {
    sprite_color = COLOR;
}

void fragment() {
    vec2 tex_size = vec2(textureSize(TEXTURE, 0));

    vec2 pixel_uv = (
        floor(UV * tex_size / pixel_size) + 0.5
    ) * pixel_size / tex_size;

    vec4 col = texture(TEXTURE, pixel_uv);

    col.rgb = floor(
        col.rgb * color_steps + 0.5
    ) / color_steps;

    if (col.a < alpha_cutoff) {
        col.a = 0.0;
    }

    COLOR = col * sprite_color;
}