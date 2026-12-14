shader_type canvas_item;
render_mode unshaded;
uniform vec4 hue : source_color = vec4(1.0);
uniform float recolor = 0.0;
varying vec4 vertex_tint;
void vertex(){vertex_tint=COLOR;}
void fragment(){
 vec4 tex = texture(TEXTURE, UV);
 float v = max(max(tex.r,tex.g),tex.b);
 float bright = smoothstep(.4,1.,v);
 vec3 colored = mix(hue.rgb * v * .65, mix(hue.rgb,vec3(1.),.48)*v,bright);
 COLOR = vec4(mix(tex.rgb,colored,recolor),tex.a) * vertex_tint;
}
