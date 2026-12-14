
shader_type canvas_item;

uniform vec4 top_color : source_color =
    vec4(0.035, 0.030, 0.045, 1.0);

uniform vec4 bottom_color : source_color =
    vec4(0.006, 0.006, 0.012, 1.0);

uniform vec4 glow_color : source_color =
    vec4(0.85, 0.22, 0.05, 1.0);

uniform float glow_strength :
    hint_range(0.0, 0.6) = 0.18;

void fragment() {
    vec2 uv = UV;

    // Degrade escuro vertical
    float vertical = smoothstep(0.0, 1.0, uv.y);

    vec3 background = mix(
        top_color.rgb,
        bottom_color.rgb,
        vertical
    );

    // Brilho alaranjado atras da logo
    vec2 glow_center = vec2(0.5, 0.34);

    vec2 offset = (uv - glow_center)
        * vec2(1.6, 2.0);

    float glow = exp(
        -dot(offset, offset) * 7.0
    );

    background += glow_color.rgb
        * glow * glow_strength;

    // Escurece as bordas da tela
    float distance_center = length(
        (uv - vec2(0.5, 0.5))
        * vec2(1.1, 1.0)
    );

    float vignette = 1.0 - 0.38
        * smoothstep(0.25, 0.75, distance_center);

    COLOR = vec4(background * vignette, 1.0);
}
