extends RefCounted

# Sky fragments use v3_field's world coordinates and depth falloff.
const POLES := """
 vec2 locus=turn(-.213)*(pos+vec2(.0,.061));
 vec2 sheet=clamp(vec2(.065,.053)+UV*.835+gust*.042+vec2(.029*t,.0),vec2(.001),vec2(.999));
 vec3 haze1=texture(TEXTURE,sheet).rgb;
 float column=gs((locus.y-.124*sin(4.15*locus.x+gust.x+.24*t))*9.);
 float spoke=pow(.501+.484*sin(19.*a+1.7*gust.x-.571*t+3.8*r),8.);
 vec3 cold=vec3(.17,.495,1.);
 col=vec3(.007,.016,.043)+haze1*vec3(.216,.437,.758);
 col+=mix(cold,vec3(.129,.98,.873),gas.g)*(column*.332*haze1.g+.35*gas.b*gs(r*2.1));
 col+=cold*gs(r*4.1)*(.138+.32*spoke+.41*strike)+glitter(sheet,t)*.892;
 alpha=.937*smoothstep(.0,.17,t)*(1.-.57*cool);
"""

const SPLIT := """
 // The cut passes through the reported impact, in viewport-height units.
 vec2 dir=normalize(vec2(1.,.67));
 vec2 norm=vec2(-dir.y,dir.x);
 float side=dot(pos,norm);
 float along=dot(pos,dir);
 float travel=phase_id;
 float wedge=.0045*strike*gs((along+.38)*1.029);
 float offsetSide=sign(side)*strike;
 vec2 offset=vec2(-.093*offsetSide,.012*offsetSide);
 vec2 shifted=vec2(along+.392,side)+offset;
 vec2 space=turn(-.923)*shifted;
 vec2 sampleA=vec2(.566,.422)+space*vec2(.66,1.18)+vec2(.016,-.009)*t;
 vec2 sampleB=clamp(UV*.858+.056+vec2(.01*t)+vec2(.604,1.)*(offset.x*dir+offset.y*norm),vec2(.0),vec2(1.));
 vec3 fieldA=texture(TEXTURE,clamp(sampleA,vec2(.001),vec2(.999))).rgb;
 fieldA*=1.-smoothstep(.404,.496,max(abs(sampleA.x-.5),abs(sampleA.y-.5)));
 vec3 fieldB=texture(TEXTURE,sampleB).rgb;
 vec3 backdrop=vec3(.011,.009,.054)+fieldA*vec3(.979,.822,.921)+glitter(sampleB,t)*.845;
 backdrop+=fieldB*vec3(.137,.31,.575)+.059*gas.b;
 float d=abs(side)-wedge;
 float fold=gs(d*352.)+.123*gs(d*93.);
 float nearEdge=gs(d*171.);
 float ray=1.-smoothstep(.018,.16,abs(d));
 float l=d/(.004+.018*strike);
 vec3 spectrum=vec3(gs((l-.74)*4.36),gs((l-.421)*5.27),gs((l-.221)*5.61));
 spectrum+=vec3(.372,.092,.62)*gs((l-.059)*9.2);
 float narrow=gs(d*927.);
 float ridge=gs((d-.0034)*541.);
 float splitMask=smoothstep(-.0017,.0,d);
 float track=smoothstep(travel-.19,travel+.039,along);
 float tailGate=1.-smoothstep(.43,.71,along);
 float live=track*tailGate*strike;
 col=backdrop*mix(.25,1.,splitMask)+vec3(.17,.14,.467)*ray*live;
 col+=spectrum*(.651+.224*gust.r)*live+vec3(.37,.912,1.0)*(fold+.31*nearEdge)*live;
 col+=vec3(.995,.98,.92)*(narrow*1.67+.77*ridge)*live;
 col+=vec3(.51,.876,1.)*gs((along-travel)*12.)*gs(side*18.)*strike;
 alpha=.934*smoothstep(.0,.087,t)*(1.-.571*cool);
"""

