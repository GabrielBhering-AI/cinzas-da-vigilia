shader_type canvas_item;
render_mode unshaded;
uniform float label_height = 30.0;
uniform float heat_strength : hint_range(0.0,1.0) = 0.75;
varying float local_y;
varying float local_x;
void vertex() { local_y=VERTEX.y; local_x=VERTEX.x; }
void fragment() {
    // COLOR ja inclui o atlas da fonte e a cor original; preserva a silhueta e o contorno.
    float v=clamp(local_y/max(label_height,1.0),0.0,1.0);
    vec3 hot=mix(vec3(1.0,0.98,0.78),vec3(1.0,0.38,0.10),smoothstep(0.14,0.96,v));
    float spark=pow(max(0.0,cos(local_x*0.038-TIME*1.65)),14.0);
    vec3 tint=mix(vec3(1.0),hot,heat_strength);
    COLOR.rgb=clamp(COLOR.rgb*tint*(0.96+0.10*spark),vec3(0.0),vec3(1.0));
}
