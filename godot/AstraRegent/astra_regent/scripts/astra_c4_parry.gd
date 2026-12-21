extends "res://astra_regent/scripts/astra_cp_base.gd"
# Parry grants a power. Bind the impact to the confirmation, never to an
# enemy or the last hit in the room. All motion stays local to this actor.
const FIRE := preload("res://astra_regent/scripts/astra_rp_v5b_forge_fire.gd")
const STORM := """
 float h=phase_id;
 float impulse=strike;
 vec2 v=turn(.214)*pos;
 vec2 x=v*vec2(.81,1.17);
 float dist=length(x);
 float front=.061+1.72*h;
 float delta=dist-front;
 float expand=gs(delta*9.2)*impulse;
 vec2 warp=pos*(expand*.18+.007*gs((t-.41)*12.)/(.04+r));
 vec2 q=clamp(uv*.912+vec2(.024,.057)+.021*gust-warp,vec2(.002),vec2(.998));
 vec3 nebula=texture(TEXTURE,q).rgb;
 float lane=haze(v.y,5.7)*gs((v.x-.426)*1.27);
 float under=gs((uv.y-.623)*6.2)*gs((uv.x-layout_uv.x)*3.45);
 vec2 basis=vec2(atan(x.y,x.x+.0001),dist);
 vec3 grit=texture(flow,basis*vec2(2.127,.48)-vec2(.0,h*.71)).rgb;
 float beam=pow(clamp(grit.g*1.43-.23,.0,1.),5.);
 float energy=smoothstep(.193,.495,t)*(1.-smoothstep(.018,.194,h));
 col=vec3(.008,.017,.056)+nebula*(.62-.31*impulse)+glitter(q,t)*(.89-.41*impulse);
 col+=vec3(.072,.25,.595)*under*(.51+energy);
 col+=vec3(.64,.108,.038)*lane*energy*(.48+gas.b);
 col+=vec3(.097,.36,.864)*(expand*(.42+.88*grit.g)+haze(dist,3.7)*impulse);
 col+=vec3(.48,.85,1.)*haze(delta+.017*gust.y,188.)*impulse*(.18+beam);
 col+=mix(vec3(.153,.433,.84),vec3(.986,.39,.135),smoothstep(-.05,.28,v.x))*impulse*beam*haze(r,1.95)*1.7;
 col+=vec3(.98,.82,.46)*haze(v.y,51.)*haze(v.x,1.82)*impulse;
 alpha=.906*smoothstep(.0,.146,t)*(1.-.74*cool);
"""