const MORNING := """
 // Tangent view of a planet. Only the solar disk clears the far limb;
 // the atmosphere, delayed specular path and near clouds remain in front.
 float high=phase_id;
 vec2 land=vec2((uv.x-.649)*aspect,uv.y-1.736);
 float planetR=1.363;
 float altitude=length(land)-planetR;
 float dark=1.-smoothstep(-.001,.002,altitude);
 vec2 q=pos;
 float rho=length(q);
 float phi=atan(q.y,q.x+.0001);
 vec2 sunray=q/max(.0002,rho);
 vec2 lanes=vec2(.5)+sunray*(.173+.054*rho)+vec2(.006*t,.0);
 vec3 strand=texture(extra,lanes).rgb;
 float tufts=pow(.5+.49*cos(46.*phi+2.*strand.r-.53*t),6.);
 float flare=gs((rho-.084)*87.)+.392*gs((rho-.094)*42.);
 float disk=1.-smoothstep(.081,.083,rho+.0021*gust.x);
 float corona=exp(-abs(rho-.086)*11.1)*(.29+.219*tufts+.513*strand.x+.162*gust.y);
 vec3 stellar=vec3(1.,.968,.795)*disk+vec3(1.,.495,.096)*(corona+.625*flare);
 vec3 heaven=vec3(.009,.013,.063)+glitter(UV*.91+.027,t)*.84+.135*gas.b*vec3(.576,.51,1.);
 heaven+=vec3(1.,.366,.119)*gs(rho*3.71)*(.354+.181*gas.g);
 float top=sqrt(max(.000003,1.-dot(land,land)/(planetR*planetR)));
 vec2 world=vec2(.424+land.x*.316+.033*t,.283+top*.86);
 vec3 ground=texture(TEXTURE,clamp(world,vec2(.001),vec2(.999))).rgb;
 vec3 strata=texture(extra,clamp(world+vec2(.012*t,.014),vec2(.01),vec2(.99))).rgb;
 float water=1.-smoothstep(.477,.52,ground.r);
 float wind=clamp(strata.r+.241*strata.g+.281*strata.b,.0,1.);
 float sunlit=gs(land.x*1.727)*(.13+.87*high);
 float air=exp(-abs(altitude)*20.);
 float dawn=gs(land.x*2.711);
 float reflection=gs((land.x+.017*ground.g+.014*gust.x)/(max(.0,top)*.309+.053));
 float track=reflection*water*exp(-top*3.84)*(.171+.96*ground.b+.664*gust.y);
 vec3 crust=mix(vec3(.036,.053,.119),vec3(.007,.021,.073),water);
 crust+=vec3(.919,.346,.029)*track*high*(1.-wind);
 crust+=vec3(.189,.262,.433)*wind*(.35+.66*sunlit)+vec3(1.,.521,.154)*air*wind*sunlit;
 float rim=gs(altitude*227.)+.458*gs(altitude*71.);
 float warmth=gs(land.x*2.47)*(.34+.66*high);
 vec3 airglow=mix(vec3(.022,.354,.977),vec3(.992,.322,.055),warmth);
 vec3 atm=airglow*(.237*air+rim*.917+gs(altitude*81.)*.163);
 vec3 shine=vec3(1.,.72,.374);
 float beam=gs(altitude*28.)*dawn*(.426+.45*strike);
 col=mix(heaven+stellar,crust,dark)+atm+shine*(beam+.524*rim*warmth);
 col+=shine*gs(altitude*512.)*(.377+.561*warmth);
 col+=vec3(1.,.927,.736)*strike*(1.096*gs(altitude*86.)*gs(land.x*11.)+.83*gs(altitude*387.)*gs(land.x*2.388));
 alpha=.989*smoothstep(.0,.218,t)*(1.-.389*cool);
"""

const NURSERY := """
 vec2 centre=turn(.379)*pos;
 float line=gs((centre.y-.057*gust.x)*6.21);
 vec2 w=turn(-.032*t)*centre*.666+vec2(.5,.48);
 vec3 field=texture(TEXTURE,clamp(w,vec2(.0),vec2(1.))).rgb;
 float wash=gs(length(centre)*2.245);
 vec3 cold=vec3(.274,.415,1.);
 vec3 hot=vec3(.731,.183,.33);
 col=vec3(.017,.008,.057)+mix(hot,cold,smoothstep(-.411,.332,centre.x+gust.y))*(.28*gas.r+.457*line*field.b+.226*wash);
 col+=glitter(UV*.841+.054,t)*.789+field.r*vec3(.354,.5,.863)+field.g*vec3(1.,.493,.314);
 col+=mix(hot,cold,phase_id)*gs(r*2.121)*.218*strike;
 alpha=.871*smoothstep(.0,.23,t)*(1.-.61*cool);
"""
# Isolated local layers. They also run without a sky in the gentle tier.
const BASE := """
shader_type canvas_item;
render_mode unshaded;
uniform sampler2D data_map:filter_linear,repeat_disable;
uniform sampler2D turbulence:filter_linear,repeat_enable;
uniform vec4 stage;
varying vec4 tint4;
void vertex(){tint4=COLOR;}
mat2 turn(float a){return mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)));}
float g(float q){return exp(-q*q);}
float sat(float q){return clamp(q,0.,1.);}
vec3 sample_map(vec2 p){return texture(data_map,clamp(p,vec2(.001),vec2(.999))).rgb;}
void fragment(){
 float t=stage.x;
 vec2 p=UV*2.-1.;
 vec3 rgb=vec3(.0);
 float coverage=.0;
"""
const END := """
 COLOR=vec4(rgb,tint4.a*sat(coverage));
}
"""

