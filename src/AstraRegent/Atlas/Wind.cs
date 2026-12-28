using Godot;
namespace AstraRegent;
internal static partial class MoonInterface
{
    sealed partial class Chart
    {
        static readonly Dictionary<string,Shader> programs=new();
        static Shader Program(string name){
            if(programs.TryGetValue(name,out var shader)&&GodotObject.IsInstanceValid(shader))return shader;
            shader=new Shader{Code=WorldCode(name)};
            using var uniforms=shader.GetShaderUniformList(false);
            if(uniforms.Count==0)throw new InvalidOperationException("Shader "+name);
            return programs[name]=shader;
        }
        readonly ShaderMaterial symbols=new(){Shader=Program("Gossamer")};
        ShaderMaterial? weather;
        ulong lastWeather;
        float seconds;
        bool still;
        void PaintSea(Control c,Vector2 size){
            // Exactly one draw. The animated path receives no illustration.
            var area=new Rect2(0,78,size.X,Math.Max(1,size.Y-78));
            if(weather!=null){c.DrawRect(area,Colors.White);return;}
            // A matching render from the same camera for low FX and first decode.
            c.DrawTextureRect(Texture(index switch{0=>"astral-b",1=>"astral-a",_=>"astral-c"}),area,false);
        }
        void AdvanceSea(ulong now,bool entering){
            if(still)return;
            var level=(int)AstraSettings.Current.FxTier;
            if(!entering&&now-lastWeather<(level>1?13UL:29UL))return;
            var elapsed=entering||lastWeather==0?0:Math.Min((now-lastWeather)*.001f,.075f);
            lastWeather=now;
            if(Soft){
                if(weather!=null){ReleaseSky();sea.QueueRedraw();}
                symbols.SetShaderParameter("quiet",true);
                return;
            }
            try{
                if(drawing&&!entering)return;
                if(!MountSky(Math.Min(2,index),level))return;
                seconds+=elapsed;
                weather!.SetShaderParameter("seconds",seconds);
                if(stage!=null){
                    scales!.SetShaderParameter("seconds",seconds);
                    stage.RenderTargetUpdateMode=SubViewport.UpdateMode.Once;
                }
                symbols.SetShaderParameter("quiet",false);
                symbols.SetShaderParameter("seconds",seconds);
            }catch(Exception ex){
                still=true;ReleaseSky();sea.QueueRedraw();symbols.SetShaderParameter("quiet",true);
                GD.Print("UI56 map still backdrop "+ex.Message);
            }
        }
    }
}
