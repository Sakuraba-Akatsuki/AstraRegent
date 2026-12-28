using System.Reflection;
using System.Runtime.CompilerServices;
using Godot;
using HarmonyLib;
using MegaCrit.Sts2.Core.Entities.Cards;
using MegaCrit.Sts2.Core.Entities.UI;
using MegaCrit.Sts2.Core.Models;
using MegaCrit.Sts2.Core.Models.CardPools;
using MegaCrit.Sts2.Core.Models.Cards;
using MegaCrit.Sts2.Core.Nodes.Cards;
using MegaCrit.Sts2.Core.Nodes.Cards.Holders;

namespace AstraRegent;

// NCard owns all card state. Attach artwork only after native refresh, since
// model changes, the inspector and pooled hand cards all reset their textures.
[HarmonyPatch]
internal static partial class RoyalCardFrame
{
    const string Folder = "res://astra_regent/ui/royal_card_";
    static readonly StringName Group = new("astra_royal_frame_candidates");
    static readonly StringName LayerId = new("_astra_royal_layer_id");
    static readonly StringName NativeState = new("_astra_royal_native_state");
    static readonly NodePath BodyPath = new("CardContainer");
    static readonly ConditionalWeakTable<NCard, Skin> Skins = new();
    static readonly ConditionalWeakTable<NCard, object> PendingPreviews = new();
    static readonly Dictionary<string, Texture2D> Textures = new();
    static SystemFont? _titles, _digits;
    static bool _watching, _failed;
    static bool Enabled => RegentSkin.Active && !MoonInterface.ArkUIActive && AstraSettings.Current.CardFrameStyle == 0;

    [HarmonyTargetMethods]
    static IEnumerable<MethodBase> Targets()
    {
        yield return AccessTools.Method(typeof(NCard), "Reload");
        yield return AccessTools.Method(typeof(NCard), nameof(NCard.UpdateVisuals));
        yield return AccessTools.Method(typeof(NCard), nameof(NCard.SetPortraitTexture));
        yield return AccessTools.Method(typeof(NCard), "_EnterTree");
    }

    static Texture2D Texture(string key)
    {
        if (Textures.TryGetValue(key, out var t) && GodotObject.IsInstanceValid(t)) return t;
        var path = Folder + key + ".png";
        return Textures[key] = ResourceLoader.Load<Texture2D>(path) ?? throw new InvalidOperationException(path);
    }

    static void Initialize()
    {
        if (_watching) return;
        _watching = true;
        if (!ResourceLoader.Exists(Folder + "starter.png")) { _failed = true; return; }
        var fonts = OS.GetSystemFonts();
        SystemFont? Local(string name, bool digits = false) => fonts.Contains(name) ? new SystemFont {
            FontNames = [name], FontWeight = 700, MultichannelSignedDistanceField = digits,
            MsdfSize = 96, MsdfPixelRange = 12, GenerateMipmaps = !digits
        } : null;
        _digits = Local("Georgia",true);
        _titles = Local("Noto Serif SC") ?? Local("Microsoft YaHei");
        AstraSettings.Applied += areas => { if ((areas & (ModuleArea.Frames | ModuleArea.Art | ModuleArea.Detail)) != 0) RefreshVisible(); };
    }

    internal static void RefreshVisible()
    {
        if (Engine.GetMainLoop() is not SceneTree tree) return;
        foreach (var n in tree.GetNodesInGroup(Group))
            if (n is NCard card && GodotObject.IsInstanceValid(card)) Refresh(card);
    }

    static bool Eligible(CardModel m) => MoonInterface.SharedFrame(m) || m is SovereignBlade or MinionStrike or MinionDiveBomb or MinionSacrifice
#if ASTRA_COLORLESS_FRAME
        || m.Pool is RegentCardPool or ColorlessCardPool;
#else
        || m.Pool is RegentCardPool;
#endif

    [HarmonyPostfix, HarmonyPriority(Priority.Last)]
    static void AfterRefresh(NCard __instance) => Refresh(__instance);

