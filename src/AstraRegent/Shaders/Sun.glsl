// A luminous sphere behind a turning, airless world. The distance between
// their projected centres controls the exposed photosphere. The observer
// sees only the corona that is in front of the far side of the solar limb.
vec3 spiralGalaxy(vec3 background,vec2 p,float t){
 vec2 q=turn(.41)*(p-vec2(68.,43.));
 q.y*=2.15;
 float r=length(q);
 if(r>96.)return background;
 float a=atan(q.y,q.x+.001)+log(1.+r*.13)*2.15-.024*t;
 vec2 local=turn(-.024*t)*q;
 float arms=.5+.5*cos(a*2.+.74*sin(a*4.));
 float dust=mist(vec3(local*.168,67.));
 float spiral=pow(arms,.97)*(.15+dust*dust*2.7);
 float starsheet=noise3(vec3(local*.82,98.));
 background+=mix(vec3(.17,.058,.134),vec3(.61,.221,.14),arms)*exp(-r*.043)*spiral*.71;
 background+=vec3(1.,.57,.27)*exp(-r*.217)*.65;
 background+=vec3(1.,.76,.56)*(exp(-r*.52)*.75+pow(starsheet,5.)*exp(-r*.048)*spiral);
 return background;
}
vec3 basalWorld(vec2 pixel,vec3 center,float radius,float t){
 vec3 n=normalize(vec3(pixel-center.xy,sphereFront(pixel,center,radius)-center.z));
 vec3 spinAxis=normalize(vec3(-.32,.718,.39));
 vec3 q=spin(n,spinAxis,t*.013);
 float ridge=fibers(q*21.+noise3(q*4.)*.37);
 float mountain=mist(q*63.+ridge*3.);
 float ash=mist(q*16.+mountain);
 float lava=abs(2.*mountain-1.);
 float basin=pits(q*4.6);
 float crag=.57*mountain+.43*ash+basin*.31;
 float heat=pow(sat(ash*1.29),4.)*smoothstep(.61,.855,ridge);
 vec3 ochre=mix(vec3(.013,.006,.019),vec3(.22,.062,.046),sqr(sat(crag)));
 float edge=pow(1.-sat(-n.z),4.);
 float dim=sat(.7+.29*ridge-.41*ash-n.z*.24);
 vec3 planet=ochre*dim+vec3(.18,.087,.05)*edge*sat(1.37*crag+.41*ridge);
 planet+=vec3(.29,.077,.035)*heat*(.34+.79*edge);
 planet+=vec3(.095,.054,.019)*smoothstep(.41,.66,lava)*ridge*(.23+edge);
 return planet;
}
float coronalLoop(vec2 point,float depth,float age,float extent,float rise,float phase){
   float life=sin(fract(age)*3.14159265);
   float k=fract(age);
   // The field curves away from us in depth as it leaves the surface.
   float apex=rise*(.071+.929*life);
   vec2 u=point;
   u.x+=depth*10.-(k-.48)*u.y*.57;
   vec2 local=u/vec2(extent,apex);
   if(abs(local.x)>1.62||local.y>1.6||local.y<-.25)return .0;
   float v=atan(local.y,local.x+.001);
   vec3 gas=vec3(point.x*.082-depth*.6,point.y*.086-.414*age,phase+depth*1.74+.41*age);
   vec2 knots=noisePair(gas);
   float weave=noise3(gas*2.31+1.32*knots.x);
   float flux=length(local)+.167*(weave-.5)+.29*(knots.y-.5)+.039*sin(5.*v+phase+14.*age);
   float outer=bump((flux-1.)*19.2);
   float inner=bump((flux-.84)*33.3);
   float vapor=bump((flux-.83)*4.1);
   float up=.5+.5*sin(v*5.51+phase+age*16.2+knots.y);
   return (.61*outer+.34*inner+.114*vapor)*life*life*(.176+.99*knots.x*knots.x)*(.28+.72*up)*(.24+1.63*weave);
}
vec3 atmosphere(vec2 p,float radius,float height,float along,float t){
   float warmth=.5+.5*sin(.32*t+.7);
   float plumes=0.;
   float column=0.;
   float size=sqrt(max(0.,sqr(radius+76.)-dot(p,p)));
   if(height<72.){
     int count=detail_level>1.5?8:5;
     for(int j=0;j<8;j++){
        if(j>=count)break;
        float z=((float(j)+.5)/float(count))*2.-1.;
        vec3 at=vec3(p,z*size);
        float altitude=length(at)-radius;
        if(altitude<-.8)continue;
        // Advect gas along the local surface normal, with stellar rotation
        // carrying footpoints in longitude. The two scales have different lift.
        float x=along+t*2.24+4.7*z;
        vec3 parcel=vec3(x*.026,altitude*.029-t*.35,at.z*.023);
        vec2 eddy=noisePair(parcel);
        float n=noise3(parcel*vec3(4.,1.42,1.71)+eddy.x*2.34);
        float k=noise3(parcel*vec3(9.1,2.59,4.1)+eddy.y*4.64+n*1.38);
        float radial=exp(-max(0.,altitude)/(.85+3.85*eddy.y+13.*eddy.x*eddy.x*eddy.x));
        float strand=pow(sat((n+k)*.71),2.);
        column+=radial*(.22+2.41*strand)*(.36+eddy.y);
        if(abs(along)<433.&&abs(z)<.74){
           vec2 q=vec2(along+t*1.44,altitude);
           // Project an annulus of independent coronal loops on the limb.
           q.x=mod(q.x+386.,772.)-386.;
           plumes+=coronalLoop(q-vec2(-264.,0.),z,t*.085+.71,39.,36.,12.1);
           plumes+=coronalLoop(q-vec2(-162.,0.),z,t*.069+.22,35.,52.,27.);
           plumes+=coronalLoop(q-vec2(-48.,0.),z,t*.122+.25,18.,26.,6.);
           plumes+=coronalLoop(q-vec2(127.,0.),z,t*.103+.55,27.,35.,33.);
           plumes+=coronalLoop(q-vec2(231.,0.),z,t*.062+.81,51.,68.,11.);
           plumes+=coronalLoop(q-vec2(337.,0.),z,t*.082+.12,32.,44.,71.);
        }
     }
     plumes*=size/(float(count)*114.);
     column*=size/(float(count)*61.);
   }
   float bright=exp(-max(.0,height)*.47);
   float rim=exp(-max(.0,height)*.069);
   float glow=(.57+.32*warmth)*rim+.23*exp(-abs(height)*.018);
   float grade=1.-smoothstep(50.,432.,abs(along));
   float hot=column*.80+plumes*3.08;
   vec3 c=vec3(1.,.439,.168)*(1.-exp(-1.13*hot));
   c+=vec3(1.,.853,.623)*max(0.,hot-.40)*.97;
   c+=vec3(1.,.388,.088)*(.11*glow+.08*rim)*(.83+.21*warmth);
   c+=vec3(1.,.825,.548)*bright*(.57+.90*grade);
   return c;
}
vec3 scene(vec2 uv,float t){
 vec2 pixel=uv*GATE;
 vec3 c=firmament(pixel,t,2);
 c=spiralGalaxy(c,pixel,t);
 vec3 highMoon=vec3(932.+5.*sin(.09*t),137.+8.*sin(.16*t),-320.);
 c=systemPair(c,pixel,highMoon,13.5,vec3(-800.),.1,normalize(vec3(.69,-.21,.76)),.53*t);
 vec3 planet=vec3(480.+2.4*sin(t*.22),1019.+2.3*sin(t*.19),-82.);
 float radius=586.;
 float sunRadius=493.;
 float precession=.131*sin(.095*t-.78);
 float pass=1.63+2.37*sin(.265*t+.22);
 vec2 centre=planet.xy+(radius-sunRadius+pass)*vec2(sin(precession),-cos(precession));
 vec2 q=pixel-centre;
 float d=length(q)-sunRadius;
 float longitude=atan(q.x,-q.y)*sunRadius;
 float h=length(pixel-planet.xy)-radius;
 vec2 dawn=planet.xy+vec2(sin(precession),-cos(precession))*radius;
 float subsolar=lobe(pixel-dawn,vec2(144.,75.));
 if(h<1.94){
   float limb=mist(vec3((pixel.x+t*1.15)*.067,51.1,14.))*1.76-.69;
   h-=limb*.64;
   if(h<.64){
      vec3 rock=basalWorld(pixel,planet,radius,t);
      rock+=vec3(.33,.128,.042)*exp(-abs(h)*.56);
      c=mix(c,rock,1.-smoothstep(-.56,.59,h));
   }
 }
 if(h>-.82){
    vec3 flare=atmosphere(q,sunRadius,d,longitude,t);
    float sunset=exp(-max(0.,h)*.056);
    if(d<.61){
       vec3 outward=normalize(vec3(q,-sqrt(max(0.,sunRadius*sunRadius-dot(q,q)))));
       float granulation=mist(spin(outward,vec3(0.,1.,0.),t*.029)*65.);
       c=mix(c,vec3(1.93,1.76,1.48)*(.64+granulation),1.-smoothstep(-.59,.51,d));
    }
    c+=flare*smoothstep(-.82,.68,h);
    c+=vec3(1.11,.76,.388)*exp(-abs(h)*1.34);
    c+=vec3(.147,.071,.046)*sunset*(.39+.61*subsolar);
 }
 float disk=exp(-max(0.,length((pixel-dawn)*vec2(.63,1.19)))*.053);
 c+=vec3(1.,.44,.16)*(.146*subsolar+.57*disk)*smoothstep(-2.8,3.5,pass);
 vec2 normal=normalize(dawn-planet.xy);
 vec2 up=vec2(dot(pixel-dawn,vec2(normal.y,-normal.x)),dot(pixel-dawn,normal));
 float exposed=smoothstep(-1.8,3.7,pass);
 c+=vec3(1.,.934,.781)*lobe(up-vec2(0.,2.4),vec2(17.,4.54))*(.57+.92*exposed);
 c+=vec3(.76,.57,.29)*lobe(up,vec2(31.,12.))*(.46+.48*exposed);
 c+=vec3(.102,.088,.053)*lobe(up-vec2(0.,2.1),vec2(94.,3.79));
 c=mix(c,vec3(1.02,.972,.837),sat(1.04*bump(h*.58))*subsolar*.69);
 float incandescent=smoothstep(.52,3.1,c.r);
 c=mix(c,vec3(max(c.r,.6),max(.94*c.r,c.g),max(.847*c.r,c.b)),incandescent*.72);
 return finishColor(c);
}
