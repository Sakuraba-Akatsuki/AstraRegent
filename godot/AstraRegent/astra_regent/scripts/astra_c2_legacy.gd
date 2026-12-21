extends "res://astra_regent/scripts/astra_rp_v3_03.gd"
# Restore the Workshop's actual citadel, flags, spire, and storm backdrop.
# Use the same contact timestamps as the original, with a propagating cut.
const SILK := """
shader_type canvas_item;
render_mode unshaded;
uniform vec4 state;
void fragment(){
 float t=state.x;
 float side=state.y;
 float v=UV.y;
 float breeze=1.59*sin(3.71*t+.76*side);
 float longFold=8.5*v-6.03*t+.81*cos(UV.x*4.914+side)+side*1.411;
 float ripples=15.*UV.x+9.4*v-5.1*t+.759*sin(longFold);
 float micro=38.*UV.x+17.*v-4.91*t+1.23*sin(ripples);
 float offset=sin(longFold)*.101+.033*sin(ripples)+.004*sin(micro);
 float billow=sin(ripples+.51*longFold);
 vec2 p=vec2((UV.x-.5)*1.34+.5+v*(offset-.067*side),1.12*v-.021);
 p.y+=v*(.051*sin(longFold*.74+UV.x*6.3)+.013*billow);
 vec4 cloth=texture(TEXTURE,clamp(p,vec2(.0),vec2(1.)));
 float cover=smoothstep(.0,.019,p.x)*(1.-smoothstep(.98,1.,p.x))*(1.-smoothstep(.985,1.,p.y));
 float unfurl=1.-smoothstep(state.z-.062,state.z,p.y);
 float lambert=.81+.159*cos(longFold)+.184*sin(ripples)+.067*cos(micro);
 float spec=pow(.491+.49*sin(ripples+.52*sin(micro)),8.);
 float grain=.983+.017*sin(p.y*633.)*sin(p.x*827.);
 float gild=smoothstep(.27,.64,cloth.g)*smoothstep(.44,.81,cloth.r);
 float flare=exp(-abs(p.y+p.x*.318+.12-2.19*t)*15.);
 vec3 c=cloth.rgb*lambert*grain+vec3(.257,.068,.047)*spec;
 c+=vec3(1.,.75,.32)*(spec*.417+flare*.88)*gild;
 c+=vec3(.461,.059,.019)*pow(v,2.)*(.55+.19*breeze);
 COLOR=vec4(c,cloth.a*cover*unfurl*state.w);
}
"""
const SHEAR := """
shader_type canvas_item;
render_mode unshaded;
uniform vec4 state;
uniform sampler2D neb : filter_linear,repeat_enable;
void fragment(){
 vec2 p=(UV-.5)*vec2(1.86,1.42);
 float age=state.x;
 float f=state.y;
 bool upper=state.z>.5;
 if(upper){
    p-=vec2(.277*f,-.048*f+.523*f*f);
    float a=-.427*f*f;
    p=mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)))*p;
 }else{
    p-=vec2(-.021*f,.17*f*f);
 }
 vec2 q=p+.5;
 vec4 raw=texture(TEXTURE,clamp(q,vec2(.001),vec2(.999)));
 float noise=texture(neb,q*2.237).g;
 float side=q.y-.39-.295*(q.x-.5)+.017*(noise-.5);
 float mask=upper?1.-smoothstep(-.001,.002,side):smoothstep(-.001,.002,side);
 float traversed=1.-smoothstep(.0,.077,q.x-(age+.01)*5.94);
 float fire=exp(-abs(side)*62.)*traversed;
 float core=exp(-abs(side)*260.)*traversed;
 float holes=smoothstep(.14,.46,noise+1.-1.576*f);
 vec3 c=raw.rgb+vec3(1.,.138,.026)*fire*1.26+vec3(1.,.833,.271)*core;
 COLOR=vec4(c,raw.a*mask*state.w*holes*(1.-smoothstep(.975,1.,q.y)));
}
"""
func _build() -> void:
	super._build()
	if kind=="conqueror":
		for flag in flags:flag.material.shader=program("RegentSilk02",SILK)
	elif kind=="devastate":
		for item in towers:
			item.material.shader=program("SeveredSpire02",SHEAR)
			item.material.set_shader_parameter("neb",FLOW)