const PULSAR := BASE+"""
 // Rotate a cratered stellar surface independently of its magnetic poles.
 vec2 q=p*11.3;
 float rho=length(q);
 float z=sqrt(max(.00001,1.-dot(q,q)));
 vec3 n=normalize(vec3(q,z));
 vec3 s=n;
 s.xz=turn(4.37*t)*s.xz;
 s.xy=turn(.34)*s.xy;
 vec2 uv=vec2(.5+atan(s.x,s.z+.0001)/6.283185,.5+asin(clamp(s.y,-.999,.999))/3.141593);
 vec3 fissure=sample_map(uv);
 float theta=atan(q.y,q.x+.000001);
 float arc=dot(n,normalize(vec3(-.441,-.368,.876)));
 vec3 ember=mix(vec3(.072,.165,.71),vec3(.243,.876,1.),sat(.79*fissure.r+.357*fissure.g+.341*arc));
 ember+=vec3(.484,.731,1.)*(.61*fissure.b+.19*g(arc*4.55));
 float disk=1.-smoothstep(.972,1.012,rho);
 vec3 wind=texture(turbulence,vec2(p.y*1.48-.181*t,p.x*2.87+.16*t)).rgb;
 vec2 magnetic=turn(stage.y)*q;
 float side=abs(magnetic.x);
 float path=abs(magnetic.y);
 float width=.101+.099*path;
 float y=path+(.071*wind.b-.035);
 float front=smoothstep(.32,.81,y);
 float fog=g(side/(width*1.88))*front;
 float exhale=.363+.507*wind.b+.19*cos(5.97*y-18.9*t+wind.x*7.);
 float power=.442+.369*stage.z+.211*stage.w;
 float edge=g((side-width*(.88+.162*wind.r))/.061)*front;
 float lance=g(side/(width*.279))*front;
 float jet=power*(lance*.94+g(side/width)*exhale+edge*.33+fog*.318)*g(path*.124);
 float shear=g((side-width*2.13+.061*wind.r)*5.87)*front*g(path*.276);
 float core=g(rho*1.14);
 float crown=g((rho-1.)*12.5)+g((rho-1.078)*4.71)*.418;
 float halo=g(rho*.418);
 float roll=g((rho-1.29-.113*cos(theta*2.-9.4*t))*.928);
 float ribbons=g((length(vec2(q.x,q.y*4.638))-1.6)*1.31);
 float rays=pow(.504+.49*cos(theta*17.+2.31*wind.y+t*2.338),5.)*roll;
 vec3 ion=vec3(.184,.741,1.);
 rgb=vec3(.149,.273,.878)*(.727*halo+.221*roll)+ion*(.67*fog+.963*jet+.684*shear+.372*ribbons);
 rgb+=vec3(.54,.724,1.)*(crown+jet*.85+.376*rays+.177*roll);
 rgb=mix(rgb,ember+ion*.132*stage.z+vec3(.419,.542,.741)*crown,disk);
 float endFade=1.-smoothstep(.736,.984,length(p));
 coverage=(disk+.351*halo+crown+jet+.44*shear+.54*ribbons+.22*rays)*endFade;
"""+END

const MAGNETOSPHERE := BASE+"""
 // A curved, transparent auroral curtain on a moving ellipsoidal surface.
 vec2 v=p*1.35;
 float r=length(v);
 vec3 norm=vec3(v,sqrt(max(.0001,1.-r*r)));
 vec3 world=norm;
 world.yz=turn(.44+.127*sin(4.12*t))*world.yz;
 world.xy=turn(.133+.048*sin(4.217*t))*world.xy;
 world.xz=turn(1.176*t)*world.xz;
 float longitude=atan(world.x,world.z+.00001);
 float latitude=asin(clamp(world.y,-.9999,.9999));
 float a=atan(v.y,v.x+.000001);
 vec3 noise=texture(turbulence,vec2(longitude*.853,.414+latitude*.617-.233*t)).rgb;
 vec3 waves=texture(turbulence,vec2(.119*longitude+.071*t,.862*latitude+.212*t)).rgb;
 float d=abs(latitude+.093*sin(3.*longitude+2.17*t)+.147*(waves.r-.5));
 float curtain=g((d-.718-.162*(noise.r-.5))*7.28);
 float stream=g((d-.82+.064*(noise.b-.5))*33.);
 float threads=pow(.503+.489*cos(longitude*63.+noise.g*4.291+waves.b*2.),5.12);
 float corona=(curtain*(.081+.19*threads+.31*waves.r)+stream*.466);
 float ring=g((r-.987)*74.);
 float shell=g((r-.968)*7.12);
 float ripple=g((r-.721-.26*stage.y+.017*noise.b)*39.)*(1.-stage.y);
 float rim=g((r-1.063-.023*cos(6.*a+t*3.7)) * 39.);
 float sparkle=pow(.519+.474*sin(3.*a+t*6.88),3.15);
 float flare=g((world.y+1.336-stage.w*2.67)*21.);
 float cover=(1.-smoothstep(.982,1.01,r));
 float edge=smoothstep(.213,.847,r);
 float light=stage.z;
 float vigour=corona*cover*(.49+.51*edge);
 float strength=ring*.716+shell*.442+vigour+.339*rim*sparkle+ripple*.89+.22*flare*cover;
 vec3 polar=mix(vec3(.308,.288,.993),vec3(.124,1.,.842),.5+.5*sin(4.*a-.437*t));
 rgb=vec3(.077,.238,.73)+polar*(.42*shell+.749*vigour+.229*edge);
 rgb+=vec3(.704,.95,1.)*(.897*ring+.711*ripple+.39*rim*sparkle+.298*flare+.212*light);
 coverage=strength*(.69+.19*sparkle+.147*light);
"""+END

