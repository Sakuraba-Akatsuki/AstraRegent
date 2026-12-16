using Godot;
using HarmonyLib;
using MegaCrit.Sts2.Core.Localization;
using MegaCrit.Sts2.Core.Nodes.Cards;
using MegaCrit.Sts2.Core.Nodes.Screens;

namespace AstraRegent;

// UpdateCardDisplay runs on opening, paging and toggling the upgrade preview.
// Keep the selector inside that screen, above the card and separate from its
// Backstop. No global input hook or additional copy of the card is necessary.
[HarmonyPatch(typeof(NInspectCardScreen), "UpdateCardDisplay")]
internal static class AstraCardStylePicker
{
    private const string PanelName = "AstraCardStyle";

    [HarmonyPostfix]
    private static void Postfix(NInspectCardScreen __instance) => Update(__instance);

    internal static void Update(NInspectCardScreen screen)
    {
        if (!GodotObject.IsInstanceValid(screen) || screen.IsQueuedForDeletion()) return;
        var panel = screen.GetNodeOrNull<PanelContainer>(PanelName);
        var card = screen.GetNodeOrNull<NCard>("Card");
        if (card?.Model is not { } model || !AstraCardPortraitPatch.CanSelect(card))
        {
            if (panel != null) panel.Visible = false;
            return;
        }
        panel ??= Create(screen);
        var item = CardArtStyles.Lookup(AstraCardPortraitPatch.Style);
        bool fallback = AstraCardPortraitPatch.IsFallback(model.Id.Entry);
        bool zh = LocManager.Instance.Language is "zhs" or "zht";
        var title = panel.GetNode<Label>("Row/Title");
        title.Text = zh
            ? $"整套卡面  ·  {item.Zh}" + (fallback ? "（本牌沿用一瞬）" : "")
            : $"All cards  ·  {item.En}" + (fallback ? " (Stellar Moment here)" : "");
        panel.Visible = true;
    }

    private static PanelContainer Create(NInspectCardScreen screen)
    {
        var panel = new PanelContainer
        {
            Name = PanelName,
            MouseFilter = Control.MouseFilterEnum.Stop,
            MouseForcePassScrollEvents = false,
            AnchorLeft = 0.5f, AnchorRight = 0.5f,
            OffsetLeft = -254, OffsetRight = 254, OffsetTop = 26, OffsetBottom = 94,
            GrowHorizontal = Control.GrowDirection.Both
        };
        var frame = new StyleBoxFlat
        {
            BgColor = new Color("17192cf5"),
            BorderColor = new Color("c8ad71"),
            ContentMarginLeft = 6, ContentMarginRight = 6,
            ContentMarginTop = 4, ContentMarginBottom = 4
        };
        frame.SetBorderWidthAll(2);
        frame.SetCornerRadiusAll(16);
        panel.AddThemeStyleboxOverride("panel", frame);
        var row = new HBoxContainer { Name = "Row", MouseFilter = Control.MouseFilterEnum.Pass };
        panel.AddChild(row);
        row.AddChild(Arrow(-1));
        var title = new Label
        {
            Name = "Title",
            MouseFilter = Control.MouseFilterEnum.Ignore,
            SizeFlagsHorizontal = Control.SizeFlags.ExpandFill,
            HorizontalAlignment = HorizontalAlignment.Center,
            VerticalAlignment = VerticalAlignment.Center
        };
        // Reuse the game's locale-specific font for the upgrade preview.
        if (screen.GetNodeOrNull<Label>("Upgrade/ShowUpgradeLabel")?.GetThemeFont("font") is { } font)
            title.AddThemeFontOverride("font", font);
        title.AddThemeFontSizeOverride("font_size", 21);
        title.AddThemeColorOverride("font_color", new Color("ffe4a6"));
        row.AddChild(title);
        row.AddChild(Arrow(1));
        screen.AddChild(panel);
        return panel;
    }

    private static Button Arrow(int direction)
    {
        string side = direction < 0 ? "left" : "right";
        var button = new Button
        {
            Name = direction < 0 ? "Previous" : "Next",
            CustomMinimumSize = new Vector2(56, 56),
            MouseFilter = Control.MouseFilterEnum.Stop,
            MouseForcePassScrollEvents = false,
            FocusMode = Control.FocusModeEnum.None,
            MouseDefaultCursorShape = Control.CursorShape.PointingHand,
            Icon = ResourceLoader.Load<Texture2D>($"res://images/packed/common_ui/settings_tiny_{side}_arrow.png"),
            IconAlignment = HorizontalAlignment.Center, ExpandIcon = true
        };
        button.AddThemeStyleboxOverride("normal", new StyleBoxEmpty());
        foreach (string state in new[] { "hover", "pressed" })
        {
            var style = new StyleBoxFlat { BgColor = new Color(state == "hover" ? "424366" : "31334a") };
            style.SetCornerRadiusAll(12);
            button.AddThemeStyleboxOverride(state, style);
        }
        button.Pressed += () =>
            AstraCardPortraitPatch.SelectStyle(CardArtStyles.Next(AstraCardPortraitPatch.Style, direction));
        return button;
    }
}
