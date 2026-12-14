shader_type canvas_item;

uniform sampler2D hero_hd : source_color, filter_nearest, repeat_disable;
varying vec4 vertex_tint;

void vertex() {
    vertex_tint = COLOR;
}

void fragment() {
    COLOR = texture(hero_hd, UV) * vertex_tint;
}