    static void Refresh(NCard card)
    {
        if (_failed || !card.IsInsideTree() || !card.IsNodeReady() || card.IsQueuedForDeletion()) return;
        try
        {
            // A locked preview can stay in the tree and be revealed later. Reload
            // runs on visibility changes as well as when the model is assigned.
            if (card.Visibility == ModelVisibility.Visible && card.Model != null &&
                card.DisplayingPile == PileType.None && PendingPreviews.TryGetValue(card, out var ticket))
                QueuePreviewRefresh(card, ticket);
            if (card.Model is not { } model || card.Visibility != ModelVisibility.Visible || !Eligible(model))
            {
                ReleaseCard(card);
                return;
            }
            if (!card.IsInGroup(Group)) card.AddToGroup(Group);
            Initialize();
            if (_failed || !Enabled) { RemoveSkin(card); return; }
            var skin = Skins.GetValue(card, n => new Skin(n));
            skin.Apply(model);
        }
        catch (Exception ex)
        {
            _failed = true;
            GD.PrintErr("[AstraRegent] Royal frame disabled: " + ex);
            if (Engine.GetMainLoop() is SceneTree tree)
                foreach (var n in tree.GetNodesInGroup(Group)) if (n is NCard c) RemoveSkin(c);
        }
    }

    static void RemoveSkin(NCard card)
    {
        if (Skins.TryGetValue(card, out var skin))
        {
            Skins.Remove(card);
            skin.Unmount();
        }
        Skin.ClearCopies(card);
    }

    static void ReleaseCard(NCard card)
    {
        if (card.IsInGroup(Group)) card.RemoveFromGroup(Group);
        RemoveSkin(card);
    }

    // Preview widgets can replace the model off-tree, without returning
    // the card to the pool or running an in-tree Refresh first.
    [HarmonyPatch(typeof(NCard), nameof(NCard.Model), MethodType.Setter)]
    static class RebindCard
    {
        [HarmonyPrefix, HarmonyPriority(Priority.First)]
        static void BeforeRebind(NCard __instance, CardModel? __0)
        {
            if (ReferenceEquals(__instance.Model, __0)) return;
            if (!__instance.IsInsideTree() && __instance.IsNodeReady() && __instance.DisplayingPile == PileType.None &&
                (Skins.TryGetValue(__instance, out _) || (Enabled &&
                 ((__instance.Model is { } previous && Eligible(previous)) || (__0 != null && Eligible(__0))))))
                PendingPreviews.GetValue(__instance, static _ => new object());
            ReleaseCard(__instance);
        }
    }

    // The host can bind several models (including null) while the widget is
    // detached. Only the final model matters. Respect a host-provided refresh.
    static void QueuePreviewRefresh(NCard card, object ticket)
    {
        Callable.From(() => {
            if (!PendingPreviews.TryGetValue(card, out var pending) || pending != ticket) return;
            // A parent can move the card again before this callback runs. Keep
            // the request for the next entry. A new title alone is not a redraw.
            if (!GodotObject.IsInstanceValid(card) || !card.IsInsideTree() || !card.IsNodeReady() ||
                card.IsQueuedForDeletion() || card.Visibility != ModelVisibility.Visible ||
                card.DisplayingPile != PileType.None || card.Model is not { } model) return;
            PendingPreviews.Remove(card);
            card.UpdateVisuals(PileType.None, model.UpgradePreviewType == CardUpgradePreviewType.None
                ? CardPreviewMode.None : CardPreviewMode.Upgrade);
        }).CallDeferred();
    }

    [HarmonyPatch(typeof(NCard), nameof(NCard.UpdateVisuals))]
    static class PreviewRefreshed
    {
        [HarmonyPostfix]
        static void AfterVisuals(NCard __instance)
        {
            if (__instance.Visibility == ModelVisibility.Visible && __instance.Model != null)
                PendingPreviews.Remove(__instance);
        }
    }