# A blunt iron core, incandescing at the bow. Both the wake and the bow
# shock are measured from the surface, even when the trajectory changes.
const IRON := CP+"""
void fragment(){
 vec2 p=(UV-vec2(.2,.5))*vec2(11.,4.);
 float time=state.x;
 float contact=state.y;
 float wake=state.z;
 float deflect=abs(state.w);
 vec2 q=rot(state.w<.0?2.803593:.0)*p*vec2(.914,1.112);
 float angle=atan(q.y,q.x+.0001);
 float r=length(q);
 float z=sqrt(max(.0,1.-dot(q,q)));
 vec2 f=rot(.23+.56*time)*vec2(atan(q.x,z+.25),asin(clamp(q.y,-1.,1.)));
 vec3 stone=texture(mineral,.266*f+vec2(time*.094,.0)).rgb;
 vec3 plates=texture(mineral,.802*f+.035*stone.gb).rgb;
 vec3 grit=texture(mineral,2.371*f+.013*plates.rg).rgb;
 float silhouette=.049*sin(7.*angle-2.1*time)+.035*sin(13.*angle+1.74*time)+.022*cos(19.*angle);
 float rim_dist=r-.946+silhouette+.15*(stone.r-.5)+.071*(plates.b-.5);
 float solid=1.-smoothstep(-.009,.008,rim_dist);
 float terrain=.45*stone.r+.32*plates.g+.23*grit.b;
 vec2 faults=f+vec2(.062,-.12)+.15*(plates.gb-.5)+.043*(grit.rb-.5);
 float vein=min(abs(faults.y-.28*faults.x+.059*sin(f.x*9.)),abs(faults.x+.46*faults.y-.22+.08*sin(f.y*5.)));
 float melt=glow(vein,68.)+glow(vein,13.)*.387+.67*glow(terrain-.63,53.);
 float facing=sat(.38-.72*q.x-.32*q.y+.28*z);
 vec3 burnt=vec3(.016,.008,.025)+vec3(.44,.257,.147)*terrain*terrain*(.43+facing);
 burnt+=vec3(.49,.512,.728)*pow(sat(1.7*grit.g*stone.r),5.)*facing;
 vec3 amber=vec3(1.,.243,.042);
 vec3 flame=vec3(1.,.751,.209);
 vec3 white=vec3(1.,.971,.812);
 vec3 ice=vec3(.126,.562,1.);
 vec3 fuel=mix(amber,ice,deflect*.81);
 flame=mix(flame,vec3(.49,.87,1.),deflect*.87);
 float heat=(.23+.72*facing+.448*contact);
 vec3 fire=fuel*(1.19*melt+.174)*heat+flame*pow(sat(melt),3.)*heat;
 float bright=glow(rim_dist,6.6)+.93*glow(rim_dist+.025,34.);
 float bow=glow(rim_dist+.196*(grit.g-.5),4.36)*(.47+.87*facing);
 vec3 core=burnt+fire+fuel*bow+flame*bright+white*glow(rim_dist,93.);
 // A turbulent, hollow wake, narrowing into fast filaments.
 float x=max(.0,p.x);
 float y=abs(p.y);
 vec2 st=vec2(p.x*.207-time*2.77,p.y*.73);
 vec3 wind=texture(mineral,st).rgb;
 vec3 whirl=texture(mineral,st*vec2(1.85,2.41)+wind.gb*.16).rgb;
 float curl=.72*wind.r+.28*whirl.g;
 float spread=.884+.194*x-.032*x*x;
 float sheet=abs(y-spread+.43*(curl-.46));
 float depth=(1.-smoothstep(.627+1.03*wake,1.07+7.53*wake,x))*smoothstep(-.858,.16,p.x);
 depth*=smoothstep(.0,.179,wake);
 float strip=glow(sheet,6.4)*(.43+wind.g)*depth;
 float gas=(1.-smoothstep(.1,1.47,y+.63*(curl-.57)))*depth;
 float thread=pow(sat(whirl.b+.166),4.)*gas;
 float front=glow(rim_dist-.124+.045*wind.r,37.)*facing;
 float tail=gas*(.23+.67*curl)+strip+thread;
 vec3 plume=fuel*(tail+bow)*1.47+flame*(strip+.79*thread+bright)+white*(.46*strip+.93*front);
 plume+=ice*deflect*(strip+.33*gas)*1.59;
 vec3 col=mix(plume,core,solid);
 col+=vec3(.931,.99,1.)*contact*glow(length(p+vec2(.495,.743)),3.27)*1.72;
 float outline=sat(solid+bow+bright+front+tail*1.35);
 float taper=(1.-smoothstep(1.56,1.98,y))*smoothstep(-2.17,-1.42,p.x);
 COLOR=vec4(col,outline*taper*intensity);
}
"""

