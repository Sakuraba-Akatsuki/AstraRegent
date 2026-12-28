using Godot;
using System.Text.RegularExpressions;
using System.Runtime.CompilerServices;
using HarmonyLib;
using MegaCrit.Sts2.Core.Entities.Cards;
using MegaCrit.Sts2.Core.Models;
using MegaCrit.Sts2.Core.Nodes.Cards;

namespace AstraRegent;

internal static partial class RoyalCardFrame
{
    static readonly ConditionalWeakTable<NCardHighlight,ShaderMaterial> Rims=new();
    [HarmonyPatch(typeof(NCardHighlight),"SetShaderParameter")]
    static class RimUpdate
    {
        [HarmonyPostfix]
        static void Sync(NCardHighlight __instance,float __0){
            if(Rims.TryGetValue(__instance,out var material)&&GodotObject.IsInstanceValid(material))
                material.SetShaderParameter("width",__0);
        }
    }
    sealed partial class Skin
    {
        const float Dpi = 4f;
        // One upright shell per rarity. Keep the generated cards in their
        // own green enamel using the common template.
        sealed record Face(string Art,int Index,Vector4 Window,Vector2 Energy,int TitleX,int TitleSpan,int KindY);
        static readonly Face Basic = new("starter",0,new(.055f,.147f,.89f,.383f),new(-106,-174),4,144,16);
        static readonly Face Common = new("common",1,new(.066f,.131f,.868f,.388f),new(-108,-177),-5,100,14);
        static readonly Face Token = Common with { Index=2 };
        static readonly Vector4 Opening = new(.061f,.149f,.878f,.374f);
        static readonly Face Crescent = new("crescent",20,Opening,new(-106,-172),-7,98,15);
        static readonly Face Sun = new("sun",21,Opening,new(-106,-172),-14,84,15);
        static readonly Face Moon = new("fullmoon",22,Opening,new(-106,-172),-7,85,15);
        static Face FrameFor(CardRarity rank) => rank switch {
            CardRarity.Common => Common, CardRarity.Token => Token,
            CardRarity.Uncommon => Crescent, CardRarity.Rare => Sun,
            CardRarity.Ancient => Moon, _ => Basic
        };
        static Shader? _composite, _rimShader;
        ShaderMaterial? _mix;
        ColorRect? _outline;
        RichTextLabel? _rules;
        Label? _kind;
        string? _bodySource;

        void Highlight(Face d)
        {
            var native=Part<NCardHighlight>("Highlight");
            if(native.Material is not ShaderMaterial source)return;
            var shader=_rimShader??=ResourceLoader.Load<Shader>(Folder+"halo.gdshader");
            if(_outline==null){
                _outline=new ColorRect{
                    Name="AstraSilhouette",MouseFilter=Control.MouseFilterEnum.Ignore,
                    Material=new ShaderMaterial{Shader=shader}, Size=new Vector2(340,462)
                };
                RegisterLayer(_outline);
                native.AddChild(_outline);
            }
            var mat=(ShaderMaterial)_outline.Material!;
            if(mat.Shader!=shader)mat.Shader=shader;
            _outline.Size=_frame.Size+new Vector2(40,40);
            mat.SetShaderParameter("extent",_frame.Size);
            mat.SetShaderParameter("window",d.Window);
            mat.SetShaderParameter("silhouette",_frame.Texture);
            mat.SetShaderParameter("width",source.GetShaderParameter("width"));
            Rims.Remove(native);
            Rims.Add(native,mat);
            _outline.Position=_frame.Position-native.Position-new Vector2(20,20);
            _outline.Visible=true;
            Blank(native);
            Blank(Part<CanvasItem>("Shadow"));
            _restore.Add(()=>{Rims.Remove(native);_outline.Visible=false;});
        }


