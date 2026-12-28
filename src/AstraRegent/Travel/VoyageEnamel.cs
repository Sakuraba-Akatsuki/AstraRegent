using Godot;
namespace AstraRegent;

internal static partial class MoonInterface
{
    // Small-scale, hand-drawn symbols. Only seven textures are created,
    // lazily, from the same palette. No card or combat atlas is overwritten.
    enum Enamel { Vital, Crown, Vial, Ascent, Chart, Deck, Settings }
    static class VoyageEnamel
    {
        static readonly Dictionary<Enamel,Texture2D> glyphs=new();
        const string Header="""
            <svg xmlns="http://www.w3.org/2000/svg" width="64" height="64" viewBox="0 0 64 64">
            <defs>
              <linearGradient id="metal" x1="15%" y1="0%" x2="75%" y2="100%">
                <stop offset="0" stop-color="#ffedbf"/><stop offset=".26" stop-color="#e8ae5e"/>
                <stop offset=".48" stop-color="#fff0bc"/><stop offset=".77" stop-color="#c48647"/><stop offset="1" stop-color="#ffe0a0"/>
              </linearGradient>
              <linearGradient id="gold" x1="0%" y1="0%" x2="40%" y2="100%">
                <stop offset="0" stop-color="#fff4be"/><stop offset=".44" stop-color="#ffcc57"/>
                <stop offset=".85" stop-color="#ce7626"/><stop offset="1" stop-color="#a2562d"/>
              </linearGradient>
              <linearGradient id="velvet" x1="20%" y1="0%" x2="80%" y2="100%">
                <stop offset="0" stop-color="#6979b7"/><stop offset=".48" stop-color="#354b82"/>
                <stop offset="1" stop-color="#282142"/>
              </linearGradient>
              <linearGradient id="ruby" x1="20%" y1="0%" x2="65%" y2="100%">
                <stop offset="0" stop-color="#ffb29c"/><stop offset=".34" stop-color="#ff5365"/>
                <stop offset=".64" stop-color="#dc214a"/><stop offset="1" stop-color="#7a133a"/>
              </linearGradient>
              <linearGradient id="paper" x1="0%" y1="0%" x2="0%" y2="100%">
                <stop offset="0" stop-color="#fdf2d8"/><stop offset=".62" stop-color="#e3ccab"/>
                <stop offset="1" stop-color="#c59d72"/>
              </linearGradient>
              <linearGradient id="crystal" x1="0%" y1="0%" x2="75%" y2="100%">
                <stop offset="0" stop-color="#d3edff"/><stop offset=".47" stop-color="#88bbde"/>
                <stop offset="1" stop-color="#6b68ac"/>
              </linearGradient>
            </defs>
            <g stroke-linejoin="round" stroke-linecap="round">
            """;

