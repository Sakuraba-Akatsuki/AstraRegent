shader_type canvas_item;
render_mode unshaded;
uniform bool backing;
uniform int chapter;
uniform float focus;
varying vec4 tint;
void vertex(){tint=COLOR;}
void fragment(){
 vec4 ink=texture(TEXTURE,UV);
 vec3 high=chapter==1?vec3(1.,.87,.98):chapter==2?vec3(1.,.875,.775):vec3(.82,.94,1.);
 vec3 mid=chapter==1?vec3(.76,.62,.94):chapter==2?vec3(.95,.54,.52):vec3(.54,.68,1.);
 vec3 low=chapter==1?vec3(.18,.076,.26):chapter==2?vec3(.235,.08,.14):vec3(.081,.105,.245);
 float height=UV.y+.18*UV.x;
 float light=1.-smoothstep(.12,1.17,height);
 vec3 c;
 if(backing){
   // Preserve all negative space in the encounter-specific silhouette.
   vec2 d=TEXTURE_PIXEL_SIZE*2.65;
   float inside=min(min(texture(TEXTURE,UV+vec2(d.x,0.)).a,texture(TEXTURE,UV-vec2(d.x,0.)).a),
                    min(texture(TEXTURE,UV+vec2(0.,d.y)).a,texture(TEXTURE,UV-vec2(0.,d.y)).a));
   float rim=1.-smoothstep(.05,.76,inside);
   c=low*(.65+light*.64)+mid*.055;
   c=mix(c,mix(mid,high,.69),rim*.88);
 }else{
   float luma=dot(ink.rgb,vec3(.22,.67,.11));
   vec2 s=TEXTURE_PIXEL_SIZE*3.;
   float fill=min(min(texture(TEXTURE,UV-vec2(s.x,0.)).a,texture(TEXTURE,UV+vec2(s.x,0.)).a),
                  min(texture(TEXTURE,UV-vec2(0.,s.y)).a,texture(TEXTURE,UV+vec2(0.,s.y)).a));
   float depth=smoothstep(.3,.9,fill);
   float shade=.51+.46*smoothstep(.03,.79,abs(UV.x-.52)+.62*light);
   vec3 plate=mix(mid,high,.15+.78*light);
   c=mix(plate,plate*shade,depth)*(.74+.26*luma);
   c=mix(c,mid*.77,depth*.23);
   c+=vec3(.089,.058,.042)*smoothstep(.73,.97,UV.y);
 }
 COLOR=vec4(c*(1.+.146*focus),ink.a*tint.a);
}
