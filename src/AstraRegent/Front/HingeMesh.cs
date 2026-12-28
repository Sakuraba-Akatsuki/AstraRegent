namespace AstraRegent;

internal static partial class MoonInterface
{
    // Local-pixel distance fields. Positive Y is down. The open silver bail,
    // moving grip and forged symbol have independent bevels, travel and shadows.
    const string HingeShader="""
        shader_type canvas_item;
        render_mode unshaded;

        uniform vec4 socket_pose;
        uniform vec4 state_mix;
        uniform vec2 gaze;
        // Scale, half width, emblem centre and mounting style for inset buttons.
        // A zero scale selects the stock edge-mounted shape unchanged.
        uniform vec4 mount_fit=vec4(0.0);

        varying vec2 face_pixel;
        varying vec4 parent_tint;
        void vertex(){
            face_pixel=VERTEX;
            parent_tint=COLOR;
        }
        float hinge_sat(float x){
            return clamp(x,0.0,1.0);
        }
        float cut(float d,float width){
            return 1.0-smoothstep(-width,width,d);
        }
        vec4 coat(vec4 under,vec3 paint,float a){
            return vec4(mix(under.rgb,paint,a),a+(1.0-a)*under.a);
        }
        float ridge(float a,float b,float r){
            float k=max(r-abs(a-b),0.0);
            return max(a,b)+.25*k*k/r;
        }
        float inlet(vec2 q,float half_w,float h){
            if(mount_fit.w>1.5)return length(q)-h;
            vec2 d=abs(q)-vec2(half_w,h);
            float ends=(d.x+.95*d.y+(q.x>0.?32.:19.))*.72;
            return ridge(max(d.x,d.y),ends,7.6);
        }
        float case_d(vec2 q){
            if(mount_fit.x>0.)return inlet(q,mount_fit.y,45.);
            float y=abs(q.y);
            float rear=ridge(y-45.0,(y-.153*q.x-46.0)*.988,6.0);
            float nose=ridge((y+.283*q.x-47.3)*.962,.746*q.x+.666*y-44.1,5.0);
            return ridge(rear,nose,5.0);
        }
        float bail_d(vec2 q){
            if(mount_fit.x>0.){
                float slot=inlet(q,mount_fit.y+8.7,53.4);
                return max(slot,-slot-4.8);
            }
            float y=abs(q.y);
            float back=ridge(y-53.2,(y-.133*q.x-54.4)*.99,8.0);
            float wing=ridge((y+.335*q.x-56.0)*.948,.7071*(q.x+y-79.0),7.0);
            float outer=ridge(back,wing,7.0);
            float wide=4.4+3.8*smoothstep(42.0,79.0,q.x)+3.2*(1.0-smoothstep(-69.0,-28.0,q.x));
            return max(outer,-outer-wide);
        }
        float stroke_d(vec2 q,vec2 a,vec2 b,float wa,float wb){
            vec2 seg=b-a;
            float k=hinge_sat(dot(q-a,seg)/dot(seg,seg));
            return length(q-a-seg*k)-mix(wa,wb,k);
        }
        float sign_d(vec2 q,float form){
            if(form<.5){
                // A returning quill with a swept and tapered tail.
                vec2 v=q+vec2(0.0,7.0);
                float head=max(.77*abs(v.y)-.638*(v.x+36.5),v.x+13.8-.32*abs(v.y));
                float u=hinge_sat((v.x+15.0)/44.0);
                float u2=u*u;
                float center=25.2*u2*u-1.9*u;
                float slope=1.718*u2-.043;
                float stem=abs(v.y-center)*inversesqrt(1.0+slope*slope)-(6.8-5.9*u2);
                stem=max(stem,max(v.x-29.0,-17.5-v.x));
                return min(head,stem);
            }else if(form<1.5){
                float near_arm=stroke_d(q,vec2(-28.5,-.5),vec2(-8.5,19.0),4.4,6.9);
                float long_arm=stroke_d(q,vec2(-8.5,19.0),vec2(30.5,-23.5),6.9,3.2);
                return min(near_arm,long_arm);
            }
            vec2 a=vec2(21.0,21.0);
            return min(stroke_d(q,-a,a,5.5,5.5),stroke_d(q,-a*vec2(-1.0,1.0),a*vec2(-1.0,1.0),5.5,5.5));
        }
        float sparkle(float x,float k){
            return 1.0/(1.0+k*x*x);
        }
        vec3 alloy(vec2 p,float d,float bevel,float gold,vec3 key,float move,float polish){
            // Screen-space derivatives account for the native hover tween,
            // the mirrored confirm handle and the current viewport scale.
            vec2 grad=vec2(dFdx(d),dFdy(d));
            grad*=inversesqrt(dot(grad,grad)+.0001);
            float slope=1.0-smoothstep(-bevel,.32,d);
            vec3 n=normalize(vec3(grad*slope,.31+.69*(1.0-slope)));
            float diffuse=max(0.0,dot(n,key));
            vec3 ray=reflect(vec3(0.0,0.0,-1.0),n);
            float band=ray.y+.31*ray.x+.011*p.y+.0038*p.x+move;
            float reflection=.21+.37*diffuse+.18*smoothstep(-.35,.45,-band)
                +.42*sparkle(band+.26,196.0)+.25*sparkle(band-.54,107.0);
            float edge=pow(max(0.0,dot(n,normalize(key+vec3(0.,0.,1.)))),18.);
            float brush=sin(3.37*p.y+.15*p.x+sin(p.y*1.51))*.023*polish;
            vec3 cold=mix(vec3(.20,.26,.43),vec3(.92,.955,1.0),hinge_sat(reflection+brush));
            vec3 warm=mix(vec3(.36,.19,.072),vec3(1.0,.89,.65),hinge_sat(reflection+brush));
            return mix(cold,warm,gold)+vec3(.27,.28,.31)*edge+vec3(.16)*sparkle(band+.19,740.0);
        }
        void fragment(){
            bool inset=mount_fit.x>0.;
            vec2 xy=(face_pixel-socket_pose.xy)/(inset?mount_fit.x:1.);
            float side=socket_pose.z;
            float form=socket_pose.w;
            float hot=state_mix.x;
            float pressed=state_mix.y;
            float alive=state_mix.z;
            float full=1.0-state_mix.w;
            float aa=clamp(.62*fwidth(xy.x),.56,inset?2.75:1.36);
            vec2 q=xy*vec2(side,1.0);
            float lift=hot*(1.0-.31*state_mix.w);
            float slide=(8.0*lift-5.6*pressed)*(inset?(mount_fit.w>1.5?0.:.37):1.);
            vec2 front=q-vec2(slide,4.5*pressed-1.8*lift);
            vec2 rail=q-vec2(2.0*lift,1.35*pressed);
            float gleam=.08+gaze.x*.24+gaze.y*.21-.31*hot+.12*pressed;
            vec3 key=normalize(vec3(-.43+.77*gaze.x,-.78+.53*gaze.y,.76));
            vec3 night=vec3(.012,.023,.070);
            float drop=6.4+1.5*lift-4.7*pressed;
            vec4 plate=vec4(0.);
            float frame=bail_d(rail);
            float body=case_d(front);
            float wall=case_d(front-vec2(-2.0,drop));
            float shade=min(case_d(front-vec2(-3.0,drop+3.0)),bail_d(rail-vec2(0.,4.0)));
            plate=coat(plate,vec3(.004,.007,.025),.55*cut(shade-2.0,6.0));
            // Polished open yoke and cut-through slot.
            float underside=bail_d(rail-vec2(0.,2.6));
            plate=coat(plate,vec3(.092,.109,.192),cut(underside,aa));
            vec3 frame_light=alloy(rail,frame,2.65,.13,key,gleam,full);
            float rail_line=1.0-smoothstep(.14,1.27,abs(frame+1.05));
            frame_light=mix(frame_light,vec3(.94,.801,.545),rail_line*.67);
            plate=coat(plate,frame_light,cut(frame,aa));
            // Recessed lower wall and raised silver bezel.
            vec3 under=mix(vec3(.057,.077,.139),vec3(.275,.305,.416),
                .16+.56*sparkle(.05*(front.x-23.0),1.0));
            under+=vec3(.215,.17,.086)*cut(abs(wall+1.1)-.38,aa);
            plate=coat(plate,under,cut(wall,aa));
            vec3 shell=alloy(front,body,4.1,.08,key,gleam,full);
            plate=coat(plate,shell,cut(body,aa));
            plate=coat(plate,night,cut(body+4.4,aa));
            vec3 lip=alloy(front,body+5.6,1.52,1.,key,gleam,full);
            plate=coat(plate,lip,cut(body+5.65,aa));
            // Convex blue enamel under a moving, clipped studio reflection.
            float line=front.y+.31*front.x+.0027*front.x*front.x;
            float span=.24+.76*smoothstep(-35.0,34.0,-front.y);
            vec3 enamel=mix(vec3(.028,.045,.121),vec3(.135,.225,.394),span);
            enamel+=mix(vec3(.066,.089,.165),vec3(.12,.17,.265),lift)
                *sparkle((line+19.+22.*gleam)*.115,1.);
            enamel+=vec3(.16,.203,.285)*sparkle(line+26.+20.*gleam,.22)*(.28+.72*lift);
            enamel+=vec3(.15,.233,.32)*exp(-.0014*dot(front-vec2(17.,19.),front-vec2(17.,19.)))*(.32+.46*lift);
            enamel*=1.0-.67*smoothstep(-13.6,-7.8,body);
            enamel+=vec3(.17,.24,.32)*sparkle(body+8.6,2.)*smoothstep(-3.,33.,front.y);
            if(form>1.5)enamel=mix(enamel,enamel.brg,.21);
            plate=coat(plate,enamel,cut(body+7.35,aa));

            // Three cut grooves in the outer mounting bracket.
            float notch=abs(fract((front.x+.18*abs(front.y)+50.)/7.)-.5)*7.;
            float field=inset?0.:cut(abs(front.x+.18*abs(front.y)+60.)-10.5,aa)*cut(abs(front.y)-18.,aa);
            plate=coat(plate,night,field*cut(notch-1.45,aa));
            plate=coat(plate,vec3(.64,.674,.796),.59*field*cut(abs(notch-1.25)-.33,aa));

            // A separate bevel and a short contact shadow on the metal sign.
            vec2 symbol=front*vec2(side,1.0)-vec2(mount_fit.z,.5+pressed*1.45);
            float sign_face=sign_d(symbol,form);
            float sign_wall=sign_d(symbol-vec2(0.,3.15-pressed*1.55),form);
            float obscured=sign_d(symbol-vec2(0.,4.8-pressed*2.1),form);
            plate=coat(plate,vec3(.01,.018,.051),.81*cut(obscured-1.,2.55));
            plate=coat(plate,vec3(.315,.217,.123),cut(sign_wall-.65,aa));
            float mix_gold=form<.5?.17:form<1.5?.87:.42;
            vec3 bright=alloy(symbol,sign_face,3.1,mix_gold,key,gleam-.11,full);
            bright=mix(bright,vec3(1.0,.99,.93),.15+.11*lift);
            bright+=vec3(.19,.16,.115)*sparkle(sign_face+1.12,2.1);
            plate=coat(plate,bright,cut(sign_face,aa));

            vec3 rgb=plate.rgb/max(plate.a,.0001);
            float value=dot(rgb,vec3(.22,.71,.07));
            rgb=mix(vec3(value)*.56,rgb,alive);
            rgb*=1.+.045*lift-.052*pressed;
            COLOR=vec4(rgb,plate.a)*parent_tint;
        }
        """;
}
