shader_type canvas_item;
render_mode unshaded;
uniform float dawn;
uniform float heat;
void fragment(){
	if (textureSize(TEXTURE,0) == ivec2(1280,608)) {
		vec2 p=UV*vec2(480.,228.);
		vec3 base=COLOR.rgb;
		float dx=min(min(abs(p.x-49.),abs(p.x-119.)),min(abs(p.x-359.),abs(p.x-429.)));
		float glass=(1.-smoothstep(23.,28.,dx)) * smoothstep(15.,50.,p.y)*(1.-smoothstep(143.,161.,p.y));
		float ruby=max(0.,base.r-max(base.g,base.b));
		float light=glass*ruby*(.86+.82*dawn);
		vec3 amber=vec3(1.55,.58,.085)*light;
		float halo=length(vec2(dx,(p.y-96.)*.65));
		amber+=vec3(1.,.28,.05)*pow(max(0.,1.-halo/76.),2.)*(.18+.62*dawn);
		float sun=max(0.,1.-distance(p,vec2(240.,90.))/173.);
		float fire=max(0.,1.-distance(p,vec2(240.,184.))/108.);
		COLOR.rgb=base*(.66+.27*dawn)+amber+vec3(1.,.67,.22)*sun*dawn*.62+vec3(1.,.66,.12)*fire*heat;
		float peace=smoothstep(.74,1.,dawn);
		COLOR.rgb=mix(COLOR.rgb,vec3(COLOR.r*.96,COLOR.g+.14*ruby,COLOR.b+.055*ruby),peace);
		COLOR.rgb*=.70+.30*clamp(dawn+heat,0.,1.);
	} else if (textureSize(TEXTURE,0).x >= 768 && textureSize(TEXTURE,0).x == textureSize(TEXTURE,0).y) {
		COLOR.rgb += vec3(.17,.11,.045)*heat;
	}
}
