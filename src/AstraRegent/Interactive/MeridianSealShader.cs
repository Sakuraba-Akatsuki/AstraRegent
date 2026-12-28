namespace AstraRegent;
internal sealed partial class MeridianSeal
{
    // Original phase crests, a four-point prism, paired orbits and a custom
    // ring of engraved signs. Distances below are measured in seal radii.
    internal const string Source="""
        shader_type canvas_item;
        render_mode unshaded,blend_premul_alpha;
        uniform vec4 envelope; // intensity, rotation, aperture, raised-palm accent
        uniform float cast_progress;
        float stroke(float d,float h,float px){
            return 1.0-smoothstep(h-px*.57,h+px*.57,abs(d));
        }
        float bloom(float d,float spread){
            return exp2(-d*d/(spread*spread));
        }
        vec2 sector(float r,float angle,float n){
            float arc=TAU/n;
            float a=mod(angle+arc*.5,arc)-arc*.5;
            return vec2(cos(a),sin(a))*r;
        }
        float segment(vec2 p,vec2 a,vec2 b){
            vec2 d=b-a;
            return length(p-a-d*clamp(dot(p-a,d)/dot(d,d),0.,1.));
        }
        // Nine signs in groups of three, with intentional breaks between
        // phrases. Distinct silhouettes are kept even in perspective.
        float inscription(float angle,float radius,float px){
            float theta=angle*36.0/TAU;
            float cell=mod(floor(theta+.5),12.0);
            vec2 p=vec2((fract(theta+.5)-.5)*.134,radius-.853);
            float id=mod(cell,4.0);
            float k=floor(cell*.25);
            float d=.4;
            if(id>2.5){
                d=abs(length(p)-.012);
            }else{
                p.x*=k>1.5?-1.:1.;
                p.x+=p.y*.14;
                d=segment(p,vec2(-.019,-.036),vec2(-.019,.038));
                if(id<.5){
                    d=min(d,segment(p,vec2(-.019,.033),vec2(.023,.011)));
                    d=min(d,segment(p,vec2(.023,.011),vec2(-.019,-.008)));
                    if(k<1.5)d=min(d,segment(p,vec2(-.004,.0),vec2(.023,-.035)));
                }else if(id<1.5){
                    d=min(d,segment(p,vec2(-.019,k>.5?-.008:.028),vec2(.019,k>.5?.031:-.024)));
                    d=min(d,segment(p,vec2(.019,.036),vec2(.019,-.033)));
                    if(k>1.5)d=min(d,segment(p,vec2(-.032,.025),vec2(.031,.025)));
                }else{
                    d=min(d,segment(p,vec2(-.019,.026),vec2(.020,.034)));
                    d=min(d,segment(p,vec2(-.019,0),vec2(.012,.006)));
                    if(k>.5)d=min(d,segment(p,vec2(-.019,-.032),vec2(.020,-.014)));
                    if(k<.5)d=min(d,segment(p,vec2(.020,.034),vec2(.020,.020)));
                }
            }
            return stroke(d,.0062,px);
        }
        vec4 ink(vec2 p,float opacity,float turn,float open,float accent){
            
            float r=length(p);
            float a=atan(p.y,p.x+.00001);
            float px=clamp(.5*(length(dFdx(p))+length(dFdy(p))),.001,.064);
            float angle=a-turn;
            float wind=a+turn*.57;
            float phase=1.-smoothstep(open*.98,open*.98+.13,.86*abs(sin(2.*angle)));
            float launch=smoothstep(.05,.92,open);
            float fine=smoothstep(.44,.96,open)*(1.-smoothstep(.014,.030,px));
            float wave=pow(max(0.,cos(angle*2.-turn*3.5)),10.);
            float band=smoothstep(.772,.797,r)*(1.-smoothstep(.935,.962,r));
            float disc=smoothstep(.19,.54,r)*(1.-smoothstep(.927,1.01,r));
            float fill=disc*(.22)+band*(.34);
            float trim=1.0;
            float h=clamp(max(.008,px*.59),.006,.018);
            float outer=stroke(r-.950,h*1.19,px)+.74*stroke(r-.906,h*.51,px);
            float inner=stroke(r-.785,h*.91,px)+.63*stroke(r-.756,h*.44,px);
            float warm=0.,silver=0.,violet=0.,halo=0.;
            float rim=bloom(r-.945,.025)+.69*bloom(r-.786,.024);
            silver+=outer*phase;
            violet+=inner*phase;
            halo+=rim*(.57+.62*wave)*phase;
            float glyph=inscription(angle,r,px)*fine;
            silver+=glyph;
            halo+=.15*band*fine;
            // Four contrasting moon phases, inlaid between the crystal points.
            vec2 cell=sector(r,wind+PI*.25,4.);
            vec2 delta=cell-vec2(.555,0.);
            float distance_moon=length(delta);
            float gate=smoothstep(.19,.295,r)*(1.0-smoothstep(.757,.795,r));
            float hoops=stroke(distance_moon-.149,h*1.03,px);
            float clearance=smoothstep(.166,.184,distance_moon);
            vec2 axis=sector(r,wind,4.);
            vec2 uv=vec2(axis.x,abs(axis.y));
            // The four curved points echo the original violet prism.
            float prism_edge=length(uv-vec2(.753,.735))-.749;
            float star=stroke(prism_edge,h*1.45,px);
            float ring=stroke(r-.386,h*.84,px);
            float slim=stroke(r-.706,h*.52,px);
            float spoke=stroke(uv.y,h*.64,px)*smoothstep(.29,.53,uv.x)*(1.-smoothstep(.67,.72,uv.x));

            float darkest=length(delta-vec2(-.042,.021))-.094;
            float crescent=max(distance_moon-.102,-darkest);
            float moonFill=1.-smoothstep(-px*.62,px*.62,crescent);
            warm+=moonFill*launch;
            silver+=hoops*launch+stroke(distance_moon-.123,h*.53,px)*fine;
            violet+=.52*stroke(distance_moon-.182,h*.47,px)*fine;
            halo+=launch*(.37*bloom(distance_moon-.15,.034)+.52*bloom(crescent,.042));
            float spoke_tip=abs((axis.x-.656)*.49)+abs(axis.y)-.025;
            warm+=stroke(spoke_tip,h*.7,px)*launch;
            float petal=length(vec2(uv.x-.376,uv.y+.174))-.375;
            violet+=stroke(petal,h*.61,px)*gate*clearance*launch;
            silver+=gate*clearance*(star+spoke)*launch;
            warm+=slim*clearance*launch;
            violet+=ring*launch;
            halo+=bloom(prism_edge,.032)*gate*clearance*.53*launch;
            // At rest only the selected drawing exists. The luminous edge
            // is continuous around the seal; no detached sparks or rays.
            float strength=opacity*smoothstep(.08,.49,open);
            float stop=smoothstep(.14,.31,r)*(1.-smoothstep(1.02,1.17,r));
            float white=1.-exp(-2.3*silver);
            float gold=1.-exp(-1.95*warm);
            float blue=1.-exp(-1.94*violet);
            float line=1.-(1.-white)*(1.-gold)*(1.-blue);
            float activation=(.75+.25*launch)*trim;
            vec3 chalk=vec3(.87,.963,1.0);
            vec3 moon=vec3(1.0,.864,.568);
            vec3 dusk=vec3(.74,.73,1.);
            vec3 color=(white*chalk+gold*moon+blue*dusk)/max(.001,white+gold+blue);
            float glimmer=(.11+.095*accent+.045*wave)*line;
            float air=activation*(.19+.175*accent+.095*wave)*halo;
            vec3 atmosphere=vec3(.48,.63,1.)*(air+disc*.062*launch);
            float alpha=fill+(1.-fill)*line;
            vec3 emission=mix(vec3(.045,.047,.17)*fill,color,line);
            emission+=vec3(.63,.78,1.)*glimmer+atmosphere;
            return vec4(emission,alpha)*strength*stop;
        }
        void fragment(){
            vec2 p=(UV-.5)*2.27;
            p.y+=.086+(.098+.037*sin(1.38+cast_progress*PI))*p.x;
            vec2 planar=p/max(.56,1.+.093*p.y);
            COLOR=ink(planar,envelope.x*.93,envelope.y,envelope.z,envelope.w);
        }
        """;
}
