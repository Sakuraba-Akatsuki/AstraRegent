using Godot;
using MegaCrit.Sts2.Core.Nodes.Screens.CharacterSelect;
namespace AstraRegent;

internal static partial class MoonInterface
{
    static Color Col(string h)=>new(h);
    static readonly Color Gold=Col("f4d699"),Ivory=Col("fff3d5"),Lilac=Col("c7c3ef"),
        Brass=Col("bfa578bf"),Ink=Col("0d112bfa"),Shade=Col("242447fa"),Black=Col("21192f");
    static void Star(Control c,float x,float y,float r,Color fill){
        Vector2[] points=new Vector2[8];
        for(int i=0;i<8;i++){
            var p=Vector2.FromAngle(i*Mathf.Pi/4)*(i%2==0?r:r*.33f);
            points[i]=new Vector2(x+p.X*.8f,y+p.Y);
        }
        c.DrawColoredPolygon(points,fill);
    }
    static void Line(Control c,float x,float y,float end,float top,Color color,float width=1)=>c.DrawLine(new(x,y),new(end,top),color,width,true);
    static void Box(Control c,Rect2 r,Color bg,Color edge,float k=12,bool accent=false){
        float x=r.Position.X,y=r.Position.Y,u=r.End.X,v=r.End.Y;
        if(u-x<4||v-y<4)return;
        k=Math.Min(k,Math.Min(u-x,v-y)*.28f);
        Vector2[] pts={new(x+k,y),new(u-k,y),new(u,y+k),new(u,v-k),new(u-k,v),new(x+k,v),new(x,v-k),new(x,y+k)};
        c.DrawColoredPolygon(pts,bg);
        for(int i=0;i<8;i++)c.DrawLine(pts[i],pts[(i+1)%8],edge,1.8f,true);
        if(!accent)return;
        float mid=(x+u)*.5f;
        foreach(float yy in new[]{y,v}){
            Star(c,mid,yy,8,Gold);
            Line(c,mid-48,yy,mid-13,yy,Gold,2);Line(c,mid+13,yy,mid+48,yy,Gold,2);
        }
    }
    static void Dial(Control c,float x,float y,float r,Color a){
        Vector2 p=new(x,y);
        c.DrawArc(p,r,0,Mathf.Tau,100,a,1.4f,true);
        c.DrawArc(p,r*.92f,0,Mathf.Tau,100,a,1,true);
        for(int j=0;j<72;j++){
            Vector2 u=Vector2.FromAngle(j*Mathf.Tau/72);
            c.DrawLine(p+r*.92f*u,p+r*(j%3==0?.99f:.955f)*u,a,1.2f,true);
            if(j%9==0)Star(c,x+r*u.X,y+r*u.Y,Math.Min(13,r*.13f),a);
        }
    }
    static void Icon(Lease skin,string path,string key,float scale=1){
        var n=skin.Host.GetNodeOrNull<TextureRect>(path);
        if(n==null)return;
        var texture=ResourceLoader.Load<Texture2D>("res://astra_regent/ui/"+key+".png");
        if(texture==null)return;
        skin.Layer(n,(c,s)=>{
            var size=texture.GetSize();
            var target=size*(Mathf.Min(s.X/size.X,s.Y/size.Y)*scale);
            c.DrawTextureRect(texture,new Rect2((s-target)*.5f,target),false);
        },true);
    }
    static bool Hover(Control target)
    {
        if(!Live(target)||!target.IsVisibleInTree())return false;
        var front=target.GetViewport()?.GuiGetHoveredControl();
        return target.HasFocus()||front!=null&&(target==front||target.IsAncestorOf(front));
    }
    static void Frame(Lease skin,Control? target,bool replace=false,bool accent=false,Control? hot=null,float pad=0){
        skin.Layer(target,(c,s)=>{
            bool lit=hot!=null&&Hover(hot);
            Box(c,new Rect2(Vector2.Zero,s).Grow(pad),lit?Col("403564fa"):Ink,lit?Gold:Brass,16,accent);
        },replace,true,hot);
    }
    static bool ReloadView(Control c,ModuleArea changes){
        if(changes==0)return false;
        return c.GetType().Name switch{
            "NHealthBar" or "NTopBar" or "NEndTurnButton" or "NDrawPileButton" or "NDiscardPileButton"
                =>(changes&ModuleArea.Icons)!=0,
            "NEnergyCounter"=>(changes&ModuleArea.EnergySkin)!=0,
            _=>false
        };
    }
    static void Style(Lease skin)
    {
        Control n=skin.Host;
        Control? Find(string path)=>n.GetNodeOrNull<Control>(path);
        bool icons=AstraSettings.Current.EnableUiIcons;
        bool regent=LocalRegent()&&icons;
        switch(n.GetType().Name)
        {
            case "NMainMenu":Menu(skin);break;
            case "NMultiplayerHostSubmenu":case "NSingleplayerSubmenu":case "NMultiplayerSubmenu":case "NCompendiumSubmenu":Passage(skin);break;
            case "NShortSubmenuButton":case "NCompendiumBottomButton":
                Frame(skin,Find("BgPanel"),true,true,n,-4);
                skin.ColorText(Find("Title"),Gold);skin.ColorText(Find("Label"),Gold);
                skin.ColorText(Find("Description"),Milk);break;
            case "NTimelineScreen":TimelineSky(skin);break;
            case "NGameOverScreen":Coda(skin);break;
            case "NMainMenuContinueButton":case "NMainMenuTextButton":MenuChoice(skin);break;
            case "NSubmenuButton":Voyage(skin);break;
            case "NBlitzScreen":case "NCustomRunScreen":case "NDailyRunScreen":case "NCharacterSelectScreen":
                // Leave the selection stage, draggable chooser and skin preview in
                // their native layout. Our full-screen optics otherwise cover them.
                if(!RegentSkin.Managed||n is not MegaCrit.Sts2.Core.Nodes.Screens.CharacterSelect.NCharacterSelectScreen)
                    InstallLens(skin,false);
                break;
            case "NDreadScreen":InstallLens(skin,true);break;
            case "NCharacterSelectButton":if(!LensParent(n))Cameo(skin);break;
            case "NBackButton":if(SettingsNavigation(n)||!ForgeButton(skin,false)&&!ReturnToShip(skin))Nav(skin);break;
            case "NProceedButton":PassageArrow(skin);break;
            case "NConfirmButton":if(LensParent(n)||SettingsNavigation(n))Nav(skin);else if(!ForgeButton(skin,true)&&InsideCabin(n))ConfirmChange(skin);break;
            case "NSettingsTab":
                Frame(skin,Find("TabImage"),true,false,n);
                skin.ColorText(Find("Label"),Gold);break;
            case "NSettingsScreen":SetupHall(skin);break;
            case "NSettingsPanel":Frame(skin,n,false,false,null,12);break;
            case "NRelicInventoryHolder":
                skin.Layer(Find("Relic"),(c,s)=>{
                    var p=s*.5f;var r=Math.Min(s.X,s.Y)*.445f;
                    c.DrawCircle(p,r,Col("12162fd0"));
                    c.DrawArc(p,r,0,Mathf.Tau,40,Brass,1.2f,true);
                });break;
            case "NHealthBar":
                if(!icons)break;
                if(!regent)skin.Layer(Find("HpBarContainer"),(c,s)=>{
                    Box(c,new Rect2(-5,-4,s.X+10,s.Y+8),Ink,Brass,7);
                    Star(c,-6,s.Y/2,8,Gold);Star(c,s.X+6,s.Y/2,8,Gold);
                });break;
            case "NCombatStartBanner":case "NPlayerTurnBanner":case "NEnemyTurnBanner":
                Turn(skin);break;
            case "NTopBar":
                if(icons&&!regent){
                    Icon(skin,"LeftAlignedStuff/TopBarHp/HpIcon","royal_top_ruby");
                    Icon(skin,"LeftAlignedStuff/TopBarGold/GoldIcon","royal_top_coin");
                    Icon(skin,"RightAlignedStuff/Map/Control/Icon","royal_top_map",.86f);
                    Icon(skin,"RightAlignedStuff/Deck/Control/Icon","royal_top_deck",.8f);
                    Icon(skin,"RightAlignedStuff/PauseButton/Control/Icon","royal_top_gear",.85f);
                    Frame(skin,Find("LeftAlignedStuff/PotionMarginifier/PotionContainer/PotionBg"),true,false,null,-4);
                }
                Strip(skin);WatchVoyageBar(skin);break;
            case "NEndTurnButton":if(icons)EndButton(skin,regent);break;
            case "NDrawPileButton":case "NDiscardPileButton":
                if(regent||!icons)break;
                Icon(skin,"Icon",n.GetType().Name=="NDrawPileButton"?"royal_draw":"royal_discard");
                skin.Layer(n,(c,s)=>Box(c,new Rect2(-5,-5,s.X+10,s.Y+10),Ink,Brass,13));
                break;
            case "NEnergyCounter":if(AstraSettings.Current.EnableEnergyOrb)Energy(skin);break;
            case "NEventLayout":EventPaper(skin);break;
            case "NAncientDialogueLine":Frame(skin,Find("DialogueContainer/HBoxContainer/Bubble"),true);break;
            case "NRestSiteRoom":Camp(skin);break;
            case "NRestSiteButton":CampsiteChoice(skin);break;
            case "NDeckViewScreen":Library(skin,true);break;
            case "NDeckUpgradeSelectScreen":if(OnShore())StarForge(skin);break;
            case "NDeckCardSelectScreen":if(OnShore())AmendDeck(skin);break;
            case "NUpgradePreview":
                if(OnShore()&&n.GetParent()?.Name=="UpgradeSinglePreviewContainer"&&InsideCabin(n))PlaceSmithCards(skin);
                break;
            case "NCardRewardSelectionScreen":CardsOffered(skin);break;
            case "NCardRewardAlternativeButton":CardAlternative(skin);break;
            case "NRewardsScreen":RewardList(skin);break;
            case "NCardGrid":
                if(InsideCabin(n))BookIndex(skin,false);
                else Frame(skin,Find("ScrollContainer/SortingOptions/SortingBg"),true,true);
                break;
            case "NCardViewSortButton":
                if(InsideCabin(n))BookIndex(skin,true);
                else Frame(skin,Find("ButtonImage"),true,false,n,-2);
                break;
            case "NCommonBanner":Banner(skin);break;
            case "NMerchantInventory":Shop(skin);break;
            case "NStandardMerchantRoom":Quayside(skin);break;
            case "NMapScreen":OpenSky(skin);break;
            case "NTreasureRoom":Hold(skin);break;
            case "NTreasureRoomRelicHolder":AtTreasure(skin);break;
            case "NRewardButton":RewardChoice(skin);break;
            case "NPauseMenu":Moored(skin);break;
            case "NPauseMenuButton":PauseChoice(skin);break;
            case "NinePatchRect":Frame(skin,n,true);break;
        }
    }
}
