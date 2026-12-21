extends Node2D
# One pool per casting Regent. Only real on-hit callbacks add projectiles.
# position, lifetime and target are local to the owning actor.
const PROGRAM: String = """
shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
uniform float mode_id=0.;
uniform vec4 phase;
uniform vec4 geometry;
float ns(vec2 p){
 vec3 q=fract(p.xyx*vec3(.1031,.1030,.0973));
 q+=dot(q,q.yzx+33.33);
 return fract((q.x+q.y)*q.z);
}
float turbulence(vec2 p){
 vec2 i=floor(p),f=fract(p);
 f=f*f*(3.-2.*f);
 return mix(mix(ns(i),ns(i+vec2(1.,0.)),f.x),mix(ns(i+vec2(0.,1.)),ns(i+1.),f.x),f.y);
}
float gaussian(float a){return exp(-a*a);}
float fill(float a,float b,float x){return smoothstep(a,b,x);}
float range01(float x){return clamp(x,0.,1.);}
float inkline(float x,float width){return gaussian(x/max(.0001,width));}
float cross_flare(vec2 p,float edge){
 vec2 q=abs(p);
 return 1.-smoothstep(edge*.87,edge*1.09,q.x+q.y+sqrt(q.x*q.y)*4.28);
}
const vec3 sun=vec3(1.0,.49,.098);
const vec3 pearl=vec3(1.,.922,.667);
const vec3 sky=vec3(.125,.472,1.);
const vec3 stream=vec3(.316,.825,1.);
const vec3 core=vec3(1.,1.,.96);
vec4 mapstar(vec2 coords){
 vec2 d=(coords-vec2(.5,.37))*vec2(2.,3.32);
 float radius=length(d);
 float t=phase.x, cover=phase.y, loaded=phase.z, flash=phase.w;
 float index=geometry.x, past=geometry.y, quality=geometry.z;
 float a=.55+.44*sin(3.2*t+.93*index);
 vec3 hue=mix(mix(vec3(.37,.58,1.),sun,.51),sun,max(past,loaded));
 float blade=.361+.099*a+.24*loaded+.16*flash;
 float vertical=d.y+.015;
 float tail=inkline(d.x,.012+.028*max(.0,vertical))*exp(-max(.0,vertical)*1.16)*fill(.03,.18,vertical);
 float halo=exp(-radius*6.31);
 vec2 q=d*vec2(1.02,1.);
 float point=cross_flare(q,blade);
 float white=cross_flare(q,blade*.59);
 float glint=(.17+.52*flash+.43*loaded)*inkline(d.y,.009)*inkline(d.x,.85);
 float glow=halo*(1.+.23*a+.5*loaded+.44*flash);
 vec3 c=(hue*1.33+pearl*.23)*glow+sun*tail*1.37+pearl*glint;
 c+=mix(vec3(1.,.81,.39),vec3(1.,.96,.73),past)*point+core*white;
 c+=vec3(.25,.49,1.)*gaussian(radius/.51)*.16*(1.-past);
 float fall=(1.-smoothstep(1.52,2.07,d.y))*(1.-smoothstep(.82,1.,abs(d.x)));
 return vec4(c*cover*fall*mix(.82,1.,quality),cover*point*.75);
}
// The flight and its after-image share the same curved centreline. Its end
// is anchored to the hit supplied by the game, even for an off-centre foe.
vec4 wake(vec2 coords){
 float t=phase.x, tier=phase.y, n=geometry.x, seed=geometry.y;
 float last=step(6.5,n);
 float x=coords.x,y=coords.y-.5;
 float polarity=mod(n,2.)<.5?-1.:1.;
 float cut=1.-pow(1.-smoothstep(.037,mix(.30,.349,last),t),1.07);
 float amp=geometry.z*polarity*(.167+.047*sin(n*3.17));
 float wave=sin(x*3.14159);
 float axis=amp*wave;
 float dist=y-axis;
 float along=fill(.0,.041,x)*(1.-fill(.94,1.,x));
 float spark=exp(-14.*t);
 float tail=smoothstep(-.04,.12,x-.91*cut);
 float glow=(1.-cut)*tail*along*(.18+.95*tier);
 float speed=x*8.-t*23.;
 float swirl=turbulence(vec2(speed*1.56,n+30.*dist));
 float width=(.01+.029*x+.016*last)*(.77+.39*swirl)*(.87+.85*spark+.16*last);
 float ribbon=inkline(dist,width);
 float beam=inkline(dist,width*.26);
 float scorch=inkline(dist,width*3.33);
 float ring=0.;
 for(int i=0;i<3;i++){
   float j=float(i);
   float phase0=j*2.0944+8.2*x-22.*t+seed;
   float edge=dist-wave*sin(phase0)*(.068+.061*last)*(.58+swirl);
   ring+=inkline(edge,.003+.002*last+.002*x)*(.47+.41*cos(phase0));
   ring+=inkline(edge,.013)*.19;
 }
 vec3 tint=mix(vec3(.086,.41,1.),sun,range01(.35+.75*sin(n*2.63+1.68)+last));
 vec3 plume=mix(sky,tint,.67)*scorch*(.4+.34*last)+tint*ribbon*1.38+pearl*beam*1.68;
 plume+=mix(stream,pearl,smoothstep(.28,.9,x))*ring*.96;
 float dart=inkline(x-(.68+.36*clamp(t*9.,0.,1.)),.109);
 plume+=dart*inkline(dist,.038)*(tint+pearl)*.87;
 plume+=pearl*inkline(abs(dist)-.6*width,.004)*inkline(x-.63,.43)*.55;
 float fleck=pow(turbulence(vec2(28.*x-t*66.,65.*dist+seed)),14.);
 plume+=fleck*inkline(dist,.168)*(pearl+sky);
 plume*=1.-smoothstep(.415,.498,abs(y));
 return vec4(plume*glow*geometry.w,glow*geometry.w*ribbon*.64);
}
vec4 collision(vec2 coords){
 vec2 p=2.*(coords-.5);
 float n=geometry.x,u=geometry.y,t=phase.x;
 float final_hit=step(6.5,n);
 float beat=step(.5,mod(n,2.));
 float seed=19.23*u+13.81*n;
 float orientation=seed+.215*mod(n,3.)+t*(1.85-2.21*beat);
 float kick=exp(-t*(16.-final_hit*8.));
 float flight=1.-exp(-t*(8.68-3.6*final_hit));
 float flash=(1.-smoothstep(.004,.121+.014*final_hit,t));
 float after=1.-smoothstep(.030,.397+.305*final_hit,t);
 float r=length(p);
 float theta=atan(p.y,p.x+.000003);
 float bearing=theta+orientation;
 vec3 hue=mix(sky,vec3(1.,.427,.058),range01(beat*.71+.26+.28*final_hit));
 float noise=turbulence(vec2(p.x*8.+seed,p.y*10.+t*5.));
 float outer=.152+.60*flight+.092*(noise-.5);
 float hotRim=inkline(r-outer,.006+.014*kick);
 float ribbon=inkline(r-outer,.059+.029*kick);
 float sweep=pow(range01(.48+.54*cos(3.*bearing-6.2*r)),2.);
 float rad=.42+.17*sin(n*3.77);
 vec2 temp=vec2(p.x*cos(rad)-p.y*sin(rad),p.x*sin(rad)+p.y*cos(rad));
 float bevel=1.09*cross_flare(temp,.238+.597*kick)*after;
 float vein=0.;
 float mist=0.;
 for(int j=0;j<2;j++){
   float theta2=theta*(j==0?7.34:12.41)+float(j)*16.71+seed;
   float b=floor(theta2);
   float start=ns(vec2(b,seed+float(j)));
   float x=abs(fract(theta2)-.5);
   float tip=(.286+.56*start)*(.44+.63*flash+.104*final_hit);
   float w=.009+.111*start*range01(1.-r/max(.001,tip));
   float dash=fill(.05,.23,r)*(1.-smoothstep(.51*tip,tip,r));
   vein+=inkline(x,w)*dash;
   mist+=inkline(x,w*2.5)*dash;
 }
 float steel=exp(-9.*r)*(.41+3.*flash+.88*final_hit);
 float near_line=inkline(p.y+.07*sin(n*3.2)*p.x,.005+.008*kick)*inkline(p.x,.91)*(.29+.81*flash);
 float blend=geometry.w*phase.y*(1.-smoothstep(.76,.99,r));
 // The face of the impact opens quickly. Keep the opponent legible during the tail.
 float aperture=.92-.57*smoothstep(.048,.151,t);
 blend*=aperture;
 float shade=exp(-5.*r)*.21*after;
 vec3 c=(hue*(.349*ribbon+.64*hotRim)+pearl*.81*hotRim)*sweep*after;
 c+=hue*(mist*.56+steel*1.23)+core*(vein*.93+bevel+steel*.69);
 c+=pearl*near_line*after;
 c+=sky*inkline(r-.16,.11)*after*.28;
 // An expanding, irregular crown instead of seven concentric circles.
 if(final_hit>.5){
    float s0=theta*7.4+seed;
    float s1=ns(vec2(floor(s0),seed));
    float lane=inkline(fract(s0)-.5,.027+.13*s1);
    float n0=turbulence(vec2(10.*theta,r*2.1-.82*t));
    float cap=.27+.56*(1.-exp(-t*9.));
    float burst=smoothstep(.012,.077,t)*(1.-smoothstep(.169,.405,t));
    float blades=lane*inkline(r-cap*.76,.18+.11*s1)*(.09+.93*s1);
    float corepulse=exp(-26.*abs(t-.06))*inkline(r,.43);
    float fragments=inkline(r-cap*(.47+.62*n0),.017+.009*n0);
    c+=burst*(sun*fragments*1.13+pearl*blades*1.35+sky*inkline(r-.58,.22)*n0*.6);
    c+=corepulse*(pearl+sun);
    shade+=burst*inkline(r,.65)*.28;
 }
 return vec4(c*blend,min(.87,blend*(shade+steel*.32+bevel*.37)));
}
vec4 zenith(vec2 coords){
 float t=phase.x;
 float fade=1.-smoothstep(.197,.643,t);
 float strike=exp(-20.*abs(t-.041));
 float seed=geometry.y;
 float power=phase.y*(.82+.18*geometry.w);
 vec2 q=vec2((coords.x-.5)*2.,(.768-coords.y)*4.32653);
 float y=q.y;
 q.x-=y*(.073+seed*.096);
 float x=q.x;
 float f=turbulence(vec2(14.*x+seed,3.*y+t*15.));
 float ink=turbulence(vec2(32.*x+seed*3.,2.*y+t*18.));
 float v=1.-smoothstep(.085,.396,t);
 float body=(.057+.069*strike+.044*f)*(.78+.32*smoothstep(.0,.39,y));
 float width=body*(1.-.65*smoothstep(.154,.374,t));
 float edge=inkline(abs(x)-width,.029+.038*f);
 float corebody=inkline(x,width);
 float spread=inkline(x,.34+.14*f);
 float lead=smoothstep(-.124,.012,y)*(1.-smoothstep(2.58,3.31,y));
 float scourge=inkline(abs(x+.034*sin(y*7.+t*34.))-.24-.083*f,.013);
 float strip=pow(range01(ink*1.13),7.);
 vec3 fire=mix(vec3(.118,.38,1.),vec3(1.,.534,.134),smoothstep(.0,.13,t));
 vec3 c=lead*(fire*(.26*spread+edge*.72+scourge*.31)+core*corebody*1.24)*v;
 c+=lead*stream*(.32*inkline(abs(x)-.461-.19*f,.009)+.21*inkline(abs(x)-.307-.19*ink,.018))*v;
 c+=lead*mix(stream,pearl,ink)*strip*spread*1.11*fade;
 float side=abs(x)-.12-.17*y;
 float spray=inkline(side+.08*f,.139)*pow(range01(1.15*ink),3.)*smoothstep(-.12,.08,y)*(1.-smoothstep(.48,1.91,y));
 c+=spray*sun*fade;
 float plane=length(vec2(q.x,(q.y+.23)*4.12));
 float reach=1.-exp(-t*10.);
 c+=mix(pearl,sun,reach)*inkline(plane-reach*.946,.022+.038*ink)*fade*.76;
 c+=sun*inkline(plane,.84)*fade*.55;
 c+=pearl*inkline(y-.013,.009)*inkline(x,.81)*v;
 float bound=1.-smoothstep(.82,.988,abs(coords.x*2.-1.));
 return vec4(c*bound*power,lead*v*corebody*.76*power);
}
void fragment(){
 if(mode_id<.5){COLOR=mapstar(UV);}
 else if(mode_id<1.5){COLOR=wake(UV);}
 else if(mode_id<2.5){COLOR=collision(UV);}
 else{COLOR=zenith(UV);}
}

"""
const DIRECTION := [Vector2(.103,.229),Vector2(.214,.137),Vector2(.32,.166),Vector2(.413,.218),Vector2(.609,.296),Vector2(.775,.232),Vector2(.705,.121)]
const MAX_WAVES := 16
const GOLD:=Color("ffd58a")
const BLUE:=Color("82cdff")
const PALE:=Color("fff7df")
var shader_pass: Shader
var stars:Array[ColorRect]=[]
var streaks:Array[ColorRect]=[]
var columns:Array[ColorRect]=[]
var impacts:Array[ColorRect]=[]
var positions:=PackedVector2Array()
var waves:Array[Dictionary]=[]
var age:float=0.
var since:float=0.
var hold:float=0.
var level:int=2
var stage:int=0
var cursor:int=0
var finale:bool=false
var trace:bool=false
var fit:float=1.
var cost:float=1.
var halo:GradientTexture2D

