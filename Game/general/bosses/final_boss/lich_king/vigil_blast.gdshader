shader_type canvas_item;
render_mode unshaded;
uniform bool crimson = false;
uniform float blast_age = 0.0;
varying vec4 vertex_tint;
void vertex() { vertex_tint = COLOR; }
void fragment() {
    vec4 tex = texture(TEXTURE, UV);
    float v = max(tex.r, max(tex.g, tex.b));
    // Retain the authored veins, alpha silhouette and animated frame details.
    float vein = smoothstep(0.26, 0.97, v);
    float core = smoothstep(0.64, 1.0, v);
    float pulse = 0.88 + 0.12 * sin(blast_age * 11.0 + v * 5.0);
    vec3 shadow = crimson ? vec3(0.39, 0.018, 0.065) : vec3(0.25, 0.22, 0.46);
    vec3 body = crimson ? vec3(1.0, 0.10, 0.16) : vec3(0.77, 0.78, 0.97);
    vec3 tip = crimson ? vec3(1.0, 0.57, 0.37) : vec3(1.0, 0.99, 1.0);
    vec3 result = mix(shadow * (0.35 + v * 0.65), body, vein);
    result = mix(result, tip, core * pulse * 0.82);
    COLOR = vec4(result, tex.a) * vertex_tint;
}
