using Godot;
using MegaCrit.Sts2.Core.Entities.Merchant;
using MegaCrit.Sts2.Core.Nodes.Screens.Shops;
using System.Runtime.CompilerServices;

namespace AstraRegent;
internal static partial class MoonInterface
{
    // Per-shop state: the room and the counter share expressions but a sale
    // must never be replayed by a different room, player or theme.
    static readonly ConditionalWeakTable<NMerchantInventory,QwenPerformance> performances=new();
    static QwenPerformance PerformanceOf(NMerchantInventory shop)=>performances.GetValue(shop,_=>new QwenPerformance());

    sealed class QwenPerformance
    {
        internal enum Eyes { Open, Half, Blink, Happy }
        internal enum Lips { Rest, Soft, Laugh }
        internal readonly record struct Pose(Eyes Left, Eyes Right,Lips Mouth,float Breath,float Sway,
            float Bow,float Incline,float Arm,float Wrist,float Lean,float Tassel,int Receipt,float Age);
        static double Now=>Time.GetTicksMsec()*.001;
        double start=Now,paid=-100;
        bool wink,waiting;
        internal bool LastWasPotion=>wink;
        float lean,angle,velocity;
        double last;
        int receipt;
        readonly HashSet<MerchantEntry> watched=new();
        MerchantInventory? bound;
        bool open;
        void Clear(){
            foreach(var item in watched)item.PurchaseCompleted-=Complete;
            watched.Clear();
            bound=null;open=false;waiting=false;
        }
        void Complete(PurchaseStatus status,MerchantEntry item){
            if(status!=PurchaseStatus.Success||!watched.Contains(item)||bound==null||
               item.Player!=bound.Player||item.Player!=LocalHero())return;
            receipt++;
            wink=item is MerchantPotionEntry;
            waiting=!AstraSettings.Current.ThemeShop;
            paid=waiting?-100:Now;
        }
        internal void Watch(Lease owner,NMerchantInventory shop){
            if(tree==null)return;
            var source=tree;
            void Refresh(){
                if(!owner.Active||!Live(shop))return;
                var inventory=shop.Inventory;
                bool showing=shop.IsOpen;
                if(ReferenceEquals(inventory,bound)&&open==showing)return;
                if(!ReferenceEquals(inventory,bound)){
                    Clear();bound=inventory;paid=-100;receipt=0;start=Now;
                }
                open=showing;
                if(!showing){
                    // With the default rug, the only view of Qwen is in
                    // the room. Let the rug slide away before thanking.
                    if(waiting){paid=Now+.32;waiting=false;}
                    return;
                }
                if(inventory==null)return;
                // Entries keep ownership of purchasing, discounts, restocks
                // and networking. We listen to their completed result only.
                foreach(var item in inventory.AllEntries)
                    if(item!=null&&watched.Add(item))item.PurchaseCompleted+=Complete;
            }
            source.ProcessFrame+=Refresh;
            owner.Retain(()=>{source.ProcessFrame-=Refresh;Clear();paid=-100;receipt=0;});
            Refresh();
        }

        static float Ease(float a,float b,float t){
            float v=Mathf.Clamp((t-a)/(b-a),0f,1f);
            return v*v*(3-2*v);
        }
        static float Rise(float t,float a,float b,float c,float d)=>Ease(a,b,t)*(1-Ease(c,d,t));
        static float Wiggle(float t)=>Mathf.Sin(t);
        static Eyes Blink(float u)=>u<0||u>.185f?Eyes.Open:u<.04f||u>.123f?Eyes.Half:Eyes.Blink;
        internal Pose At(bool soft,bool near,bool hover){
            double now=Now;
            float age=(float)(now-paid),time=(float)((now-start)%4096);
            float cycle=time%12.8f;
            float blink=cycle>=10.75f?cycle-10.75f:cycle>=6.30f?cycle-6.30f:cycle-2.75f;
            var left=Blink(blink);var right=left;
            var mouth=Lips.Rest;
            bool reaction=age>=0&&age<1.88f;
            if(reaction){
                left=right=Eyes.Open;
                if(age<.065f)left=right=Eyes.Half;
                else if(age<1.07f){
                    left=Eyes.Happy;
                    right=wink?Eyes.Open:Eyes.Happy;
                }else if(age<1.14f)left=right=Eyes.Half;
                if(age<.1f)mouth=Lips.Soft;
                else if(age<.52f)mouth=Lips.Laugh;
                else if(age<.7f)mouth=Lips.Soft;
                else if(age<1.03f)mouth=Lips.Laugh;
                else if(age<1.42f)mouth=Lips.Soft;
            }
            // The waist leads the greeting. Head, elbow and wrist settle
            // in turn; they have separate rotations and keep their lengths.
            float live=soft?0f:1f;
            float breath=live*(3.8f*Wiggle(time*1.54f)+.7f*Wiggle(time*3.08f-.6f));
            float sway=live*(.34f*Wiggle(time*1.17f-.7f)+.15f*Wiggle(time*.7f));
            float bow=live*(Rise(age,.035f,.38f,.41f,1.04f)-.14f*Rise(age,.84f,1.1f,1.16f,1.53f));
            float tilt=live*(.46f*Wiggle(time*1.24f)+2.05f*Rise(age,0,.34f,.52f,1.42f));
            float arm=live*(1.37f*Wiggle(time*1.68f-.44f)-3.6f*Rise(age,.09f,.45f,.57f,1.25f));
            float wrist=live*(2.1f*Wiggle(time*1.68f-.98f)+5.4f*Rise(age,.15f,.49f,.63f,1.37f)
                -.83f*Rise(age,1.25f,1.44f,1.53f,1.88f));
            float dt=Mathf.Clamp((float)(now-last),0,.085f);last=now;
            lean=Mathf.Lerp(lean,live*(!near&&hover?.8f:0),1-Mathf.Exp(-dt*10));
            // Damped pendulum at the hat. Small, bounded integration steps
            // keep the response stable on a low refresh rate or after a pause.
            float target=live*(-2.3f*Wiggle(time*1.6f)-6.2f*bow-lean*2f);
            while(dt>0){
                float h=Mathf.Min(1/120f,dt);
                velocity+=(97*(target-angle)-9.6f*velocity)*h;
                angle+=velocity*h;dt-=h;
            }
            return new Pose(left,right,mouth,breath,sway,bow,tilt,arm,wrist,lean,angle*live,receipt,age);
        }
    }
}