    [HarmonyPatch(typeof(NCard), "OnFreedToPool")]
    static class ReturnCard
    {
        [HarmonyPrefix]
        static void BeforeReturn(NCard __instance)
        {
            PendingPreviews.Remove(__instance);
            ReleaseCard(__instance);
        }
    }

    // Any preview can receive extra controls after its final refresh. Watch the
    // four hosts before their children enter, including renamed copies.
    [HarmonyPatch(typeof(NCard), "_EnterTree")]
    static class WatchCardLayers
    {
        static readonly Callable OnAdded = Callable.From<Node>(RejectCopy);

        [HarmonyPrefix]
        static void WatchPreview(NCard __instance)
        {
            if (__instance.GetNodeOrNull<Control>(BodyPath) is not { } body) return;
            Watch(body);
            foreach (var path in new[] { "TitleLabel", "StarIcon", "Highlight" })
                if (body.GetNodeOrNull(path) is { } host) Watch(host);
        }

        static void Watch(Node host)
        {
            if (!host.IsConnected(Node.SignalName.ChildEnteredTree, OnAdded))
                host.Connect(Node.SignalName.ChildEnteredTree, OnAdded);
        }

        static void RejectCopy(Node child)
        {
            if (child is not Control layer || !layer.HasMeta(LayerId) ||
                layer.GetMeta(LayerId).AsUInt64() == layer.GetInstanceId()) return;
            // The parent is still adding this child. Detach at the end of the frame.
            layer.Hide();
            if (!layer.IsQueuedForDeletion()) layer.QueueFree();
        }
    }

    sealed partial class Skin
    {
        // Node.Duplicate copies controls and metadata, but not the managed Skins entry.
        // Only clean up our own copies. Other mods can attach controls to the same hosts.
        static readonly NodePath[] LayerPaths = [
            new("AstraFrame"), new("AstraCardType"), new("AstraCardRules"),
            new("TitleLabel/AstraTitle"), new("StarIcon/AstraStarCost"), new("Highlight/AstraSilhouette")
        ];

        static void RegisterLayer(Control layer) => layer.SetMeta(LayerId, layer.GetInstanceId());

        public static void ClearCopies(NCard card)
        {
            if (card.GetNodeOrNull<Control>(BodyPath) is not { } body) return;
            RestoreNative(body);
            foreach (var path in LayerPaths)
                if (body.GetNodeOrNull<Control>(path) is { } node && node.HasMeta(LayerId))
                    UnmountLayer(node);
        }

        // Keep the undo data on the container so a detached copy can restore its own
        // labels and offsets, even after the original has been returned to the pool.
        // Each entry is a relative node path, property name and original value.
        Godot.Collections.Array? _native;
        int SaveNative(CanvasItem node, StringName property, Variant value)
        {
            if (_native == null)
            {
                _native = new();
                _body.SetMeta(NativeState, _native);
            }
            _native.Add(_body.GetPathTo(node));
            _native.Add(property);
            _native.Add(value);
            return _native.Count - 1;
        }

        static void RestoreNative(Control body)
        {
            if (!body.HasMeta(NativeState)) return;
            var data = body.GetMeta(NativeState).AsGodotArray();
            body.RemoveMeta(NativeState);
            for (int i = data.Count - 3; i >= 0; i -= 3)
                body.GetNodeOrNull(data[i].AsNodePath())?.Set(data[i+1].AsStringName(), data[i+2]);
        }

        readonly Control _body;
        readonly TextureRect _energy, _stars, _frame, _jewel;
        readonly Label _title, _type, _energyLabel, _starLabel;
        readonly Label _caption;
        readonly Control _tag;
        readonly List<CanvasItem> _masked = new();
        readonly List<Action> _restore = new();
        Face? _face;
        bool _inHand;
        T Part<T>(string id) where T : Node => _body.GetNode<T>(id);

