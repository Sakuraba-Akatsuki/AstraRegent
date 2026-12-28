using Godot;
namespace AstraRegent;

internal static partial class MoonInterface
{
    static partial class QwenPuppet
    {
        // The bare wood at x=1056 is four source pixels lower than the old
        // mask. Follow the gold ridge and then the rising left page separately.
        static readonly Piece counterLip=new(1672,941,
            new(996,484),new(1048,487.5f),new(1059,488.5f),new(1062,487),
            new(1073,480.5f),new(1083,480),new(1097,478),new(1108,476.5f),
            new(1116,476.5f),new(1125,479),new(1137,483.5f),new(1148,480),new(1158,479),
            new(1167,479.5f),new(1201,484),new(1210,483.5f),new(1217,493),new(1287,495),
            new(1287,703),new(996,703));

        // The finger tips, wrist and cuff pass in front of that edge. All points
        // below sample the very same full-resolution transparent cel (1086 x 1448).
        static readonly Vector2[] hem={
            new(939,1259),new(935,1293),new(922,1337),new(905,1363),
            new(883,1385),new(858,1399),new(822,1409),new(783,1414),
            new(751,1413),new(714,1405),new(689,1388),new(675,1369),new(664,1351)
        };
        static readonly Vector2[] handEdge={
            new(664,1351),new(616,1345),new(582,1338),new(573,1338),new(559,1333),
            new(531,1315),new(507,1321),new(491,1326),new(474,1333),new(463,1336),
            new(450,1337),new(435,1336),new(417,1333),new(381,1322),new(355,1325),
            new(330,1336),new(314,1345),new(307,1347.5f),new(297,1348),new(292,1345),
            new(295,1342),new(333,1313),new(325,1316),new(300,1336),new(283,1346),
            new(274,1349),new(265,1350),new(256,1348),new(251,1349),new(241,1348),
            new(237,1345),new(239,1341),new(234,1340),new(233,1338),new(239,1332),
            new(253,1320),new(265,1306),new(278,1294),new(298,1278),new(346,1263),
            new(362,1256),new(374,1257),new(427,1269.5f),new(449,1274),new(462,1275),
            new(483,1268),new(486,1261),new(491,1255),new(515,1244),new(519,1236)
        };
        static readonly Piece handOnLedger=Cel([
            ..handEdge,new(532,1222),new(567,1198),new(628,1161),new(706,1139),
            new(781,1145),new(872,1172),new(922,1196),..hem[..^1]
        ]);
        internal static void Greet(Control c,Vector2 size,QwenPerformance.Pose phase,QwenRig? actor=null)
        {
            var shop=Texture("shopfront");
            var frame=ScaleAt(new(0,74),new(size.X/1672f,(size.Y-74)/941f));
            var point=ArrivalPoint(size,1070,494);
            // Scale only the greeting around the fingertips; the counter, book,
            // merchant hit area and separate inventory portrait stay in place.
            const float greetingRatio=.88f;
            var scale=.171f*greetingRatio*Math.Min(size.X/1920f,(size.Y-74)/1006f);
            var pose=ScaleAt(point-new Vector2(242,1345)*scale,Vector2.One*scale);
            c.DrawSetTransformMatrix(pose);
            if(actor!=null)actor.Draw(c,false);
            else c.DrawTextureRect(Texture("landing"),new Rect2(0,0,1086,1448),false);
            c.DrawSetTransformMatrix(frame);
            counterLip.Paint(c,shop);
            c.DrawSetTransformMatrix(Transform2D.Identity);
            Contact(c,point+new Vector2(75,0)*scale,new Vector2(128,24)*scale,-.13f,Col("57291fa0"));
            Contact(c,point+new Vector2(225,-10)*scale,new Vector2(138,33)*scale,.02f,Col("542226a0"));
            Contact(c,point+new Vector2(522,36)*scale,new Vector2(206,40)*scale,.06f,Col("391628bf"));
            c.DrawSetTransformMatrix(pose);
            if(actor!=null)actor.Draw(c,true);
            else{
                c.DrawPolyline(hem,Col("341639cc"),10f,true);
                handOnLedger.Paint(c,Texture("landing"));
                c.DrawPolyline(handEdge,Col("572131a0"),2.4f,true);
            }
            c.DrawSetTransformMatrix(Transform2D.Identity);
        }
    }
}