func _tick() -> void:
	super._tick()
	if kind=="conqueror":
		for i in range(2):
			var side := float(i)*2.-1.
			flags[i].rotation=side*(.113+.034*sin(4.51*t+i))
			flags[i].position.x=side*(217.+23.*build)
			flags[i].material.set_shader_parameter("state",Vector4(t,side,1.104*smoothstep(.012,.391,t-.057*i),life))
	elif kind=="devastate":
		split=smoothstep(.151,1.213,since)
		for i in range(2):
			towers[i].position=site
			towers[i].material.set_shader_parameter("state",Vector4(since,split,float(i),life))

func _reign() -> void:
	super._reign()
	if not sig.has("forge"):return
	var origin := HAND+Vector2(101.,-123.)
	for i in range(2):
		var dir := 1.-i*2.
		var banner := Vector2(dir*239.,-355.)
		var dt := ready_at("forge")
		var u := smoothstep(.0,.77,dt)
		trail(banner,banner+Vector2(dir*106.,-126.),origin+Vector2(-dir*117.,-124.),origin,1.28*u,SUN_TINT,17.*size_k,hold*sin(PI*u))
	if sig.has("power"):
		var ring := smoothstep(.0,.521,ready_at("power"))
		glint(origin+Vector2.UP*92.,56.*size_k,IVORY,sin(ring*PI),.0)
const SUN_TINT := Color("ffd787")

func fade_at(age: float,span: float,delay: float=.0) -> float:
	return 1.-smoothstep(.063+delay,span+delay,age)

func streak(p: Vector2,q: Vector2,w: float,c: Color,a: float) -> void:
	var v := q-p
	light((p+q)*.5,Vector2(v.length()*.83,w),c,a,v.angle())
	light((p+q)*.5,Vector2(v.length()*.58,w*.23),IVORY,a*.88,v.angle())

func _ruin() -> void:
	var cut := site+Vector2(0.,-62.)
	var dir := Vector2(1.,.48).normalized()
	var left_edge := cut-dir*264.
	var tip := cut+dir*276.
	var approach := smoothstep(.0,.121,t)
	if since<.0:
		trail(HAND,HAND+Vector2(181.,-353.),left_edge+Vector2(-161.,-96.),left_edge,approach,ROSE,29.*size_k,build,.74)
		return
	var slash := smoothstep(.0,.213,since)
	var head := left_edge.lerp(tip,slash)
	var tail_p := left_edge.lerp(tip,smoothstep(.178,.438,since))
	var alpha := fade_at(since,.411,.041)
	if tail_p.distance_to(head)>.1:
		streak(tail_p,head,55.*size_k,Color("ed074b"),alpha)
		streak(tail_p,head,14.*size_k,IVORY,alpha)
	glint(head,95.*size_k,IVORY,alpha,dir.angle())
	# Carry the blade's exit down through the actual victim, along one
	# continuous curved wake rather than a disconnected impact flash.
	var follow := smoothstep(.138,.591,since)
	var blade := tip.bezier_interpolate(tip+Vector2(61.,112.),ht+Vector2(0.,58.),ht-Vector2(166.,-16.),follow)
	trail(tip,tip+Vector2(61.,112.),ht+Vector2(0.,58.),ht-Vector2(166.,-16.),1.362*follow,Color("ff3459"),41.*size_k,fade_at(since,.61),.71)
	if follow>.0:glint(blade,73.*size_k,HOT,sin(PI*follow),-.36)
	var dt := since-.155
	if dt>=.0:
		for j in range(9+tier*9):
			var u := dt/(.68+.042*(j%9))
			if u>1.:continue
			var p := cut+dir*(137.*sin(G*j))+Vector2((17.+j%5*47.)*u,-(44.+67.*absf(cos(j*2.13)))*sin(PI*u)+268.*u*u)
			shard(j,p,(7.+j%13)*size_k,j*G+dt*5.,(1.-smoothstep(.528,1.,u)),Color("ffc797"))
		light(cut,Vector2(255.,42.)*size_k,HOT,.78*fade_at(dt,.57),dir.angle())
	picture(self,FAULT,ft+Vector2.UP*21.,Vector2(228.,53.)*size_k,.0,1.-finish,Color("ff6642"))
	glint(ht,82.*size_k,HOT,surge,.647)
	sparks(ht,since,HOT,191.*size_k,-1.38)
