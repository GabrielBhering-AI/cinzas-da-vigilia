shader_type canvas_item;
render_mode unshaded;
uniform vec2 rect_size = vec2(270.0,42.0);
uniform float heat : hint_range(0.0,1.0) = 0.18;
varying float fade_alpha;
void vertex() { fade_alpha = COLOR.a; }
float hash21(vec2 p) { return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }
float noise2(vec2 p) {
    vec2 i=floor(p), f=fract(p); f=f*f*(3.0-2.0*f);
    return mix(mix(hash21(i),hash21(i+vec2(1.,0.)),f.x),mix(hash21(i+vec2(0.,1.)),hash21(i+vec2(1.,1.)),f.x),f.y);
}
// Distancia para um retangulo com cantos chanfrados.
float bevel(vec2 p,vec2 b,float cut) {
    vec2 q=abs(p)-b;
    return max(max(q.x,q.y),(q.x+q.y+cut)*0.7071068);
}
float line_at(float d,float pos,float width) { return 1.0-smoothstep(width,width+0.45,abs(d-pos)); }
void fragment() {
    vec2 sz=max(rect_size,vec2(12.0));
    vec2 p=(UV-0.5)*sz;
    vec2 b=sz*0.5-vec2(2.0);
    float d=bevel(p,b,5.0);
    float inside=1.0-smoothstep(-0.15,0.65,d);
    float glow=exp(-max(d,0.0)*0.9)*smoothstep(-2.0,0.0,d);
    float n=noise2(UV*vec2(45.0,13.0))+0.25*hash21(floor(UV*sz*2.0));
    vec3 base=mix(vec3(0.045,0.012,0.008),vec3(0.13,0.035,0.012),n*0.62);
    float bottom=exp(-pow((1.0-UV.y)*5.0,2.0));
    base += vec3(0.32,0.065,0.006)*bottom*(0.22+heat*0.78);
    float outer=line_at(d,-0.8,0.58), inner=line_at(d,-3.0,0.32);
    float shine=pow(max(0.0,cos(UV.x*6.28318-TIME*2.0)),11.0);
    vec3 metal=mix(vec3(0.42,0.13,0.035),vec3(1.0,0.48,0.09),heat);
    base=mix(base,metal+vec3(0.42,0.24,0.06)*shine*(0.35+0.65*heat),outer);
    base=mix(base,metal*0.68+vec3(0.32,0.11,0.015)*shine,inner);
    // Rebites em losango, nos quatro cantos.
    vec2 corner=abs(p)-(b-vec2(7.0,6.0));
    float jewel=1.0-smoothstep(1.7,2.5,abs(corner.x)+abs(corner.y));
    base=mix(base,vec3(0.93,0.46,0.13)*(0.65+heat*0.35),jewel);
    float alpha=max(inside,glow*(0.18+heat*0.27));
    vec3 rgb=mix(vec3(0.75,0.17,0.025),base,inside);
    COLOR=vec4(clamp(rgb,vec3(0.0),vec3(1.0)),alpha*fade_alpha);
}