        public Skin(NCard card)
        {
            ClearCopies(card);
            _body = card.GetNode<Control>(BodyPath);
            _title = Part<Label>("TitleLabel");
            _tag = Part<Control>("TypePlaque");
            _type = Part<Label>("TypePlaque/TypeLabel");
            _energy = Part<TextureRect>("EnergyIcon");
            _stars = Part<TextureRect>("StarIcon");
            _energyLabel = Part<Label>("EnergyIcon/EnergyLabel");
            _starLabel = Part<Label>("StarIcon/StarLabel");
            // A large raster source keeps the serif strokes clean on a 4K
            // inspection card. Never move or resize the native MegaLabel.
            _caption = new Label {
                Name="AstraTitle",Visible=false,MouseFilter=Control.MouseFilterEnum.Ignore,
                HorizontalAlignment=HorizontalAlignment.Center, VerticalAlignment=VerticalAlignment.Center,
                Size=new Vector2(840,216), Scale=Vector2.One*.25f,
                TextureFilter=CanvasItem.TextureFilterEnum.LinearWithMipmaps
            };
            RegisterLayer(_caption);
            _title.AddChild(_caption);
            _caption.AddThemeFontOverride("font",_titles??_title.GetThemeFont("font"));
            _caption.AddThemeColorOverride("font_outline_color",new Color("15112c"));
            _caption.AddThemeColorOverride("font_shadow_color",new Color("06021caf"));
            _caption.AddThemeConstantOverride("shadow_offset_y",6);
            _caption.AddThemeConstantOverride("shadow_offset_x",3);
            _caption.AddThemeConstantOverride("outline_size",7);
            _caption.AddThemeConstantOverride("shadow_outline_size",10);
            // The border sits above the native portrait and below rules text.
            // Native playability glows, enchantments, locks and VFX stay intact.
            _frame = Layer(_body, "AstraFrame", false);
            _body.MoveChild(_frame, Part<Control>("DescriptionLabel").GetIndex());
            _frame.Position = new Vector2(-150, -211);
            _frame.Size = new Vector2(300,422);
            _jewel = Layer(_stars, "AstraStarCost", true, 1);
        }

        static TextureRect Layer(Control host, string name, bool behind, float overhang = 0)
        {
            var layer = new TextureRect {
                Name = name, Visible = false, MouseFilter = Control.MouseFilterEnum.Ignore,
                FocusMode = Control.FocusModeEnum.None, ShowBehindParent = behind,
                ExpandMode = TextureRect.ExpandModeEnum.IgnoreSize,
                StretchMode = TextureRect.StretchModeEnum.Scale,
                TextureFilter = CanvasItem.TextureFilterEnum.LinearWithMipmaps
            };
            RegisterLayer(layer);
            host.AddChild(layer);
            if (behind)
            {
                layer.SetAnchorsAndOffsetsPreset(Control.LayoutPreset.FullRect);
                layer.OffsetLeft = layer.OffsetTop = -overhang;
                layer.OffsetRight = layer.OffsetBottom = overhang;
            }
            return layer;
        }

        void Blank(CanvasItem node)
        {
            var saved = node.SelfModulate;
            SaveNative(node, CanvasItem.PropertyName.SelfModulate, saved);
            _masked.Add(node);
            node.SelfModulate = new Color(saved, 0);
        }

        void Shift(Control c, Vector2 delta)
        {
            // Pooled energy icons may still have zero size at Reload. Adjust
            // offsets, never cache a position computed from unsettled anchors.
            float left=c.OffsetLeft, right=c.OffsetRight, top=c.OffsetTop, bottom=c.OffsetBottom;
            SaveNative(c,Control.PropertyName.OffsetBottom,bottom);
            SaveNative(c,Control.PropertyName.OffsetTop,top);
            SaveNative(c,Control.PropertyName.OffsetRight,right);
            SaveNative(c,Control.PropertyName.OffsetLeft,left);
            if(delta.X!=0){c.OffsetLeft=left+delta.X;c.OffsetRight=right+delta.X;}
            if(delta.Y!=0){c.OffsetTop=top+delta.Y;c.OffsetBottom=bottom+delta.Y;}
        }