const SWEEP := CP+"""
void fragment(){
 vec2 p=(UV-.5)*2.47;
 float t=state.x;
 float span=state.y;
 float clash=state.z;
 float turn=state.w;
 float a=atan(-p.y,p.x+.00001);
 float f=sat(a/span);
 float r=length(p);
 vec2 st=vec2(a*.47+t*.33,r*2.53);
 vec3 n=texture(mineral,st).rgb;
 vec3 band=texture(mineral,vec2(a*.21+t*.78,r*5.262)+n.gb*.046).rgb;
 float tip=.988-.043*f-.171*f*f;
 float edge=r-tip;
 float trace=glow(edge,51.)+.42*glow(edge+.073,39.);
 float wisps=glow(edge+.24-.138*band.g,9.)*pow(sat(n.r+.264),3.);
 float taper=smoothstep(-.076,.032,a)*(1.-smoothstep(.15,1.,f));
 float wing=smoothstep(.17,.78,r)*(1.-smoothstep(.85,1.,r));
 float streak=glow(edge+.137+.008*n.r,178.)+.6*glow(edge-.023,249.);
 float wake=(trace+wisps+.27*wing+.82*streak)*taper;
 vec3 deep=vec3(.093,.191,.692);
 vec3 cyan=vec3(.214,.778,.997);
 vec3 col=deep*(.66+n.b)+cyan*(trace+.79*wisps+turn*.267)+vec3(.77,.91,1.)*streak;
 col+=vec3(.621,.447,.778)*band.g*wing*(.37+clash);
 COLOR=vec4(col,sat(wake*1.18)*intensity);
}
"""

# The impact rolls away from the guard in a foreshortened pressure front.
# The nearer arc sheds hot spray, while the far edge fades into the sky.
const BLAST := CP+"""
void fragment(){
 vec2 p=(UV-.5)*2.27;
 float h=state.x;
 float wave=state.y;
 float hot=state.z;
 float near_side=1.-smoothstep(-.38,.91,p.y);
 float a=atan(p.y,p.x+.0001);
 vec3 eddy=texture(mineral,vec2(a*.784,h*-.547)+p*.117).rgb;
 float d=length(p)-wave+(.007+.027*wave)*(eddy.b-.5);
 float fringe=glow(d,92.)+.37*glow(d+.063+.017*eddy.g,168.);
 float wake=glow(d+.022+.163*eddy.r,21.)*(1.-smoothstep(.0,.074,d));
 float fog=glow(d,15.)*(.17+.69*eddy.g);
 float gap=.36+.79*pow(sat(eddy.g+.16),2.);
 float brush=sat(fringe+fog+wake*.65)*(.33+.72*near_side)*gap;
 vec3 blue=vec3(.07,.47,.93);
 vec3 rim_color=mix(blue,vec3(1.,.339,.041),hot*.68+.21*near_side);
 vec3 col=rim_color*(.47+fog+.94*wake)+vec3(.845,.944,1.)*fringe;
 COLOR=vec4(col,brush*intensity);
}
"""
const DUST := CP+"""
void fragment(){
 vec2 p=vec2((UV.x-.5)*2.,1.-UV.y);
 float h=state.x;
 float reach=state.y;
 float x=abs(p.x);
 vec3 n=texture(mineral,p*vec2(.934,.547)-vec2(sign(p.x)*reach*.61,h*.339)).rgb;
 vec3 mist=texture(mineral,p*vec2(2.154,.911)+n.rg*.21+vec2(.0,-h*.173)).rgb;
 float crest=glow(x-reach+.087,17.);
 float height=(.114+.17*reach+.373*crest)*(.34+.67*n.g+.47*mist.b);
 float haze=(1.-smoothstep(-.22,.088,p.y-height))*smoothstep(.0,.074,p.y);
 float falloff=(1.-smoothstep(reach-.037,reach+.083,x))*smoothstep(.028,.237,x);
 float rimlight=glow(p.y-.131,26.);
 vec3 col=mix(vec3(.123,.176,.322),vec3(.506,.71,.883),mist.b);
 col+=vec3(.57,.84,1.)*(.487*crest+.55*rimlight);
 COLOR=vec4(col,haze*falloff*intensity);
}
"""

var iron: Sprite2D
var crescent: Sprite2D
var shine: Sprite2D
var blast: Sprite2D
var dust: Sprite2D
var grip := Vector2.ZERO
var axis := Vector2.RIGHT
var reach := .0
var ore := Vector2.ZERO
var contact := Vector2.ZERO
var joint := Vector2.ZERO
var spark_origin := Vector2.ZERO
var heading := .0
var h := .0
var landed := false
var alive := .0
var energy := .0
var flash := .0
var drive := .0
var push := .0
var swept := .0
var scale_k := .0
var linked := false
var ore_alpha := .0