        void Mount(Face d,int offset)
        {
            _mix??=new ShaderMaterial{Shader=_composite??=ResourceLoader.Load<Shader>(Folder+"frame.gdshader")};
            _mix.SetShaderParameter("variant",d.Index);
            _mix.SetShaderParameter("window",d.Window);
            // The starter plate is a little shallower than the three winged
            // headers. Align the visual centres, keeping all title baselines.
            if(d.Index is 1 or 2)offset+=5;
            _frame.Position=new Vector2(-150,-211+offset);
            _frame.Material=_mix;
            _frame.Texture=Texture(d.Art);
            Highlight(d);
            _frame.Visible=true;
            _jewel.Texture=Texture("star");
            _jewel.Visible=true;
            // The original controls keep their visibility, text updates,
            // callbacks, tooltips and ability to respond to modifier changes.
            Blank(Part<CanvasItem>("PortraitCanvasGroup/Portrait"));
            Blank(Part<CanvasItem>("PortraitCanvasGroup/AncientPortrait"));
            Blank(Part<CanvasItem>("AncientBanner/Fire"));
            Blank(_type);
            Blank(Part<CanvasItem>("DescriptionLabel"));
            if(_kind==null){
                _kind=new Label{
                    Name="AstraCardType",MouseFilter=Control.MouseFilterEnum.Ignore,
                    HorizontalAlignment=HorizontalAlignment.Center,VerticalAlignment=VerticalAlignment.Center,
                    TextureFilter=CanvasItem.TextureFilterEnum.LinearWithMipmaps,Scale=Vector2.One/Dpi,
                    Size=new Vector2(122,28)*Dpi
                };
                RegisterLayer(_kind);
                _body.AddChild(_kind);
                _rules=new RichTextLabel{
                    Name="AstraCardRules",MouseFilter=Control.MouseFilterEnum.Ignore,
                    FocusMode=Control.FocusModeEnum.None, BbcodeEnabled=true, FitContent=false,
                    ScrollActive=false, Threaded=false, VerticalAlignment=VerticalAlignment.Center,
                    HorizontalAlignment=HorizontalAlignment.Center,Scale=Vector2.One/Dpi,
                    TextureFilter=CanvasItem.TextureFilterEnum.LinearWithMipmaps
                };
                RegisterLayer(_rules);
                _body.AddChild(_rules);
            }

            var font=_titles??_title.GetThemeFont("font");
            _kind.Visible=_rules!.Visible=true;
            _kind.AddThemeFontOverride("font",font);
            bool starter=d.Index==0;
            _kind.AddThemeColorOverride("font_color",new Color(starter?"fff7e4":"341437"));
            _kind.Position=new Vector2(-61,d.KindY+offset-14);
            _rules.AddThemeFontOverride("normal_font",font);
            _rules.AddThemeColorOverride("default_color",new Color(starter?"fffaec":"301538"));
            _rules.AddThemeConstantOverride("line_separation",-4);
            _rules.Size=new Vector2(244,124)*Dpi;
            _rules.Position=new Vector2(-122,37+offset);
            _caption.AddThemeConstantOverride("outline_size",0);
            _caption.AddThemeConstantOverride("shadow_outline_size",0);
            _caption.AddThemeColorOverride("font_shadow_color",new Color("00000000"));
            _energy.Position=d.Energy+new Vector2(-32,-32+offset);
            _stars.Position=d.Energy+new Vector2(-29,31+offset);
            SaveNative(_stars,Control.PropertyName.PivotOffset,_stars.PivotOffset);
            SaveNative(_stars,Control.PropertyName.Scale,_stars.Scale);
            _stars.PivotOffset=new Vector2(29,29);
            _stars.Scale=Vector2.One*.88f;
            _restore.Add(()=>{
                _frame.Material=null;
                _mix.SetShaderParameter("portrait",default(Variant));
                _kind.Visible=_rules.Visible=false;
                _rules.Text="";
                _bodySource=null;
            });
        }
        void BindPortrait(Texture2D? picture)
        {
            if(_mix==null)return;
            if(picture==null){
                _mix.SetShaderParameter("portrait",default(Variant));
                return;
            }
            Vector4 uv=new(0,0,1,1);
            if(picture is AtlasTexture a && a.Atlas!=null){
                var size=a.Atlas.GetSize();
                var pos=a.Region.Position/size;
                var scale=a.Region.Size/size;
                uv=new Vector4(pos.X,pos.Y,scale.X,scale.Y);
                picture=a.Atlas;
            }
            _mix.SetShaderParameter("portrait",picture);
            _mix.SetShaderParameter("region",uv);
        }


