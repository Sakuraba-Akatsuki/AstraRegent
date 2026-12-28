// Skin a continuous axial skeleton. Pivots are sampled per cross-section
// on the arc-length curve. Rigid horns and muzzle share a neck joint, while
// the flexible filaments use increasing lag from their roots to the tips.
vec3 around(vec3 p,vec3 axis,float a){
 return p*cos(a)+cross(axis,p)*sin(a)+axis*dot(p,axis)*(1.-cos(a));
}
void swim(inout vec3 point,inout vec3 normal,vec3 joint,float s,float kind,float flex,float clock){
 vec3 throat=vec3(312.,190.,36.);
 float travel=clock*.627-s*15.33;
 float tail=smoothstep(.59,.995,s);
 float f=smoothstep(.0,.108,s);
 vec3 fulcrum=mix(throat,joint,f);
 vec3 delta=point-fulcrum;
 vec3 movement=vec3((6.3+8.7*f)*sin(travel*.85+.86),(6.7+8.7*f)*sin(travel+.0677),13.*cos(travel*.89));
 movement+=vec3(4.*sin(travel*1.7),2.6*cos(1.63*travel),4.34*sin(travel))*f;
 movement+=tail*vec3(13.*sin(travel*1.1),13.*cos(travel*.88),31.*sin(travel*.74));
 float nod=.072*cos(clock*.638+.6-s*12.73);
 float yaw=.126*sin(clock*.50-.72-s*11.)+.04*sin(travel*1.87);
 float twist=.12*cos(clock*.52+s*13.)*(.48+f);
 mat3 m=mat3(vec3(1.,0.,0.),vec3(0.,cos(twist),sin(twist)),vec3(0.,-sin(twist),cos(twist)));
 vec3 turned=around(around(m*delta,vec3(0.,1.,0.),yaw),vec3(0.,0.,1.),nod);
 normal=around(around(m*normal,vec3(0.,1.,0.),yaw),vec3(0.,0.,1.),nod);
 if(flex>.0001){
    float lag=clock*1.07-3.88*flex+delta.z*.042-s*18.-delta.x*.017;
    float r=flex*(kind>5.5?1.11:.77+.58*tail);
    float swell=.67*sin(lag)+.33*cos(1.82*lag+cos(delta.y*.037));
    turned+=r*vec3(5.45*cos(lag*.78),19.*swell,16.15*sin(lag*.84));
 }
 point=fulcrum+turned+movement;
}
