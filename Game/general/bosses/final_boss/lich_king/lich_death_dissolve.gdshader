shader_type canvas_item;
render_mode unshaded;
uniform float strength = 0.0;
uniform int design = 0;
uniform float phase_time = 0.0;
uniform float death_weakness = 0.0;
uniform float dissolve = 0.0;
varying vec2 local_pixel;
varying vec4 vertex_tint;
float ash_noise(vec2 v) { return fract(sin(dot(v,vec2(127.1,311.7)))*43758.5453); }
void vertex(){vertex_tint=COLOR;local_pixel=VERTEX;}
void fragment(){
 vec4 p = texture(TEXTURE, UV);
 vec3 c = p.rgb;
 float redmark = smoothstep(0.04,0.19,c.r-max(c.g,c.b))*smoothstep(0.23,0.55,c.r);
 float cloth = smoothstep(0.025,0.16,c.b-c.r)*smoothstep(0.01,0.10,c.b-c.g);
 float v = max(max(c.r,c.g),c.b);
 float pulse = .88+.12*sin(phase_time*4.1);
 vec3 result=c;
 if (design <= 3){
  vec3 flare = design==1?vec3(.88,.39,1.):(design==2?vec3(.66,.77,1.):vec3(1.,.26,.56));
  vec3 wing = design==1?vec3(.52,.29,.67):(design==2?vec3(.38,.49,.82):vec3(.61,.25,.44));
  float wings = smoothstep(.02,.16,c.b-c.g)*smoothstep(.02,.12,c.r-c.g);
  result=mix(result,mix(result*wing,flare*v*.82,.16),wings*.82);
  result=mix(result,flare*(.40+.60*v)*pulse,redmark*.98);
  // preserve the stone-grey anatomy while deepening the shadows.
  result=mix(result,result*.84,(1.-redmark)*(1.-smoothstep(.16,.50,v))*.34);
 } else {
  float gold = smoothstep(.05,.20,c.r-c.b)*smoothstep(.02,.12,c.g-c.b)*smoothstep(.30,.65,c.r);
  vec3 robe = design==4?vec3(.66,.22,.30):(design==5?vec3(.67,.18,.31):(design==6?vec3(.42,.17,.38):(design==8?vec3(.69,.23,.16):(design==9?vec3(.46,.18,.48):vec3(.48,.10,.20)))));
  float depth = design==4?.23:(design==5?.70:.86);
  result=mix(result,robe*v*1.65,cloth*depth);
  vec3 ruby=design==8?vec3(1.,.56,.30):(design==9?vec3(1.,.57,.87):vec3(1.,.25,.43));
  result=mix(result,ruby*(.52+.48*v)*pulse,redmark*.88);
  if(design>=6){vec3 metal=design==8?vec3(1.,.62,.36):vec3(1.,.63,.68);result=mix(result,metal*v,gold*(design>=7?.56:.29));}
 }
 vec3 final_color = mix(c,result,strength);
 float grey = dot(final_color,vec3(.299,.587,.114));
 final_color=mix(final_color,vec3(grey*.88,grey*.84,grey*.94),death_weakness*.78);
 // Local pixel noise stays in the body frame, independent of atlas frame UV offsets.
 float n=ash_noise(floor(local_pixel/2.0));
 float threshold=clamp(.48+local_pixel.y/210.0+n*.42,0.0,1.0);
 float visible=dissolve<=0.0?1.0:1.0-smoothstep(threshold-.035,threshold+.035,dissolve);
 float edge=(1.0-smoothstep(.0,.055,abs(threshold-dissolve)))*step(.01,dissolve)*step(dissolve,.97);
 final_color=mix(final_color,vec3(.75,.36,.39),edge*.8);
 if(dissolve>=.999){visible=0.0;}
 COLOR=vec4(final_color,p.a*visible)*vertex_tint;
}