        // Use the native description every refresh, including dynamic costs,
        // upgrades, inline pictures and localized keywords.
        // Chinese is set without spaces. Prefer whole clauses and keep the
        // unit next to its number. Do not substitute text in a keyword or BBCode.
        static string WrapChinese(string markup)
        {
            var lines=Regex.Replace(markup,@"([，。])(?=[^\r\n\[]|\[(?:gold|color|img))","$1\n");
            return Regex.Replace(lines,
                @"(?<=对所有敌人|随机对敌人)(?=造成)|(?<=给予所有敌人)(?=\d|\[color=)|" +
                @"(?<=无色牌)(?=添加|加入)|(?<=敌人)(?=在本回合)|(?<=回合)(?=失去)|" +
                @"(?<=你格挡掉的)(?=攻击)|(?<=所有盟友也都)(?=\[color=)|(?<=免费打出)(?=每回合)|" +
                @"(?<=一回合内)(?=打出)|(?<=开始时)(?=抽)|(?<=现在会)(?=对所有)|" +
                @"(?<=这名敌人在本回合)(?=失去)|(?<=现在能让你)(?=获得)|" +
                @"(?<=一张牌)(?=放到|放入)|(?<=手牌中的任意张牌)(?=变化)|(?<=选择)(?=其\[color=)",
                "\n");
        }

        bool _measurePending;
        void CheckLayout()
        {
            _measurePending=false;
            if (_bodySource==null || _face==null || !GodotObject.IsInstanceValid(_rules) ||
                !_rules!.IsInsideTree() || !_rules.Visible) return;
            if (_rules.GetContentHeight()>_rules.Size.Y)
                Typeset(_bodySource,_face.Index==0,true);
        }