        const string Vital="""
            <path d="M4 20L21 30L21 44Q3 39 2 17ZM60 20L43 30L43 44Q61 39 62 17Z" fill="url(#paper)" stroke="#a17550" stroke-width="1.6"/>
            <path d="M4 27L18 34M60 27L46 34M8 35L21 39M56 35L43 39" stroke="#9a673e" stroke-width="2"/>
            <path d="M32 58L14 38Q8 31 9 23C10 11 23 6 32 16C41 6 54 11 55 23Q56 31 50 38Z" fill="#701735" stroke="url(#metal)" stroke-width="3.6"/>
            <path d="M32 51L16 33L13 24L18 17L25 16L32 21L39 16L46 17L51 24L48 33Z" fill="url(#ruby)"/>
            <path d="M13 24L23 25L32 21L25 16L18 17Z" fill="#ffbaa9"/>
            <path d="M13 24L23 25L25 34L32 51L16 33Z" fill="#ef3750"/>
            <path d="M51 24L42 26L39 16L46 17Z" fill="#ff7a7c"/>
            <path d="M42 26L51 24L48 33L32 51L40 33Z" fill="#b1113c"/>
            <path d="M23 25L32 21L42 26L40 33L32 42L25 34Z" fill="#ff465c" fill-opacity=".48"/>
            <path d="M16 24L20 19L24 19" stroke="#fff0d1" stroke-width="2.7" fill="none"/>
            <path d="M32 4L36 10L32 15L28 10Z" fill="url(#metal)"/>
            """;
        const string Crown="""
            <circle cx="32" cy="35" r="26" stroke="#9d5c32" stroke-width="2.5" fill="#be6a26"/>
            <path d="M10 46L11 51M17 52L18 57M24 55L25 60M32 56V61M40 55L39 60M48 51L47 56M54 45L53 50" stroke="#713e2a" stroke-width="2"/>
            <circle cx="32" cy="30" r="26" fill="url(#gold)" stroke="#ffe29a" stroke-width="2.6"/>
            <circle cx="32" cy="30" r="20.6" fill="none" stroke="#be6d25" stroke-width="2.5"/>
            <path d="M14 34A18 18 0 0 1 35 12" stroke="#fff0b4" stroke-width="2" fill="none"/>
            <path d="M32 13L37 25L48 30L37 35L32 48L27 35L16 30L27 25Z" fill="#b86824" stroke="#ffe6a1" stroke-width="1.8"/>
            <path d="M32 18L35 27L44 30L35 32L32 41L29 32L21 30L29 27Z" fill="#ffdc76"/>
            <path d="M32 18V30L21 30L29 27ZM32 41V30L44 30L35 32Z" fill="#fff6be"/>
            <path d="M11 14Q17 4 30 4" stroke="#fff5cb" stroke-width="3.1" fill="none"/>
            """;
        const string Vial="""
            <path d="M25 12H39V21L49 30Q52 34 50 40L45 55Q44 59 39 59H25Q20 59 19 55L14 40Q12 34 15 30L25 21Z" fill="#122339" stroke="#91adc8" stroke-width="2.7"/>
            <path d="M27 17H37L38 24L47 32L46 40L41 55H23L18 40L17 32L26 24Z" fill="url(#crystal)" fill-opacity=".19"/>
            <path d="M25 19H39M20 31L26 25M17 35L21 49M42 54L46 43" fill="none" stroke="#badbef" stroke-width="2.2"/>
            <path d="M24 6H40L38 14H26Z" fill="#705744" stroke="#b5966a" stroke-width="2"/>
            <path d="M22 12H42V17H22Z" fill="#38385c" stroke="url(#metal)" stroke-width="2.3"/>
            <path d="M32 29L34.5 36.5L42 39L34.5 41.5L32 49L29.5 41.5L22 39L29.5 36.5Z" fill="#a5bdd7" fill-opacity=".65"/>
            """;
        const string Ascent="""
            <path d="M6 47H19V34H32V21H46V9H58V54H6Z" fill="url(#metal)" stroke="#583c35" stroke-width="1.6"/>
            <path d="M6 47H19V34H32V21H46V9H58" fill="none" stroke="#ffedbb" stroke-width="3.3"/>
            <path d="M8 54H58V42L47 44L36 50H8Z" fill="#b17749"/>
            <path d="M16 4L19 13L28 16L19 19L16 28L13 19L4 16L13 13Z" fill="#fce3a5"/>
            """;
        const string Chart="""
            <path d="M5 14L22 7L42 14L59 7V50L42 57L22 50L5 57Z" fill="url(#paper)" stroke="#8a5d3c" stroke-width="3.2"/>
            <path d="M22 7L42 14V57L22 50Z" fill="#b69573"/>
            <path d="M42 14L59 7V50L42 57Z" fill="#e5cfac"/>
            <path d="M5 14L22 7L42 14L59 7V50L42 57L22 50L5 57Z" fill="none" stroke="url(#metal)" stroke-width="2.6"/>
            <path d="M22 10V47M42 17V54" stroke="#fff0c8" stroke-width="1.6" opacity=".8"/>
            <path d="M10 43L17 31L27 34L33 42L40 40L46 29" stroke="#433955" stroke-width="3.7" fill="none"/>
            <circle cx="12" cy="41" r="4" fill="#453557"/>
            <circle cx="33" cy="42" r="3.4" fill="#453557"/>
            <path d="M47 11L50 20L59 23L50 26L47 35L44 26L35 23L44 20Z" fill="#423c74" stroke="#fef2c1" stroke-width="1.3"/>
            <circle cx="47" cy="23" r="2.5" fill="#ffe4a9"/>
            """;
        const string Deck="""
            <path d="M4 16L32 4L49 44L20 56Z" fill="#33365a" stroke="url(#metal)" stroke-width="3"/>
            <path d="M14 10L44 6L51 50L20 54Z" fill="#4c5583" stroke="url(#metal)" stroke-width="3"/>
            <path d="M29 7L60 16L48 59L17 50Z" fill="url(#velvet)" stroke="url(#metal)" stroke-width="3.4"/>
            <path d="M32 13L54 19L45 53L23 47Z" stroke="#a79786" stroke-width="1.4" fill="none"/>
            <path d="M43 17L44 29L53 36L41 37L34 49L33 36L24 30L36 28Z" fill="url(#metal)"/>
            <path d="M41 26L42 33L36 39L35 32Z" fill="#fff2ce"/>
            """;
        const string Settings="""
            <path d="M26 4H38L40 11L46 14L53 11L60 21L55 27L55 36L60 43L53 53L45 50L40 53L38 60H26L24 53L18 50L11 53L4 43L9 36L9 27L4 21L11 11L18 14L24 11Z" fill="url(#metal)" stroke="#764a37" stroke-width="1.5"/>
            <circle cx="32" cy="32" r="18.8" fill="#453755" stroke="#ffedc3" stroke-width="2.4"/>
            <circle cx="32" cy="32" r="14" fill="url(#velvet)" stroke="#ad7e4d" stroke-width="2"/>
            <path d="M32 19L35 29L45 32L35 35L32 45L29 35L19 32L29 29Z" fill="#ffe6a9"/>
            """;
        static string Source(Enamel id)=>id switch{
            Enamel.Vital=>Vital, Enamel.Crown=>Crown, Enamel.Vial=>Vial,
            Enamel.Ascent=>Ascent, Enamel.Chart=>Chart, Enamel.Deck=>Deck,
            Enamel.Settings=>Settings, _=>throw new ArgumentOutOfRangeException(nameof(id))
        };
        internal static Texture2D Get(Enamel id){
            if(glyphs.TryGetValue(id,out var cached)&&GodotObject.IsInstanceValid(cached))return cached;
            using var pixels=new Image();
            if(pixels.LoadSvgFromString(Header+Source(id)+"</g></svg>",3f)!=Error.Ok)
                throw new InvalidOperationException("Travel icon "+id);
            pixels.GenerateMipmaps();
            return glyphs[id]=ImageTexture.CreateFromImage(pixels);
        }
    }
}
