using Godot;
using MegaCrit.Sts2.Core.Nodes.Relics;
namespace AstraRegent;

internal static partial class MoonInterface
{
    // Keep the game's scroll container and all keyboard / controller targets.
    // Only the column's parent is offset, and that offset belongs to the lease.
    static void RewardList(Lease skin){
        var root=skin.Host;
        var mask=root.GetNodeOrNull<Control>("Rewards/RewardContainerMask");
        var list=mask?.GetNodeOrNull<Control>("RewardsContainer");
        if(mask==null||list==null)return;
        var body=root.GetNodeOrNull<Control>("Rewards/Background");
        var title=body?.GetNodeOrNull<Control>("Banner");
        var heading=title?.GetNodeOrNull<Control>("HeaderLabel");
        // Replace the opaque mask with a pure scissor. Keep the same area
        // and leave scroll, focus and item lifetime to the game's container.
        var oldMode=mask.ClipChildren;var oldClip=mask.ClipContents;
        mask.ClipChildren=CanvasItem.ClipChildrenMode.Disabled;
        mask.ClipContents=true;
        skin.Tint(mask,Colors.Transparent);
        skin.Retain(()=>{
            if(!GodotObject.IsInstanceValid(mask))return;
            if(mask.ClipChildren==CanvasItem.ClipChildrenMode.Disabled)mask.ClipChildren=oldMode;
            if(mask.ClipContents)mask.ClipContents=oldClip;
        });
        skin.Tint(body,Colors.Transparent);
        skin.Tint(title,Colors.Transparent);
        skin.ColorText(heading,Linen);
        if(heading!=null)Anchor(skin,heading,heading.Position+new Vector2(0,29));
        bool split=ChestPreview.Fits(root)&&mask.Size.X<=565;
        // A relic may open a native 360 px tooltip against the left of its row.
        // Leave a gutter for that tooltip between the object and the list.
        if(split){
            Anchor(skin,mask,mask.Position+new Vector2(322,0));
            if(root.GetNodeOrNull<Control>("Rewards/Scrollbar") is {} scrollbar){
                Anchor(skin,scrollbar,scrollbar.Position+new Vector2(310,0));
                foreach(var end in new[]{"TrackTop","TrackBot"})
                    skin.Tint(scrollbar.GetNodeOrNull<CanvasItem>(end),Colors.Transparent);
                skin.Layer(scrollbar.GetNodeOrNull<Control>("TrackBody"),(c,s)=>{
                    Line(c,s.X*.5f,0,s.X*.5f,s.Y,Col("c9b2a475"),3);
                },true);
                var knob=scrollbar.GetNodeOrNull<Control>("Handle");
                skin.Layer(knob,(c,s)=>{
                    var center=s*.5f;
                    Rail(c,new Rect2(center-new Vector2(9,24),new(18,48)),Col("28314c"),Trim,6);
                    Rivet(c,center,AtInk(knob)?6:4,Linen);
                },true,true,knob);
            }
        }
        var art=skin.Layer(root,(c,s)=>{
            Plate(c,s,"cache",Col("eadfe8"),67);
            if(split)ChestPreview.Rule(c,s);
            Keel(c,new(s.X*.5f,327),112,Trim);
        });
        if(art!=null)art.Name="AstraRewardChest";
        if(!split)return;
        Control? focus=null;
        ChestPreview.Picture? preview=null;
        float start=0;
        Animated(skin,art,(c,s,t)=>{
            if(!Live(list))return;
            Control? first=null,over=null,selected=null;
            var hit=list.GetViewport().GuiGetHoveredControl();
            var viewport=mask.GetGlobalTransformWithCanvas().AffineInverse();
            foreach(var child in list.GetChildren()){
                if(child is not Control slot||!slot.IsVisibleInTree()||slot.IsQueuedForDeletion()||slot.GetType().Name!="NRewardButton")continue;
                var y=(viewport*(slot.GetGlobalTransformWithCanvas()*(slot.Size*.5f))).Y;
                if(y<0||y>mask.Size.Y)continue;
                first??=slot;
                if(slot.HasFocus())selected=slot;
                if(hit==slot||hit!=null&&slot.IsAncestorOf(hit)){over=slot;break;}
            }
            var next=over??selected??first;
            if(next==null){focus=null;return;}
            var label=next.GetNodeOrNull<RichTextLabel>("LabelContainer/Label");
            string name=label?.GetParsedText().Trim()??"";
            if(next!=focus||preview==null||name!=preview.Caption){
                focus=next;start=t;preview=ChestPreview.Picture.ForRow(next,name);
            }
            preview.Draw(c,s,t,start);
        },false,Soft?10:24);
    }
    static void RewardChoice(Lease skin){
        var row=skin.Host;
        skin.Layer(row.GetNodeOrNull<Control>("Background"),(c,s)=>{
            ChestPreview.Row(c,new Rect2(Vector2.Zero,s),AtInk(row));
        },true,true,row);
        skin.ColorText(row.GetNodeOrNull<Control>("LabelContainer/Label"),Linen);
    }
    static void Hold(Lease skin){
        var room=skin.Host;
        var bg=room.GetNodeOrNull<Control>("ColorRect");
        var chest=room.GetNodeOrNull<Control>("Chest");
        var collection=room.GetNodeOrNull<Control>("RelicCollection");
        var visual=chest?.GetNodeOrNull<CanvasItem>("ChestVisual");
        if(bg==null||chest==null||collection==null||visual==null)return;
        var lid=Texture("vault");var velvet=Texture("cache");
        Stow(skin,visual);
        // Replace the underlay as soon as the original room has actually opened.
        // Even an early skip must reveal the real reward surface, not the sealed plate.
        bool opened=false;
        var lamp=skin.Layer(bg,(c,s)=>{
            if(opened)VaultLid.RewardSheet(c,s,velvet);
            else c.DrawTextureRect(lid,new Rect2(0,78,s.X,s.Y-78),false);
        },true);
        void SyncCollection(){
            if(opened||!Live(collection)||!collection.IsVisibleInTree())return;
            opened=true;
            if(Live(lamp))lamp!.QueueRedraw();
        }
        collection.VisibilityChanged+=SyncCollection;
        skin.Retain(()=>{if(GodotObject.IsInstanceValid(collection))collection.VisibilityChanged-=SyncCollection;});
        SyncCollection();
        var contents=ChestPreview.Solo.Watch(skin,collection);
        VaultLid.Attach(skin,collection,lid,velvet);
        Animated(skin,lamp,(c,s,t)=>{
            SyncCollection();
            if(opened){contents?.Paint(c,s,t,1);return;}
            float glow=AtInk(chest)?.42f:.085f;
            Light(c,new(s.X*.463f,78+(s.Y-78)*.553f),96,Col("dc99fe"),glow);
            if(!Soft)Light(c,new(s.X*.17f,78+(s.Y-78)*.29f),127,Col("ffbd74"),.16f+.055f*Wave(t*2.2f));
        },false,24);
    }
    static void AtTreasure(Lease skin){
        var item=skin.Host;
        skin.Layer(item,(c,s)=>{
            var p=s/2;
            float r=Math.Max(48,Math.Min(s.X,s.Y)*.56f);
            bool hit=AtInk(item);
            Light(c,p,2.2f*r,Col("08152a"),.96f);
            c.DrawCircle(p,r*.92f,Col("0b1632b0"));
            Light(c,p,2.4f*r,Foam,hit?.38f:.19f);
            c.DrawArc(p,r,.25f,Mathf.Pi-.25f,38,hit?Linen:Trim,1.7f,true);
            c.DrawArc(p,r*1.12f,1.07f,2.07f,18,Trim,1.7f,true);
            // One seat leaves room under the shelf. In co-op this space
            // belongs to votes. Preserve the normal hover box in both modes.
            if(!hit&&run?.Players.Count==1&&item.GetNodeOrNull<NRelic>("Relic")?.Model is {} model){
                var label=model.Title.GetFormattedText();
                if(label.Length is >0 and <64)Print(c,p+new Vector2(0,r+89),label,38,500,Linen,!Zh);
            }
        },false,true,item);
    }
    static void ClearPrint(Lease skin,params TextureRect?[] parts){
        // The native slide animations reset SelfModulate. Exchange only
        // the textures and keep the geometry, controls and votes intact.
        var blanks=new Dictionary<Vector2I,ImageTexture>();
        foreach(var mesh in parts){
            if(mesh?.Texture is not {} old)continue;
            var size=(Vector2I)old.GetSize();
            if(size.X<=0||size.Y<=0||size.X>1024||size.Y>1024)continue;
            if(!blanks.TryGetValue(size,out var blank)){
                using var image=Image.CreateEmpty(size.X,size.Y,false,Image.Format.Rgba8);
                image.Fill(Colors.Transparent);
                blank=ImageTexture.CreateFromImage(image);
                blanks.Add(size,blank);
            }
            mesh.Texture=blank;
            skin.Retain(()=>{if(GodotObject.IsInstanceValid(mesh)&&mesh.Texture==blank)mesh.Texture=old;});
        }
    }
    static bool InsideCabin(Control node){
        for(var p=node.GetParent();p!=null;p=p.GetParent()){
            if(p.GetType().Name is "NDeckUpgradeSelectScreen" or "NDeckCardSelectScreen")return OnShore();
            if(p.GetType().Name is "NMerchantInventory" or "NMapScreen" or "NDeckViewScreen" or "NPauseMenu"
                or "NCardRewardSelectionScreen" or "NRewardsScreen" or "NRestSiteRoom" or "NTreasureRoom" or "NEventLayout")return true;
        }
        return false;
    }
    static bool ReturnToShip(Lease skin){
        var slot=skin.Host;
        if(!InsideCabin(slot)||slot.GetNodeOrNull<TextureRect>("Image") is not {} face
           ||face.GetNodeOrNull<TextureRect>("Icon") is not {} icon
           ||face.Texture?.ResourcePath.EndsWith("/back_button.tres")!=true
           ||icon.Texture?.ResourcePath.EndsWith("/back_button_arrow.tres")!=true)return false;
        ClearPrint(skin,face,icon,slot.GetNodeOrNull<TextureRect>("Shadow"),slot.GetNodeOrNull<TextureRect>("Outline"));
        skin.Layer(face,(c,s)=>{
            bool hot=AtInk(slot);
            var p=s*.5f;
            Rail(c,new Rect2(p-new Vector2(91,35),new(174,70)),hot?Col("344865"):Col("101d35ed"),hot?Linen:Trim,15);
            var tip=p-new Vector2(hot?41:36,0);
            c.DrawPolyline(new[]{tip+new Vector2(2,-10),tip+new Vector2(-8,0),tip+new Vector2(2,10)},Trim,2.7f,true);
            Print(c,p+new Vector2(21,0),Zh?"返回":"Back",26,84,Linen,!Zh);
        },false,false,slot);
        return true;
    }
    static void PassageArrow(Lease skin){
        var slot=skin.Host;
        if(slot.GetNodeOrNull<TextureRect>("Image") is not {} face||face.Texture?.ResourcePath.EndsWith("/proceed_button.tres")!=true)return;
        ClearPrint(skin,face,face.GetNodeOrNull<TextureRect>("Shadow"),face.GetNodeOrNull<TextureRect>("Outline"));
        skin.Layer(face,(c,s)=>{
            bool hot=AtInk(slot);
            var plate=new Rect2(12,s.Y*.5f-36,s.X-38,72);
            Rail(c,plate,hot?Col("343052"):Col("121b31ed"),hot?Linen:Trim,16);
            var p=new Vector2(s.X-58,s.Y*.5f);
            c.DrawPolyline(new[]{p+new Vector2(-8,-10),p+new Vector2(3,0),p+new Vector2(-8,10)},Trim,3,true);
        },false,true,slot);
        skin.ColorText(face.GetNodeOrNull<Control>("Label"),Linen);
    }
}
