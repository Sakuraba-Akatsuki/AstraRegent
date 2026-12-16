extends RefCounted
# The colour and density layers have separate clocks. The visible photosphere
# turns as a sphere in 3-space, while the envelope is displaced toward the jet.
const FURNACE := """
 vec2 q=UV*.889+vec2(.056,.033)+gust*.028;
 vec2 d=vec2(.014*t,.009*t);
 vec3 w=texture(TEXTURE,clamp(q+d,vec2(.0),vec2(1.))).rgb;
 vec3 v=texture(TEXTURE,clamp(q*vec2(.844,.823)+.063-d,vec2(.0),vec2(1.))).rgb;
 float inner=gs(r*2.241);
 float cloud=dot(v,vec3(.213,.493,.29));
 float filament=pow(w.g*.7+w.b*.45,1.834);
 float horizon=gs((pos.y+.116*pos.x+.033*gust.x)*8.364);
 float shell=length(pos*vec2(1.,1.351))-.847*smoothstep(1.263,2.15,t);
 float wave=gs(shell*38.)*smoothstep(1.29,1.39,t)*(1.-smoothstep(1.629,2.162,t));
 vec3 ember=vec3(.953,.231,.049);
 col=vec3(.017,.009,.054)+w.b*vec3(.117,.047,.153);
 col+=mix(vec3(.324,.094,.609),ember,smoothstep(-.735,.164,pos.x+.18*gust.y))*cloud*(.369+.58*inner);
 col+=vec3(.996,.439,.217)*filament*(.237+.631*inner);
 col+=ember*(.38*inner+.083*horizon)+glitter(UV*.817+.089+gust*.005,t)*.927;
 col+=vec3(.984,.612,.139)*(.541*wave+.698*strike*horizon);
 col*=1.-.297*cool;
 alpha=.916*smoothstep(.0,.136,t)*(1.-.37*cool);
"""
const RIME := """
 vec2 p=turn(-.123)*pos;
 float strand=gs((p.y+.066*sin(p.x*5.91+.858*t)+.039*gust.y)*7.21);
 vec2 uv1=UV*.862+vec2(.081,-.046)+gust*.027+vec2(.024,-.014)*t;
 vec3 a1=texture(TEXTURE,clamp(uv1,vec2(.0),vec2(1.))).rgb;
 vec3 b1=texture(TEXTURE,clamp(vec2(1.-UV.x*.82,UV.y*.72)+vec2(-.039,.073)-gust*.063,vec2(.0),vec2(1.))).rgb;
 float shadow=smoothstep(.0,.301,abs(p.y-.064*gust.x));
 float lane=gs((p.y+.048*gust.x)*27.);
 float angle=atan(p.y,p.x+.0001);
 float ripple=gs((length(vec2(p.x,p.y*1.843))-.413*phase_id)*38.)*phase_id*(1.-phase_id);
 col=vec3(.005,.009,.048)+mix(a1*vec3(.62,.751,.849),b1*vec3(.227,.691,.842),.312*shadow);
 col+=(.093*gas.b+.083*strand)*vec3(.176,.43,.947)+glitter(UV*.919+.041,t)*.981;
 col+=vec3(.376,.897,1.)*(strand*.571*b1.b+lane*.183*strike+ripple);
 col+=vec3(.214,.076,.451)*gs((p.y+.264)*7.92)*gas.b;
 col*=1.-.336*gs(r*3.93);
 alpha=.912*smoothstep(.0,.13,t)*(1.-.371*cool);
"""
const SUN := """
shader_type canvas_item;
render_mode unshaded;
uniform sampler2D grain:filter_linear,repeat_disable;
uniform sampler2D curl:filter_linear,repeat_enable;
uniform vec4 stage;
varying vec4 alpha_in;
void vertex(){alpha_in=COLOR;}
mat2 rot(float a){return mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)));}
float sat(float a){return clamp(a,0.,1.);}
float g(float a){return exp(-a*a);}
vec3 field(vec2 u){return texture(grain,clamp(u,vec2(.002),vec2(.998))).rgb;}
float loopfield(vec2 p,float az,float radius,float width,float stretch,float m,float noise){
 vec2 q=rot(az)*p;
 q.x=(q.x-.926)*stretch;
 q.y+=m*q.x;
 float d=length(q);
 float l=d-radius;
 float filament=g((l+.027*noise)/width)+.371*g((l-.052*noise)/(width*2.13));
 return filament*(.263+.826*smoothstep(.0,.16,q.x));
}
void fragment(){
 vec2 p=(UV-.5)*3.744;
 float t=stage.x;
 float drain=stage.y;
 float fury=stage.z;
 float spent=stage.w;
 vec2 breeze=texture(curl,UV*2.3+vec2(-.081,.071)*t).rg-.5;
 float leftside=1.-smoothstep(-1.261,-.031,p.x);
 float latitude=g((p.y-.141*sin(t*3.88))*2.471);
 vec2 local=p;
 local.x+=drain*.431*leftside*latitude;
 local.y*=1.+.418*drain*leftside-.063*fury;
 local+=.022*breeze*(.28+drain);
 float r=length(local);
 float z=sqrt(max(.0001,1.-r*r));
 vec3 surf=vec3(local,z);
 surf.xy=rot(-.41+.163*t)*surf.xy;
 surf.xz=rot(.622*t)*surf.xz;
 surf.yz=rot(-.22*t)*surf.yz;
 vec2 uv=.5+surf.xy*.376+surf.z*.062;
 vec3 f=field(uv+.016*breeze);
 vec3 h=field(.509+rot(.577)*surf.yx*.317-breeze*.043);
 float bubbles=f.r*.594+f.g*.312+.138*h.b;
 float cell=f.r*.743+h.r*.261;
 float angles=atan(local.y,local.x+.00012);
 vec2 v=rot(.216*t-.284*r)*local;
 vec3 arch=field(.481+.273*v+.023*breeze);
 float plume=arch.b*.428+arch.r*.751+.316*arch.g;
 float plasma=.471*arch.g+.226*arch.b+.227*arch.r;
 float j=plasma-.412;
 float wave=.094*cos(16.*angles+plume*8.+t*3.962)+.097*breeze.y;
 float delta=r-1.+.012*j;
 float mask=1.-smoothstep(-.01,.011,delta-.016*breeze.x);
 float granule=.314+.939*cell+.395*bubbles-.389*pow(f.b,3.37)+.111*z;
 float scars=smoothstep(.07,.491,f.b*.963+.156*h.g);
 float temp=clamp(granule*.843-.171*drain,0.,1.06);
 vec3 cool=vec3(.324,.018,.016);
 vec3 orange=vec3(1.,.253,.014);
 vec3 butter=vec3(1.,.927,.452);
 vec3 body=mix(cool,orange,smoothstep(.316,.812,temp));
 body=mix(body,butter,smoothstep(.571,1.13,temp));
 body+=vec3(.691,.551,.367)*g((f.g-.523)*23.)*smoothstep(.593,.991,f.r);
 body*=.601+.317*scars+.147*z;
 body+=vec3(.833,.287,.093)*(1.-z)*g(delta*7.52);
 float porous=field(uv*1.027+vec2(.014,-.066)).r;
 float reveal=smoothstep(.351,.952,pow(porous,1.673)+.206*f.b);
 float fissure=smoothstep(.328,.731,spent+.452*h.b)*reveal;
 body=mix(body,vec3(.071,.014,.096)+vec3(.822,.209,.074)*pow(arch.r,3.1),spent*smoothstep(.374,.728,fissure+.66*spent));
 float flame=g((delta-.012)*14.82/(.381+plume*1.4+wave))*(.228+1.212*plume*plume);
 float edge=g(delta*55.)*.591;
 float burst=g((delta-.122*j-.016+wave*.21)*10.573)*pow(plume,2.)*.641;
 float aureole=g(delta*2.497);
 float ray=pow(.498+.478*cos(63.*angles+plasma*13.+t),5.);
 float threads=loopfield(p,1.124,.356,.027,1.253,.229,j)
 +loopfield(p,-.549,.317,.019,1.097,-.414,j)
 +loopfield(p,.338,.561,.035,1.316,.614,j)
 +loopfield(p,2.31,.488,.026,1.559,-.548,j)
 +loopfield(p,-2.366,.268,.022,.877,-.394,j);
 float electric=threads*(.209+1.321*plume*plume)*(.65+.323*fury);
 float gas=.393*aureole*(.273+plasma+.291*ray)+.64*burst+.571*flame;
 vec3 light=vec3(.995,.208,.016)*gas+vec3(1.,.491,.108)*(electric+edge)+vec3(.61,.586,.236)*g(delta*84.);
 float glare=clamp(max(light.r,light.g),0.,1.);
 vec3 c=mix(light/max(.52,glare),body,mask);
 c+=vec3(1.,.653,.207)*mask*(edge*.51+.117*flame);
 c+=vec3(.992,.752,.191)*fury*(.132+.471*latitude*leftside);
 float vanishing=smoothstep(.213,.965,spent)*(1.-smoothstep(.262,.771,f.r*arch.r+.28*arch.g));
 float opacity=max(mask,glare)*(1.-smoothstep(1.355,1.824,length(p)))*(1.-vanishing);
 COLOR=vec4(c,alpha_in.a*opacity);
}
"""
const SIPHON := """
shader_type canvas_item;
render_mode unshaded;
uniform sampler2D grain:filter_linear,repeat_disable;
uniform sampler2D curl:filter_linear,repeat_enable;
uniform vec4 stage;
varying vec4 alpha_in;
void vertex(){alpha_in=COLOR;}
float g(float x){return exp(-x*x);}
void fragment(){
 float t=stage.x;
 float reach=stage.y;
 float squeeze=stage.z;
 float sweep=stage.w;
 float u=UV.x;
 vec2 p=vec2(u,UV.y-.5);
 vec2 b=texture(curl,vec2(u*1.714+t*.377,UV.y*.825+t*.036)).rg-.5;
 float arch=sin(3.14159*u);
 float v=p.y+.136*arch-.067*arch*sin(6.28*u-5.16*t);
 vec2 q=vec2(u*.613-t*.79,v*1.27);
 vec3 f=texture(grain,.493+vec2(.399*sin(q.x*6.84),q.y*.72)+b*.043).rgb;
 vec3 z=texture(grain,vec2(.472+.412*sin((u*.517-t*.771)*4.),.448+.391*sin(4.1*v+t*.993))+.044*b).rgb;
 float plasma=f.r*.733+z.r*.376;
 float d=.21*(1.-u)+.063*u+.064*arch;
 d*=.457+.734*squeeze;
 float rho=v/(d+.001)+(f.g-.491)*.515+b.y*.552;
 float helix=sin(u*11.4-7.331*t+f.b*1.074)*arch;
 float line=g(4.61*(rho-.73*helix))+.619*g(7.764*(rho+.671*helix));
 float twist=g(9.71*(rho-.38*helix+.103-.218*plasma));
 float splash=g(1.17*rho)*plasma*plasma;
 float spine=g(17.9*rho)*.288;
 float optical=.107*g(.634*rho)+splash*1.39+line*(.27+.81*plasma)+twist*.674+spine;
 float burn=clamp(.718*optical+.461*plasma-.182,0.,1.);
 vec3 c=mix(vec3(.664,.043,.011),vec3(1.,.531,.041),smoothstep(.051,.764,burn));
 c=mix(c,vec3(1.,.991,.729),smoothstep(.647,1.13,burn));
 float mask=smoothstep(-.014,.119,u)*(1.-smoothstep(.884,1.,u));
 mask*=1.-smoothstep(reach-.078,reach+.119,u);
 mask*=smoothstep(sweep-.148,sweep+.04,u);
 COLOR=vec4(c,alpha_in.a*mask*(1.-exp(-optical*3.21))*(1.-smoothstep(.391,.496,abs(p.y))));
}
"""
const TEMPER := """
shader_type canvas_item;
render_mode unshaded;
uniform sampler2D grain:filter_linear,repeat_disable;
uniform vec4 reaction;
uniform float cold;
varying vec4 alpha_in;
void vertex(){alpha_in=COLOR;}
float g(float x){return exp(-x*x);}
void fragment(){
 vec4 metal=texture(TEXTURE,UV);
 float t=reaction.x;
 float solid=reaction.y;
 float stage=reaction.z;
 float strike=reaction.w;
 vec3 rock=texture(grain,vec2(.311+.257*UV.x,.106+.722*UV.y)+vec2(sin(t*2.)*.027,.061*sin(1.771*t))).rgb;
 float porosity=dot(rock,vec3(.55,.276,.216));
 float edge=length(vec2(dFdx(metal.a),dFdy(metal.a)));
 float relief=dot(metal.rgb,vec3(.213,.703,.084));
 float y=UV.y+.093*(rock.r-.425)+.044*(porosity-.4);
 float body=1.-smoothstep(solid-.049,solid+.061,y);
 float anneal=1.-smoothstep(stage-.043,stage+.022,y);
 float seam=g((y-stage)*18.);
 float head=g((y-solid)*17.);
 float hot=.3*rock.g+.231*relief+1.054*porosity+.097*rock.b;
 vec3 fire=mix(vec3(.714,.068,.012),vec3(1.,.467,.024),smoothstep(.402,.913,hot));
 fire=mix(fire,vec3(1.,.968,.728),smoothstep(.797,1.27,hot));
 fire*=.686+.374*relief+.121*porosity;
 fire+=vec3(.886,.496,.157)*.432*smoothstep(.47,.94,relief);
 fire+=vec3(1.,.341,.139)*.441*g((UV.x-.494)*37.)*smoothstep(.0,.55,UV.y);
 vec3 patina=metal.rgb*(.928+.131*relief);
 float glance=g((UV.y-.15*UV.x-.91*strike)*23.);
 patina+=vec3(.772,.854,1.)*(.109+relief*.614)*glance;
 patina+=vec3(.174,.344,.822)*max(.0,metal.b-metal.r)*cold;
 vec3 strip=mix(vec3(1.,.623,.186),vec3(.112,.817,1.),cold);
 vec3 c=mix(fire,patina,anneal)+strip*seam*1.24+vec3(.891,.828,.42)*head*1.097;
 c+=strip*edge*(.71+.421*seam);
 c+=vec3(.419,.914,1.)*cold*anneal*g((y-stage+.06)*6.394)*.693;
 COLOR=vec4(c,alpha_in.a*metal.a*body);
}
"""
const MIST := """
shader_type canvas_item;
render_mode unshaded;
uniform sampler2D grain:filter_linear,repeat_disable;
uniform sampler2D curls:filter_linear,repeat_enable;
uniform vec3 wind;
varying vec4 alpha_in;
void vertex(){alpha_in=COLOR;}
float g(float x){return exp(-x*x);}
void fragment(){
 float t=wind.x;
 float a=wind.y;
 float front=wind.z;
 vec2 p=(UV-.5)*2.;
 vec2 delta=texture(curls,UV*1.634+vec2(.073,.067)*t).rg-.5;
 vec2 v=p;
 v.y-=.187*sin(v.x*3.78+1.466*t);
 float amp=1.-smoothstep(.32,1.,length(p));
 vec2 ret=vec2(v.x/(.873+.2*a),v.y+.137*t-.06*front);
 vec2 cloud=.46+ret*.316+.116*delta;
 vec3 f=texture(grain,clamp(cloud,vec2(.001),vec2(.999))).rgb;
 vec3 gas=texture(TEXTURE,clamp(UV*.843+.039+vec2(.083,.071)*sin(t)+delta*.051,vec2(.0),vec2(1.))).rgb;
 float whirl=.071*sin(21.*length(p+delta*.081)-t*6.843);
 float seam=v.y-.324*(f.b-.48)-.196*delta.y+whirl;
 float dust=pow(.571*f.r+.589*f.g+.291*gas.g,2.8);
 float thick=amp*(g(seam*2.561)*(.327+1.364*dust)+.21*gas.b);
 float filaments=g((seam+.057)*16.)*(.112+1.31*dust);
 vec3 c=mix(vec3(.022,.076,.257),vec3(.047,.632,.986),clamp(thick*.847,0.,1.));
 c+=vec3(.735,.972,.996)*(.694*filaments+thick*.288);
 c+=vec3(.763,.331,.152)*g(length(vec2(p.x,p.y*1.316))*2.54)*(1.-a)*1.196;
 COLOR=vec4(c,alpha_in.a*(1.-exp(-2.43*thick))*(1.-smoothstep(.798,.992,abs(p.y))));
}
"""
