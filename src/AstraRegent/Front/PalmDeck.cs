using Godot;
using MegaCrit.Sts2.Core.Nodes.CommonUi;
using MegaCrit.Sts2.Core.Nodes.Screens.MainMenu;
namespace AstraRegent;
internal static partial class MoonInterface
{
    static Control? TitleCursor(Control node){
        var viewport=node.GetViewport();
        return NControllerManager.Instance?.IsUsingDirectionalNavigation==true?
            viewport.GuiGetFocusOwner():viewport.GuiGetHoveredControl();
    }
    static int Illustration(Control source)=>source.Name.ToString() switch{
        "SingleplayerButton"=>0,"MultiplayerButton"=>1,"CompendiumButton"=>2,"TimelineButton"=>3,
        "SettingsButton"=>4,"QuitButton"=>5,"ContinueButton"=>6,"AbandonRunButton"=>7,_=>-1
    };
    static Rect2 ArtFrame(int id){
        var size=Texture("portents").GetSize()/new Vector2(4,2);
        return new Rect2(new Vector2(id%4,id/4)*size+Vector2.One*3,size-Vector2.One*6);
    }
    // A compact, transparent 3D viewport behind the native, unmodified input list.
    // Each token is a solid chamfered object with a separate print on each side.
    sealed class PalmDeck
    {
        const int Width=1880,Height=744;
        const float Eye=12.8f, Pixels=100f;
        const float CardW=1.76f,CardH=2.64f;
        static readonly Vector2 PanelOrigin=new(20,303);
        static readonly Vector2 Principal=PanelOrigin+new Vector2(Width,Height)/2;
        readonly Lease owner;
        readonly SceneTree clock;
        readonly Control surface;
        readonly NMainMenu menu;
        readonly Control list;
        readonly SubViewport lens;
        readonly TextureRect picture;
        readonly Control rays;
        readonly ArrayMesh geometry;
        readonly Shader foil;
        readonly List<Deal> slots=new();
        ulong prev,rendered;
        bool resting;
        float now;
        bool stopped,displayed;
        int counter,primer;
        Deal? target;
        sealed class Deal(Control button,MeshInstance3D card,ShaderMaterial material,int id){
            public readonly Control Button=button;
            public readonly MeshInstance3D Body=card;
            public readonly ShaderMaterial Ink=material;
            public readonly int Id=id;
            public Vector2 Cursor;
            public void Track(InputEvent ev){
                if(ev is InputEventMouseMotion motion){
                    Cursor=(motion.Position/Button.Size*2-Vector2.One).Clamp(-Vector2.One,Vector2.One);
                }
            }
            public void Pocket(float phase){
                var slot=Button.GetNodeOrNull<Control>("AstraCardSlot");
                if(!Live(slot))return;
                float next=Math.Min(.1f,phase);
                if(Mathf.IsEqualApprox(slot!.GetMeta("ui18_draw",0f).AsSingle(),next))return;
                slot.SetMeta("ui18_draw",next);slot.QueueRedraw();
            }
            public float Phase,Velocity,Sway,Pitch;
            public Color Hue=>Id switch {1=>new("8fffe3"),2=>new("debcff"),3=>new("ffd393"),5=>new("ffd3d5"),6=>new("b0ffe0"),7=>new("ff9171"),_=>new("ddedff")};
            public Vector2 Origin,Center;
            public float Roll,Yaw;
        }
        static ArrayMesh Card()
        {
            // Author one convex octagon in the XY plane. Bevel both gilded faces on
            // both sides and close the thickness with a dark stripe down the edge.
            using var maker=new SurfaceTool();
            maker.Begin(Mesh.PrimitiveType.Triangles);
            float w=CardW*.5f,h=CardH*.5f,m=.13f,depth=.027f;
            Vector2[] ring={new(-w+m,h),new(w-m,h),new(w,h-m),new(w,-h+m),new(w-m,-h),new(-w+m,-h),new(-w,-h+m),new(-w,h-m)};
            void Point(Vector2 xy,float z,float side,Vector3 normal,float shine=1){
                maker.SetNormal(normal);
                maker.SetUV(new Vector2(.5f+xy.X/CardW,.5f-xy.Y/CardH));
                maker.SetUV2(new Vector2(side,shine));maker.AddVertex(new Vector3(xy.X,xy.Y,z));
            }
            void Band(Vector2 a,Vector2 b,Vector3 normal,float z0,float z1,float k0,float k1,float shine){
                Point(a*k0,z0,2,normal,shine);Point(b*k0,z0,2,normal,shine);Point(b*k1,z1,2,normal,shine);
                Point(a*k0,z0,2,normal,shine);Point(b*k1,z1,2,normal,shine);Point(a*k1,z1,2,normal,shine);
            }
            for(int j=0;j<8;j++){
                var a=ring[j];var b=ring[(j+1)%8];var d=(b-a).Normalized();
                var wall=new Vector3(-d.Y,d.X,0);
                foreach(var sign in new[]{1,-1}){
                    var z=sign*depth;float side=sign>0?0:1;
                    var normal=new Vector3(0,0,sign);
                    Point(Vector2.Zero,z,side,normal);Point(a,z,side,normal);Point(b,z,side,normal);
                    Band(a,b,(wall+normal).Normalized(),z,z*.61f,1,1.008f,.92f);
                    Band(a,b,wall,z*.61f,z*.18f,1.008f,1.008f,.65f);
                }
                Band(a,b,wall,-depth*.18f,depth*.18f,1.008f,1.008f,.08f);
            }
            return maker.Commit();
        }