func _build() -> void:
	environment(ICE,STORM,bank.v5_galaxy)
	crescent=field("DescendingEdge03",SWEEP,true)
	iron=field("StarIron",IRON,true)
	for i in 2:halves.append(field("StarIronCut03",FRACTURE,true))
	blast=field("ShearFront",BLAST,true)
	dust=field("BootDust",DUST,true)
	shine=field("Anneal",FIRE.MARK,false,BLADE)
	shine.material.set_shader_parameter("grain",bank.v5_turbine)
	shine.material.set_shader_parameter("curl",FLOW)

func _tick() -> void:
	var elapsed := ready_at("power")
	landed=elapsed>=.0
	h=maxf(.0,elapsed)
	pulse=h
	energy=1.-smoothstep(.042,.478,h) if landed else .0
	flash=1.-smoothstep(.018,.169,h) if landed else .0
	power=energy
	alive=smoothstep(.0,.121,t)*(1.-smoothstep(.367,.742,h))
	scale_k=lerpf(.543,1.,size_k)
	# The orbiting royal sword follows the caster's wrist. Its physical
	# pivot, the seam between the halves and the tip use one fixed length.
	var windup:=smoothstep(.0,.272,t)
	var pre:=smoothstep(.334,.546,t)
	var part:=smoothstep(.0,.066,h)
	drive=smoothstep(.019,.201,h)
	var relax:=smoothstep(.287,.662,h)
	cut_progress=1. if landed else pre
	var stroke:=.723*cut_progress+.277*part
	var angle:=-.067-.513*windup+.831*cut_progress+.254*part+.148*drive-.206*relax
	axis=Vector2.from_angle(angle)
	var blade_axis:=Vector2.from_angle(CUT_ANGLE)
	var normal:=Vector2(-blade_axis.y,blade_axis.x)
	reach=545.*scale_k
	var pivot:=Vector2(219.,-423.)*scale_k
	# Keep the same working height even in compact and reduced tiers.
	pivot.y-=141.*(1.-scale_k)
	grip=pivot+(Vector2(-55.,209.)-Vector2(-3.,86.)*windup-Vector2(-52.,123.)*cut_progress+Vector2(15.,54.)*drive+Vector2(-47.,28.)*relax)*scale_k
	joint=pivot+blade_axis*(reach*.709)
	contact=grip+axis*(reach*.709)
	var behind:=Vector2(-axis.y,axis.x)
	# Surface spark, then the point travelling across the hot core.
	spark_origin=contact+behind*(21.*scale_k)
	if landed:spark_origin=spark_origin.lerp(joint,smoothstep(.0,.074,h))
	emitter(joint)
	swept=sin(PI*stroke)
	var arc_gain:=(.09+.83*swept+.34*energy+.39*sin(PI*drive))*alive*(1.-.83*relax)
	var span:=.176+.97*stroke+.194*energy-.31*relax
	place(crescent,grip,Vector2.ONE*reach*2.47,angle,arc_gain,Vector4(t,span,flash,drive))
	var incoming:=Vector2.from_angle(-.32)
	var approach:=pow(clampf(t/.537,.0,1.),1.49)
	var radius:=116.*scale_k
	shard_size=radius
	ore=joint+incoming*(1157.*(1.-approach) if not landed else .0)
	heading=incoming.angle()
	var offset:=incoming*3.3*radius
	var wake:=1.-smoothstep(.0,.114,h)
	break_k=smoothstep(.012,.051,h) if landed else .0
	ore_alpha=smoothstep(.061,.223,t)*(1.-break_k)
	place(iron,ore+offset,Vector2(11.,4.)*radius,heading,ore_alpha,Vector4(t,.7*flash,wake,.0))
	_fracture(radius,normal,blade_axis)
	_blade_log()
	var wave:=1.-pow(1.-clampf(h/.453,.0,1.),2.1)
	var force:=smoothstep(.0,.047,h)*(1.-smoothstep(.16,.481,h))
	place(blast,joint,Vector2(1190.,512.)*scale_k,CUT_ANGLE,force*.79,Vector4(h,wave,flash,.0))
	var plume:=smoothstep(.053,.182,h)*(1.-smoothstep(.262,.58,h))
	place(dust,Vector2(joint.x-69.,-76.),Vector2(974.,166.)*scale_k,.0,plume*.82,Vector4(h,wave,.0,.0))

	# A real Sovereign Blade already on the field may catch the echo.
	linked=blade_anchor()
	shine.hide()
	if landed and linked:
		shine.show()
		shine.transform=_blade_xf
		shine.modulate.a=sin(PI*smoothstep(.145,.722,h))
		shine.material.set_shader_parameter("state",Vector4(.97-smoothstep(.119,.701,h),t,.0,.0))

