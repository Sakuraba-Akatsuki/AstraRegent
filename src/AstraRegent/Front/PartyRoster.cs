using Godot;
using MegaCrit.Sts2.Core.Multiplayer;
using MegaCrit.Sts2.Core.Multiplayer.Game;
using MegaCrit.Sts2.Core.Nodes.Multiplayer;
using MegaCrit.Sts2.Core.Nodes.Screens.CharacterSelect;

namespace AstraRegent;
internal static partial class MoonInterface
{
    sealed partial class ScopeSession
    {
        // Observe the game's lobby. Nothing here can send a command to another player,
        // choose a hero for them, start a run or call SetReady.
        const int PartyLimit=4;
        bool multiplayer,waiting,hasInvite;
        Control? board,teamInk,waitPanel,invite;
        NRemoteLobbyPlayerContainer? roster;
        FlowContainer? rosterList;
        readonly Member[] crew={new(),new(),new(),new()};
        readonly Dictionary<ulong,NRemoteLobbyPlayer> lookup=new();
        readonly Color[] ribbons={Col("ffdc99"),Col("9edbff"),Col("e7b3ff"),Col("89efd6")};
        readonly Color mint=Col("87efd0");
        int occupied,prepared;
        float nextCrew;
        Vector2 RoomHome=>custom?new(336,303):abyss?new(312,377):new(304,329);
        Vector2 RoomFocus=>custom?new(444,301):abyss?new(343,401):new(342,355);
        float FocusScale=>custom?.572f:.632f;
        float RoomScale=>custom?.41f:.458f;
        float rowWidth=>custom?343:421;
        float iconRadius=>custom?27:32;
        float cardH=>custom?79:87;
        Vector2 RowCenter(int i){
            if(custom)return new Vector2(254+(i%2)*368,819+95*(i/2));
            var y=abyss?286:213;
            float space=abyss?92:101;
            return new Vector2(568,y+i*space+(4-occupied)*(abyss?13:25));
        }
        string RosterPath=>custom?"LeftContainer/RemotePlayerContainer":"RemotePlayerContainer";
        sealed class Member{
            public ulong Id;
            public int Slot,Hero=-1;
            public bool Local,Leader,Ready,Lost,HasTexture;
            public string Display="",Role="",Key="";
            public float Pulse=-4;
            public Control? Portrait;
            public Texture2D? Texture;
            public NRemoteLobbyPlayer? Native;
        }
        bool HasParty()=>!daily&&LensLobby(page)?.NetService.Type is NetGameType.Host or NetGameType.Client;
        bool CrewCompatible(){
            var remote=Ctrl(RosterPath);
            if(!HasParty())return remote?.IsVisibleInTree()!=true;
            var lobby=LensLobby(page);
            if(lobby==null||!lobby.NetService.IsConnected||lobby.Players.Count is <1 or >PartyLimit)return false;
            return remote is NRemoteLobbyPlayerContainer panel&&panel.IsVisibleInTree()&&
                   panel.GetNodeOrNull<FlowContainer>("Container")!=null;
        }
        void ConnectCrew(){
            multiplayer=HasParty();
            if(!multiplayer)return;
            roster=Find<NRemoteLobbyPlayerContainer>(RosterPath)!;
            rosterList=roster!.GetNode<FlowContainer>("Container");
            invite=rosterList.GetNodeOrNull<Control>("InviteButtonContainer");
            waitPanel=Ctrl("ReadyAndWaitingPanel");
            LetPass(roster);LetPass(rosterList);LetPass(info);
            Mute(rosterList.GetNodeOrNull<Control>("SoloLabel"));
            LetPass(waitPanel);
            if(waitPanel!=null){
                Mute(waitPanel.GetNodeOrNull<Control>("WaitingForPlayers"));
                Mute(waitPanel.GetNodeOrNull<Control>("WaitingForReady"));
                Mute(waitPanel.GetNodeOrNull<Control>("Background"));
            }
            foreach(var slot in seats)Mute(slot.GetNodeOrNull<Control>("PlayerIconContainer"));
            board=Layer(world!,"AstraPartyBoard",new Control());
            board.Draw+=()=>{if(ready&&multiplayer&&Live(board))CrewBack(board!);};
            for(int i=0;i<PartyLimit;i++){
                var user=crew[i];float radius=iconRadius;
                var material=LensMaterial(ref faceGlass,PortraitMask);
                material.SetShaderParameter("radius",radius);
                var portrait=Layer(world!,"AstraPeer"+i,new Control{Material=material,Size=Vector2.One*(2*radius),Visible=false},false);
                user.Portrait=portrait;
                portrait.Draw+=()=>{
                    if(!ready||!multiplayer||!Live(portrait)||!GodotObject.IsInstanceValid(user.Texture))return;
                    var tex=user.Texture!;
                    var size=tex.GetSize();
                    float side=Math.Min(size.X,size.Y)*(user.HasTexture?.91f:1);
                    var mid=new Vector2(size.X/2,Math.Clamp(size.Y*(user.HasTexture?.41f:.5f),side*.5f,size.Y-side*.5f));
                    portrait.DrawTextureRectRegion(tex,new Rect2(Vector2.Zero,portrait.Size),new Rect2(mid-Vector2.One*(side/2),Vector2.One*side),
                        user.Lost?Col("999ba9"):Colors.White);
                };
            }
            teamInk=Layer(world!,"AstraCrewInk",new Control());
            teamInk.Draw+=()=>{if(ready&&multiplayer&&Live(teamInk))CrewFront(teamInk!);};
            nextCrew=-1;
        }
        void DisconnectCrew(){
            if(!multiplayer)return;
            multiplayer=waiting=hasInvite=false;
            foreach(var user in crew){
                user.Id=0;user.Texture=null;user.Native=null;user.Portrait=null;
                user.Display=user.Role=user.Key="";
            }
            lookup.Clear();
            if(Live(rosterList))rosterList!.QueueSort();
            roster=null;rosterList=null;board=teamInk=invite=waitPanel=null;
            prepared=occupied=0;
        }
        void TeamWardrobe(){
            // In co-op the built-in compact wardrobe occupies the text area.
            // Keep all of the party visible, including while comparing outfits.
            var root=Ctrl("AstraWardrobe");
            var open=Ctrl("AstraWardrobe/Compact");
            var detail=Ctrl("AstraWardrobe/Details");var sample=Ctrl("AstraWardrobe/Examples");
            var hp=Ctrl("InfoPanel/VBoxContainer/HpGoldSpacer/HpGold");
            var relic=Ctrl("InfoPanel/VBoxContainer/Relic");
            if(inPanel){
                Mute(hp);Mute(relic);
                Place(root,new(251,656),Vector2.One);
                Place(open,new(487,659),new(.642f,.755f));
                bool zoom=detail?.IsVisibleInTree()==true;
                if(zoom)Place(detail,new(1021,353),Vector2.One);else Release(detail);
                Place(sample,zoom?new Vector2(1021,353):new Vector2(675,674),Vector2.One);
            }else{
                Release(sample);Release(detail);Release(root);
                if(open?.IsVisibleInTree()==true)Place(open,new(297,991),new(.90f,.91f));
                else Release(open);
            }
        }
        void RefreshEntries(){
            var lobby=LensLobby(page)!;
            var hostId=lobby.NetService is NetClientGameService connection?connection.HostNetId:lobby.NetService.NetId;
            var flow=rosterList!;
            lookup.Clear();
            for(int i=0;i<flow.GetChildCount();i++){
                if(flow.GetChild(i) is not NRemoteLobbyPlayer native||!Live(native)||!native.IsVisibleInTree())continue;
                lookup[native.PlayerId]=native;
            }
            int total=0,ack=0;
            foreach(var p in lobby.Players.OrderBy(p=>p.slotId)){
                if(total>=PartyLimit)break;
                var u=crew[total];
                lookup.TryGetValue(p.id,out var native);
                var code=p.character?.Id.Entry??"";
                var player=native?.GetNodeOrNull<Label>("NameplateContainer/NameplateLabel");
                var role=native?.GetNodeOrNull<Label>("NameplateContainer/CharacterLabel");
                var badge=native?.GetNodeOrNull<TextureRect>("CharacterIcon");
                var display=player?.Text?.Trim();
                if(string.IsNullOrEmpty(display))display=(Zh?"玩家 ":"Player ")+(p.slotId+1);
                bool disconnected=badge?.GetNodeOrNull<Control>("DisconnectedIndicator")?.IsVisibleInTree()==true;
                bool markedReady=p.isReady&&!disconnected;
                bool me=p.id==lobby.NetService.NetId;
                string job=role?.Text??"";
                if(string.IsNullOrWhiteSpace(job))job=code;
                if(Zh&&job.Contains("星穹龙姬"))job="星穹龙姬";
                int hero=seats.FindIndex(b=>b.Character?.Id.Entry==code);
                var icon=hero>=0?seats[hero].GetNodeOrNull<TextureRect>("MarginContainer/Mask/Icon")?.Texture:null;
                bool changed=u.Id!=p.id||u.Key!=code||u.Ready!=markedReady||u.Lost!=disconnected;
                u.Native=native;u.Id=p.id;u.Display=display;u.Role=job;
                u.Key=code;u.Slot=Math.Clamp(p.slotId,0,3);u.Hero=hero;
                u.Lost=disconnected;u.Ready=markedReady;u.Local=me;u.Leader=p.id==hostId;
                if(changed)u.Pulse=seconds;
                var picture=icon??badge?.Texture;
                u.HasTexture=icon!=null;
                if(u.Texture!=picture||changed){
                    u.Texture=picture;u.Portrait!.QueueRedraw();
                }
                if(markedReady)ack++;
                if(native!=null){
                    Mute(badge);
                    Mute(native.GetNodeOrNull<Control>("NameplateContainer"));
                    // Keep the game's own row in the same place as our drawing so native
                    // row interactions and context menus are available to their owner.
                }
                var port=u.Portrait!;
                port.SetMeta("player",p.id.ToString());port.SetMeta("slot",u.Slot);port.SetMeta("role",code);
                port.SetMeta("local",me);port.SetMeta("host",u.Leader);port.SetMeta("ready",markedReady);
                port.SetMeta("lost",u.Lost);
                total++;
            }
            for(int i=total;i<crew.Length;i++){
                var u=crew[i];u.Id=0;u.Native=null;u.Texture=null;u.Portrait!.Hide();
            }
            prepared=ack;occupied=total;
            board!.SetMeta("count",total);board.SetMeta("ready",ack);
            board.SetMeta("waiting",waiting);board.QueueRedraw();
        }
        void UpdateCrew(){
            if(!Live(roster)||!Live(rosterList)||!Live(board)){Leave();return;}
            var lobby=LensLobby(page)!;
            bool nowWaiting=waitPanel?.IsVisibleInTree()==true||lobby.LocalPlayer.isReady;
            bool inviteSeen=invite?.IsVisibleInTree()==true;
            bool fresh=nowWaiting!=waiting||hasInvite!=inviteSeen||occupied!=lobby.Players.Count;
            waiting=nowWaiting;hasInvite=inviteSeen;
            if(fresh||seconds>=nextCrew){RefreshEntries();nextCrew=seconds+.052f;}
            for(int i=0;i<occupied;i++){
                var u=crew[i];var p=RowCenter(i);
                u.Portrait!.Position=origin+p-Vector2.One*iconRadius;
                u.Portrait.Visible=GodotObject.IsInstanceValid(u.Texture);
                var native=u.Native;
                if(!Live(native)||native!.Size.X<1||native.Size.Y<1)continue;
                Place(native,p-new Vector2(iconRadius+5,cardH*.5f),new Vector2(rowWidth/native.Size.X,cardH/native.Size.Y));
            }
            if(hasInvite){
                var tail=RowCenter(Math.Max(0,occupied-1));
                var pos=custom?new Vector2(647,402):new Vector2(581,Math.Min(587,tail.Y+61));
                Place(invite,pos,Vector2.One*.89f);
            }else Release(invite);
            if(waitPanel?.IsVisibleInTree()==true)
                Place(waitPanel,WaitAt(),new(.56f,.49f),true);
            else Release(waitPanel);
            teamInk!.QueueRedraw();
        }
        Vector2 WaitAt()=>custom?new Vector2(536,753):abyss?new Vector2(1027,881):new Vector2(435,1017);
    }
}
