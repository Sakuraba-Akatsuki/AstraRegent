extends "res://astra_regent/scripts/astra_cp_base.gd"
const FIRE := preload("res://astra_regent/scripts/astra_rp_v5b_forge_fire.gd")
const BINARY := """
 vec2 axis=turn(.25+.14*sin(t*1.31))*pos;
 vec2 u=uv*.91+.046+.021*gust;
 vec3 stars=texture(TEXTURE,u).rgb;
 col=vec3(.023,.009,.059)+stars.bgr*vec3(.37,.163,.375)+.72*glitter(uv,t);
 float rise=smoothstep(.0,.309,t);
 for(int i=0;i<2;i++){
  float side=float(i)*2.-1.;
  vec2 d=axis-vec2(side*(.142+.037*rise-.027*strike),.0);
  float sizeRatio=i==0?.857:1.;
  float s=.107*sizeRatio*(.34+.66*rise);
  float len=length(d);
  vec2 p=d/max(.021,s);
  float z=sqrt(max(.0,1.-dot(p,p)));
  vec2 geo=vec2(.45+.149*atan(p.x,z+.0001)+side*.031*t,.5+.297*asin(clamp(p.y,-1.,1.)));
  vec3 surface=texture(extra,geo).rgb;
  float f=surface.g*.81+surface.b*.23;
  vec3 red=vec3(1.,.157,.024);
  vec3 shade=i==0?vec3(.176,.537,1.):red;
  vec3 photosphere=mix(shade*.89,vec3(1.,.87,.436),smoothstep(.21,.83,f))*(.73+.48*z);
  if(i==0)photosphere=mix(vec3(.063,.119,.533),vec3(.82,.961,1.),f*.82+.27*z);
  float flares=gs((len-s-(gas.b-.19)*.066)*47.);
  col+=shade*(.73*haze(len-s,15.)+.76*flares);
  col=mix(col,photosphere,fade(-.002,.001,len-s));
  col+=vec3(1.,.798,.58)*(haze(len-s,211.)+.35*gs(d.y*167.)*gs(d.x*3.7));
 }
 col+=vec3(1.,.631,.241)*gs(axis.y*61.)*gs(axis.x*7.)*(.24+.631*strike);
 alpha=rise*(.96-.72*cool);
"""
const VAULT := """
 vec2 q=turn(.283)*pos;
 float scale=1./(.054+dot(q,q));
 vec2 pull=q*(1.-.056*scale);
 vec2 uv2=vec2(.459,.55)+pull*vec2(.58,.95)+.018*gust;
 vec3 stars=texture(TEXTURE,clamp(uv2,vec2(.001),vec2(.999))).rgb;
 float disk=length(vec2(q.x*1.76,q.y));
 float arms=gs((q.x+.032*sin(8.*q.y+2.*t))*9.);
 col=vec3(.017,.01,.092)+stars*.69+glitter(uv,t);
 col+=vec3(.057,.397,.81)*gs(5.2*r)+vec3(.074,.438,.439)*arms*gas.b;
 col+=vec3(.14,.911,.977)*haze(disk-.29,112.)*strike;
 alpha=smoothstep(.0,.153,t)*(.93-.68*cool);
"""
const AURORA := """
 vec2 q=(uv-vec2(.307,1.352))*vec2(aspect,1.);
 float r0=length(q);
 float b=r0-.938;
 float theta=atan(q.x,-q.y);
 vec2 g=vec2(theta*.56+.4,.17+sqrt(abs(b))*.82);
 vec3 terrain=texture(extra,g).rgb;
 vec3 st=texture(TEXTURE,uv*.943+.021*gust+vec2(-.018*t,.04)).rgb;
 col=vec3(.01,.018,.08)+st*.663+glitter(uv,t);
 float f=sin(3.57*theta-t*.679)+.47*sin(11.23*theta-2.*t);
 float wind=theta+.01*f+.014*gust.y;
 float arc=(b-.142-.079*f-.081*gust.x);
 float bands=texture(flow,vec2(wind*1.75+.126*t,.49+.013*t)).r;
 float haze0=gs(arc*12.)+haze(arc-.058,34.);
 vec3 lights=mix(vec3(.076,.828,.614),vec3(.477,.083,.823),smoothstep(-.069,.144,arc));
 col+=lights*(haze0*.76+gs(arc*4.)*pow(bands,2.))*smoothstep(.0,.42,t);
 col=mix(col,vec3(.021,.036,.091)+terrain*vec3(.071,.167,.216),fade(-.002,.0,b));
 col+=vec3(.192,.591,1.)*haze(b,29.)+vec3(.9,.97,1.)*haze(b,287.);
 alpha=smoothstep(.0,.182,t)*(.91-.584*cool);
"""
const PORTAL := CP+"""
void fragment(){
 vec2 p=(UV-.5)*2.9;
 float time=state.x;
 float speed=state.y;
 float pitch=state.z;
 float fall=state.w;
 vec2 q=p*vec2(1./pitch,1.);
 q=q/(1.+q.x*.074);
 float d=length(q);
 float phi=atan(q.y,q.x+.0001);
 vec3 twist=texture(mineral,rot(.39*time)*q*.387+.03*time).rgb;
 float warp=.087*(twist.r-.5);
 float layer=glow(d-.91-warp,30.)+.51*glow(d-1.022-warp*.34,57.);
 float ring=rim(d-1.04,.004,.01)+.64*rim(d-.832,.004,.01);
 float ticks=glow(sin(phi*45.+time*4.3),9.)*rim(d-1.067,.023,.006);
 vec2 disk=rot(.9*d+.68*time)*q;
 vec3 mist=cloud(.5+disk*.423);
 float rays=pow(sat(.51+.43*cos(phi*8.+6.*time+twist.g)),4.)*glow(d-1.,7.);
 vec3 c=vec3(.012,.023,.086)+mist*.83+space(.5+q*.376);
 c+=vec3(.063,.725,1.)*(layer+.43*rays)+vec3(.84,.99,1.)*(ring+.36*layer);
 c+=vec3(1.,.774,.34)*ticks+vec3(.39,.85,.97)*burst(q*1.92)*speed;
 float a=sat(layer+rays+ticks+ring+.81*(1.-smoothstep(.83,.981,d)));
 COLOR=vec4(c,a*intensity*(1.-smoothstep(1.27,1.421,d)));
}
"""
# Projected curved guard. The illuminated rim is on the enemy side (+X);
# the face and health bar are behind a clear aperture.
const GUARD := CP+"""
void fragment(){
 vec2 p=(UV-.5)*2.56;
 float t=state.x;
 float scale=state.y;
 float wave=state.z;
 float parry=state.w;
 p.y+=.078;
 float r=length(p);
 float radius=.33+.64*scale;
 float z=sqrt(max(.0,radius*radius-r*r));
 vec2 surface=vec2(atan(p.x,z+.001)*.39,asin(clamp(p.y,-1.,1.))*.34);
 vec3 shape=texture(mineral,surface+vec2(.127*t,.04*t)).rgb;
 float wrinkle=shape.g-.5;
 vec3 blue=crystal(surface,.34,t);
 float rimlight=glow(r-radius,29.)+.63*glow(r-radius,91.);
 float arc=atan(p.y,p.x+.001);
 float gleam=glow(r-radius+.061-.018*wrinkle,145.);
 float cells=glow(sin(arc*10.+.167*t),13.)*glow(r-radius+.042,30.);
 float facing=smoothstep(-.9,.44,p.x);
 float bladeSide=smoothstep(.04,.53,p.x);
 float roll=glow((p.y-p.x*.13+.01*wrinkle)-wave*2.31+1.1,15.);
 float centre=1.-smoothstep(.71,.979,r);
 float shine=texture(caustics,.5+surface*.75+.043*shape.rr).a;
 vec3 c=vec3(.026,.2,.41)+blue*.75+vec3(.243,.896,1.)*(rimlight+.672*shine+roll);
 c+=vec3(1.,.797,.377)*(gleam+cells+.49*glow(r-radius+.106,49.));
 c+=vec3(.74,.93,1.)*glow(r-radius,91.);
 float inside=centre*(.24+.49*shine+.47*roll)*(.34+.66*facing);
 float alpha=sat(inside+rimlight+gleam+cells)*mix(.47+.53*facing,bladeSide,parry);
 alpha*=1.-smoothstep(.767,1.,p.y);
 COLOR=vec4(c,alpha*intensity);
}
"""
var aperture: Sprite2D
var gilding: Sprite2D
var star := Vector2.ZERO
var reach := .0
var hold := .0
var flow_k := .0
var twin := .0
var live_blade := false
var forging := -1.
var empower := -1.
var guard := -1.
var end_point := Vector2.ZERO