func _quad(tag: String, mode: float) -> ColorRect:
	var view:=ColorRect.new()
	view.name=tag
	# Keep the incoming light behind the character, but place its contact over the foe.
	if mode==2.:view.z_index=1
	view.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var mat:=ShaderMaterial.new()
	mat.shader=shader_pass
	mat.set_shader_parameter("mode_id",mode)
	view.material=mat
	view.hide()
	add_child(view)
	return view

func _ready()->void:
	shader_pass=Shader.new()
	shader_pass.code=PROGRAM
	trace=OS.get_environment("ASTRA_PREVIEW_TRACE")=="1"
	halo=GradientTexture2D.new()
	halo.width=72
	halo.height=72
	halo.fill=GradientTexture2D.FILL_RADIAL
	halo.fill_from=Vector2(.5,.5)
	halo.fill_to=Vector2(1.,.5)
	var grad:=Gradient.new()
	grad.offsets=PackedFloat32Array([0.,.10,.26,.50,.85,1.])
	grad.colors=PackedColorArray([Color.WHITE,Color(1.,1.,1.,.86),Color(1.,1.,1.,.48),Color(1.,1.,1.,.16),Color(1.,1.,1.,.02),Color.TRANSPARENT])
	halo.gradient=grad
	for i in range(7):stars.append(_quad("North"+str(i),0.))
	for i in range(MAX_WAVES):streaks.append(_quad("Wake"+str(i),1.))
	for i in range(8):columns.append(_quad("Zenith"+str(i),3.))
	for i in range(MAX_WAVES):impacts.append(_quad("Hit"+str(i),2.))
	reset()