func _distant() -> void:
	var heat:=ore_alpha*(1.-.68*flash)
	picture(rear,gradient,ore,Vector2(315.,197.)*scale_k,heading,heat*.641,COPPER)
	picture(rear,gradient,grip+axis*reach*.68,Vector2(reach*.66,87.),axis.angle(),alive*(.3+.32*energy),ICE)
	if not landed:return
	picture(rear,gradient,joint,Vector2(703.,24.)*scale_k,CUT_ANGLE,.7*energy,SUN)
	picture(rear,gradient,spark_origin,Vector2(339.,147.)*scale_k,CUT_ANGLE,.53*flash,ICE)
	for chunk in halves:
		if chunk.visible:
			picture(rear,gradient,chunk.position,Vector2(1.28,.68)*shard_size,chunk.rotation,chunk.modulate.a*.4,COPPER)

	# Ground pressure propagates outwards from the Regent's stance.
	var wave := 1.-pow(1.-clampf(h/.551,.0,1.),2.36)
	var amplitude := smoothstep(.0,.049,h)*(1.-smoothstep(.19,.572,h))
	var origin := Vector2(36.,-1.)
	picture(rear,gradient,origin,Vector2(692.,62.)*scale_k,.0,.53*amplitude,ICE)
	for side in [-1.,1.]:
		for j in range(9+6*tier):
			var seed := fposmod(j*.72417,1.)
			var u := clampf((h-.004*j)/(.284+.203*seed),.0,1.)
			var drift := (82.+592.*wave)*(.52+.53*seed)
			var height := (177.+293.*fposmod(j*.871,1.))*u*(1.-u)
			var p := origin+Vector2(side*drift,-height)
			var radius := Vector2(26.+44.*seed,2.+3.*seed)
			picture(rear,gradient,p,radius,.184*side,amplitude*.62,ICE if j%3 else IVORY)
			rear.draw_circle(p,(1.+seed*2.)*size_k,Color(IVORY,amplitude))

