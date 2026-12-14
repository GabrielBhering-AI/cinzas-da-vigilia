shader_type canvas_item;

// Movimento intencionalmente discreto: so a camada de fogo recebe esta animacao.
uniform float flame_speed : hint_range(0.1, 4.0) = 1.2;
uniform float movement_px : hint_range(0.0, 8.0) = 3.2;
uniform float glow_variation : hint_range(0.0, 0.25) = 0.06;

varying vec4 vertex_tint;

void vertex() {
    vertex_tint = COLOR;
}

void fragment() {
    float waviness = sin(UV.y * 32.0 - TIME * flame_speed + UV.x * 13.0);
    waviness += 0.25 * sin(UV.y * 21.0 - TIME * flame_speed * 0.67);

    vec2 shift = vec2(
        waviness * movement_px * TEXTURE_PIXEL_SIZE.x,
        0.0
    );

    vec2 sample_uv = clamp(UV + shift, vec2(0.0), vec2(1.0));
    vec4 flame = texture(TEXTURE, sample_uv);

    float brightness = 1.0 + glow_variation * (
        0.6 * sin(TIME * 1.45 + UV.x * 8.0) +
        0.4 * sin(TIME * 2.1 - UV.x * 10.0)
    );
    flame.rgb = clamp(flame.rgb * brightness, vec3(0.0), vec3(1.0));

    COLOR = flame * vertex_tint;
}
