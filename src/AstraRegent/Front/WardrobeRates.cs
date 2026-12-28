using Godot;
namespace AstraRegent;

// Keep the name and all three native rate controls while reserving the full
// centre of the screen for Ascension. No font scaling or duplicate toggles.
internal sealed partial class FinisherSpeedPicker
{
    bool stackRates;
    internal void FitToWardrobe(bool narrow)
    {
        if(small||title==null||stackRates==narrow)return;
        stackRates=narrow;
        Root.Size=narrow?new(354,88):new(700,68);
        title.Position=narrow?new(0,0):new(59,0);
        title.Size=narrow?new(354,36):new(207,68);
        title.HorizontalAlignment=narrow?HorizontalAlignment.Center:HorizontalAlignment.Left;
        for(int i=0;i<buttons.Length;i++){
            buttons[i].Position=narrow?new(9+113*i,37):new(267+141*i,10);
            buttons[i].Size=narrow?new(110,43):new(134,48);
        }
        Root.QueueRedraw();
    }
}