func reset()->void:
	for item in stars:item.hide()
	for item in streaks:item.hide()
	for item in impacts:item.hide()
	for item in columns:item.hide()
	age=0.
	since=0.
	hold=0.
	stage=0
	finale=false
	cursor=0
	waves.clear()
	positions.clear()
	hide()
	set_process(false)
	queue_redraw()

func arm(quality: int)->void:
	reset()
	level=clampi(quality,0,2)
	hold=2.4
	# Translate the sky into the same local axes as on-hit coordinates.
	var xf:=get_global_transform_with_canvas()
	var screen:=get_viewport_rect().size
	var ratio:=minf(screen.x/1920.,screen.y/1080.)
	var origin:Vector2=xf*Vector2.ZERO
	var gap:=maxf(0.,(screen.x-1920.*ratio)*.5)
	var transform_to_local:=xf.affine_inverse()
	cost=[.54,.83,1.][level]
	fit=clampf(ratio/maxf(.001,xf.x.length()),.75,1.45)
	var party:=int(get_parent().get_parent().get_meta("astra_cp_party",1))
	var size_factor:=1. if party==1 else .69
	for i in range(7):
		var pos:Vector2=DIRECTION[i]*Vector2(1920.,1080.)*ratio
		pos+=Vector2(gap,(screen.y-1080.*ratio)*.5)
		if party>1:
			pos.x=clampf(origin.x+(pos.x-545.*ratio-gap)*size_factor,screen.x*.055,screen.x*.937)
			pos.y+=(float(get_parent().get_parent().get_meta("astra_lane",0.))*.08)*screen.y
		positions.append(transform_to_local*pos)
	fit*=size_factor
	show()
	set_process(true)
	_update_sky()
	queue_redraw()
	if trace:print("ASTRA7 ARM tier=",level," viewport=",screen," anchor=",origin," nodes=",positions.size())

