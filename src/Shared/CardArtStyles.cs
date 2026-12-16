namespace AstraRegent;

// These are persisted IDs, not positions in the UI. Never recycle 1..4.
#if ASTRA_CARDS_STANDALONE
internal
#else
public
#endif
enum CardArtChoice
{
    StellarMoment = 0,
    ScrollRemaster = 5,
    VanillaRegent = 6
}

internal static class CardArtStyles
{
    internal const int Default = (int)CardArtChoice.StellarMoment;
    internal const int Vanilla = (int)CardArtChoice.VanillaRegent;

    // The independently loadable Cards assembly links this same source.
    internal sealed record Entry(CardArtChoice Art, string Zh, string En, string? Folder)
    {
        internal int Id => (int)Art;
    }
    private static readonly Entry[] Options =
    [
        new(CardArtChoice.StellarMoment, "星穹一瞬", "Stellar Moment", ""),
        new(CardArtChoice.ScrollRemaster, "星穹绘卷·高清", "Star Scroll HD", "styles/scroll/"),
        new(CardArtChoice.VanillaRegent, "储君原版", "Original", null)
    ];

    private static int Position(int id)
    {
        for (int i = 0; i < Options.Length; ++i)
            if (Options[i].Id == id) return i;
        return 0;
    }

    internal static Entry Lookup(int id) => Options[Position(id)];
    internal static int Next(int id, int direction) =>
        Options[(Position(id) + direction + Options.Length) % Options.Length].Id;

    // A valid historical choice wins over the legacy toggle even if the
    // JSON properties appear in the opposite order. Numeric 0 & 5 keep their slots. Names from 0.3.0 follow those same slots.
    internal static int Read(string? style, string? enabled)
    {
        if (int.TryParse(style, out int id) && id is >= 0 and <= 8)
            return Lookup(id).Id;
        if (!string.IsNullOrWhiteSpace(style))
        {
            if (string.Equals(style, "RetroPixel", StringComparison.OrdinalIgnoreCase))
                return (int)CardArtChoice.ScrollRemaster;
            if (string.Equals(style, "StarScroll", StringComparison.OrdinalIgnoreCase) ||
                string.Equals(style, "StillCosmos", StringComparison.OrdinalIgnoreCase)) return Default;
            foreach (var item in Options)
                if (string.Equals(style, item.Art.ToString(), StringComparison.OrdinalIgnoreCase))
                    return item.Id;
            if (style is "BoldComic" or "ChibiSticker" or "InkWash" or "GildedWoodcut")
                return Default;
        }
        return bool.TryParse(enabled, out bool on) && !on ? Vanilla : Default;
    }
}
