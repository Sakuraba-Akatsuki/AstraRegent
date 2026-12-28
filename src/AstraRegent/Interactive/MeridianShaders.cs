using Godot;
namespace AstraRegent;

// These shaders are attached only to private draw lists, never to a game
// control or to the star chart. Coordinates on the figure are in model pixels.
internal sealed class MeridianShaders : IDisposable
{
    internal readonly Shader Figure=new(){Code=FigureCode};
    internal readonly Shader Optics=new(){Code=OpticsCode};
    internal readonly Shader Seal=new(){Code=MeridianSeal.Source};
    // A picker draws one selected portrait. Keep the staging buffers with its
    // asset lifetime so fast character changes never allocate a new mesh pool.
    internal readonly StarlightBatch Back=new(),Front=new();
    public void Dispose(){Figure.Dispose();Optics.Dispose();Seal.Dispose();}

    const string FigureCode="""
        shader_type canvas_item;
        render_mode unshaded;
        uniform vec4 prism;   // xy centre, zw tangent of the crystal's horizontal axis
        uniform vec4 light;   // power, caustic rotation, lift, initial contraction
        uniform vec4 reflection;
        varying vec2 local_point;
        varying float substance;
        vec3 bounce(vec3 film,vec3 hue,float power){
            // Reduce the remaining contrast smoothly instead of clipping
            // white highlights or losing the pen lines on the fingers.
            return film+(vec3(1.0)-film)*(vec3(1.0)-exp(-hue*power));
        }
        void vertex(){
            local_point=VERTEX;
            substance=COLOR.r;
            COLOR.rgb=vec3(1.0);
        }
        void fragment(){
            vec4 ink=COLOR;
            vec2 d=local_point-prism.xy;
            vec2 q=vec2(dot(d,prism.zw),dot(d,vec2(-prism.w,prism.z)));
            float phi=light.y;
            float power=light.x;
            if(substance<0.13){
                // The old, painted facets stay visible inside the luminous edge.
                vec2 f=abs(q)*vec2(1.0,0.90);
                float slope=(f.x-f.y)/(0.001+f.x+f.y);
                float edge=1.0-smoothstep(0.0,1.7,min(f.x,f.y));
                float facet=step(0.0,q.x)*2.0+step(0.0,q.y);
                float mirror=cos(phi-1.92*facet+1.5*slope);
                float flare=pow(max(0.0,mirror),8.0);
                vec3 cold=vec3(0.52,0.42,1.0), warm=vec3(1.0,0.78,0.46);
                vec3 tint=mix(cold,warm,0.5+0.5*cos(phi*0.58+facet));
                ink.rgb*=1.0-0.16*light.w;
                ink.rgb=bounce(ink.rgb,tint,(0.035+0.29*power)*(0.55+0.7*edge+1.86*flare));
                ink.rgb=bounce(ink.rgb,vec3(0.65,0.91,1.0),flare*(0.07+0.28*power));
            }else if(substance<0.37){
                // Narrow traveling specular highlights follow the metal, including
                // the front rim that crosses the prism. Never fill the cutouts.
                vec2 normal=q/max(length(q),0.1);
                vec2 lobes=vec2(cos(phi),sin(phi));
                float nh=dot(normal,lobes);
                float gleam=pow(max(nh,0.0),36.0)+0.61*pow(max(-nh,0.0),58.0);
                float fresnel=exp2(-dot(q,q)*0.00022);
                float engravings=smoothstep(0.10,0.88,ink.g);
                ink.rgb=bounce(ink.rgb,vec3(1.0,0.73,0.33),gleam*(0.19+2.4*power)*(0.15+0.85*engravings));
                ink.rgb=bounce(ink.rgb,vec3(0.50,0.29,0.83),fresnel*power*0.86);
                ink.rgb=bounce(ink.rgb,vec3(0.52,0.26,0.11),power*0.52);
            }else if(substance<0.87){
                // Reflected light lands on the actual palm and nearby strands, with
                // its distance and hue changing as the brass armillary rises.
                vec2 delta=d/vec2(157.0,182.0);
                float incident=exp2(-1.42*dot(delta,delta));
                vec2 from_plane=(local_point-reflection.xy)/vec2(max(115.0,reflection.z*.88),126.0);
                float wash=exp2(-1.67*dot(from_plane,from_plane))*reflection.w;
                vec3 chroma=mix(vec3(0.56,0.31,1.0),vec3(1.0,0.61,0.22),light.z);
                if(substance<0.64){
                    float arc=0.5+0.5*cos(0.043*d.x+phi*1.23);
                    ink.rgb=ink.rgb+(1.0-ink.rgb)*chroma*(0.34+arc*0.54)*incident*power;
                    ink.rgb=mix(ink.rgb,vec3(.84,.92,1.0),wash*(.47+.19*arc)*smoothstep(.28,.92,ink.g));
                    ink.rgb=bounce(ink.rgb,vec3(.17,.35,1.0),wash*.58);
                }else{
                    ink.rgb+=(1.0-ink.rgb)*vec3(0.27,0.13,0.57)*incident*power;
                    ink.rgb=bounce(ink.rgb,vec3(.12,.28,.66),wash*.55);
                }
            }
            COLOR=ink;
        }
        """;

    const string OpticsCode="""
        shader_type canvas_item;
        render_mode unshaded,blend_premul_alpha;
        varying vec2 optic_uv;
        void vertex(){optic_uv=UV;}
        void fragment(){
            // Each 2-unit slot is a different point spread function. Pixel
            // derivatives soften fine spikes when the game scales its viewport.
            float slot=floor(optic_uv.x*0.5);
            vec2 p=vec2(optic_uv.x-slot*2.0,optic_uv.y)*2.0-1.0;
            vec2 a=abs(p);
            float r2=dot(p,p);
            float attenuation=0.0;
            vec3 tint=vec3(1.0);
            vec2 fw=max(fwidth(p),vec2(0.0001));
            if(slot<0.5){
                attenuation=exp2(-7.7*r2)*(1.0-smoothstep(0.7,1.0,r2));
            }else if(slot<1.5){
                float falloff=exp2(-5.5*r2);
                attenuation=0.90*exp2(-26.0*r2)+0.30*falloff;
            }else if(slot<2.5){
                // A finite aperture. Thin tails have a different tint from
                // the hot centre, no opaque polygon at the tips.
                vec2 blur=max(vec2(0.014),fw*0.52);
                vec2 axis=exp2(-a*a/(blur*blur));
                vec2 tails=pow(max(vec2(0.0),1.0-a),vec2(2.4));
                float beam=dot(axis.yx,tails);
                float veil=exp2(-8.0*sqrt(r2));
                float core=exp2(-150.0*r2);
                attenuation=0.88*beam+0.47*veil+0.84*core;
                tint+=vec3(0.28,0.34,0.38)*core;
            }else{
                float x=abs(p.x);
                float w=max(0.065,fw.y*0.50);
                float line=exp2(-p.y*p.y/(w*w));
                attenuation=(0.72*line+0.35*exp2(-6.5*p.y*p.y))*pow(max(0.0,1.0-x),2.2);
                tint=mix(vec3(0.99,0.75,1.0),vec3(0.57,0.82,1.0),smoothstep(-0.45,0.52,p.x));
            }
            float energy=1.0-exp(-1.55*attenuation*COLOR.a);
            float absorption=slot<0.5?0.68:0.87;
            COLOR=vec4(COLOR.rgb*tint*energy,energy*absorption);
        }
        """;
}
