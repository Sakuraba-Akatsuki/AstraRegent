// Forward scatter comes from the actual rendered silhouette. The central
// figure is a skinned mesh in a transparent 3D viewport, not a painted plate.
vec3 scene(vec2 uv,float t){
 vec2 pixel=uv*GATE;
 vec3 night=firmament(pixel,t,0);
 vec2 px=1./GATE;
 vec4 layer=textureLod(body,uv,0.);
 vec3 feathers=vec3(0.);
 for(int i=0;i<4;i++){
   float a=float(i)*1.57079632+.37;
   feathers+=textureLod(body,uv+px*vec2(cos(a),sin(a))*.612,0.).rgb;
 }
 feathers*=.25;
 vec3 beam=vec3(0.);
 if(detail_level>1.5){
   for(int i=0;i<15;i++){
      float r=float(i)+.5;
      vec2 stepUV=vec2(cos(r*2.39996),sin(r*2.39996))*(.58+r*.58);
      vec3 p=textureLod(body,uv+stepUV*px,0.).rgb;
      beam+=p*(.93+.48*max(0.,p.r-.26));
   }
   beam/=15.;
 }else beam=feathers;
 vec3 pigment=mix(layer.rgb,feathers,.35);
 float density=dot(pigment,vec3(.24,.53,.23));
 vec3 starlight=night*(1.-.63*smoothstep(.108,.439,density)*layer.a);
 float spirit=mist(vec3(uv*vec2(15.,14.),.097*t));
 float grain=noise3(vec3(pixel*.162,11.+.062*t));
 float warmth=smoothstep(.008,.16,pigment.r-pigment.b*.83);
 float mistiness=.384+.178*grain+.49*spirit;
 starlight+=pigment*mistiness;
 starlight+=beam*vec3(.363,.289,.201)*(.52+.49*spirit);
 starlight+=pigment*vec3(.109,.078,.062)*warmth;
 return finishColor(starlight);
}