func _build() -> void:
	match kind:
		"conqueror":
			environment(SUN,BINARY,bank.v5_galaxy,bank.v5_geoid)
		"summon_forth":
			environment(MINT,VAULT,bank.v5_galaxy)
			aperture=field("Summons",PORTAL,true)
		"i_am_invincible":
			environment(ICE,AURORA,bank.v5_brine,bank.v5_geoid)
			aperture=field("Auroral",GUARD)
		"parry":
			environment(ICE,VAULT,bank.v5_galaxy)
			aperture=field("Auroral",GUARD)
	gilding=field("Anneal",FIRE.MARK,false,BLADE)
	gilding.material.set_shader_parameter("grain",bank.v5_turbine)
	gilding.material.set_shader_parameter("curl",FLOW)

func _tick() -> void:
	forging=ready_at("forge")
	empower=ready_at("power")
	guard=ready_at("block")
	reach=smoothstep(.0,.267,t)
	hold=reach*(1.-finish)
	live_blade=blade_anchor()
	end_point=_blade_tip if live_blade else HAND
	gilding.hide()
	var age := maxf(forging,empower-.115)
	if live_blade and age>=.0 and age<1.19:
		var k := smoothstep(.0,1.19,age)
		gilding.transform=_blade_xf
		gilding.modulate.a=sin(k*PI)
		gilding.material.set_shader_parameter("state",Vector4(.986-1.09*k,t,.0,.0))
		gilding.show()
	match kind:
		"conqueror":
			star=cast_point(.367,.259)
			flow_k=smoothstep(.0,.714,forging)
			twin=sin(PI*smoothstep(.0,1.374,empower))
			power=twin
		"summon_forth":
			star=Vector2(351.-63.*reach,-319.+18.*sin(3.1*t))
			flow_k=smoothstep(.0,.958,forging)
			power=sin(PI*flow_k)
			var width := .443+.111*sin(PI*flow_k)
			var radius := 657.*size_k*(.32+.68*reach)*(1.-.66*finish)
			place(aperture,star,Vector2.ONE*radius,.331,hold,Vector4(t,power,width,finish))
		"parry":
			star=HEART+Vector2(52.,-68.)
			flow_k=smoothstep(.0,.684,empower)
			power=sin(PI*flow_k)
			place(aperture,star,Vector2(572.,633.)*size_k,.187,hold,Vector4(t,reach,flow_k,1.))
		"i_am_invincible":
			star=HEART+Vector2(30.,-51.)
			flow_k=smoothstep(.0,.743,guard)
			power=sin(PI*flow_k)
			var extra := clampf(float(sig.get("block",0))*.003,.0,.07)
			var radius := Vector2(669.,595.)*lerpf(.886,1.,size_k)*(1.+extra)
			place(aperture,star,radius,-.081,hold,Vector4(t,smoothstep(.0,.396,guard),flow_k,.0))
	emitter(star)

