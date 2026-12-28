using Godot;
using MegaCrit.Sts2.Core.Nodes.Screens.Shops;
namespace AstraRegent;

internal static partial class MoonInterface
{
    static void Quayside(Lease skin){
        var scene=skin.Host.GetNodeOrNull<Control>("SceneContainer");
        var till=scene?.GetNodeOrNull<Control>("MerchantButton");
        if(scene==null||till==null||till.GetNodeOrNull<CanvasItem>("MerchantVisual") is not {} clerk)return;
        var cfg=AstraSettings.Current;
        bool qwen=cfg.ThemeMerchant;
        if(!cfg.ThemeShop){
            if(qwen)GuestKeeper(skin,till,clerk);
            return;
        }
        var shop=Texture(qwen?"shopfront":"harbor");
        var inventory=skin.Host.GetNodeOrNull<NMerchantInventory>("Inventory");
        SeatAtCounter(skin,scene);
        Stow(skin,scene.GetNodeOrNull<CanvasItem>("BgContainer"));
        if(qwen){
            Stow(skin,clerk);
            FitQwenCounter(skin,scene,till);
        }
        foreach(string name in new[]{"light_small5","light_small6","stars"})Stow(skin,scene.GetNodeOrNull<CanvasItem>(name));
        var room=skin.Layer(scene,(c,s)=>{
            c.DrawTextureRect(shop,new Rect2(0,74,s.X,s.Y-74),false);
            if(qwen&&inventory==null)QwenPuppet.Greet(c,s,default);
            ShadeEnd(c,new Rect2(0,s.Y-230,s.X,230),Col("060f2776"),false);
            RugShadows(c,scene);
        });
        if(room!=null){
            room.Name=qwen?"AstraQwenShop":"AstraOpenShop";
            room.TextureFilter=CanvasItem.TextureFilterEnum.LinearWithMipmaps;
            void Shadows(ModuleArea changed){
                if((changed&ModuleArea.Characters)!=0&&skin.Active&&Live(room))room.QueueRedraw();
            }
            AstraSettings.Applied+=Shadows;
            skin.Retain(()=>AstraSettings.Applied-=Shadows);
        }
        if(!Soft)Animated(skin,room,(c,s,t)=>{
            var lamp=qwen?ArrivalPoint(s,991,279):new Vector2(.635f*s.X,74+.275f*(s.Y-74));
            Light(c,lamp,qwen?112:161,Col("ffc779"),.14f+.055f*Wave(t*2.1f));
        },false,16);
        if(!qwen)return;
        if(room!=null&&inventory!=null)QwenPuppet.Attach(skin,room,inventory,false,till);
        Animated(skin,till,(c,s,t)=>{
            var lit=AtInk(till);
            var center=ArrivalPoint(scene.Size,1185,617)-till.Position;
            if(lit)Light(c,center-new Vector2(0,8),122,Col("ffcd8c"),.29f);
            Rail(c,new Rect2(center-new Vector2(93,23),new Vector2(186,46)),lit?Col("393052"):Col("0b1932e5"),lit?Linen:Trim,9);
            c.DrawTextureRect(VoyageEnamel.Get(Enamel.Crown),new Rect2(center-new Vector2(79,14),new(28,28)),false);
            var msg=Zh?(lit?(TraditionalText?"查看貨物":"查看货物"):(TraditionalText?"旅商 · 千問":"旅商 · 千问")):(lit?"Browse":"Qwen");
            Print(c,center+new Vector2(14,0),msg,23,129,Linen,!Zh);
        },false,12);
    }
    // Points are given on the full 1672 x 941 arrival plate. Use the same
    // plane for the serving edge, contact with the ledger and the hit area.
    static Vector2 ArrivalPoint(Vector2 size,float x,float y)=>
        new(x*size.X/1672f,74+y*(size.Y-74)/941f);

