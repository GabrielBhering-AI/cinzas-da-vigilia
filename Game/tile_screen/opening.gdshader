shader_type canvas_item;
uniform float progress=0.;
uniform int style=2;
void fragment(){
	vec2 p=UV*vec2(480.,270.);
	float t=progress;
	float sky=smoothstep(.12,.47,t);
	float logo=smoothstep(.27,.76,t);
	// The artwork includes the letters. Fade warm pigments over the original cool shadows.
	float band = smoothstep(110.,147.,p.x)*(1.-smoothstep(333.,370.,p.x))*(1.-smoothstep(120.,145.,p.y));
	float pigment = smoothstep(.015,.16,COLOR.r-COLOR.b*.68);
	float mask = band*pigment;
	float altar=distance(p,vec2(416.,208.));
	if(style==2){
		sky=max(smoothstep(.08,.25,t)*(1.-smoothstep(14.,57.,altar)),smoothstep(.08,.4,t-altar*.00059));
	}
	if(style==3){
		float seed=fract(sin(dot(floor(p*.6),vec2(13.,37.)))*4358.);
		logo=smoothstep(.27,.59,t-seed*.11-UV.x*.13);
	}
	if(style==4){
		sky=smoothstep(.07,.42,t);
		COLOR.rgb=mix(vec3(dot(COLOR.rgb,vec3(.21,.72,.07)))*.52,COLOR.rgb,smoothstep(.36,.7,t));
	}
	if(style==5){sky=smoothstep(.0,.53,t);logo=smoothstep(.09,.64,t);}
	vec3 backdrop = min(COLOR.rgb,vec3(.045,.069,.087)) + COLOR.rgb*.065;
	COLOR.rgb = mix(COLOR.rgb*sky, backdrop*sky + (COLOR.rgb-backdrop)*logo,mask);
}
