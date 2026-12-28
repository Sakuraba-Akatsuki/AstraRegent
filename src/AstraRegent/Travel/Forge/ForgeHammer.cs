using Godot;

namespace AstraRegent;

// A true 3-D inlay rendered on its own transparent film. Use the same world
// distances as the forge's logical pixels, independent of output resolution.
internal sealed class ForgeHammer {
    const float S=.175f;
    const int Span=648;
    readonly SubViewport stage;
    readonly TextureRect film;
    readonly ShaderMaterial brass;
    readonly Node3D arm;
    static float Ease(float a,float b,float x)=>Mathf.SmoothStep(a,b,x);
    static Vector3 Scene(float x,float y,float z)=>new(x-960,570-y,z);
    static Color Shade(float p)=>new(p,p,p,1);
    static void V(SurfaceTool t,Vector3 p,Vector2 uv,Vector3 n,float value){
        t.SetUV(uv);
        t.SetNormal(n.Normalized());
        t.SetColor(Shade(value));
        t.AddVertex(p);
    }
    readonly record struct Corner(Vector3 P,Vector2 Uv,Vector3 Normal,float Light=1);
    static void Quad(SurfaceTool sh,Corner a,Corner b,Corner c,Corner d){
        void Emit(Corner v)=>V(sh,v.P,v.Uv,v.Normal,v.Light);
        Emit(a);Emit(b);Emit(d);Emit(d);Emit(b);Emit(c);
    }
    static ArrayMesh Mallet(){
        using var mesh=new SurfaceTool();
        mesh.Begin(Mesh.PrimitiveType.Triangles);
        // Profile of the forged block. The strike face ends at y = 795 in
        // the original plate. The rectangular cross section has eight bevels.
        (float y,float half,float depth)[] levels=[
            (17,81,56),(23,125,98),(38,146,129),(86,174,144),(106,187,155),
            (126,182,151),(203,158,136),(256,153,132),(280,167,145),(329,165,144),
            (395,167,146),(468,165,144),(516,167,145),(538,154,133),(590,157,136),
            (633,169,145),(690,200,167),(739,190,154),(773,177,141),(789,159,127),(795,149,118)
        ];
        Corner Point(int j,int b){
            var(y,h,z)=levels[j];
            float r=h*.16f;
            (float x,float d,float u,float nx,float nz)= (b%8) switch {
                0=>(-h+r,z,-h+r,-.12f,1f), 1=>(h-r,z,h-r,.12f,1f),
                2=>(h,z-r,h-5,.79f,.56f), 3=>(h,-z+r,h-47,1f,-.18f),
                4=>(h-r,-z,h-r,.13f,-1f), 5=>(-h+r,-z,-h+r,-.12f,-1f),
                6=>(-h,-z+r,-h+46,-1f,-.27f), _=>(-h,z-r,-h+5,-.8f,.59f)
            };
            float slope=(levels[Math.Min(levels.Length-1,j+1)].depth-levels[Math.Max(0,j-1)].depth)/
                (levels[Math.Min(levels.Length-1,j+1)].y-levels[Math.Max(0,j-1)].y);
            return new(new Vector3(x,395-y,d)*S,new((353+u)/1922f,y/818f),new(nx,slope*.81f,nz),(b is 2 or 3 or 6 or 7) ? .83f : 1);
        }
        for(int j=0;j<levels.Length-1;j++)for(int i=0;i<8;i++)
            Quad(mesh,Point(j,i),Point(j,(i+1)%8),Point(j+1,(i+1)%8),Point(j+1,i));
        foreach(int j in new[]{0,levels.Length-1}){
            var norm=j==0?Vector3.Up:Vector3.Down;
            var(y,h,d)=levels[j];
            Corner Cap(int i){var v=Point(j,i);return v with{Normal=norm,Uv=new((353+v.P.X/S*.62f)/1922f,(j==0?46:765)/818f)};}
            for(int i=1;i<7;i++)Quad(mesh,Cap(0),Cap(i),Cap(i+1),Cap(i+1));
        }
        // The grip is turned from thirty-sided rings with a flared ferrule.
        (float x,float r)[] shaft=[(475,80),(521,88),(551,92),(592,90),(612,95),(623,88),(654,81),
            (775,83),(962,82),(1108,85),(1356,84),(1484,83),(1606,82),(1625,91),(1643,95),
            (1682,98),(1705,100),(1724,91),(1746,66),(1756,39),(1759,3)];
        Corner Rim(int j,int i){
            var (x,r)=shaft[j];
            float theta=Mathf.Tau*i/32f,up=Mathf.Sin(theta),front=Mathf.Cos(theta);
            float slope=(shaft[Math.Max(0,j-1)].r-shaft[Math.Min(shaft.Length-1,j+1)].r)/
                (shaft[Math.Min(shaft.Length-1,j+1)].x-shaft[Math.Max(0,j-1)].x);
            return new(new Vector3(x-353,r*up,r*front)*S,new(x/1922f,(396-up*r*.98f)/818f),new(slope,up,front));
        }
        for(int j=0;j<shaft.Length-1;j++)for(int i=0;i<32;i++)
            Quad(mesh,Rim(j,i),Rim(j+1,i),Rim(j+1,i+1),Rim(j,i+1));
        return mesh.Commit();
    }

