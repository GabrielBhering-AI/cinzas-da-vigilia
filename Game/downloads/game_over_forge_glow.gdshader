shader_type canvas_item;
render_mode unshaded;

uniform float intensity : hint_range(0.0, 2.0) = 1.0;
uniform float speed : hint_range(0.0, 2.0) = 0.65;
uniform float flame_strength : hint_range(0.0, 2.0) = 0.95;
uniform float smoke_strength : hint_range(0.0, 2.0) = 0.75;
uniform float texture_strength : hint_range(0.0, 1.0) = 0.65;
uniform bool show_flames = true;
varying float fade_alpha;

void vertex() { fade_alpha = COLOR.a; }

float hash21(vec2 p) {
    return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}
float noise2(vec2 p) {
    vec2 i = floor(p), f = fract(p);
    f = f*f*(3.0-2.0*f);
    return mix(mix(hash21(i),hash21(i+vec2(1.,0.)),f.x),
               mix(hash21(i+vec2(0.,1.)),hash21(i+vec2(1.,1.)),f.x),f.y);
}
float fbm(vec2 p) {
    float n = 0.0, a = 0.5;
    for (int i=0; i<4; i++) {
        n += noise2(p)*a;
        p = mat2(vec2(1.6,1.2),vec2(-1.2,1.6))*p + 13.7;
        a *= 0.5;
    }
    return n;
}
void fragment() {
    vec2 uv = UV;
    float t = TIME * speed;
    vec2 p = (uv-vec2(0.5,0.41))*vec2(1.45,1.0);
    float halo = exp(-dot(p,p)*8.0)*(0.91+0.09*sin(t*1.7));
    float side = 1.0-smoothstep(0.08,0.36,min(uv.x,1.0-uv.x));
    float h = 1.0-uv.y;
    vec2 flow = vec2(uv.x*9.0, uv.y*5.0+t*0.22);
    float bend = fbm(flow*0.7+vec2(t*0.07,0.0));
    float smoke = fbm(flow+vec2(bend*2.4,0.0));
    float wisps = smoothstep(0.39,0.83,smoke)*side*(1.0-smoothstep(0.05,0.96,h));
    float grain = noise2(uv*vec2(145.0,85.0));
    float stone = fbm(uv*vec2(17.0,12.0));
    float base = (0.5+0.5*stone)*(0.85+0.15*grain);
    vec3 color = vec3(0.08,0.012,0.006)*base*texture_strength;
    color += vec3(0.29,0.046,0.006)*halo*intensity;
    color += vec3(0.23,0.065,0.023)*wisps*smoke_strength;
    // Fluxo ascendente: ruido deformado, altura irregular e filamentos quentes.
    float fire = 0.0;
    if (show_flames) {
        vec2 f = vec2(uv.x*17.0,uv.y*8.0+t*0.85);
        float warp = fbm(f*0.65+vec2(8.0,0.0));
        float n = fbm(f+vec2(warp*3.4,0.0));
        float height = (0.06+0.30*pow(side,1.6))*(0.62+0.62*noise2(vec2(uv.x*13.0,t*0.6)));
        float body = n - h/max(height,0.01)*0.70;
        fire = smoothstep(0.24,0.64,body)*side*flame_strength;
        float filaments = smoothstep(0.57,0.83,body)*side*flame_strength;
        color += vec3(0.92,0.15,0.012)*fire + vec3(1.0,0.55,0.09)*filaments;
    }
    float alpha = clamp(0.22*texture_strength+0.30*halo*intensity+0.40*wisps*smoke_strength+fire*0.58,0.0,0.88);
    // Converte a luz acumulada em cor com alpha reto (blend normal).
    COLOR = vec4(clamp(color/max(alpha,0.001),vec3(0.0),vec3(1.0)),alpha*fade_alpha);
}