        void Typeset(string raw,bool dark,bool recheck=false)
        {
            if(!recheck && _bodySource==raw)return;
            _bodySource=raw;
            var body=_rules!;
            // When a pooled card first enters a hand, Godot may not have
            // shaped its runs yet. Check once after its first visible draw.
            if(!recheck && !_measurePending){
                _measurePending=true;
                body.Connect(CanvasItem.SignalName.Draw,Callable.From(CheckLayout),
                    (uint)(GodotObject.ConnectFlags.Deferred|GodotObject.ConnectFlags.OneShot));
            }
            var markup=raw;
            if(!raw.Contains("[green]")&&!raw.Contains("[red]")&&!raw.Contains("[color="))
                markup=Regex.Replace(raw,@"\[img[^\]]*\].*?\[/img\]|\[[^\]]+\]|[0-9]+",
                    m=>m.Value[0]=='['?m.Value:"[color=#"+(dark?"ffdd83":"762c96")+"]"+m.Value+"[/color]");
            foreach(var (tag,hex) in new[]{
#if ASTRA_ENCHANT_PREVIEW
                ("purple",dark?"e7b5ff":"762c96"),
#endif
                ("gold",dark?"ffe096":"127083"), ("green",dark?"aaff98":"107547"),
                ("red",dark?"ff8891":"b12545"), ("blue",dark?"8de8ff":"1d5f97")
            })markup=markup.Replace("["+tag+"]","[color=#"+hex+"]").Replace("[/"+tag+"]","[/color]");
            bool zh=MegaCrit.Sts2.Core.Localization.LocManager.Instance.Language=="zhs";
            string prepared=zh ? WrapChinese(markup) : markup;
            int lines=prepared.Count(c=>c=='\n')+1;
#if ASTRA_COLORLESS_FRAME
            // RichTextLabel can report the paragraph count before automatic
            // wrapping has finished. Measure the short clauses directly.
            int firstSize = zh && _colorless ? ClauseSize(body, prepared) : (zh ? 82 : 76);
#endif
            // Keep the larger type for short entries. When a clause is only
            // slightly too wide, fit it as a unit instead of leaving an orphan.
#if ASTRA_COLORLESS_FRAME
            for(int font=firstSize;font>=36;font-=2){
#else
            for(int font=zh?82:76;font>=36;font-=2){
#endif
                body.AddThemeFontSizeOverride("normal_font_size",font);
                body.Text=prepared.Replace("[img]","[img="+font+"x"+font+"]");
                if(body.GetContentHeight()<=body.Size.Y-2 &&
                    (!zh||body.GetLineCount()<=lines||font<=70))break;
                if(font==66 && prepared!=markup && body.GetContentHeight()>body.Size.Y-2){
                    prepared=markup;
                    lines=int.MaxValue;
                    font=72;
                }
            }
        }

        static string TypeLegend(CardRarity rarity,string type)
        {
            var lang=MegaCrit.Sts2.Core.Localization.LocManager.Instance.Language;
            if(lang is not ("eng" or "zhs" or "zht"))return type;
            string? word=rarity switch {
                CardRarity.Basic => lang=="eng"?"Basic":lang=="zht"?"基礎":"基础",
                CardRarity.Common => lang=="eng"?"Common":"普通",
                CardRarity.Uncommon => lang=="eng"?"Uncommon":lang=="zht"?"罕見":"罕见",
                CardRarity.Rare => lang=="eng"?"Rare":"稀有",
                CardRarity.Ancient => lang=="eng"?"Ancient":"先古",
                CardRarity.Token => lang=="eng"?"Token":"衍生",
                _ => null
            };
            return word==null?type:word+" · "+type;
        }

        public int? LastTitleLevel { get; private set; }
        public void SyncTitle(CardModel model)
        {
            if (_face is not { } d) return;
            LastTitleLevel=model.CurrentUpgradeLevel;
            _caption.Text=_title.Text;
            _caption.Visible=true;
            var ink = d.Index==0 ? (model.IsUpgraded?"bfff97":"fffaed") : (model.IsUpgraded?"0e6234":"291437");
            _caption.AddThemeColorOverride("font_color",new Color(ink));
            Fit(_caption,96,d.TitleSpan*Dpi);
            _caption.Size=new Vector2(840,216);
            _caption.Position=new Vector2(d.TitleX,_inHand?-5:5);
#if ASTRA_ENCHANT_PREVIEW
            SyncTitleAccent();
#endif
        }

        void Render(CardModel model,Face d)
        {
            var picture=Part<TextureRect>("PortraitCanvasGroup/"+(model.Rarity==CardRarity.Ancient?"AncientPortrait":"Portrait"));
            BindPortrait(picture.Texture);
#if ASTRA_COLORLESS_FRAME
            // The inspector can reuse the same frame for two cards of the same rarity.
            bool neutral = model.Pool is MegaCrit.Sts2.Core.Models.CardPools.ColorlessCardPool;
            if (_colorless != neutral) _bodySource = null;
            _colorless = neutral;
            _mix!.SetShaderParameter("colorless",neutral);
#endif
            var cfg=AstraSettings.Current;
            _mix!.SetShaderParameter("crop_y",model.Id.Entry switch {
                "THE_SEALED_THRONE"=>.142f, "METEOR_SHOWER"=>cfg.CardArtStyle==0?.083f:.18f, "GENESIS"=>.002f, "BLACK_HOLE"=>.021f, _=>.083f
            });
            _mix.SetShaderParameter("lustre",cfg.FxTier*.36f);
            _kind!.Text=TypeLegend(model.Rarity,_type.Text);
            Fit(_kind,61,384);
            SyncTitle(model);
            Fit(_energyLabel,29,39);
            Fit(_starLabel,26,29);
            Typeset(Part<RichTextLabel>("DescriptionLabel").Text,d.Index==0);
        }
    }
}