    internal ForgeHammer(Control root,Texture2D texture,Shader code){
        stage=new SubViewport{Name="MetalCamera",Size=new(960,960),OwnWorld3D=true,TransparentBg=true,HandleInputLocally=false,
            GuiDisableInput=true,Msaa3D=Viewport.Msaa.Msaa2X,RenderTargetUpdateMode=SubViewport.UpdateMode.Always};
        root.AddChild(stage);
        var camera=new Camera3D{Projection=Camera3D.ProjectionType.Orthogonal,Size=Span,Position=new Vector3(0,0,820),Near=1,Far=2100};
        stage.AddChild(camera);camera.Current=true;
        brass=new ShaderMaterial{Shader=code};
        brass.SetShaderParameter("enamel",texture);
        arm=new Node3D{Name="Lever"};
        stage.AddChild(arm);
        var head=new MeshInstance3D{Mesh=Mallet(),MaterialOverride=brass,Position=new(-201,0,0)};
        arm.AddChild(head);
        film=new TextureRect{Name="Metals",MouseFilter=Control.MouseFilterEnum.Ignore,ExpandMode=TextureRect.ExpandModeEnum.IgnoreSize,
            Texture=stage.GetTexture(),Position=new(636,246),Size=new(Span,Span),TextureFilter=CanvasItem.TextureFilterEnum.Linear};
        root.AddChild(film);
        Show(0);
    }
    void Show(float alpha){
        bool active=alpha>.001f;
        if(active!=film.Visible){
            film.Visible=active;
            stage.RenderTargetUpdateMode=active?SubViewport.UpdateMode.Always:SubViewport.UpdateMode.Disabled;
        }
        film.SelfModulate=new(1,1,1,alpha);
    }
    internal void Hide()=>Show(0);
    internal Vector2 Head{get;private set;}
    internal float Fade{get;private set;}
    internal void Move(float t,float phase,float heat,float impact){
        brass.SetShaderParameter("time",t);
        brass.SetShaderParameter("hit",impact);
        brass.SetShaderParameter("lamp",.44f+heat*.7f+impact*1.7f);
        brass.SetShaderParameter("amethyst",.37f);
        brass.SetShaderParameter("crystal",phase*.98f-.21f);
        // Winding, accelerated drop, inelastic contact, damped rebound.
        // Once the rebound settles, the smith lifts the tool clear.
        const float strike=ForgeFlow.ContactTime;
        float u=phase-strike;
        float climb=Ease(.035f,.504f,phase),drop=Mathf.Clamp((phase-.506f)/(strike-.506f),0,1);
        float z=(.33f+.784f*climb)*(1-MathF.Pow(drop,2.43f));
        if(u>=0){
            float bounce=Mathf.Clamp((u-.036f)/.222f,0,1);
            z=.143f*4*bounce*(1-bounce)+.69f*Ease(.271f,.794f,u);
            z+=.027f*MathF.Sin(Mathf.Clamp(u-.253f,0,.112f)/.112f*Mathf.Pi);
        }
        float height=Ease(.28f,.84f,Math.Abs(u));
        float turn=-.32f*height+.025f*MathF.Sin(6*phase);
        float roll=.235f*height-.016f;
        var basis=new Basis(Vector3.Back,-z)*new Basis(Vector3.Up,turn)*new Basis(Vector3.Right,roll);
        var fulcrum=Scene(1210,610-height*24,0);
        arm.Transform=new Transform3D(basis,fulcrum);
        var face=arm.Transform*new Vector3(-201,-70,0);
        Head=new(960+face.X,570-face.Y);
        Fade=Ease(.025f,.279f,phase)*(1-Ease(1.198f,1.615f,phase));
        Show(Fade);
    }
}