    static void FitQwenCounter(Lease owner,Control scene,Control button){
        var original=button.GetRect();
        var applied=original;
        void Align(){
            if(!owner.Active||!Live(scene)||!Live(button)||scene.Size.X<1000||scene.Size.Y<600)return;
            var start=ArrivalPoint(scene.Size,965,256).Round();
            var end=ArrivalPoint(scene.Size,1342,686).Round();
            button.Size=end-start;button.Position=start;
            applied=button.GetRect();
        }
        scene.Resized+=Align;
        owner.Retain(()=>{
            if(GodotObject.IsInstanceValid(scene))scene.Resized-=Align;
            if(!GodotObject.IsInstanceValid(button))return;
            bool pos=button.Position.IsEqualApprox(applied.Position);
            if(button.Size.IsEqualApprox(applied.Size))button.Size=original.Size;
            if(pos)button.Position=original.Position;
        });
        Align();
    }
    static void GuestKeeper(Lease skin,Control button,CanvasItem native){
        var portrait=Texture("keeper");
        var shop=skin.Host.GetNodeOrNull<NMerchantInventory>("Inventory");
        var mood=shop!=null?PerformanceOf(shop):null;
        Stow(skin,native);
        var sprite=skin.Layer(button,(c,s)=>{
            bool hot=AtInk(button);
            var floor=new Vector2(s.X*.5f,s.Y-3);
            var dim=portrait.GetSize()*(s.Y*.84f/portrait.GetSize().Y);
            Contact(c,floor-new Vector2(0,10),new(121,22),0,Col("08041cc9"));
            if(hot)Contact(c,floor-new Vector2(0,126),new(194,167),0,Col("ffbc663e"));
            var bounds=new Rect2(floor-new Vector2(dim.X/2,dim.Y),dim);
            if(mood!=null)QwenPuppet.Seated(c,bounds,portrait,mood.At(Soft,false,hot),hot);
            else c.DrawTextureRect(portrait,bounds,false);
        },false,false,button);
        if(sprite!=null&&shop!=null)QwenPuppet.WatchGuest(skin,sprite,shop);
        if(sprite!=null){sprite.Name="AstraGuestKeeper";sprite.TextureFilter=CanvasItem.TextureFilterEnum.LinearWithMipmaps;}
    }
    // Preserve the game-owned descendants. Each parent carries its price,
    // focus reticle, hover animation and actual hit target together.
    const float CabinetOffset=272;
    static void ArrangeCabinet(Lease owner,Control tray){
        void Shift(Control? node,Vector2 delta){
            if(node==null)return;
            var original=node.Position;
            node.Position=original+delta;
            var applied=node.Position;
            owner.Retain(()=>{
                if(!GodotObject.IsInstanceValid(node))return;
                // The back button is tweened horizontally, even during close.
                var live=node.Position;
                if(delta.X!=0&&Mathf.IsEqualApprox(live.X,applied.X))live.X=original.X;
                if(delta.Y!=0&&Mathf.IsEqualApprox(live.Y,applied.Y))live.Y=original.Y;
                node.Position=live;
            });
        }
        foreach(string name in new[]{"CharacterCards","ColorlessCards","Relics","Potions","MerchantCardRemoval"}){
            var row=tray.GetNodeOrNull<Control>(name);
            if(row==null)continue;
            Shift(row,new(CabinetOffset-(name=="MerchantCardRemoval"?21:0),0));
            if(name is not ("CharacterCards" or "ColorlessCards"))continue;
            var cards=row.GetChildren().OfType<NMerchantSlot>().OrderBy(n=>n.Position.X).ToArray();
            // Keep the original artwork and hit sizes. A narrower pitch
            // leaves space for the sale tag even when an outer card grows.
            if(name=="CharacterCards"&&cards.Length==5)
                for(int i=0;i<5;i++)Shift(cards[i],new((2-i)*19,0));
            if(name=="ColorlessCards"&&cards.Length==2){
                Shift(cards[0],new(22,0));Shift(cards[1],new(-9,0));
            }
        }
        if(owner.Host.GetNodeOrNull<Control>("BackButton") is not {} back)return;
        // The game's entrance tween writes the original Y as well as X.
        // Observe that native Y, change only the vertical coordinate, and
        // return it on opt-out. Leave the live horizontal slide untouched.
        float originalY=back.Position.Y;
        const float footerY=873;
        void PlaceBack(){
            if(!owner.Active||!Live(back)||!back.IsVisibleInTree())return;
            var p=back.Position;
            if(Mathf.IsEqualApprox(p.Y,footerY))return;
            originalY=p.Y;
            back.Position=new(p.X,footerY);
        }
        RenderingServer.FramePreDraw+=PlaceBack;
        owner.Retain(()=>{
            RenderingServer.FramePreDraw-=PlaceBack;
            if(GodotObject.IsInstanceValid(back)&&Mathf.IsEqualApprox(back.Position.Y,footerY))
                back.Position=new(back.Position.X,originalY);
        });
        PlaceBack();
    }
    static void Shop(Lease skin){
        var root=skin.Host;
        var tray=root.GetNodeOrNull<Control>("SlotsContainer");
        if(tray==null)return;
        // The shopkeeper watches from the left. A price marker takes over
        // pointing, leaving the artwork, costs and native tooltips unobstructed.
        bool qwen=AstraSettings.Current.ThemeMerchant;
        if(qwen){
            Stow(skin,root.GetNodeOrNull<CanvasItem>("MerchantHandContainer"));
            // The alternate merchant mod can attach its own independent
            // illustration above the tray. Restore it when that merchant owns it.
            StowArrival(skin,root,"MerchantInventoryLeg");
        }
        // On an unthemed shelf, keep the original layout intact. The seated
        // figure belongs in the room and is never miniaturised on the rug.
        if(qwen&&root is NMerchantInventory active)PerformanceOf(active).Watch(skin,active);
        if(!AstraSettings.Current.ThemeShop)return;
        if(qwen)ArrangeCabinet(skin,tray);
        if(qwen&&root.GetNodeOrNull<Control>("Dialogue/DialogueBox/MarginContainer") is {} speech&&tree!=null){
            Stow(skin,root.GetNodeOrNull<CanvasItem>("Dialogue/DialogueBox/Bubble"));
            var source=tree;
            var home=speech.Position;
            void Place(){
                if(!skin.Active||!Live(speech)||!Live(tray)||!speech.IsVisibleInTree())return;
                var desired=tray.GetGlobalTransform()*new Vector2(216,850);
                var delta=desired-(speech.GetGlobalTransform()*(speech.Size*.5f));
                if(delta.LengthSquared()>.04f)speech.GlobalPosition+=delta;
            }
            source.ProcessFrame+=Place;
            skin.Retain(()=>{
                source.ProcessFrame-=Place;
                if(GodotObject.IsInstanceValid(speech))speech.Position=home;
            });
            skin.Layer(speech,(c,s)=>Rail(c,new Rect2(-4,0,s.X+8,s.Y),Col("0e1c36f4"),Alpha(Trim,.82f),14));
        }
        var art=skin.Layer(tray,(c,s)=>{
            // The booth and the goods travel with the inventory. Only the
            // merchandise is offset, so the counter has its own left column.
            var middle=s.X*.482f;
            var x=middle+(qwen?CabinetOffset:0);
            c.DrawTextureRect(Texture(qwen?"purser":"exchange"),new Rect2(middle-961,-4,1922,1008),false);
            var title=qwen?(Zh?(TraditionalText?"千問的商店":"千问的商店"):"Qwen’s Shop"):(Zh?"星 海 旅 商":"Skyfarer's Market");
            Print(c,new(x,84),title,Zh?43:41,540,Linen,!Zh);
            Keel(c,new(x,129),174,Trim);
            Line(c,x-604,508,x+620,508,Col("dcbb7866"),1.65f);
        },true);
        if(art!=null)art.Name=qwen?"AstraQwenCounter":"AstraOpenCounter";
        if(qwen&&art!=null&&root is NMerchantInventory shop)QwenPuppet.Attach(skin,art,shop,true);
        var offers=new List<(NMerchantSlot slot,Control hit,Control cost,Label label)>();
        foreach(var item in tray.FindChildren("*","Control",true,false).OfType<NMerchantSlot>()){
            var cost=item.GetNodeOrNull<Control>("Cost");
            var label=cost?.GetNodeOrNull<Label>("CostLabel");
            var hit=item.GetNodeOrNull<Control>("Hitbox");
            if(cost==null||label==null||hit==null)continue;
            offers.Add((item,hit,cost,label));
            bool small=item is NMerchantRelic or NMerchantPotion;
            skin.Layer(item,(c,s)=>{
                if(!Live(cost)||!cost.Visible)return;
                bool hot=AtInk(hit);
                if(small){
                    c.DrawCircle(new(0,-5),42,Col("090e1cb8"));
                    c.DrawArc(new(0,-5),43,0,Mathf.Tau,40,Alpha(hot?Trim:Pewter,hot?.95f:.27f),hot?2.4f:1.4f,true);
                }else if(hot){
                    Light(c,Vector2.Zero,162,Trim,.24f);
                }
                var p=cost.Position+cost.Size*.5f;
                float w=Mathf.Clamp(label.Size.X+69,101,small?135:182);
                Rail(c,new Rect2(p-new Vector2(w*.5f,21),new Vector2(w,42)),
                    hot?Col("39303d"):Col("0c1630db"),hot?Trim:Col("b898653f"),9);
            },false,true,hit);
        }
        Animated(skin,art,(c,s,t)=>{
            var x=s.X*.482f+(qwen?CabinetOffset:0);
            if(!Soft)Light(c,qwen?new Vector2(-36,117):new Vector2(x-685,123),128,Col("ffc484"),.075f+.058f*Wave(t*2.25f));
            var hero=LocalHero();
            if(hero==null)return;
            foreach(var item in offers){
                if(!Live(item.slot)||!Live(item.cost)||!Live(item.label)||!item.cost.IsVisibleInTree()||!AtInk(item.hit))continue;
                // Read the displayed price after discounts. A non-numeric mod
                // currency or an unavailable label gets no invented estimate.
                var cost=item.label.Text.Trim();
                if(!int.TryParse(cost,out var price)||price<0)continue;
                long balance=(long)hero.Gold-price;
                string prompt=TraditionalText?(balance>=0?$"購後餘額   {balance}":$"還差   {-balance}"):
                    Zh?(balance>=0?$"购后余额   {balance}":$"还差   {-balance}"):
                    (balance>=0?$"After purchase   {balance}":$"Short by   {-balance}");
                // In taller windows the caption sits below the cabinet. Only relocate a colliding price.
                var badge=new Vector2(x,qwen?913:880);
                if(qwen&&VoiceSystem.ShopCaptionTop is var top&&float.IsFinite(top)){
                    var canvas=c.GetGlobalTransformWithCanvas();
                    if((canvas*(badge+new Vector2(0,40))).Y>top){
                        badge=new Vector2(216,850);
                        if(root.GetNodeOrNull<Control>("BackButton") is {} back&&back.IsVisibleInTree()){
                            var bounds=back.GetGlobalTransformWithCanvas()*new Rect2(Vector2.Zero,back.Size);
                            float safeLeft=(canvas.AffineInverse()*bounds.End).X+9;
                            if(safeLeft>badge.X-168)badge=new Vector2(Mathf.Clamp(safeLeft+168,216,300),923);
                        }
                    }
                }
                Rail(c,new Rect2(badge-new Vector2(168,28),new Vector2(336,56)),Col("0b142ee8"),Col("cfb47a9c"),13);
                Tool(c,1,badge-new Vector2(130,0),17,Linen);
                Print(c,badge+new Vector2(13,0),prompt,24,251,balance>=0?Linen:Col("ffb39c"),!Zh);
                c.SetMeta("voyage_balance",balance);
                return;
            }
            if(c.HasMeta("voyage_balance"))c.RemoveMeta("voyage_balance");
        },false,20);
    }
}