func _draw() -> void:
	var angle := axis.angle()
	var tip := grip+axis*reach
	var half_length:=reach*.587
	var col:=ICE.lerp(IVORY,flash)
	var width:=half_length*BLADE.get_width()/BLADE.get_height()
	var center:=grip+axis*(reach*.431)
	streak(grip+axis*reach*.248,tip,48.*scale_k,ICE,alive*(.266+.39*energy))
	picture(self,BLADE,center,Vector2(width,half_length),angle+PI*.5,alive,WHITE)
	var lower:=Vector2(-axis.y,axis.x)*width*.181
	streak(grip+axis*reach*.273+lower,tip,15.*scale_k,col,alive*(.22+.461*swept+.537*energy))
	glint(tip,(15.+21.*swept+24.*energy)*scale_k,ICE,alive,angle)

	if not landed:return
	# Brief opposing fans, with sparks thrown both along and off the edge.
	light(spark_origin,Vector2(205.,122.)*scale_k,SUN,.59*flash)
	light(spark_origin,Vector2(612.,9.)*scale_k,IVORY,flash,-.208)
	light(spark_origin,Vector2(59.,451.)*scale_k,ICE,flash,.684)
	glint(spark_origin,(64.+74.*flash)*scale_k,IVORY,energy,-.213)
	for j in range(5+8*tier):
		var phi := CUT_ANGLE+(PI if j%3==0 else .0)+.477*sin(j*6.95)
		var v := Vector2.from_angle(phi)
		var u := clampf((h-.036*fposmod(.617*j,1.))/(.193+.134*fposmod(.425*j,1.)),.0,1.)
		if u<=.0 or u>=1.:continue
		var s := 1.-(1.-u)**2
		var end := spark_origin+v*(123.+339.*fposmod(j*.749,1.))*s*scale_k
		var start := end-v*(29.+106.*absf(sin(j*3.87)))*(1.-u)*scale_k
		var gain := smoothstep(.0,.113,u)*(1.-smoothstep(.34,1.,u))
		streak(start,end,11.*scale_k,SUN if j%3 else ICE,gain*.84)
		draw_line(start,end,Color(IVORY,gain*.84),2.22*scale_k,true)
	for j in range(24+29*tier):
		var r := fposmod(j*.76391,1.)
		var dt := h-.061*fposmod(j*.3187,1.)
		var u := dt/(.187+.37*r)
		if u<.0 or u>=1.:continue
		var dir := (CUT_ANGLE if j%3 else CUT_ANGLE+PI)+(.94+.78*r)*sin(j*4.831)
		var v := Vector2.from_angle(dir)
		var distance := (99.+490.*fposmod(j*.4713,1.))*scale_k
		var speed := 1.-pow(1.-u,2.45)
		var p := spark_origin.lerp(joint,1.-smoothstep(.0,.057,dt))+v*distance*speed+Vector2.DOWN*481.*dt*dt
		var a := (1.-smoothstep(.31,1.,u))*alive
		var trail_size := (41.+92.*r)*(1.-u)*scale_k
		var tint_k := ICE if j%3==0 else SUN
		if j%6==1:
			shard(j,p,(6.+19.*r)*scale_k,G*j+14.*dt,a,Color("ffc393"))
			light(p,Vector2.ONE*(13.+33.*r)*scale_k,COPPER,a*.62)
		else:
			light(p-v*trail_size*.48,Vector2(trail_size,3.+6.*r),tint_k,a*.81,dir)
			light(p-v*trail_size*.31,Vector2(trail_size*.62,1.+1.68*r),IVORY,a,dir)
			draw_circle(p,(.9+1.58*r)*size_k,Color(IVORY,a))
	if linked:afterimage("power",_blade_tip,ICE,spark_origin,.713)

