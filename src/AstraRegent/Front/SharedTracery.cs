using Godot;
using MegaCrit.Sts2.Core.Nodes.Screens.Shops;
namespace AstraRegent;
internal static partial class MoonInterface
{
    static void Tracery(Control c,Vector2 center,float width,float gap,float depth,Color steel){
        foreach(int side in new[]{-1,1}){
            Vector2 At(float x,float y)=>center+new Vector2((gap+x*(width-gap))*side,depth*y);
            void Branch(float a,float b,float z,float w,float alpha=1)=>c.DrawLine(At(a,b),At(z,w),Alpha(steel,steel.A*alpha),1.3f,true);
            Branch(.04f,0,1,0,.82f);
            Branch(.05f,0,.22f,-.43f);Branch(.22f,-.43f,.66f,-.26f);Branch(.66f,-.26f,.82f,-.13f);Branch(.82f,-.13f,.96f,0);
            Branch(.14f,0,.37f,.18f,.66f);Branch(.37f,.18f,.67f,0,.66f);
            var jewel=At(.04f,0);HaloMark(c,jewel,11,steel);Fire(c,jewel,19,Milk,.7f);
            var j=At(.66f,-.26f);Fire(c,j,8,Milk);
            var f=At(.22f,-.43f);Star(c,f.X,f.Y,3,steel);
            var q=At(1,0);Star(c,q.X,q.Y,5,steel);
        }
    }
}