func _distant() -> void:
	if kind=="conqueror":
		picture(rear,gradient,star,Vector2(521.,44.)*size_k,-.25,.57*hold,SUN)
		return
	var foot := Vector2(star.x,-34.)
	picture(rear,CAUSTIC,foot,Vector2(291.,57.)*size_k,.0,hold*.84,ICE)
	picture(rear,gradient,star,Vector2(273.,358.)*size_k,.0,hold*.42,BLUE)
	if kind=="i_am_invincible":
		for j in range(7):
			var u := float(j)/6.
			var p := star+Vector2(216.*cos(PI*u),-211.+sin(u*PI)*91.)*size_k
			picture(rear,gradient,p,Vector2(21.+19.*power,375.)*size_k,.72-u*1.22,hold*(.21+.46*power),MINT)

func _echo(start: Vector2,tip: Vector2,col: Color,a: float) -> void:
	if a<.01:return
	var dx := tip-start
	var rad := dx.length()*.5
	if rad<13.:return
	var axis := dx.angle()+PI*.5
	picture(self,BLADE,(start+tip)*.5,Vector2(rad*BLADE.get_width()/BLADE.get_height(),rad),axis,a,col)
	streak(start.lerp(tip,.37),tip,17.*size_k,col,a*.87)
	glint(tip,32.*size_k,col,a,axis)

