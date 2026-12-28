using Godot;
using static System.MathF;
using RS=Godot.RenderingServer;

namespace AstraRegent;

// A persistent indexed buffer for each side of the illustration. Local UVs
// select soft light, point spread, diffraction and flare profiles.
internal sealed class StarlightBatch
{
    const int MaxQuads=192;
    readonly Vector2[] vertex=new Vector2[MaxQuads*4],uv=new Vector2[MaxQuads*4];
    readonly Color[] color=new Color[MaxQuads*4];
    readonly int[] index=new int[MaxQuads*6];
    int count;
    internal void Clear()=>count=0;

    internal StarlightBatch(){
        for(int j=0;j<MaxQuads;j++){
            int k=j*6,n=j*4;
            index[k]=n;index[k+1]=n+1;index[k+2]=n+2;
            index[k+3]=n;index[k+4]=n+2;index[k+5]=n+3;
        }
    }
    void Quad(int profile,Vector2 a,Vector2 b,Vector2 c,Vector2 d,Color from,Color to){
        if(count==MaxQuads)throw new InvalidOperationException("Star draw buffer full");
        int i=count++*4;
        vertex[i]=a;vertex[i+1]=b;vertex[i+2]=c;vertex[i+3]=d;
        float u=profile*2;
        uv[i]=new(u,0);uv[i+1]=new(u+.9999f,0);
        uv[i+2]=new(u+.9999f,1);uv[i+3]=new(u,1);
        color[i]=color[i+3]=from;
        color[i+1]=color[i+2]=to;
    }
    internal void Stamp(int profile,Vector2 p,float x,float y,float angle,Color tint,float strength){
        if(strength<=.002f||x<=.12f||y<=.12f)return;
        var axis=Vector2.FromAngle(angle);
        var dx=axis*x;var dy=new Vector2(-axis.Y,axis.X)*y;
        var c=new Color(tint,Min(strength,1));
        Quad(profile,p-dx-dy,p+dx-dy,p+dx+dy,p-dx+dy,c,c);
    }
    internal void Fog(Vector2 p,float size,Color c,float alpha)=>Stamp(0,p,size,size,0,c,alpha);
    internal void Dot(Vector2 p,float size,Color c,float alpha)=>Stamp(1,p,size,size,0,c,alpha);
    internal void Star(Vector2 p,float size,Color c,float alpha,float angle=0){
        Stamp(2,p,size*.82f,size*1.11f,angle,c,alpha);
        Dot(p,size*.33f+1,c,alpha*.86f);
        Fog(p,size*1.21f,c,alpha*.16f);
    }
    internal void Flush(Rid item){
        RS.CanvasItemClear(item);
        if(count==0)return;
        RS.CanvasItemAddTriangleArray(item,index.AsSpan(0,count*6),vertex.AsSpan(0,count*4),
            color.AsSpan(0,count*4),uv.AsSpan(0,count*4),ReadOnlySpan<int>.Empty,ReadOnlySpan<float>.Empty,default,-1);
        count=0;
    }
}