# Each hemisphere is its own canvas item. The exposed face opens as
# the pieces pitch away; its major axis is the line cut by the sword.
const CUT_ANGLE:=.505
const FRACTURE:=CP+"""
void fragment(){
 vec2 p=(UV-.5)*2.64;
 float time=state.x;
 float side=state.y;
 float opening=state.z;
 float heat=state.w;
 vec2 q=rot(.825)*p*vec2(.914,1.112);
 float angle=atan(q.y,q.x+.0001);
 float r=length(q);
 float z=sqrt(max(.0,1.-dot(q,q)));
 vec2 f=rot(.23+.56*time)*vec2(atan(q.x,z+.25),asin(clamp(q.y,-1.,1.)));
 vec3 stone=texture(mineral,.266*f+vec2(time*.094,.0)).rgb;
 vec3 plates=texture(mineral,.802*f+.035*stone.gb).rgb;
 vec3 grit=texture(mineral,2.371*f+.013*plates.rg).rgb;
 float d=r-.946+.049*sin(7.*angle-2.1*time)+.035*sin(13.*angle+1.74*time)+.022*cos(19.*angle);
 d+=.15*(stone.r-.5)+.071*(plates.b-.5);
 float contour=1.-smoothstep(-.018,.018,d);
 float terrain=.45*stone.r+.32*plates.g+.23*grit.b;
 vec2 faults=f+vec2(.062,-.12)+.15*(plates.gb-.5)+.043*(grit.rb-.5);
 float vein=min(abs(faults.y-.28*faults.x+.059*sin(f.x*9.)),abs(faults.x+.46*faults.y-.22+.08*sin(f.y*5.)));
 float fissure=glow(vein,62.)+.41*glow(vein,12.)+.63*glow(terrain-.63,59.);
 float seam=.028*(grit.b-.49)+.043*sin(p.x*15.)*(.31+plates.b);
 float y=side*(p.y-seam);
 float cap=.018+opening*sqrt(max(.0,1.-p.x*p.x))*mix(.16,.34,step(.0,side));
 float inside=smoothstep(-cap-.014,-cap+.014,y);
 float crust=smoothstep(cap-.03,cap+.01,y);
 float rim=glow(y-cap,46.)+.77*glow(y+cap,51.);
 vec3 coal=vec3(.071,.032,.053)+vec3(.58,.34,.215)*terrain*terrain*(.42+.88*z);
 coal+=vec3(.213,.347,.582)*pow(sat(1.81*grit.g*stone.r),4.);
 vec3 ember=vec3(1.,.204,.018);
 vec3 yellow=vec3(1.,.701,.19);
 vec3 hot=vec3(1.,.956,.814);
 vec3 cracks=(ember*(fissure+.134*z)+yellow*pow(sat(fissure),3.)+hot*.23*fissure)*(.32+.67*heat);
 float molten=heat*(.28+terrain*.96+.36*glow(p.x,1.51)+.42*grit.g);
 vec3 face=ember*(.45+molten)+yellow*molten+hot*pow(sat(molten-.245),3.);
 float rim_light=glow(d,22.)*inside;
 vec3 color=mix(face,coal+cracks,crust)+rim*mix(ember,hot,heat)+rim_light*(ember+yellow*heat);
 color+=heat*vec3(.31,.76,1.)*glow(y+cap,15.);
 float alpha=contour*inside+glow(y+cap,10.)*contour*.48+rim_light*.72;
 COLOR=vec4(color,sat(alpha)*intensity);
}
"""

var halves:Array[Sprite2D]=[]
var break_k:=.0
var cut_hit:=.0
var opening:=.0
var vfx_debug:=false
var bound_sword:=false
var shard_size:=.0
var cut_progress:=.0

func _fracture(radius:float,normal:Vector2,blade_axis:Vector2)->void:
	var dt:=maxf(.0,h-.028)
	var separate:=smoothstep(.0,.092,dt)
	opening=smoothstep(.0,.186,dt)
	var glow_k:=1.-smoothstep(.097,.449,dt)
	# ejection is fastest on release, followed by gravity and spin.
	# Fragments are constrained to stay clear of the wielder.
	var distance:=(63.*separate+426.*dt)*scale_k
	var drift:=Vector2(-113.,23.)*dt+Vector2.DOWN*(644.*dt*dt)
	for j in 2:
		var sign_n:=1. if j==1 else -1.
		var spin:=sign_n*dt*(1.27 if j==1 else .83)
		var delta:=normal*distance*sign_n+blade_axis*(97.*dt*sign_n)
		var center:=joint+delta+drift*scale_k
		var alpha:=break_k*(1.-smoothstep(.274 if j==1 else .32,.519,dt))
		if center.y>-.68*radius:alpha*=1.-smoothstep(-.68*radius,.196*radius,center.y)
		place(halves[j],center,Vector2.ONE*radius*2.64,CUT_ANGLE+spin,alpha,Vector4(t,sign_n,opening,glow_k))

func _blade_log()->void:
	if not bound_sword:
		var layer:=_caster_layer()
		var model:=layer.get_node_or_null("AstraMoonlight") if is_instance_valid(layer) else null
		vfx_debug=is_instance_valid(model) and model.get("tracing")==true
		bound_sword=true
	if not vfx_debug or t>1.35:return
	var data:=PackedStringArray()
	for value in [t,h,axis.angle(),grip.x,grip.y,reach,joint.x,joint.y,ore.x,ore.y,ore_alpha,break_k,halves[0].position.x,halves[0].position.y,halves[1].position.x,halves[1].position.y,cut_progress]:
		data.append(str(snappedf(value,.0001)))
	print("CLEAVE03 "," ".join(data))

