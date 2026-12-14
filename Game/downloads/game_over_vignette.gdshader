shader_type canvas_item;
render_mode unshaded;
uniform float vignette_strength : hint_range(0.0,1.0) = 0.88;
uniform float vignette_radius : hint_range(0.1,1.0) = 0.40;
uniform vec4 edge_color : source_color = vec4(0.018,0.003,0.002,1.0);
varying float fade_alpha;
void vertex() { fade_alpha = COLOR.a; }
void fragment() {
    vec2 p = (UV-vec2(0.5))*vec2(1.5,1.05);
    float edge = smoothstep(vignette_radius,0.99,length(p));
    COLOR = vec4(edge_color.rgb,edge*vignette_strength*fade_alpha);
}
