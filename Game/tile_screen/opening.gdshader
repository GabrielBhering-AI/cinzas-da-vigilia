shader_type canvas_item;
uniform float progress=0.;
uniform int style=2;
void fragment(){
	vec2 p=UV*vec2(480.,270.);
	// Preserve the original arches. Repair only the two painted horizontal seams.
	float xdist=abs(p.x-240.);
	float side=sign(p.x-240.);
	float top=p.y<179.?143.8:213.8;
	float sy=sign(p.y-179.);
	float inset=(p.y-top)*(-sy);
	float inside=63.-xdist;
	float rim=min(inset,inside);
	float factor=1.-.21*(1.-smoothstep(3.,23.,rim));
	if(rim>0.)COLOR.rgb*=factor;
	if(rim>-5. && rim<5.){
		vec2 a=vec2(240.+side*min(xdist,58.),clamp(p.y,148.8,208.8));
		vec2 b=vec2(240.+side*(inside<5.?68.:xdist),inset<5.?top+sy*5.:p.y);
		if(inset<5. && xdist<37.) b.y=top+sy*3.0;
		if(inside<5.){
			float bend=1.7*sin(p.y*.29)+.65*sin(p.y*.93);
			a.x-=side*(2.+bend);
			b.x+=side*.3*sin(p.y*.3);
		}
		vec3 outer=texture(TEXTURE,b/vec2(480.,270.)).rgb;
		vec3 inner=texture(TEXTURE,a/vec2(480.,270.)).rgb*.795;
		vec3 join=mix(outer,inner,smoothstep(-5.,5.,rim));
		COLOR.rgb=mix(COLOR.rgb,join,1.-smoothstep(1.,5.,abs(rim)));
	}
	// The ornaments belong to the menu, not the scenery.
	if(xdist<37. && (abs(p.y-137.5)<3. || abs(p.y-221.5)<3.)){
		float y=p.y<170.?137.5:221.5;
		vec3 stone=mix(texture(TEXTURE,vec2((xdist<6.?246.:p.x)/480.,(y-3.8)/270.)).rgb,texture(TEXTURE,vec2((xdist<6.?246.:p.x)/480.,(y+3.8)/270.)).rgb,(p.y-y+3.8)/7.6);
		COLOR.rgb=mix(stone,COLOR.rgb,smoothstep(.73,.9,progress));
	}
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
