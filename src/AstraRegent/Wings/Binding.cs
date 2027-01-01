using Godot;
using System.Runtime.CompilerServices;
using MegaCrit.Sts2.Core.Combat;
using MegaCrit.Sts2.Core.Context;
using MegaCrit.Sts2.Core.Entities.Creatures;
using MegaCrit.Sts2.Core.Entities.Players;
using MegaCrit.Sts2.Core.Models;
using MegaCrit.Sts2.Core.Models.Characters;
using MegaCrit.Sts2.Core.Nodes.Cards.Holders;
using MegaCrit.Sts2.Core.Nodes.Combat;
using MegaCrit.Sts2.Core.Nodes.Rooms;
using MegaCrit.Sts2.Core.Saves;
using MegaCrit.Sts2.Core.Settings;
using static System.MathF;

namespace AstraRegent;

// The local combat state owns the resource. Nothing here spends, gains,
// predicts or saves Stars, and no extra messages go over multiplayer.
internal sealed partial class AstralWings
{
    sealed class Battle{
        public bool Opened;
        public int Openings;
    }
    static readonly ConditionalWeakTable<object,Battle> battles=new();
    static readonly ConditionalWeakTable<Node,AstralWings> bound=new();
    static readonly bool QA=System.Environment.GetEnvironmentVariable("ASTRA_WINGS_QA")=="capture";
    readonly NCreature node;
    readonly Creature entity;
    readonly Node director;
    readonly Player player;
    readonly Wing[] wings=[new(+1),new(-1)];
    Node2D? rear,relay;
    SceneTree? tree;
    PlayerCombatState? counter;
    object? encounter;
    Battle? memory;
    bool failed,active,displayed,watch,impulse,pending;
    Vector2 seatedHand;bool handReady;
    float time,age=10f,firstAge=10f,stance,effort,focusAge;
    int balance=-1,last,preview,quality,peak,legitEvents;
    bool soft;
    Vector2 palm,centre;
    float scale;
    string body="Classic";
    CardModel? considering;
    static bool Valid(GodotObject? o)=>o!=null&&GodotObject.IsInstanceValid(o);
    internal static void Attach(NCreature creature,Creature hero,Node director){
        try{
            if(hero.Player is not {Character: Regent} p||bound.TryGetValue(director,out _))return;
            var effect=new AstralWings(creature,hero,director,p);
            bound.Add(director,effect);
            director.TreeEntered+=effect.Enter;
            director.TreeExiting+=effect.Exit;
            if(director.IsInsideTree())effect.Enter();
        }catch(Exception e){GD.PushWarning("Astra Star Wings bind "+e.Message);}
    }
    AstralWings(NCreature n,Creature c,Node d,Player p){node=n;entity=c;director=d;player=p;}
    void Enter(){
        if(tree!=null||failed)return;
        tree=director.GetTree();
        if(tree!=null)tree.ProcessFrame+=Tick;
    }
    void Unsubscribe(){
        if(counter!=null){counter.StarsChanged-=Changed;counter=null;}
        encounter=null;memory=null;
    }
    void Exit(){
        if(Valid(tree))tree!.ProcessFrame-=Tick;
        tree=null;Unsubscribe();
        if(Valid(rear)){rear!.Draw-=DrawRear;rear.Hide();if(!rear.IsQueuedForDeletion())rear.QueueFree();}
        if(Valid(relay)){relay!.Draw-=DrawHand;relay.Hide();if(!relay.IsQueuedForDeletion())relay.QueueFree();}
        rear=relay=null;active=displayed=false;balance=-1;considering=null;
    }
    void Fault(Exception e){
        if(failed)return;
        failed=true;
        if(Valid(rear))rear!.Hide();
        if(Valid(relay))relay!.Hide();
        GD.PushWarning("Astra Star Wings stopped: "+e.GetType().Name+" "+e.Message);
        if(Valid(tree))tree!.ProcessFrame-=Tick;
        tree=null;Unsubscribe();
    }
    void Changed(int previous,int current){
        // Events can arrive before the renderer has started or more than once
        // inside a single frame. The live property is the source of truth.
        if(counter==null)return;
        legitEvents++;
        if(!watch)return;
        peak=Math.Max(peak,Math.Max(0,counter.Stars));
        // Some gain commands settle after ProcessFrame. Sample once more before
        // drawing, coalescing events in the same command and never advancing time.
        if(!pending){pending=true;Callable.From(LateCount).CallDeferred();}
    }
    void LateCount(){
        pending=false;
        if(failed||!active||counter==null||counter.Stars==balance)return;
        try{Step(true);}catch(Exception e){Fault(e);}
    }
    void BindBalance(PlayerCombatState pc,object room){
        if(counter==pc&&ReferenceEquals(room,encounter))return;
        Unsubscribe();
        memory=battles.GetValue(room,_=>new Battle());
        encounter=room;counter=pc;
        counter.StarsChanged+=Changed;
        balance=-1;last=preview=peak=legitEvents=0;
        age=firstAge=10;time=0;active=displayed=watch=false;considering=null;
    }
    void Mount(Node2D actor,Node2D spine){
        if(Valid(rear))return;
        // Insert only in the character's own branch. The wing drawing is
        // behind both the original Spine renderer and the custom model.
        rear=new Node2D{Name="AstraStarWings",Visible=false,TextureFilter=CanvasItem.TextureFilterEnum.LinearWithMipmaps};
        relay=new Node2D{Name="AstraStarReturn",Visible=false};
        rear.Draw+=DrawRear;relay.Draw+=DrawHand;
        actor.AddChild(rear);
        actor.MoveChild(rear,Math.Min(spine.GetIndex(),actor.GetNodeOrNull<Node2D>("AstraFxLayer")?.GetIndex()??spine.GetIndex()));
        actor.AddChild(relay);
        if(QA)rear.SetMeta("astral_qa",true);
    }
    void Hide(){
        if(displayed||active){
            if(Valid(rear))rear!.Hide();
            if(Valid(relay))relay!.Hide();
        }
        watch=false;active=displayed=handReady=false;preview=peak=0;age=firstAge=10f;considering=null;
    }
    void ReadBalance(int n,bool visible){
        if(!visible){
            if(n>=12&&memory!=null)memory.Opened=true;
            balance=last=n;peak=0;return;
        }
        if(!active||balance<0){
            age=firstAge=10f;last=balance=n;preview=0;
        }else if(n!=balance){
            last=balance;balance=n;age=.0f;preview=0;considering=null;
        }
        if(memory!=null&&!memory.Opened&&Math.Max(peak,n)>=12){
            memory.Opened=true;
            if(n>=12){firstAge=0;memory.Openings++;}
        }
        if(n<12)firstAge=10;
        peak=0;
    }
    void ProbeHover(float elapsed){
        if(balance<=0||!active||counter==null){preview=0;considering=null;return;}
        focusAge-=elapsed;
        if(focusAge>0)return;
        focusAge=.046f;
        var vp=director.GetViewport();
        CardModel? selected=null;
        for(Node? n=vp.GuiGetHoveredControl();Valid(n);n=n!.GetParent()){
            if(n is NHandCardHolder holder){selected=holder.CardModel;break;}
        }
        var hand=NPlayerHand.Instance;
        if(hand==null||hand.IsInCardSelection){preview=0;considering=null;return;}
        if(selected==null&&hand.FocusedHolder is {} focused&&Valid(focused)&&focused.IsVisibleInTree()&&!focused.InSelectMode)selected=focused.CardModel;
        if(selected==null&&hand.InCardPlay)selected=considering;
        if(selected==null||selected.Owner!=player||!counter.Hand.Cards.Contains(selected)){
            considering=null;preview=0;return;
        }
        considering=selected;
        try{preview=selected.HasStarCostX?balance:Math.Clamp(selected.GetStarCostWithModifiers(),0,balance);}
        catch{preview=0;considering=null;}
    }
    void Locate(Node2D actor,Node2D source,float dt){
        Transform2D view=actor.GetGlobalTransformWithCanvas();
        var anchor=view*new Vector2(-28,-266);
        var hand=view*new Vector2(64,-189);
        float zoom=Math.Clamp(view.X.Length()/.90f,.42f,1.29f);
        float cant=0,flow=0,front=0,alpha=1;
        var rig=director.Get("_moon").AsGodotObject() as Node2D;
        if(Valid(rig)&&rig!.IsVisibleInTree()){
            var xf=rig.GetGlobalTransformWithCanvas();
            body="Moon";
            var belly=rig.Get("belly").AsVector2();
            var k=rig.Get("size_k").AsSingle();
            var lean=rig.Get("lean").AsSingle();
            zoom=Math.Clamp(xf.Y.Length()/.3223f,.42f,1.26f);
            var air=Clamp01(rig.Get("lift").AsSingle());
            // Compare the original 2560 plate scaled to 1920 with the
            // current camera. The 04 (455,505) shoulder is (457,559) here.
            // The heel, hair, shoulders and hand are not screen-locked.
            anchor=xf*(belly+new Vector2(-86+47*air,-131+43*air).Rotated(lean)*k);
            front=air*.73f;
            zoom*=.90f;
            // Edict switches from the suspended cel to the seated cel
            // inside a short fully dissolved interval. Hide only the
            // light during that cut, never clear the resource history.
            if(rig.Get("_edict").AsBool()){
                var dust=Clamp01(rig.Get("_edict_cut").AsSingle());
                var rise=Clamp01(rig.Get("_edict_high").AsSingle());
                var fade=Clamp01((dust-.035f)/.84f);
                alpha=(1-.26f*rise)*(1-fade*fade*(3-2*fade));
            }
            var finger=rig.Get("fingers").AsTransform2D();
            var support=rig.Get("resting").AsTransform2D();
            var move=rig.Get("action").AsString();
            var casting=move is "seven_stars" or "devastate" or "know_thy_place" or "strike_regent" or "gamma_blast";
            var mark=casting?finger*new Vector2(65,10):support*new Vector2(47,4);
            if(air>.05f||rig.Get("pose").AsString()!="seat"){
                mark=belly+new Vector2(168,-157)*k;
                flow=air;
            }
            if(handReady)seatedHand=seatedHand.Lerp(mark,1-Exp(-dt*24));
            else seatedHand=mark;
            handReady=true;
            hand=xf*seatedHand;
            cant=Math.Clamp(lean*.52f,-.115f,.115f);
        }else{
            body="Classic";
            var xf=source.GetGlobalTransformWithCanvas();
            anchor=xf*new Vector2(11,-739);
            front=1;handReady=false;
            hand=xf*new Vector2(223,-713);
            zoom=.84f*Math.Clamp(xf.Y.Length()/.261f,.42f,1.29f);
        }
        if(!hand.IsFinite()||!anchor.IsFinite())return;
        var size=director.GetViewport().GetVisibleRect().Size;
        var multi=director.Get("_party_size").AsInt32()>1;
        var raw=zoom*(multi?.63f:1f);
        // Reserve a safety margin even at the widest span and during flight.
        var safe=MathF.Min((anchor.X-23)/414f,(anchor.Y-MathF.Max(68,size.Y*.09f))/386f);
        safe=MathF.Min(safe,(size.X-anchor.X-20)/304f);
        float wanted=Math.Clamp(MathF.Min(raw,safe),.23f,1.28f);
        if(!displayed){scale=wanted;stance=front;effort=flow;}
        else{
            scale=MathF.Min(wanted,Mix(scale,wanted,1-Exp(-dt*12)));
            stance=Mix(stance,front,1-Exp(-dt*17));
            effort=Mix(effort,flow,1-Exp(-dt*9));
        }
        centre=anchor;
        var plane=new Transform2D(cant,Vector2.One*scale,0,centre);
        var xfLocal=view.AffineInverse()*plane;
        rear!.Transform=xfLocal;relay!.Transform=xfLocal;
        var opacity=new Color(1f,1f,1f,alpha);
        if(rear.Modulate!=opacity)rear.Modulate=relay.Modulate=opacity;
        palm=plane.AffineInverse()*hand;
        if(palm.Length()>510)palm=new Vector2(83,22);
    }
    void Tick(){
        try{Step();}catch(Exception e){Fault(e);}
    }
    void Step(bool late=false){
        if(!Valid(director)||!Valid(node)||!director.IsInsideTree()||node.IsQueuedForDeletion()){Hide();return;}
        var pc=player.PlayerCombatState;
        var encounterNow=entity.CombatState;
        if(pc==null||encounterNow==null||!LocalContext.IsMe(player)||director.Get("_party_remote").AsBool()||
           !CombatManager.Instance.IsInProgress||NCombatRoom.Instance?.GetCreatureNode(entity)!=node){
            Hide();return;
        }
        BindBalance(pc,encounterNow);
        var actor=node.Visuals;
        var spine=actor?.GetNodeOrNull<Node2D>("Visuals");
        if(actor==null||!Valid(spine)||!actor.IsInsideTree()||!director.Get("_model_applied").AsBool()){
            Hide();return;
        }
        if(!director.CanProcess())return;
        var settings=AstraSettings.Current;
        var enabled=settings.CharacterLayer&&settings.PresentationLayer&&settings.EnableCombatModel&&settings.EnableCardVfx&&
             settings.EnableAstralWings&&RegentSkin.ForPlayer(player)&&!entity.IsDead&&!director.Get("_dying").AsBool()&&
             !AstraKillShowPatch.IsTakeoverActive&&actor.IsVisibleInTree();
        var amount=Math.Max(0,pc.Stars);
        if(!enabled){
            ReadBalance(amount,false);Hide();return;
        }
        Mount(actor,spine!);
        float dt=late?0:Math.Clamp((float)director.GetProcessDeltaTime(),0,.084f);
        quality=Math.Clamp(settings.FxTier,0,2);
        if(settings.RegentFxCompat||director.Get("_party_size").AsInt32()>1)quality=0;
        impulse=SaveManager.Instance.PrefsSave.FastMode!=FastModeType.Instant;
        if(!impulse)quality=0;
        soft=quality==0;
        time=(time+dt)%7200f;age=Math.Min(15,age+dt);firstAge=Math.Min(15,firstAge+dt);
        ReadBalance(amount,true);
        active=watch=true;
        if(!impulse){last=balance;age=firstAge=10;}
        var pay=last>balance&&age<1.86f;
        if(balance<=0&&!pay){
            if(displayed){rear!.Hide();relay!.Hide();displayed=false;}
            if(QA){rear!.SetMeta("balance",0);rear.SetMeta("drawn",0);rear.SetMeta("openings",memory!.Openings);}
            return;
        }
        ProbeHover(dt);
        Locate(actor,spine!,dt);
        atlas??=new StarAtlas();
        Pose();
        rear!.Show();rear.QueueRedraw();displayed=true;
        relay!.Visible=pay&&age>.46f&&age<1.44f;
        if(relay.Visible)relay.QueueRedraw();
        if(QA){
            rear.SetMeta("balance",balance);rear.SetMeta("preview",preview);
            rear.SetMeta("pose",body);rear.SetMeta("openings",memory!.Openings);
            rear.SetMeta("events",legitEvents);rear.SetMeta("quality",quality);
            rear.SetMeta("palm",palm);rear.SetMeta("swipe",pay);
            rear.SetMeta("center",centre);rear.SetMeta("web",veil);rear.SetMeta("age",age);
            rear.SetMeta("first",firstAge);rear.SetMeta("samples",sampleCount);
        }
    }
}
