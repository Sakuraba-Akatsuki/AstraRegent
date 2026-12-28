using Godot;
namespace AstraRegent;

internal static partial class MoonInterface
{
    // Radial falloff for the small contact patches. The texture is procedural,
    // with no scenery or light already painted into it.
    static GradientTexture2D? pressure;
    static void Contact(Control c,Vector2 at,Vector2 radii,float tilt,Color shade){
        if(!GodotObject.IsInstanceValid(pressure)){
            var stops=new Gradient{
                Offsets=new[]{0f,.27f,.55f,.79f,1f},
                Colors=new[]{Colors.White,new Color(1,1,1,.84f),new Color(1,1,1,.4f),new Color(1,1,1,.1f),new Color(1,1,1,0)}
            };
            pressure=new GradientTexture2D{
                Width=192,Height=192,Fill=GradientTexture2D.FillEnum.Radial,
                FillFrom=new(.5f,.5f),FillTo=new(1,.5f),Gradient=stops
            };
        }
        c.DrawSetTransform(at,tilt);
        c.DrawTextureRect(pressure!,new Rect2(-radii,2*radii),false,shade);
        c.DrawSetTransform(Vector2.Zero);
    }

    static Vector2 Carpet(Control scene)=>new(scene.Size.X*.2486f,74+(scene.Size.Y-74)*.761f);
    static void SeatAtCounter(Lease skin,Control scene){
        var party=scene.GetNodeOrNull<Control>("CharacterContainer");
        if(!Live(party)||run?.Players.Count!=1||scene.Size.X<1000||scene.Size.Y<600)return;
        // The scene's original registration point is below the chair feet.
        // Offset the complete actor once. Its existing idle motion stays local.
        var offset=Carpet(scene)+new Vector2(0,20);
        Anchor(skin,party!,offset);
    }
    static void RugShadows(Control c,Control scene){
        if(run?.Players.Count!=1)return;
        var p=Carpet(scene);
        Contact(c,p+new Vector2(-9,3),new(175,47),-.025f,Col("0c0b28a6"));
        if(!LocalRegent()||!AstraSettings.Current.CharacterLayer||!AstraSettings.Current.EnableMerchant||
           !AstraSettings.Current.EnableCombatModel||AstraSettings.Current.CombatModelStyle!=1)return;
        Contact(c,p+new Vector2(1,-3),new(111,25),0,Col("090824b4"));
        // Positions relative to the rug center on the moon throne.
        foreach(var foot in new Vector2[]{new(-79,2),new(-18,-11),new(18,11),new(85,-1)}){
            Contact(c,p+foot,new(19,5.8f),-.04f,Col("07051bda"));
        }
    }
}
