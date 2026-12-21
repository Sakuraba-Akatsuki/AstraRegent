extends "res://astra_regent/scripts/astra_rp_v5b_cosmos.gd"
const ALT := false
# Replace only the light source behind the original foreground planet.
# Retain this card's existing atmosphere, lobe of sunlight on the water,
# cloud field, draw and star paths, and the small deferred draw.
const SUN_BODY := """
 vec2 q=pos;
 float rho=length(q);
 float phi=atan(q.y,q.x+.0001);
 float radius_s=cool_sun?.133:.099;
 vec2 u=turn(cool_sun?-.186:.26)*q/radius_s;
 float horizon7=sqrt(max(.0,1.-dot(u,u)));
 vec2 st7=vec2(atan(u.x,horizon7+.002)*.338,asin(clamp(u.y,-1.,1.))*.379);
 st7+=vec2(-.101,.021)*t;
 vec3 conv=texture(flow,st7*.278).rgb;
 vec3 gran=texture(flow,st7*.929+.016*conv.rg+.009*t).rgb;
 vec3 grain=texture(flow,st7*3.32+.034*gran.gb-.022*t).rgb;
 float cells=.54*conv.r+.33*gran.b+.13*grain.g;
 float depth7=length(u);
 vec2 uv7=vec2(phi*.63661977,depth7*.76-.082*t);
 vec3 gas7=texture(flow,uv7).rgb;
 vec3 stream7=texture(flow,uv7*vec2(6.,1.)+gas7.br*.062).rgb;
 float jets7=pow(clamp(gas7.g*.647+stream7.b*.571,.0,1.),3.);
 float rip7=depth7-1.-.096*jets7;
 float outer7=exp(-abs(rip7)*7.)+.421*exp(-abs(rip7-.067*stream7.g)*22.);
 float hot7=smoothstep(.281,.846,cells);
 float surface7=1.-smoothstep(.984,1.009,depth7-.017*(grain.b-.53));
 vec3 red7=cool_sun?vec3(.122,.271,.762):vec3(.976,.229,.033);
 vec3 gold7=cool_sun?vec3(.371,.789,.958):vec3(1.,.694,.189);
 vec3 shell7=red7*(.473+.247*cells)+gold7*(.292+hot7*.57);
 shell7+=vec3(.968,.953,.768)*hot7*hot7*.266;
 shell7*=.526+.71*horizon7;
 vec3 sky7=vec3(.009,.013,.063)+glitter(UV*.91+.027,t)*.84+.135*gas.b*vec3(.576,.51,1.);
 vec3 heaven=sky7+red7*gs(rho*3.78)*(.241+.24*gas.g);
 vec3 wisps7=red7*outer7*(.45+gas7.b)+gold7*jets7*exp(-abs(rip7)*2.46);
 float rotation=phi+.168*t;
 float beam7=pow(clamp(.46+.21*sin(27.*rotation)+.334*stream7.g,.0,1.),5.);
 wisps7+=gold7*beam7*exp(-abs(depth7-1.)*2.37)*.437;
 for(int j=0;j<4;j++){
   float a7=-1.05+float(j)*1.87;
   vec2 point7=turn(a7)*u-vec2(1.086,.0);
   vec2 v7=point7*vec2(1.138,1.);
   float arc7=length(v7)-(.18+.134*sin(t*2.1+float(j)*1.9)+.041*gas7.b);
   float gain7=smoothstep(.901,1.097,depth7);
   wisps7+=gold7*gain7*(.84*exp(-abs(arc7)*37.)+.321*exp(-abs(arc7)*11.))*(.49+stream7.b);
 }
 vec3 stellar=mix(wisps7,shell7-heaven,surface7);
 stellar+=gold7*(.28+.142*strike)*exp(-abs(depth7-.99)*23.);
 stellar+=gold7*gs(q.y*123.)*gs(q.x*4.33)*high*.141;
"""
const SMALL_SUN := """
 vec3 marble=texture(turbulence,d*2.87+vec2(.132*t,.0)).rgb;
 vec3 bead=texture(turbulence,d*9.3+marble.gb*.16).rgb;
 float lum=pow(clamp(.69*marble.g+.53*bead.r,.0,1.),2.);
 vec3 heat=cool_sun?vec3(.163,.638,1.):vec3(1.,.457,.089);
 vec3 dawn=(heat*(.821+.37*lum)+white*lum)*disk+heat*(.512*flare+rays+.126);
"""
func _build() -> void:
	var kind7 := " bool cool_sun=true;\n" if ALT else " bool cool_sun=false;\n"
	var horizon := SPECTRA.MORNING
	var start := horizon.find(" vec2 q=pos;")
	var end := horizon.find(" float top=",start)
	var new_day := horizon.left(start)+kind7+SUN_BODY+horizon.substr(end)
	if ALT:
		new_day=new_day.replace("vec3 shine=vec3(1.,.72,.374);","vec3 shine=vec3(.653,.846,1.);")
		new_day=new_day.replace("vec3(.992,.322,.055),warmth","vec3(.656,.491,.943),warmth")
	environment(GOLD,new_day,bank.v5_geoid,bank.v5_vapour)
	if not is_instance_valid(sky):
		var small := SPECTRA.FIRST_LIGHT.replace(" vec3 dawn=white*disk+sunset*(.612*flare+rays+.26);",kind7+SMALL_SUN)
		nucleus=_layer("sunrise07",FLOW,small,false)
