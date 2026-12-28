// Cratered satellites: normal from the height field, an illuminated limb,
// broad bounced light from the planet and soft, geometric mutual eclipses.
float pits(vec3 p){
 vec3 n=floor(p);
 vec3 f=fract(p)-.5;
 vec4 r=lattice(n.xy+vec2(43.,23.)*n.z);
 vec3 d=f-(r.xyz-.5)*.24;
 float s=length(d)/(.18+.177*r.w);
 return (.34*bump((s-.86)*7.)-(1.-smoothstep(.12,.9,s)))*(1.-smoothstep(.24,.37,length(f)));
}
float rock(vec3 x){
 float r=mist(x*3.65)*.78+mist(x*18.8)*.22;
 r+=.066*pits(x*4.6)+.031*pits(x*12.);
 return r;
}
vec3 moonColor(vec3 n,vec3 l,float phase,float eclipse,vec3 ash,vec3 dust){
 vec3 axis=normalize(vec3(-.18,.88,.4));
 vec3 p=spin(n,axis,phase);
 vec3 dx=spin(normalize(cross(n,vec3(.01,1.,.015))),axis,phase);
 vec3 dy=cross(p,dx);
 float h=rock(p);
 float ax=rock(p+dx*.018)-h;
 float ay=rock(p+dy*.018)-h;
 vec3 rough=normalize(p-(ax*dx+ay*dy)*2.16);
 float lit=dot(rough,spin(l,axis,phase));
 float daylight=sat(lit*.89+.18)*smoothstep(-.27,.09,dot(n,l));
 float lava=smoothstep(.246,.829,h);
 float rim=pow(sat(1.+n.z),2.);
 vec3 diffuse=mix(ash,dust,lava)*(.61+.79*lava);
 vec3 fill=vec3(.069,.068,.133)*(.55+lava*.77)*(.76+.27*n.y);
 vec3 c=fill+diffuse*(.51+.67*lava)*sqrt(daylight)*(1.-.92*eclipse);
 return c+rim*(vec3(.082,.108,.19)+vec3(1.,.686,.38)*max(.0,dot(n,l))*1.02);
}
vec3 systemPair(vec3 src,vec2 pixel,vec3 c1,float radius,vec3 c2,float r2,vec3 l,float t){
 vec2 a=pixel-c1.xy;
 vec2 b=pixel-c2.xy;
 float d=length(a),f=length(b);
 float z1=sphereFront(pixel,c1,radius);
 float z2=sphereFront(pixel,c2,r2);
 vec3 c=src;
 float sunSide=smoothstep(-.48,.82,dot(l.xy,a/max(.1,d)));
 c+=vec3(.125,.084,.092)*sunSide*exp(-max(.0,d-radius)*.085);
 if(d<radius+.5){
    vec3 n=normalize(vec3(a,z1-c1.z));
    float shadow=shadowOf(c1+n*radius,l,c2,r2,.97);
    vec3 rockColor=moonColor(n,l,t*.081,shadow,vec3(.246,.124,.164),vec3(1.,.746,.487));
    c=mix(c,rockColor,1.-smoothstep(radius-.39,radius+.37,d));
 }
 if(f<r2+.6&&(z2<z1||d>=radius)){
    vec3 m=normalize(vec3(b,z2-c2.z));
    float eclipse=shadowOf(c2+m*r2,l,c1,radius,1.7);
    c=mix(c,moonColor(m,l,t*.133,eclipse,vec3(.268,.244,.295),vec3(.87,.742,.666)),1.-smoothstep(r2-.45,r2+.43,f));
 }
 return c;
}