const EMBERS := BASE+"""
 float rho=length(p),rise=stage.y;
 float cool=stage.z;
 float hot=stage.w;
 float spin=.296*t+.228*(1.-rise);
 vec2 gust=texture(turbulence,UV*1.4+vec2(.0,-.13*t)).rg-.5;
 vec2 sheet=turn(-spin+rho*.213)*p;
 vec3 vapor=sample_map(.5+sheet*.493+gust*.029);
 float depth=sample_map(.5+turn(-.812*spin)*p*.412+vec2(.049,-.024)).b;
 float a=atan(p.y,p.x+.0001);
 float ripple=g((rho-.11-.49*rise+.047*gust.x)*13.);
 float wisps=pow(max(.0,vapor.b+.24*depth),1.861);
 float middle=g(rho*2.047);
 vec2 u=turn(-.839*spin)*p;
 float blue=sample_map(.5+u*.512).r;
 float gold=sample_map(.5+turn(-1.291*spin)*p*.501).g;
 float nursery=g((u.x-.071)*4.31)*g((u.y+.024)*5.627);
 float billow=.57+.242*cos(3.*a+3.1*rho-1.96*t)+.153*gust.x;
 vec3 cloudA=vec3(.28,.44,1.),cloudB=vec3(.96,.211,.392);
 vec3 hue=mix(cloudA,cloudB,sat(.487+.494*sin(a*2.+rho*6.78)+.224*hot-.233*cool));
 float clump=wisps*(.448+.739*billow);
 float irradiation=.879+cool*.23+hot*.39;
 vec3 minor=vec3(.693,.889,1.)*blue*2.29+vec3(1.,.667,.29)*gold*2.11;
 rgb=hue*(.217+.938*clump+.184*nursery)+vec3(.095,.117,.226)*middle;
 rgb+=mix(vec3(.31,.42,.86),vec3(.87,.362,.116),hot)*ripple*.241*wisps+minor*irradiation;
 coverage=(.837*clump+.134*nursery+.116*middle+blue*3.+gold*2.7)*(1.-smoothstep(.638,.935,rho));
"""+END

const FIRST_LIGHT := BASE+"""
 float h=.173*p.x*p.x;
 float high=stage.y;
 vec2 d=vec2(p.x,p.y-.233+.617*high);
 float r=length(d);
 float positionOnLimb=p.y-.013-h;
 float horizon=1.-smoothstep(.0,.008,positionOnLimb);
 float angle=atan(d.y,d.x+.0001);
 vec3 flow=texture(turbulence,vec2(angle*.88+.14*t,r*.469-.258*t)).rgb;
 float flare=g((r-.274-.036*flow.x)*26.);
 float disk=1.-smoothstep(.263,.271,r);
 float rim=g(positionOnLimb*131.);
 float lobe=.313+.512*flow.r+.141*cos(angle*42.+.793*t);
 float rays=g((r-.28)*4.31)*lobe;
 vec3 sunset=vec3(1.,.426,.078);
 vec3 white=vec3(1.,.95,.73);
 vec3 dawn=white*disk+sunset*(.612*flare+rays+.26);
 float light=g(positionOnLimb*12.)*g(p.x*1.6);
 rgb=mix(vec3(.042,.128,.369),dawn,horizon)+white*rim+sunset*light*.939;
 coverage=(horizon*(disk+flare+rays)+rim+.648*light+(1.-horizon)*.82)*(1.-smoothstep(.54,.963,length(p)));
"""+END

