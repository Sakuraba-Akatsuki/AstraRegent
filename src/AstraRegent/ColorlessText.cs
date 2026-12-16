using Godot;
using System.Text.RegularExpressions;

namespace AstraRegent;

internal static partial class RoyalCardFrame
{
    sealed partial class Skin
    {
        bool _colorless;
        // Reserve one em for inline energy symbols. Match complete short
        // clauses to their available width without rewriting the BBCode.
        static readonly Regex Tags = new(@"\[img[^\]]*\].*?\[/img\]|\[[^\]]+\]");
        static int ClauseSize(RichTextLabel body, string markup)
        {
            var face = body.GetThemeFont("normal_font");
            var plain = Tags.Replace(markup,m=>m.Value.StartsWith("[img",StringComparison.Ordinal)?"图":"");
            int size = 82;
            foreach (string line in plain.Split('\n'))
            {
                if (line.Length < 11) continue;
                float length = face.GetStringSize(line,HorizontalAlignment.Left,-1,82).X;
                if (length <= body.Size.X - 6) continue;
                int fit = (int)MathF.Floor(82 * (body.Size.X - 6) / length);
                // Longer sentences can wrap normally. Avoid unnecessarily
                // shrinking a whole card for a sentence requiring two lines.
                if (fit >= 60) size = Math.Min(size,fit & ~1);
            }
            return size;
        }
    }
}
