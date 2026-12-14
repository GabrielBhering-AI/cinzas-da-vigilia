shader_type canvas_item;
render_mode unshaded;
uniform float age;
uniform float freedom;

float hash(vec2 p){
	vec3 v = fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));
	v += dot(v,v.yzx+33.33);
	return fract((v.x+v.y)*v.z);
}
float noise(vec2 p){
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f*f*(3.0-2.0*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),
		mix(hash(i+vec2(0,1)),hash(i+1.0),f.x),f.y);
}
float smoke(vec2 p){
	return noise(p)*.56+noise(p*2.13)*.28+noise(p*4.7)*.12+noise(p*9.3)*.04;
}
void fragment(){
	vec2 p = (floor(UV*vec2(178.,190.))-vec2(89.,155.))/78.;
	p.y *= -1.;
	float t = age*(1.0-.38*freedom);
	float y = p.y;
	float rise = y-t*.85;
	float n = smoke(vec2(p.x*5.,rise*2.8));
	float curl = smoke(vec2(p.x*3.+n*2.,rise*2.-t*.7));
	float bend = p.x + (n-.5)*(.18+.55*max(y,0.))+.055*sin(y*6.-t*3.)*y;
	float width = .34*(1.-smoothstep(.14,1.34,y));
	float dist = abs(bend)-width + (curl-.47)*.50;
	dist += max(0.,-y)*1.7+max(0.,y-1.03)*.44;
	float burn = 1.-smoothstep(-.25,.14,dist);
	float base = smoothstep(-.16,.16,y);
	burn *= base;
	float core = length(vec2(p.x*1.35,(y-.36)*.9));
	float flare = exp(-core*3.)*(.78+.15*sin(t*4.));
	float arc = abs(length(vec2(p.x,(y-.48)))-.52-.07*(n-.5));
	float halo = exp(-arc*90.)*smoothstep(.25,.7,curl);
	float heat = max(burn,halo*.82);
	vec3 outer = mix(vec3(.84,.014,.056),vec3(1.,.45,.055),freedom);
	vec3 inner = mix(vec3(1.,.28,.025),vec3(1.,.84,.32),freedom);
	vec3 fire = mix(outer,inner,smoothstep(.34,.79,heat));
	fire = mix(fire,vec3(1.,.97,.73),smoothstep(.76,.99,heat));
	float eclipse = 1.-smoothstep(.116,.128,core);
	fire = mix(fire,vec3(.095,.012,.043),eclipse*(1.-freedom));
	fire += vec3(1.,.63,.17)*exp(-abs(core-.126)*145.)*(1.-freedom);
	float alpha = max(smoothstep(.05,.5,heat),flare);
	alpha *= smoothstep(0.,.13,UV.y)*smoothstep(0.,.12,1.-UV.y);
	COLOR = vec4(fire,alpha);
}
