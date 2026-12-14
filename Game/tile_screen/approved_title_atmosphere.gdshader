shader_type canvas_item;
render_mode unshaded;

uniform sampler2D cloth_mask : filter_linear, repeat_disable;
uniform sampler2D cloth_underlay : filter_linear, repeat_disable;
varying vec4 tint;

const float TAU = 6.28318530718;
const float ASPECT = 1.777;

void vertex() {
    tint = COLOR;
}

float glow_at(vec2 uv, vec2 center, vec2 scale_uv) {
    vec2 d = (uv - center) * scale_uv;
    return exp(-dot(d, d));
}

void add_circle_animation(inout vec3 color, vec2 uv, float t) {
    vec2 center = vec2(0.5, 0.257);
    vec2 d = (uv - center) * vec2(ASPECT, 1.0);
    float radius = length(d);
    float angle = atan(d.y, d.x);

    float pulse = 0.5 + 0.5 * sin(t * 1.45);
    float ring_radius = 0.286 + 0.003 * sin(t * 1.8);

    float ring = exp(-pow((radius - ring_radius) / 0.0105, 2.0));
    float soft_outer = exp(-pow((radius - (ring_radius + 0.018)) / 0.040, 2.0));
    float soft_inner = exp(-pow((radius - (ring_radius - 0.020)) / 0.030, 2.0));
    float center_glow = exp(-pow(radius / 0.20, 2.0));

    float rune_band = exp(-pow((radius - ring_radius) / 0.020, 2.0));
    float rotating_runes = pow(max(0.0, sin(angle * 12.0 - t * 1.10)), 7.0) * rune_band;
    float sweep = pow(max(0.0, sin(angle * 2.0 - t * 1.85 + radius * 9.0)), 3.0) * ring;
    float spokes = pow(max(0.0, cos(angle * 8.0 + t * 0.75)), 12.0) * exp(-pow((radius - (ring_radius - 0.004)) / 0.030, 2.0));

    vec3 deep_red = vec3(0.36, 0.01, 0.03);
    vec3 bright_red = vec3(0.96, 0.10, 0.12);
    vec3 hot_red = vec3(1.0, 0.33, 0.22);

    color += deep_red * center_glow * (0.06 + 0.06 * pulse);
    color += bright_red * ring * (0.18 + 0.20 * pulse);
    color += hot_red * sweep * (0.09 + 0.08 * pulse);
    color += bright_red * rotating_runes * (0.10 + 0.06 * pulse);
    color += hot_red * spokes * 0.05;
    color += bright_red * soft_outer * 0.06 * (0.65 + 0.35 * pulse);
    color += deep_red * soft_inner * 0.05;

    for (int i = 0; i < 8; i++) {
        float fi = float(i);
        float travel = fract(t * (0.085 + fi * 0.003) + fi * 0.137);
        float orbit_angle = travel * TAU + fi * 0.71;
        float orbit_radius = ring_radius + 0.006 * sin(t * 1.8 + fi * 1.3);
        vec2 orbit_offset = vec2(cos(orbit_angle), sin(orbit_angle)) * vec2(1.0 / ASPECT, 1.0) * orbit_radius;
        vec2 mote = center + orbit_offset;
        float mote_core = glow_at(uv, mote, vec2(950.0, 520.0));
        float mote_halo = glow_at(uv, mote, vec2(210.0, 120.0));
        float mote_fade = 0.4 + 0.6 * sin(travel * 3.14159265);
        color += vec3(1.0, 0.26, 0.20) * (mote_core * 0.95 + mote_halo * 0.12) * mote_fade;
    }
}

void add_savepoint_animation(inout vec3 color, vec2 uv, float t) {
    vec2 d = (uv - vec2(0.866, 0.772)) * vec2(ASPECT, 1.0);
    float radius = length(d);
    float angle = atan(d.y, d.x);
    float orb = 1.0 - smoothstep(0.047, 0.056, radius);
    float swirl = pow(max(0.0, sin(angle * 3.0 - radius * 105.0 - t * 3.4)), 7.0) * orb;
    float ring = exp(-pow((radius - (0.043 + 0.003 * sin(t * 2.0))) / 0.005, 2.0));
    float pulse = 0.55 + 0.30 * sin(t * 2.3) + 0.15 * sin(t * 5.1);
    color += vec3(0.35, 0.06, 0.44) * swirl * 0.65;
    color += vec3(0.29, 0.06, 0.40) * ring * (0.35 + 0.35 * sin(angle * 2.0 - t * 3.0));
    float altar = glow_at(uv, vec2(0.866, 0.772), vec2(18.0, 14.0));
    color += vec3(0.18, 0.035, 0.22) * altar * pulse;

    for (int i = 0; i < 16; i++) {
        float f = float(i);
        float life = fract(t * (0.29 + mod(f, 4.0) * 0.045) + f * 0.6180339);
        vec2 mote = vec2(0.866 + sin(f * 2.4 + life * 5.0) * (0.018 + life * 0.023), 0.803 - life * 0.185);
        float fade = sin(life * 3.14159265);
        float core = glow_at(uv, mote, vec2(900.0, 500.0));
        float halo = glow_at(uv, mote, vec2(220.0, 125.0));
        color += vec3(0.95, 0.29, 1.0) * fade * (core * 0.85 + halo * 0.12);
    }
}

void fragment() {
    vec2 uv = UV;
    float t = TIME;
    vec4 base = texture(TEXTURE, uv);

    vec3 rgb = base.rgb;
    add_circle_animation(rgb, uv, t);
    add_savepoint_animation(rgb, uv, t);

    COLOR = vec4(clamp(rgb, vec3(0.0), vec3(1.0)), base.a) * tint;
}