func _draw() -> void:
	if kind=="conqueror":
		corona(star,Vector2(331.,91.)*size_k,-.24,1.35*t,hold,SUN,37)
		if forging<.0:return
		var anchor := live_blade and _blade_tip.y< -126.
		var handle := Vector2(24.,-316.).lerp(end_point,.26 if anchor else .0)
		var axis := (ht-handle).normalized()
		for s in [-1.,1.]:
			var side: float=s
			var p := handle+axis.orthogonal()*(49.+67.*twin)*side*size_k
			var dir := axis.rotated(-.149+.216*twin*side)
			var tip := p+dir*(.21+.79*flow_k)*372.*size_k
			var col := ICE if side<.0 else SUN
			_echo(p,tip,col,hold*flow_k*(.338+.62*twin))
			var sun := star+Vector2(241.*side,-51.*side)
			trail(sun,sun+Vector2(147.*side,-107.),p+Vector2(36.,-74.),tip,flow_k*1.31,col,19.*size_k,hold,.5)
			if empower>=.0:trail(tip,tip+dir*93.,end_point+Vector2(115.,-86.*side),end_point,1.18*smoothstep(.479,1.3,empower),col,13.,hold)
		return
	if kind=="summon_forth":
		corona(star,Vector2(126.,229.)*size_k,.331,-1.93*t,hold,MINT,47)
		if forging<.0 or not (sig.has("move") or sig.has("generate")):return
		# Actual transfer first. The sword's point faces away from the player
		# as its hilt is drawn home; never manufacture a new playable card.
		var draw_k := smoothstep(.0,.382,forging)
		var return_k := smoothstep(.336,.953,forging)
		var tip := (star+Vector2(52.,-83.)*draw_k).lerp(end_point,return_k)
		var hilt := tip+Vector2(-268.,114.).rotated(.47*return_k)*size_k*draw_k
		_echo(hilt,tip,ICE,hold*draw_k*(1.-return_k))
		for i in range(3):
			trail(star,star+Vector2(-65.,-196.+94.*i),end_point+Vector2(145.,-128.+81.*i),end_point,flow_k*1.38-.057*i,MINT,22.*size_k,hold,.5)
		quench(end_point,forging-.683,SUN,89.*size_k)
		return
	if kind=="parry":
		var u := smoothstep(.11,.65,t)
		var basis := Vector2.from_angle(-.28-.931*u+.314*flow_k)
		var pommel := HAND+Vector2(81.,57.)*size_k
		var tip := pommel+basis*(126.+241.*u)*size_k
		var intercept := pommel.lerp(tip,.61)
		_echo(pommel,tip,ICE,hold*.88)
		if empower>=.0:
			quench(intercept,empower,ICE,98.*size_k)
			for j in range(3+tier):
				var p := intercept+Vector2(283.+j*19.,-347.+j*35.)*size_k
				trail(intercept,intercept+Vector2(173.,-74.),p-Vector2(151.,.0),p,1.29*flow_k-.068*j,SUN,14.,hold)
			if live_blade:afterimage("power",end_point,ICE,intercept,.83)
		return
	if guard<.0:return
	corona(star,Vector2(287.,137.)*size_k,-.592,1.62*t,hold,MINT,52)
	for j in range(11+3*tier):
		var theta := -.57*PI+PI*j/float(11+3*tier)
		var p := star+Vector2.from_angle(theta)*Vector2(264.,233.)*lerpf(.848,1.,size_k)
		var u := smoothstep(.0,.38,guard-.023*j)
		var col := MINT if j%2==0 else SUN
		glint(p,(14.+24.*power)*size_k,col,hold*sin(PI*u),theta)
		if tier>0 and j%3==0:
			var end := p+Vector2(139.,-261.+j*27.)
			trail(p,p+Vector2(17.,-56.),end+Vector2(64.,23.),end,1.36*smoothstep(.22,.853,guard-.015*j),col,11.,hold)
