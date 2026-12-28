const float GIANT_R=1421.75;
const vec3 GIANT=vec3(1360.55,1567.79,0.);
const float SLOPE=.660;
const float ARCH=.7512656;
// Right-handed, inclined ring plane. Gas bands follow the same spin axis.
vec3 equatorial(vec3 n,float inclination){
 vec2 p=turn(inclination)*n.xy;
 return vec3(p.x,p.y*SLOPE+n.z*ARCH,n.z*SLOPE-p.y*ARCH);
}
vec3 ringCoords(vec2 p,float inclination){
 vec2 q=turn(inclination)*(p-GIANT.xy);
 return vec3(q.x,q.y/SLOPE,GIANT.z+q.y*ARCH/SLOPE);
}
float saturnGaps(float r){
 float a=1.-smoothstep(.25,.58,abs((r-1973.)/89.));
 float b=1.-smoothstep(.07,.82,abs((r-1914.)/19.));
 float c=1.-smoothstep(.07,.74,abs((r-2036.)/15.));
 float gap=1.-.91*(1.-smoothstep(2.4,3.2,abs(r-1966.)));
 gap*=1.-.79*(1.-smoothstep(.67,1.01,abs(r-1992.)));
 return sat(max(max(a,.32*b),.45*c)*gap);
}
vec3 rings(vec3 src,vec2 pixel,vec3 l,float t,float theta,float depth){
 vec3 q=ringCoords(pixel,theta);
 float r=length(q.xy);
 if(q.z>depth||abs(r-1970.)>97.)return src;
 float phi=atan(q.x,-q.y);
 float omega=.011*pow(1970./r,1.5);
 float dist=(phi-t*omega)*r;
 float particles=mist(vec3(dist*.18,r*.31,13.));
 float lane=noise3(vec3(17.,r*.17,29.))*.58+.42*noise3(vec3(4.,r*.91,171.));
 float edge=smoothstep(.19,.65,noise3(vec3(13.,r*.52,31.)));
 float density=saturnGaps(r);
 float shadow=shadowOf(vec3(pixel,q.z),l,GIANT,GIANT_R,9.);
 float wave=noise3(vec3(dist*.012,r*.17,7.))*.65+.35*noise3(vec3(dist*.28,r*.28,5.1));
 float ice=smoothstep(.79,.994,noise3(vec3(dist*.47,r*.57,27.4)))*particles;
 float fine=pow(.5+.5*sin(r*1.643+wave*.954),3.)*.25;
 float filigree=bump((r-1951.)*1.03)+bump((r-1938.)*1.4)+bump((r-2014.)*.73);
 float L=.28+.59*lane*lane+.27*edge+.24*wave+fine;
 float shadowBand=1.-smoothstep(.23,.77,abs(r-1977.)/7.);
 float facets=(.48+1.54*ice)*(.45+.40*lane+.42*wave+.42*particles);
 vec3 silver=mix(vec3(.412,.452,.772),vec3(.94,.732,.569),sat((r-1910.)/109.+.23*wave));
 vec3 debris=silver*L*facets*(1.-.61*shadowBand);
 debris+=vec3(1.,.85,.67)*.316*filigree;
 vec3 ring=mix(src,debris,sat(density*(.57+.31*lane+.30*ice)+.37*filigree)*(1.-.83*shadow));
 ring+=vec3(.133,.093,.136)*bump((r-1977.)*.016)*(.47+.46*wave);
 return ring;
}
vec2 whirl(vec2 p,vec2 center,vec2 radii,float power,float t){
 vec2 local=p-center;
 float pitch=.587+power*.013;
 local.x=mod(local.x+.5*pitch,pitch)-.5*pitch;
 vec2 q=local/radii;
 float d2=dot(q,q);
 float s=power*exp(-d2*1.26)*(1.+.129*sin(.38*t));
 return p+((turn(s)*q-q)*radii)*(1.-smoothstep(.35*pitch,.49*pitch,abs(local.x)));
}
float cloudField(vec3 q){
 vec3 dq=fwidth(q);
 float w=max(dq.x,max(dq.y,dq.z));
 float a=mix(noise3(q),.5,smoothstep(.43,1.16,w));
 float b=mix(noise3(2.063*octave(q)+21.),.5,smoothstep(.218,.58,w));
 float c=mix(noise3(4.21*octave(octave(q))+7.),.5,smoothstep(.119,.26,w));
 return .57*a+.287*b+.143*c;
}
vec3 gas(vec3 normal,float t){
 float lon=atan(normal.x,-normal.y);
 float lat=asin(clamp(normal.z,-1.,1.));
 // Differential rotation, alternating zonal jets and coherent anticyclones.
 vec2 p=vec2(lon-.009*t,lat);
 p.x+=.008*sin(24.*p.y+t*.56)+.0036*sin(p.y*87.-t*.38);
 p=whirl(p,vec2(.023-.084*sin(.077*t),.318),vec2(.15,.058),3.56,t);
 p=whirl(p,vec2(.083+.06*sin(.096*t),.542),vec2(.13,.044),-3.05,t+3.2);
 p=whirl(p,vec2(-.208-.079*sin(.13*t),.477),vec2(.08,.031),3.1,t+2.);
 vec2 shear=noisePair(vec3(p*vec2(11.,26.),.033*t))-.5;
 float jet=sin(76.*p.y+2.7*shear.x);
 p+=shear*vec2(.025,.015);
 p.y+=.0039*sin(14.*p.x+19.*p.y+jet*1.51);
 vec3 q=vec3(p*vec2(42.,195.),11.18+.07*t);
 float billow=cloudField(q*.261);
 float fold=cloudField(q+vec3(1.78*billow,2.45*billow,8.));
 float wisp=abs(2.*cloudField(q*1.7+vec3(-.06*t,fold*1.6,1.))-1.);
 float thread=cloudField(vec3(p*vec2(51.,548.)+billow*6.8,2.65+t*.058));
 float f=.31*sin(p.y*76.+7.43*billow)+.12*sin(p.y*143.+4.*fold);
 float value=sat(.21+1.19*billow+.62*fold+.36*thread+.14*wisp+f*.27-.776);
 float violet=smoothstep(.32,.77,noise3(vec3(17.*p.x,18.*p.y,34.)));
 vec3 ink=mix(vec3(.016,.028,.091),vec3(.038,.102,.268),smoothstep(.0,.32,value));
 vec3 green=mix(vec3(.073,.494,.626),vec3(.293,.185,.535),violet);
 ink=mix(ink,green,smoothstep(.31,.664,value));
 ink=mix(ink,vec3(.63,.756,.935),smoothstep(.68,.99,value)*.86);
 ink*=.59+.48*thread+.24*wisp;
 float cloud=smoothstep(.68,.89,fold*.5+thread*.6+f*.4);
 float heat=mist(vec3(normal*125.+vec3(.0,-t*.15,t*.27)));
 return ink*(1.085+.186*heat)+vec3(.49,.424,.54)*cloud+.061*vec3(.37,.65,1.)*heat;
}
vec3 scene(vec2 uv,float t){
 vec2 pixel=uv*GATE;
 vec3 c=firmament(pixel,t,1);
 vec3 sun=normalize(vec3(.918,-.315,-.673));
 float theta=.475+.006*sin(.18*t);
 vec2 xy=pixel-GIANT.xy;
 float h=length(xy)-GIANT_R;
 float z=h<.0?sphereFront(pixel,GIANT,GIANT_R):9000.;
 float sunward=smoothstep(-.29,.371,dot(normalize(xy),sun.xy));
 if(h<.6){
   vec3 hit=vec3(pixel,sphereFront(pixel,GIANT,GIANT_R));
   vec3 norm=normalize(hit-GIANT);
   vec3 point=equatorial(norm,theta);
   vec3 skyColor=gas(point,t);
   vec3 beam=equatorial(sun,theta);
   float fade=dot(norm,sun);
   float incidence=.26+.68*sqrt(sat(.25+fade*1.42));
   float u=-point.z*GIANT_R/beam.z;
   float radial=length(point.xy*GIANT_R+u*beam.xy);
   float shadow=step(.01,u)*(.15*saturnGaps(radial)+.85*(1.-smoothstep(6.,61.,abs(radial-1973.))));
   float limb=smoothstep(.0,.53,-norm.z);
   vec3 diffuse=skyColor*incidence*(1.-.54*shadow)*(.68+.22*limb);
   diffuse+=vec3(.026,.053,.145)*(.33+sunward*.57);
   diffuse+=vec3(.073,.172,.282)*pow(sat(1.+norm.z),3.);
   c=mix(c,diffuse,1.-smoothstep(-.4,.55,h));
 }
 vec3 blue=mix(vec3(.207,.706,1.16),vec3(.93,.694,.512),smoothstep(748.,961.,pixel.x));
 float thickness=exp(-abs(h)*.088);
 c+=blue*(.37*thickness+.82*exp(-abs(h)*.695))*(.43+.61*sunward);
 c+=blue*.15*exp(-abs(h)*.032)*(.3+sunward*.76);
 c+=vec3(.73,.392,.27)*lobe(pixel-vec2(978.,193.),vec2(133.,69.));
 c=rings(c,pixel,sun,t,theta,z);
 // The little moon crosses the face of its primary and passes behind it.
 vec3 m=vec3(813.+12.*sin(t*.087),143.+5.1*sin(t*.13),-420.);
 float a=t*.291+.66;
 vec2 circle=turn(-.43)*vec2(cos(a)*109.,sin(a)*22.);
 vec3 s=m+vec3(circle,-sin(a)*106.76);
 c=systemPair(c,pixel,m,32.6,s,6.3,normalize(vec3(.89,-.41,-.11)),t);
 vec3 farMoon=vec3(894.+2.9*cos(t*.16),64.+2.1*sin(t*.16),-900.);
 c=systemPair(c,pixel,farMoon,8.3,vec3(-800.),.1,normalize(vec3(.76,-.24,.77)),t*.3);
 return finishColor(c);
}