        void SetNumber(Label c, StringName key, int value)
        {
            SaveNative(c, "theme_override_constants/"+key,
                c.HasThemeConstantOverride(key) ? Variant.From(c.GetThemeConstant(key)) : default);
            c.AddThemeConstantOverride(key, value);
        }

        void Lettering(Label c, Font? font, int outline)
        {
            if (font != null)
            {
                SaveNative(c, "theme_override_fonts/font",
                    c.HasThemeFontOverride("font") ? Variant.From(c.GetThemeFont("font")) : default);
                c.AddThemeFontOverride("font",font);
            }
            SetNumber(c,"outline_size",outline);
            SetNumber(c,"shadow_outline_size",3);
            SetNumber(c,"shadow_offset_x",1);
            SetNumber(c,"shadow_offset_y",2);
            SaveNative(c, "theme_override_font_sizes/font_size",
                c.HasThemeFontSizeOverride("font_size") ? Variant.From(c.GetThemeFontSize("font_size")) : default);
        }

        static void Fit(Label label,int maximum,float width)
        {
            if (string.IsNullOrEmpty(label.Text)) return;
            var font=label.GetThemeFont("font");
            float length=font.GetStringSize(label.Text,HorizontalAlignment.Left,-1,maximum).X;
            int size=length<=width?maximum:Math.Max(12,(int)Math.Floor(maximum*width/length));
            if (size!=label.GetThemeFontSize("font_size")) label.AddThemeFontSizeOverride("font_size",size);
        }

        // Exactly the same vertical view and native animation when the hand
        // lifts. Only the origin is offset to match the 11 title baseline.
        public void Apply(CardModel model)
        {
            var face = FrameFor(model.Rarity);
            bool hand = _body.GetParent().GetParent() is NHandCardHolder;
            if (_face != null && (_face != face || _inHand != hand)) Restore();
            if (_face == null)
            {
                _face = face;
                _inHand = hand;
                foreach (var key in new[]{"Frame","TitleBanner","PortraitBorder","AncientBanner","AncientBorder","AncientTextBg"})
                    Blank(Part<CanvasItem>(key));
                Blank(_tag);
                Blank(_energy);
                Blank(_stars);
                Blank(_title);
                SaveNative(_energy, Control.PropertyName.Position, _energy.Position);
                SaveNative(_stars, Control.PropertyName.Position, _stars.Position);
                Shift(_energyLabel,new Vector2(0,-2));
                Lettering(_energyLabel,_digits,3);
                Lettering(_starLabel,_digits,4);
                Mount(face,hand ? -10 : 0);
            }
            else
            {
                // A host redraw may reset the original frame or rules to opaque.
                foreach (var node in _masked)
                    if (GodotObject.IsInstanceValid(node) && node.SelfModulate is { A: > 0 } tint)
                        node.SelfModulate = new Color(tint, 0);
            }
            Render(model,face);
        }

        // Hidden children still follow an NCard into another character's
        // hand. Detach only our own nodes before the same card can be reused.
        public void Unmount()
        {
            Restore();
            UnmountLayer(_frame);
            UnmountLayer(_jewel);
            UnmountLayer(_caption);
            UnmountLayer(_kind);
            UnmountLayer(_rules);
            UnmountLayer(_outline);
        }

        static void UnmountLayer(Control? layer)
        {
            if (layer == null || !GodotObject.IsInstanceValid(layer)) return;
            layer.Hide();
            layer.GetParent()?.RemoveChild(layer);
            if (!layer.IsQueuedForDeletion()) layer.QueueFree();
        }

        void Restore()
        {
            _frame.Visible=_jewel.Visible=_caption.Visible=false;
            for(int i=_restore.Count-1;i>=0;i--)_restore[i]();
            _restore.Clear();
            _masked.Clear();
            RestoreNative(_body);
            _native=null;
            _face=null;
            _inHand=false;
        }
    }
}