func _point(i:int)->Vector2:
	return positions[i]+Vector2(3.8*sin(age*1.54+.71*i),4.1*cos(age*1.83+.66*i))*fit

func strike(at:Vector2,number:int,primary:bool,quality:int)->void:
	if positions.is_empty():arm(quality)
	var s:=clampi(number,1,7)
	if s!=stage or primary:
		stage=s
		since=.0
		finale=s==7
	hold=.85 if s==7 else 2.4
	var from:=_point(s-1)
	var tangent:=from.direction_to(at)
	var dist:=maxf(from.distance_to(at),18.)
	var slot:=cursor%MAX_WAVES
	cursor+=1
	for i in range(waves.size()-1,-1,-1):
		if waves[i].slot==slot:waves.remove_at(i)
	var end_hit:=s==7
	var width:float=(460. if end_hit else 319.)*fit
	var view:=streaks[slot]
	view.rotation=tangent.angle()
	view.position=from+tangent*(-21.*fit)-Vector2(-tangent.y,tangent.x)*width*.5
	view.size=Vector2(dist+42.*fit,width)
	var orb:=impacts[slot]
	var extent:float=(510. if end_hit else 362.)*fit
	orb.size=Vector2.ONE*extent
	orb.position=at-orb.size*.5
	var bend:float=clampf(dist/1040.,.22,1.0)
	var seed:float=fmod(absf(at.x*.0025+at.y*.0073),1.)
	var info:=Vector4(float(s),seed,bend,1. if primary else .73)
	view.material.set_shader_parameter("geometry",info)
	orb.material.set_shader_parameter("geometry",info)
	if end_hit:
		var beam:=columns[slot%8]
		beam.size=Vector2(490.,1060.)*fit
		beam.position=at-beam.size*Vector2(.5,.768)
		beam.material.set_shader_parameter("geometry",info)
		beam.visible=true
	var entry:Dictionary={"slot":slot,"where":at,"step":s,"main":primary,"age":.0,"duration":.805 if end_hit else .474,"seed":seed}
	waves.append(entry)
	_paint(entry)
	_update_sky()
	queue_redraw()
	if trace:print("ASTRA7 HIT ",s," primary=",primary," at=",at," slot=",slot," t=",snappedf(age,.001))