        public PalmDeck(Lease lease,Control bg,Control buttons)
        {
            owner=lease;menu=(NMainMenu)lease.Host;clock=tree!;surface=bg;list=buttons;
            lens=new SubViewport{Name="AstraPalmStudio",Size=new(Width,Height),OwnWorld3D=true,
                TransparentBg=true,GuiDisableInput=true,RenderTargetUpdateMode=SubViewport.UpdateMode.Disabled,
                Msaa3D=Viewport.Msaa.Msaa2X};
            surface.AddChild(lens);
            var camera=new Camera3D{Name="Lens",Position=new(0,0,Eye),Near=.08f,Far=55f,
                Fov=Mathf.RadToDeg(2*Mathf.Atan(Height/(2*Eye*Pixels)))};
            lens.AddChild(camera);camera.Current=true;
            rays=owner.Layer(surface,DrawArrival,false,false)!;
            rays.Name="AstraPalmLight";rays.Hide();
            picture=new TextureRect{Name="AstraPalmDeck",Position=PanelOrigin,Size=new(Width,Height),Texture=lens.GetTexture(),
                MouseFilter=Control.MouseFilterEnum.Ignore,ExpandMode=TextureRect.ExpandModeEnum.IgnoreSize,
                StretchMode=TextureRect.StretchModeEnum.Scale,TextureFilter=CanvasItem.TextureFilterEnum.Linear};
            surface.AddChild(picture);picture.Hide();
            picture.SetMeta("ui18_card",-1);picture.SetMeta("ui18_cards",0);picture.SetMeta("ui18_phase",0f);
            geometry=Card();
            foil=new Shader{Code=FoilShader};
            Register();
            // Render one hidden primer frame during the native menu fade instead
            // of compiling the spatial material on the first hover.
            if(slots.Count>0){
                slots[0].Body.Show();
                lens.RenderTargetUpdateMode=SubViewport.UpdateMode.Once;
                primer=2;
            }
            list.ChildOrderChanged+=Register;
            clock.ProcessFrame+=Frame;
        }
        void Register(){
            if(stopped||!Live(list))return;
            for(int i=slots.Count-1;i>=0;i--){
                var slot=slots[i];
                if(Live(slot.Button)&&slot.Button.GetParent()==list)continue;
                if(GodotObject.IsInstanceValid(slot.Button))slot.Button.GuiInput-=slot.Track;
                if(Live(slot.Body))slot.Body.QueueFree();
                slots.RemoveAt(i);
            }
            foreach(var n in list.GetChildren().OfType<NMainMenuTextButton>()){
                int id=Illustration(n);
                if(id<0||slots.Any(p=>p.Button==n))continue;
                var material=new ShaderMaterial{Shader=foil};
                material.SetShaderParameter("painting",Texture("portents"));
                material.SetShaderParameter("gilt",Texture("tarot-rim"));
                material.SetShaderParameter("reverse_print",Texture("tarot-back"));
                material.SetShaderParameter("tile",new Vector2(id%4,id/4));
                var item=new MeshInstance3D{Name="Plate"+id,Mesh=geometry,Visible=false,MaterialOverride=material,
                    CastShadow=GeometryInstance3D.ShadowCastingSetting.Off};
                lens.AddChild(item);var entry=new Deal(n,item,material,id);slots.Add(entry);n.GuiInput+=entry.Track;
            }
        }
        public void Detach(){
            if(stopped)return;
            stopped=true;
            clock.ProcessFrame-=Frame;
            if(GodotObject.IsInstanceValid(list))list.ChildOrderChanged-=Register;
            if(Live(picture)){picture.Hide();picture.Texture=null;picture.QueueFree();}
            if(Live(lens)){lens.RenderTargetUpdateMode=SubViewport.UpdateMode.Disabled;lens.QueueFree();}
            if(Live(rays))rays.Hide();
            foreach(var a in slots)if(GodotObject.IsInstanceValid(a.Button))a.Button.GuiInput-=a.Track;
            slots.Clear();
        }
        void Shut(){
            if(!displayed&&target==null)return;
            target=null;displayed=resting=false;
            foreach(var item in slots){item.Phase=0;item.Velocity=0;item.Body.Hide();if(Live(item.Button))item.Pocket(0);}
            picture.SetMeta("ui18_cards",0);picture.SetMeta("ui18_phase",0f);picture.SetMeta("ui18_card",-1);
            lens.RenderTargetUpdateMode=SubViewport.UpdateMode.Disabled;picture.Hide();rays.Hide();
        }
        static float Ease(float v){v=Mathf.Clamp(v,0,1);return v*v*(3f-2*v);}
        static float Damped(float a,float b,float dt,float k)=>Mathf.Lerp(a,b,1-MathF.Exp(-dt*k));
        void Frame(){
            if(stopped||!owner.Active)return;
            if(!Live(lens)||!Live(surface)||!Live(list)||!Live(picture)){Detach();return;}
            try{Step();}catch(Exception e){GD.Print("UI56 ERROR deal "+e.Message);Detach();}
        }
        void Step(){
            var ticks=Time.GetTicksUsec();
            float dt=prev==0?.01667f:Mathf.Clamp((ticks-prev)*.000001f,0,.07f);
            prev=ticks;now+=dt;
            if(primer>0&&--primer==0){
                foreach(var slot in slots)if(slot.Phase<=0)slot.Body.Hide();
                if(!displayed)lens.RenderTargetUpdateMode=SubViewport.UpdateMode.Disabled;
            }
            if(!surface.IsVisibleInTree()||!list.IsVisibleInTree()||list.ClipContents&&list is not VBoxContainer||menu.SubmenuStack?.SubmenusOpen==true){
                Shut();return;
            }
            bool pad=NControllerManager.Instance?.IsUsingDirectionalNavigation==true;
            var over=TitleCursor(menu);
            Deal? hot=null;
            if(over!=null)foreach(var a in slots){
                if(a.Button is not NMainMenuTextButton b||!Live(b)||!b.IsVisibleInTree()||!b.IsEnabled)continue;
                if(b==over||b.IsAncestorOf(over)){hot=a;break;}
            }
            if(hot!=null&&primer>0){primer=0;foreach(var slot in slots)slot.Body.Hide();}
            if(hot!=target){
                if(target!=null&&Live(target.Button))target.Button.GetNodeOrNull<Control>("AstraCardSlot")?.QueueRedraw();
                if(hot!=null)hot.Button.GetNodeOrNull<Control>("AstraCardSlot")?.QueueRedraw();
                target=hot;counter++;resting=false;
                picture.SetMeta("ui18_card",hot?.Id??-1);picture.SetMeta("ui18_changes",counter);
            }
            if(hot==null&&!displayed)return;
            // The camera runs at full speed while drawing and turning. Once
            // settled, sample just the idle drift. Never throttle initial input.
            if(resting&&hot!=null&&ticks-rendered<(Soft?62000UL:31200UL))return;
            if(resting&&rendered!=0)dt=Mathf.Clamp((ticks-rendered)*.000001f,0,.07f);
            rendered=ticks;
            var toLocal=surface.GetGlobalTransformWithCanvas().AffineInverse();
            Vector2 s=surface.Size;
            int moving=0;
            foreach(var a in slots){
                bool draw=a==hot;
                if(!draw&&a.Phase<=0)continue;
                if(!Live(a.Button)||!a.Button.IsVisibleInTree()){
                    a.Phase=a.Velocity=0;a.Body.Hide();if(Live(a.Button))a.Pocket(0);continue;
                }
                float reach=Soft?3.95f:2.16f;
                a.Velocity=Mathf.MoveToward(a.Velocity,draw?reach:-(Soft?5:3.35f),dt*(draw?20:31));
                a.Phase=Mathf.Clamp(a.Phase+a.Velocity*dt,0,1);
                a.Pocket(a.Phase);
                if(a.Phase<=0){a.Body.Hide();a.Velocity=0;continue;}
                if(a.Phase>=1)a.Velocity=0;
                moving++;
                var rect=a.Button.Size;
                var start=toLocal*(a.Button.GetGlobalTransformWithCanvas()*new Vector2(rect.X*.5f,2));
                a.Origin=start;
                float u=a.Phase;
                float flight=Ease(u);
                float crest=Mathf.Sin(Mathf.Pi*flight);
                float lift=Ease((u-.025f)/.73f);
                float landing=Ease((u-.70f)/.30f);
                float reveal=Soft?Ease((u-.05f)*1.05f):Ease((u-.265f)/.525f);
                Vector2 axis=pad?Vector2.Zero:a.Cursor;
                a.Sway=Damped(a.Sway,draw?axis.X:0,dt,11);
                a.Pitch=Damped(a.Pitch,draw?axis.Y:0,dt,11);
                float t=now*1.75f+a.Id*.7f;
                Vector2 center=new Vector2(start.X,s.Y-419);
                float overshoot=Soft?0:Mathf.Sin((u-.54f)*Mathf.Pi*1.88f)*Mathf.Sin(u*Mathf.Pi);
                center.X=Mathf.Clamp(center.X,PanelOrigin.X+203,PanelOrigin.X+Width-203);
                center.Y=Mathf.Clamp(center.Y,PanelOrigin.Y+172,PanelOrigin.Y+Height-202);
                var idle=new Vector2(a.Sway*6+MathF.Sin(t*.63f)*4,a.Pitch*4+MathF.Sin(t)*6);
                var p=start.BezierInterpolate(start+new Vector2(71,-61),center+new Vector2(-32,-43),center,flight);
                p+=idle*landing;
                p.Y-=overshoot*31;
                p.X-=draw?0:29*crest;
                a.Center=p;
                float k=.1f+lift*1.205f+overshoot*.13f;
                float z=.35f+.84f*crest+(draw?.02f:-.13f)-(!draw?.74f*Ease((1-u)*6):0);
                float yaw=Soft?Mathf.Lerp(-.42f,-.08f,reveal):Mathf.Lerp(-2.99f,-.16f,reveal)+overshoot*.37f;
                yaw+=landing*(a.Sway*.15f+.055f*MathF.Sin(t*.79f));
                float pitch=.14f+crest*.14f+landing*(a.Pitch*.15f+.05f*MathF.Cos(t*.57f));
                float roll=Mathf.Lerp(-.085f,-.125f,reveal)+crest*(draw?-.27f:.10f)+landing*.03f*MathF.Sin(t*.8f);
                float perspective=(Eye-z)/Eye;
                var basis=Basis.FromEuler(new Vector3(pitch,yaw,roll));
                var origin=new Vector3((p.X-Principal.X)/Pixels*perspective,-(p.Y-Principal.Y)/Pixels*perspective,z);
                a.Body.Transform=new Transform3D(basis.Scaled(Vector3.One*k),origin);
                a.Roll=roll;a.Yaw=yaw;
                a.Ink.SetShaderParameter("foil_position",reveal*1.92f-.37f+.16f*a.Sway-.18f*landing);
                a.Ink.SetShaderParameter("gleam",.53f+.47f*MathF.Sin(t*1.3f));
                a.Body.Show();
            }
            if(moving==0){Shut();return;}
            resting=moving==1&&hot!=null&&hot.Phase>=1;
            lens.RenderTargetUpdateMode=resting?SubViewport.UpdateMode.Once:SubViewport.UpdateMode.Always;
            if(!displayed){picture.Show();rays.Show();displayed=true;}
            picture.SetMeta("ui18_cards",moving);
            picture.SetMeta("ui18_phase",hot?.Phase??0f);
            if(hot!=null){
                picture.SetMeta("ui18_center",hot.Center);picture.SetMeta("ui18_yaw",hot.Yaw);
            }
            rays.QueueRedraw();
        }
        void DrawArrival(Control c,Vector2 s){
            if(!displayed||stopped)return;
            foreach(var a in slots){
                if(a.Phase<=0)continue;
                var p=a.Center;float u=Ease(a.Phase);
                var hue=a.Hue;
                Light(c,p+new Vector2(1,14),159*u,Col("05091c"),.92f*u);
                Light(c,p,184*u,hue,u*.19f);
                if(Soft)continue;
                float k=Ease((u-.56f)/.4f);
                if(k>.03f){
                    var at=p+new Vector2(0,161);
                    Fire(c,at,21,Gold,.68f*k);
                    Light(c,at,61,hue,.23f*k);
                }
                float v=Mathf.Sin(u*Mathf.Pi);
                if(v>.03f){
                    for(int j=0;j<12;j++){
                        var q=p.Lerp(a.Origin,(1-j/12f)*.42f*v);
                        q.Y+=Mathf.Sin(j*1.17f+u*3)*18;
                        Fire(c,q,7+7*Wave(2*j),j%2==0?Gold:hue,.7f*v);
                    }
                }
            }
        }
        const string FoilShader="""
            shader_type spatial;
            render_mode unshaded, cull_disabled, fog_disabled;
            uniform sampler2D painting : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
            uniform sampler2D reverse_print : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
            uniform sampler2D gilt : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
            uniform vec2 tile;
            uniform float foil_position;
            uniform float gleam;
            void fragment(){
                vec3 metal=vec3(1.0,.70,.32);
                float side=UV2.x;
                float edge=pow(1.0-clamp(abs(dot(normalize(NORMAL),normalize(VIEW))),0.0,1.0),2.0);
                float dx=(UV.x+.355*UV.y)-foil_position;
                float flash=exp(-dx*dx*86.)+.14*exp(-dx*dx*9.);
                vec3 col;
                if(side>1.5){
                    col=metal*(.21+.8*UV2.y)+vec3(.13,.10,.04)*edge;
                }else if(side>.5){
                    col=texture(reverse_print,UV).rgb;
                    col+=flash*vec3(.24,.17,.1)+edge*col*.7;
                }else{
                    vec2 scene=(tile+mix(vec2(.012),vec2(.988),UV))/vec2(4.,2.);
                    vec4 frame=texture(gilt,UV);
                    col=mix(texture(painting,scene).rgb,frame.rgb,frame.a);
                    float inlay=frame.a*clamp(frame.r+frame.g*.45,0.,1.);
                    float cut=clamp(abs(NORMAL.x)*1.2,0.,1.);
                    col+=flash*(vec3(.11,.10,.075)+inlay*vec3(.60,.41,.17));
                    col+=inlay*metal*(.1*gleam+.28*edge)+cut*col*.055;
                    col+=vec3(.12,.16,.19)*edge*.37;
                }
                ALBEDO=col;
            }
            """;
    }
    static void DealFromMenu(Lease owner,Control surface,Control list){
        var studio=new PalmDeck(owner,surface,list);
        owner.Retain(studio.Detach);
    }
}
