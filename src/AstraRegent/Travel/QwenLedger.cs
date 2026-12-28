using Godot;

namespace AstraRegent;
internal static partial class MoonInterface
{
    static partial class QwenPuppet
    {
        // The reverse shot sees the back of her left hand. It is foreshortened
        // and settles toward camera on the right page. Keep this arm independent
        // of the moving fan, the purchase nod and the book underneath.
        static readonly Piece pageArm=Cel(
            new(731,948),new(750,920),new(779,887),new(819,854),
            new(863,825),new(894,810),new(919,803),new(937,805),
            new(943,811),new(939,850),new(944,869),new(954,884),
            new(955,897),new(951,923),new(965,937),new(976,954),
            new(975,971),new(982,984),new(979,1016),new(971,1048),
            new(982,1071),new(977,1097),new(984,1117),new(985,1140),
            new(994,1176),new(1007,1216),new(1008,1257),new(999,1294),
            new(981,1327),new(957,1357),new(927,1379),new(899,1391),
            new(874,1396),new(849,1391),new(811,1368),new(782,1333),
            new(754,1280),new(746,1263),new(732,1274),new(704,1285),
            new(669,1291),new(647,1304),new(627,1322),new(616,1329),
            new(607,1328),new(605,1325),new(611,1317),new(632,1296),
            new(648,1285),new(631,1293),new(594,1326),new(583,1332),
            new(572,1331),new(570,1329),new(562,1334),new(553,1333),
            new(549,1330),new(551,1320),new(542,1320),new(541,1317),
            new(548,1301),new(577,1256),new(593,1246),new(629,1225),
            new(645,1221),new(702,1209),new(704,1190),new(709,1172),
            new(736,1135),new(763,1081),new(747,1030),new(740,1007),
            new(738,987),new(739,972));

        static void HoldPage(Control c,float originX){
            var origin=new Vector2(originX+33,195);
            var frame=ScaleAt(origin,new(.38f,.354f));
            Contact(c,frame*new Vector2(635,1314),new(47,8),-.25f,Col("65331f8f"));
            Contact(c,frame*new Vector2(714,1285),new(33,7),-.23f,Col("58291e80"));
            Contact(c,frame*new Vector2(876,1377),new(47,11),.08f,Col("30122aba"));
            c.DrawSetTransformMatrix(frame);
            pageArm.Paint(c,Texture("qwen-page"));
        }
    }
}
