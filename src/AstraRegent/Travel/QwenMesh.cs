using System.Runtime.InteropServices;
using Godot;
namespace AstraRegent;
// Same binary key evaluator as the Astra selection rig, with Qwen canvas units.
internal sealed partial class QwenRig {
    sealed class Field
    {
        readonly (string id,float[] keys)[] params_;
        readonly Vector2[][] data;
        readonly float[] op;
        internal float opacity;
        internal Vector2[] points;
        internal readonly Vector2[] uvs=[];
        internal readonly int[] triangles=[];
        internal readonly int rows,cols;
        internal readonly string name;
        public Field(BinaryReader r,bool grid) {
            if(grid){rows=r.ReadInt32();cols=r.ReadInt32();name="grid";}
            else name=r.ReadString();
            params_=new (string,float[])[r.ReadInt32()];
            for(int i=0;i<params_.Length;i++){
                var id=r.ReadString();
                float[] k=new float[r.ReadInt32()];r.BaseStream.ReadExactly(MemoryMarshal.AsBytes(k.AsSpan()));
                params_[i]=(id,k);
            }
            int n=r.ReadInt32(),m=r.ReadInt32();
            data=new Vector2[n][];points=new Vector2[m];
            for(int i=0;i<n;i++){data[i]=new Vector2[m];r.BaseStream.ReadExactly(MemoryMarshal.AsBytes(data[i].AsSpan()));}
            op=new float[n];r.BaseStream.ReadExactly(MemoryMarshal.AsBytes(op.AsSpan()));
            if(!grid){
                uvs=new Vector2[m];r.BaseStream.ReadExactly(MemoryMarshal.AsBytes(uvs.AsSpan()));
                triangles=new int[r.ReadInt32()];r.BaseStream.ReadExactly(MemoryMarshal.AsBytes(triangles.AsSpan()));
            }
        }
        public void Solve(Dictionary<string,float> p,Field? parent){
            Span<int> indices=stackalloc int[8];
            Span<float> factors=stackalloc float[8];
            indices[0]=0;factors[0]=1;
            int total=1,stride=1;
            foreach(var (id,ks) in params_){
                float u=p.GetValueOrDefault(id,0);
                int a=0;while(a<ks.Length-2 && u>ks[a+1])a++;
                float f=Math.Clamp((u-ks[a])/(ks[a+1]-ks[a]),0,1);
                for(int j=0;j<total;j++){
                    indices[j]+=stride*a;
                    indices[j+total]=indices[j]+stride;
                    factors[j+total]=factors[j]*f;factors[j]*=1-f;
                }
                total*=2;stride*=ks.Length;
            }
            opacity=0;
            for(int i=0;i<total;i++) opacity+=factors[i]*op[indices[i]];
            if(opacity<.001f)return;
            Array.Clear(points);
            for(int j=0;j<total;j++){
                var w=factors[j]; if(w<.000001f)continue;
                Vector2[] a=data[indices[j]];
                for(int i=0;i<points.Length;i++)points[i]+=a[i]*w;
            }
            if(parent==null){
                for(int i=0;i<points.Length;i++)points[i]=points[i]*1086f+new Vector2(543,724);
            }else{
                int w=parent.cols,h=parent.rows;
                var a=parent.points;
                for(int i=0;i<points.Length;i++){
                    float x=points[i].X*w,y=points[i].Y*h;
                    int ix=Math.Clamp((int)x,0,w-1),iy=Math.Clamp((int)y,0,h-1);
                    int pos=ix+iy*(w+1),down=pos+w+1;
                    Vector2 lo=a[pos].Lerp(a[pos+1],x-ix),hi=a[down].Lerp(a[down+1],x-ix);
                    points[i]=lo.Lerp(hi,y-iy);
                }
            }
        }
    }

}