# The game can pause between two damage events to remove a defeated target.
# Keep the charge until the spell closes. A guard time only covers cancelled casts.
func finish_cast()->void:
	if not visible:return
	if not finale:hold=minf(hold,.255)
	if trace:print("ASTRA7 CLOSE last=",stage," t=",snappedf(age,.001))

func _paint(e:Dictionary)->void:
	var n:int=e.slot
	var span:float=e.age
	var last:bool=e.step==7
	var pulse:=Vector4(span,cost,age,level)
	streaks[n].visible=span<(.48 if last else .285)
	if streaks[n].visible:streaks[n].material.set_shader_parameter("phase",pulse)
	if last:
		columns[n%8].visible=span<.65
		columns[n%8].material.set_shader_parameter("phase",pulse)
	impacts[n].material.set_shader_parameter("phase",pulse)
	impacts[n].visible=true

func _process(delta:float)->void:
	age+=delta
	since+=delta
	hold-=delta
	for j in range(waves.size()-1,-1,-1):
		var e:Dictionary=waves[j]
		e.age+=delta
		if e.age>=e.duration:
			if e.step==7:columns[e.slot%8].hide()
			streaks[e.slot].hide()
			impacts[e.slot].hide()
			waves.remove_at(j)
		else:_paint(e)
	if hold<=0. and waves.is_empty():
		if trace:print("ASTRA7 END last=",stage," t=",snappedf(age,.001))
		reset()
		return
	_update_sky()
	queue_redraw()

