using Godot;
namespace AstraRegent;
internal static partial class MoonInterface
{
    sealed partial class SettingsRoom
    {
        static GradientTexture2D? grip;
        static Texture2D Thumb(){
            if(GodotObject.IsInstanceValid(grip))return grip!;
            var ramp=new Gradient{Offsets=new[]{0f,.42f,.48f,.67f,.73f,.91f,1f},Colors=new[]{
                Col("fff6da"),Col("f3ce8a"),Col("8c5c33"),Col("302647"),Col("dac28a"),Col("efdaaa"),Col("17112e00")}};
            return grip=new GradientTexture2D{Width=30,Height=30,Fill=GradientTexture2D.FillEnum.Radial,
                FillFrom=new(.5f,.5f),FillTo=new(1,.5f),Gradient=ramp};
        }
        void ScaleRow(Control pane,string id,float y,float line,int low,int high,int step,Func<int> read,Action<int> set,Func<int,string> format){
            var row=new Control{Name=id,Position=new(pane.Size.X-24-617,y+(line-68)*.5f),Size=new(617,68),MouseFilter=Control.MouseFilterEnum.Ignore};
            pane.AddChild(row);
            bool drag=false,refreshing=false;
            var rail=new HSlider{Name="Scale",Position=new(76,6),Size=new(337,56),MinValue=low,MaxValue=high,Step=step,
                Value=read(),Scrollable=false,FocusMode=Control.FocusModeEnum.None,
                MouseFilter=Control.MouseFilterEnum.Stop,MouseForcePassScrollEvents=false,MouseDefaultCursorShape=Control.CursorShape.PointingHand};
            foreach(string key in new[]{"slider","grabber_area","grabber_area_highlight"}){
                var style=new StyleBoxFlat{BgColor=key=="slider"?Col("485176"):key=="grabber_area"?Col("daac69"):Col("fddba1")};
                style.SetCornerRadiusAll(3);
                style.ContentMarginBottom=3;style.ContentMarginTop=3;
                rail.AddThemeStyleboxOverride(key,style);
            }
            foreach(string key in new[]{"grabber","grabber_highlight","grabber_disabled"})rail.AddThemeIconOverride(key,Thumb());
            row.AddChild(rail);
            row.Draw+=()=>Word(row,format((int)rail.Value),new(484,34),27,124,Straw,true);
            void Commit(int v){
                int result=Math.Clamp(v,low,high);
                if(result==read())return;
                set(result);AstraSettings.NotifyChanged();
            }
            rail.DragStarted+=()=>drag=true;
            rail.DragEnded+=changed=>{drag=false;Commit((int)rail.Value);};
            rail.ValueChanged+=value=>{
                row.QueueRedraw();
                if(!drag&&!refreshing)Commit((int)value);
            };
            foreach(int dir in new[]{-1,1}){
                var inc=Put(row,dir<0?"Minus":"Plus",dir<0?0:556,4,60,60,()=>Commit(read()+step*dir),(c,s,hot)=>{
                    var color=c.Disabled?Col("59678b"):hot?Snow:Straw;
                    Rail(c,new Rect2(1,1,s.X-2,s.Y-2),Col(hot?"423652eb":"192540df"),Alpha(color,.55f),11);
                    Line(c,19,30,41,30,color,2.6f);
                    if(dir>0)Line(c,30,19,30,41,color,2.6f);
                });
                sync.Add(()=>inc.Disabled=dir<0?read()<=low:read()>=high);
            }
            sync.Add(()=>{
                if(!drag){refreshing=true;rail.Value=read();refreshing=false;}
                row.QueueRedraw();
            });
        }
        void Performance(Control pane){
            const float step=85,top=80;
            Setting(pane,L("特效强度","特效強度","Effects"),L("画面亮度与动效","畫面亮度與動效","Light and motion"),top,step);
            Segments(pane,"Tier",top,step,[L("柔和","柔和","Soft"),L("标准","標準","Standard"),L("华丽","華麗","Radiant")],
                ()=>Cfg.FxTier,v=>{Cfg.FxTier=v;AstraSettings.NotifyChanged();});
            Setting(pane,L("斩杀速度","斬殺速度","Finisher speed"),L("不改变游戏战斗速度","不改變遊戲戰鬥速度","Finisher playback only"),top+step,step);
            var rates=FinisherSpeedPicker.Rates;
            Segments(pane,"Speed",top+step,step,["1×","1.25×","1.5×"],()=>Array.IndexOf(rates,Cfg.KillShowSpeedPct),v=>FinisherSpeedPicker.Select(rates[v]));
            Setting(pane,L("斩杀门槛","斬殺門檻","Finisher threshold"),L("致命一击的总伤害","致命一擊的總傷害","Total damage of a fatal hit"),top+2*step,step);
            ScaleRow(pane,"Threshold",top+2*step,step,0,300,5,()=>Cfg.KillShowMinDamage,v=>Cfg.KillShowMinDamage=v,
                v=>v==0?L("不限","不限","Any"):v+"+");
            Setting(pane,L("战报停留","戰報停留","Report duration"),L("斩杀后显示战报的时长","斬殺後顯示戰報的時長","After a finisher"),top+3*step,step);
            ScaleRow(pane,"Report",top+3*step,step,2,10,1,()=>Cfg.KillShowReportSeconds,v=>Cfg.KillShowReportSeconds=v,
                v=>v+(English?" s":" 秒"));
            Setting(pane,L("辉星星翼","輝星星翼","Star Wings"),L("随持有辉星展开，消耗时归掌","隨持有輝星展開，消耗時歸掌","Wings follow Stars spent and gained"),top+4*step,step,true);
            Segments(pane,"AstralWings",top+4*step,step,[L("关闭","關閉","Off"),L("开启","開啟","On")],
                ()=>Cfg.EnableAstralWings?1:0,i=>{Cfg.EnableAstralWings=i==1;AstraSettings.NotifyChanged();});
        }
        void Volume(Control pane){
            const int line=88,top=80;
            string[] labels=[L("关闭","關閉","Off"),L("开启","開啟","On")];
            void Choice(string name,int n,string title,string detail,Func<bool> read,Action<bool> save){
                Setting(pane,title,detail,top+line*n,line,n==6);
                Segments(pane,name,top+line*n,line,labels,()=>read()?1:0,i=>{save(i==1);AstraSettings.NotifyChanged();});
            }
            Setting(pane,L("专属音效","專屬音效","Effects volume"),L("不影响语音音量","不影響語音音量","Independent of speech"),top,line);
            ScaleRow(pane,"Volume",top,line,10,130,5,()=>Cfg.SfxVolume,v=>Cfg.SfxVolume=v,v=>v+"%");
            Choice("Voice",1,L("角色配音","角色配音","Character voice"),L("单人选人和战斗","單人選人和戰鬥","Selection and battles"),()=>Cfg.VoiceEnabled,x=>Cfg.VoiceEnabled=x);
            Setting(pane,L("语音音量","語音音量","Voice volume"),L("不影响战斗音效","不影響戰鬥音效","Independent of effects"),top+2*line,line);
            ScaleRow(pane,"VoiceVolume",top+2*line,line,0,130,5,()=>Cfg.VoiceVolume,v=>Cfg.VoiceVolume=v,v=>v+"%");
            Setting(pane,L("触发频率","觸發頻率","Voice frequency"),L("日常与对戏 · 0% 千问独说","日常與對戲 · 0% 千問獨說","Shop duets · 0% Qwen solo"),top+3*line,line);
            ScaleRow(pane,"VoiceChance",top+3*line,line,0,100,5,()=>Cfg.VoiceChance,v=>Cfg.VoiceChance=v,v=>v+"%");
            Choice("VoiceSubtitles",4,L("中英字幕","中英字幕","Bilingual subtitles"),L("中文在上 · 英文在下","中文在上 · 英文在下","Chinese above English"),()=>Cfg.VoiceSubtitles,x=>Cfg.VoiceSubtitles=x);
            Choice("VoiceIdle",5,L("待机语音","待機語音","Idle remarks"),L("选人 45 秒 · 战斗 30 秒","選人 45 秒 · 戰鬥 30 秒","Picker 45s · Battle 30s"),()=>Cfg.VoiceIdle,x=>Cfg.VoiceIdle=x);
            Choice("VoiceShort",6,L("短促发力声","短促發力聲","Exertion sounds"),L("至少间隔 8 秒","至少間隔 8 秒","At least 8s apart"),()=>Cfg.VoiceShort,x=>Cfg.VoiceShort=x);
        }
    }
}
