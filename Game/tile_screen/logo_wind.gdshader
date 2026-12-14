
shader_type canvas_item;

uniform float wind_speed : hint_range(0.0, 5.0) = 1.5;
uniform float wind_strength : hint_range(0.0, 0.03) = 0.012;
uniform float flame_speed : hint_range(0.0, 10.0) = 4.0;
uniform float flame_glow : hint_range(0.0, 1.0) = 0.25;

varying vec4 logo_tint;

void vertex() {
    logo_tint = COLOR;
}

float heat_mask(vec3 color) {
    float red_amount = color.r - max(
        color.g * 1.65,
        color.b * 1.3
    );

    return smoothstep(0.09, 0.26, red_amount);
}

void fragment() {
    vec4 original = texture(TEXTURE, UV);

    // Mantém o efeito nas laterais da logo
    float left_side = 1.0 - smoothstep(0.25, 0.43, UV.x);
    float right_side = smoothstep(0.57, 0.75, UV.x);
    float sides = clamp(left_side + right_side, 0.0, 1.0);

    // Região vertical dos tecidos e extremidades das letras
    float vertical = smoothstep(0.17, 0.25, UV.y)
        * (1.0 - smoothstep(0.65, 0.75, UV.y));

    // Ondulação principal
    float wave = sin(
        UV.x * 20.0 + UV.y * 7.0 + TIME * wind_speed
    );

    // Segunda onda para dar movimento mais orgânico
    float wave_detail = sin(
        UV.x * 31.0 - UV.y * 12.0
        + TIME * wind_speed * 0.65
    );

    float movement = wave * 0.75 + wave_detail * 0.25;

    vec2 moved_uv = UV + vec2(
        0.0,
        movement * wind_strength * sides * vertical
    );

    moved_uv = clamp(moved_uv, vec2(0.0), vec2(1.0));

    vec4 moved = texture(TEXTURE, moved_uv);

    float heat = max(
        heat_mask(original.rgb),
        heat_mask(moved.rgb)
    );

    float influence = heat * sides * vertical;

    
    // Resultado da animacao do tecido
    vec4 result = mix(original, moved, influence);

    // Detecta os tons quentes da imagem
    float heat_color = smoothstep(
        0.10, 0.35, result.r - result.b
    ) * smoothstep(
        0.02, 0.15, result.r - result.g
    );

    // Prioriza o fogo acima das letras
    float top_flames = 1.0 - smoothstep(
        0.36, 0.56, UV.y
    );

    // Inclui a regiao central da espada
    float sword_area = 1.0 - smoothstep(
        0.035, 0.09, abs(UV.x - 0.5)
    );

    float fire_region = max(
        top_flames,
        sword_area * (1.0 - smoothstep(0.55, 0.80, UV.y))
    );
  
    
    


    // Oscilacoes para simular fogo tremulando
    float flicker = 0.55
        + 0.25 * sin(TIME * flame_speed + UV.x * 18.0)
        + 0.20 * sin(TIME * flame_speed * 1.71 - UV.y * 21.0);

    // Adiciona um brilho alaranjado
    result.rgb = min(
        result.rgb + vec3(1.0, 0.38, 0.08)
        * heat_color * fire_region * flicker * flame_glow,
        vec3(1.0)
    );

    
    // Remove o fundo preto da imagem
    float brightness = max(
        result.r,
        max(result.g, result.b)
    );

    // Torna os pixels escuros transparentes
    float alpha_mask = smoothstep(
        0.008, 0.05, brightness
    );

    result.a *= alpha_mask;

    COLOR = result * logo_tint;



}