func _opacity()->float:
	return smoothstep(.0,.26,hold)*(1.-smoothstep(.044,.405,since) if finale else 1.)

func _update_sky()->void:
	var alpha:=_opacity()
	for i in range(7):
		var reveal:=smoothstep(.0,.084,age-.009*i)
		var next:=1.-smoothstep(.01,.12,absf(float(stage-i)))
		var current:=i+1==stage
		var throb:=exp(-since*10.6) if current else .0
		var loaded:=smoothstep(.08,.29,since) if i==stage else 0.
		var large:=1. if i in [0,3,6] else .84
		var w:=fit*(182.+36.*next+79.*throb+45.*loaded+24.*large)
		var star:=stars[i]
		star.size=Vector2(w,w*1.66)
		star.position=_point(i)-star.size*Vector2(.5,.37)
		star.material.set_shader_parameter("phase",Vector4(age,alpha*reveal,loaded,throb))
		star.material.set_shader_parameter("geometry",Vector4(float(i),1. if i<stage else .0,cost,large))
		star.visible=alpha*reveal>.01

func _draw()->void:
	if positions.size()!=7:return
	var alpha:=_opacity()
	if alpha>.0:
		for i in range(7):
			var p:=_point(i)
			var z:=smoothstep(.022,.14,age-i*.012)
			var before:=_point(i-1 if i!=0 else 0)
			if i>0 and z>.0:
				var end:=before.lerp(p,z)
				var tone:=GOLD if i<=stage else Color("acdaff")
				draw_line(before,end,Color(tone,alpha*.105*cost),5.5*fit,true)
				draw_line(before,end,Color(tone,alpha*(.66 if i<=stage else .36)),1.85*fit,true)
				if i==stage and not finale:
					var cut:=smoothstep(.053,.321,since)
					var lead:=before.lerp(end,cut)
					var trail:=before.lerp(end,maxf(.0,cut-.35))
					draw_line(trail,lead,Color(PALE,alpha*.74),2.28*fit,true)
					_glow(lead,27.*fit,PALE,.74*alpha)
			if i==6 and z>.001:draw_line(p,_point(3),Color(GOLD,alpha*.67*z),1.58*fit,true)
			if level>0:
				for k in range(6):
					var progress:=fposmod(age*.637+float(k)*.175+float(i)*.35,1.)
					var rel:=Vector2(27.*sin(k*48.51+i*26.+progress*4.),18.+139.*progress)
					var tint:=BLUE if i>=stage else GOLD
					var dot_at:=p+rel*fit
					draw_line(dot_at,dot_at+Vector2(-.4,5.3)*fit,Color(tint,sin(progress*PI)*.64*alpha*z),1.42*fit,true)
	# Tiny ejected fragments separate ballistically from the pressure front.
	for e in waves:
		var span:float=e.age
		var last:bool=e.step==7
		var n:int=(10+level*8 if last else 3+level*3)
		if not e.main:n=ceili(n*.68)
		for j in range(n):
			var id:float=float(j)+e.seed+float(e.step)*1.67
			var angle:float=2.39996*id
			var speed:float=(.49+.51*absf(sin(id*56.12)))*(826. if last else 519.)
			var vel:=Vector2(cos(angle),sin(angle)*.79-.62)*speed
			var fall:float=771.*span*span
			var loc:Vector2=e.where+(vel*span+Vector2.DOWN*fall)*fit
			var trail:=(vel+Vector2.DOWN*1542.*span)*fit
			var glow:=smoothstep(.0,.041,span)*(1.-smoothstep(.08,.52 if last else .321,span))
			var c:=PALE if j%3==0 else (BLUE if j%2==0 else GOLD)
			if glow>.011:
				draw_line(loc,loc-trail*(.007+.023*absf(sin(id*3.))),Color(c,glow*cost),fit*(2.24 if last else 1.53),true)
				if j%4==0:_glow(loc,12.*fit,c,glow*.69)
func _glow(p:Vector2,r:float,c:Color,alpha:float)->void:
	draw_texture_rect(halo,Rect2(p-Vector2.ONE*r,Vector2.ONE*r*2.),false,Color(c,alpha))
