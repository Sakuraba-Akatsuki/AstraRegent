using Godot;
using static System.MathF;

namespace AstraRegent;
internal sealed partial class MeridianSlot
{
    void Paint(Control c){
        var time=motion.t;
        bool calm=AstraSettings.Current.FxTier==0;
        float w=width, cx=Art(new(512,0)).X;
        void World()=>c.DrawSetTransform(Vector2.Zero,0,Vector2.One*unit);
        World();
        var foot=Art(new(501,1494));
        Vector2 span=new Vector2(1920,1080)*Max(1.208f,Max(w/1920,cx/(.69f*1920)));
        Vector2 corner=new(Math.Clamp(cx-span.X*.69f,w-span.X,0),Min(0,foot.Y-span.Y*.774f));
        c.DrawTextureRect(sky!,new(corner,span),false,new(.65f,.61f,.78f));
        c.DrawPolygon([new(0,0),new(w*.69f,0),new(w*.69f,1080),new(0,1080)],
            [new("050c22e4"),new("11112a09"),new("15102c1b"),new("050a22e8")]);
        // The dial and bezel are the same brass parts as the left-hand scope.
        var center=new Vector2(cx,Art(new(0,648)).Y);
        float rim=unit*scale/.653f;
        c.DrawSetTransform(center*unit,0,Vector2.One*rim);
        for(int k=0;k<9;k++)c.DrawCircle(Vector2.Zero,303+k*17,new(.10f,.07f,.24f,.059f));
        c.DrawTextureRect(bezel!,new(-615,-615,1230,1230),false,new(1,.93f,.92f,.77f));
        c.DrawSetTransform(center*unit,calm?0:time*.019f,Vector2.One*rim);
        c.DrawTextureRect(dial!,new(-454,-454,908,908),false,new(1,.96f,.98f,.84f));
        World();
        c.DrawSetTransform(foot*unit,0,new Vector2(unit,unit*.151f));
        c.DrawTextureRect(dial!,new(-345,-345,690,690),false,new(1,.92f,.87f,.66f));
        for(int k=0;k<12;k++)c.DrawCircle(new(-9,0),32+k*12,new Color("0607210d"));
        c.DrawCircle(new(23,65),31,new Color("11092066"));
        c.DrawCircle(new(-26,-67),25,new Color("1109204e"));
        World();
        light!.Draw(rig!,motion,origin,scale,unit,AstraSettings.Current.FxTier);
        if(c.HasMeta("check_gap")){
            c.SetMeta("seal_geometry",light.Clearance(rig!));
            c.SetMeta("seal_occlusion",light.Foreground(rig!));
            c.SetMeta("crystal_center",rig!.StarPoint);
        }
    }
}
