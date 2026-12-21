extends "res://astra_regent/scripts/astra_cp_base.gd"
const CAM := preload("res://astra_regent/scripts/astra_c2_camera.gd")
# Perspective and motion are sampled from Blender. Keep UVs local to each
# cell and interpolate premultiplied edges on high-refresh displays.
const CELLS := CP+"""
uniform vec4 grid;
vec2 atlas(vec2 p,float k){
 return (clamp(p,vec2(.002),vec2(.998))+vec2(mod(k,grid.x),floor(k/grid.x)))/grid.xy;
}
void fragment(){
 vec4 a=texture(TEXTURE,atlas(UV,floor(state.x)));
 vec4 b=texture(TEXTURE,atlas(UV,min(grid.x*grid.y-1.,ceil(state.x))));
 float f=fract(state.x);
 float alpha=mix(a.a,b.a,f);
 vec3 c=mix(a.rgb*a.a,b.rgb*b.a,f)/max(.001,alpha);
 if(grid.z>.5){
    float cold=smoothstep(.09,.39,c.b-c.r);
    c+=vec3(.027,.164,.261)*(cold*state.y+.21*state.y*UV.y);
    c+=vec3(.48,.209,.031)*state.w*pow(max(.0,1.-UV.x),3.);
 }else{
    float gild=smoothstep(.18,.393,c.r-c.b)*smoothstep(.29,.52,c.g);
    c+=vec3(.209,.132,.012)*gild*glow(UV.x-.43*UV.y-state.y,13.);
 }
 COLOR=vec4(c,alpha*intensity);
}
"""
const OVERLOOK := """
 vec2 g=(uv-vec2(.532,1.748))*vec2(aspect,1.);
 float r0=length(g);
 float h=r0-1.324-.014*cos(t*1.174);
 vec2 terr=vec2(.5+.77*atan(g.x,-g.y)-.016*t,.032+sqrt(max(.0,-h))*.874);
 vec3 continent=texture(extra,terr*1.04).rgb;
 vec3 vapor=texture(extra,fract(terr*2.644+.031*continent.gr)).rgb;
 float terrain=continent.g*.61+.53*vapor.r;
 float ocean=smoothstep(.303,.599,terrain);
 vec3 day=mix(vec3(.007,.035,.119),vec3(.113,.142,.117),ocean);
 float weather=pow(smoothstep(.271,.857,continent.b*.72+vapor.g*.45),2.6);
 day+=vec3(.42,.54,.61)*weather;
 float dusk=gs((uv.x-.385)*3.56);
 day*=.193+.84*dusk;
 day+=vec3(.974,.426,.119)*smoothstep(.817,.985,vapor.b+.127*continent.r)*(.48+.52*ocean);
 vec3 sky=vec3(.004,.009,.029)+.78*glitter(uv,t)+.21*texture(TEXTURE,uv*.863+.053*gust).rgb;
 col=mix(day,sky,smoothstep(-.002,.001,h));
 col+=vec3(.094,.41,.943)*(haze(h,28.)+.64*haze(h,104.));
 col+=vec3(.79,.94,1.)*haze(h,449.);
 vec2 p=vec2((uv.x-.327)*aspect,h);
 col+=vec3(1.,.454,.17)*haze(length(p),10.)*(.73+.14*strike);
 col+=vec3(1.,.874,.68)*gs(h*176.)*gs(p.x*5.62);
 col+=vec3(.086,.29,.52)*gs((uv.x-layout_uv.x)*6.8)*strike;
 alpha=.974*smoothstep(.0,.149,t)*(1.-.773*cool);
"""
const LACQUER := """
 vec2 d=turn(-.294)*pos;
 vec3 silk=texture(TEXTURE,clamp(.097+uv*.873+.032*gust,vec2(.0),vec2(1.))).bgr;
 float band=gs((d.y+.176*d.x*d.x)*7.);
 col=vec3(.041,.008,.055)+silk*vec3(.953,.251,.118)+gas.b*vec3(.271,.018,.052);
 col+=glitter(uv,t)*vec3(.99,.631,.31)+vec3(.648,.089,.021)*band*gas.r;
 col+=vec3(.71,.283,.076)*haze(r,7.1)*(.53+.32*strike);
 alpha=.84*smoothstep(.0,.13,t)*(1.-.81*cool);
"""
const RAIL := CP+"""
void fragment(){
 float x=UV.x;
 float y=UV.y-.5;
 float dt=state.x;
 float s=state.y;
 float recoil=state.z;
 vec3 gas=texture(mineral,vec2(x*.745-dt*1.88,y*1.183+.123)).rgb;
 float sparks=texture(mineral,vec2(x*3.74-dt*5.,y*3.41)).r;
 float radius=.012+.039*recoil+.018*x+.018*gas.g;
 float d=abs(y+.006*sin(61.*x-22.*dt)*gas.r);
 float body=glow(d/radius,1.43);
 float fringe=glow(d-radius,189.);
 float fire=glow(abs(y),10.)*(.21+gas.g);
 float ring=glow(d-.076-.02*sin(dt*33.+x*32.),174.)*sparks;
 float surge=gaussian((x-s)*17.)*fire;
 vec3 c=vec3(.047,.341,1.)*(.47+fire)+vec3(.276,.85,1.)*(ring+.61*fringe);
 c+=vec3(.91,.978,1.)*(2.64*body+.45*fringe+surge);
 float a=sat(body*2.81+fringe+ring+fire);
 COLOR=vec4(c,a*intensity*(1.-smoothstep(s-.074,s,x))*(1.-smoothstep(.373,.49,d)));
}
"""
var model: Sprite2D
var ray: Sprite2D
var gun := false
var a_side := true
var muzzle := Vector2.ZERO
var gun_axis := Vector2.RIGHT
var impact := Vector2.ZERO
var imprint := Vector2.ZERO
var brush := Vector2.ZERO
var fired := .0
var spark_k := .0
var arrival_k := .0
var hot := .0
var lift := .0
var zoom := 1.
var frame := .0

func _build() -> void:
	gun=kind=="bombardment"
	# The prop shares the actor layer, below hit glints, away from the card UI.
	model=field("Pose",CELLS,false,bank.cp2_gantry0 if gun else bank.cp2_writ0)
	model.show_behind_parent=true
	model.material.set_shader_parameter("grid",Vector4(4.,4.,1.,.0) if gun else Vector4(5.,5.,.0,.0))
	if gun:
		environment(ICE,OVERLOOK,bank.v5_brine,bank.v5_turbine)
		ray=field("Kinetic",RAIL)
		ray.show_behind_parent=true
	else:
		environment(SUN,LACQUER,bank.v5_brine)

func _project(data: Array,at: float,span: Vector2) -> Vector2:
	var a := floori(at)
	var b := mini(a+1,data.size()-1)
	var p: Vector2=data[a]
	return p.lerp(data[b],at-a)*span

func _tick() -> void:
	fired=maxf(.0,since)
	spark_k=1.-finish
	arrival_k=smoothstep(.0,.144,t)
	hot=fade_at(fired,.581) if since>=.0 else .0
	if gun:_fire()
	else:_read()

func _fire() -> void:
	var charge := smoothstep(.036,.367,t) if since<.0 else fade_at(fired,.639)
	var kick := smoothstep(.0,.047,fired)*(1.-smoothstep(.064,.41,fired))
	frame=minf(t*30.,10.) if since<.0 else minf(31.,11.+fired*30.)
	var span := (Vector2(584.,382.) if a_side else Vector2(734.,401.))*lerpf(.81,1.,size_k)*(.95+.061*arrival_k)
	var socket := _project(CAM.A_BASE if a_side else CAM.BASE,frame,span)
	var nozzle := _project(CAM.A_TIP if a_side else CAM.TIP,frame,span)
	var aim := screen_uv(ht)
	# Stay clear of the card's native centre-screen hold. Approach the
	# near foe from upper right, the far foe from upper left.
	var from_right := aim.x<.773
	if from_right:
		socket.x=-socket.x
		nozzle.x=-nozzle.x
	model.flip_h=from_right
	var x := (.818 if a_side else .842) if from_right else (.691 if a_side else .636)
	var lock := 1. if since>=.0 else smoothstep(.0,.361,t)
	var depart := smoothstep(.0,.65,.786-left)
	var cross := 1.-lock
	var berth := cast_point(x,.269 if a_side else .288)
	# The entire hull begins past the top/right boundary. Follow a tangent
	# into the firing arc, coast while tracking, then climb away to the left.
	var ingress := wall(1.199,-.233)
	var location := berth+Vector2((ingress.x-berth.x)*cross,(ingress.y-berth.y)*cross*cross)
	location+=Vector2(-66.*fired,-12.*kick+13.*sin(PI*lock))
	location+=Vector2(-562.*depart,-584.*depart*depart)
	impact=ht.lerp(ft,.58)
	gun_axis=(impact-location).normalized()
	var angle := gun_axis.angle()-(nozzle-socket).angle()+.14*cross
	var center := location-socket.rotated(angle)
	muzzle=center+nozzle.rotated(angle)
	model.texture=bank.cp2_gantry0 if frame<16. else bank.cp2_gantry1
	place(model,center,span,angle,1.,Vector4(fmod(frame,16.),charge,t,spark_k))
	power=maxf(surge,kick)
	emitter(muzzle)
	var len := muzzle.distance_to(impact)
	var gain := (1.-smoothstep(.271,.814,fired)) if since>=.0 else .0
	place(ray,muzzle.lerp(impact,.5),Vector2(len,373.*size_k),gun_axis.angle(),gain,Vector4(fired,.994+.157*smoothstep(.0,.047,fired),kick,.0))

func _read() -> void:
	var slide := smoothstep(.0,.19,t)
	var span := Vector2(397.,291.)*lerpf(.76,1.,size_k)
	frame=minf(24.,t*41.)
	var end := ht+Vector2(171. if screen_uv(ht).x<.786 else -179.,-166.)
	var loc := HAND.lerp(end,slide)-Vector2(0.,96.*sin(PI*slide)+39.*finish)
	var angle := -.209+.259*slide+.041*sin(8.*t)
	span*=.525+.475*slide
	place(model,loc,span,angle,arrival_k*(1.-smoothstep(.39,.975,finish)),Vector4(frame,t*1.34-.24,t,.0))
	imprint=loc+_project(CAM.WAX,frame,span).rotated(angle)
	brush=loc+_project(CAM.NIB,frame,span).rotated(angle)
	power=maxf(surge,exp(-pow((frame-16.)/1.77,2.)))
	emitter(loc)

func _distant() -> void:
	if gun:
		picture(rear,gradient,muzzle,Vector2(466.,42.),.027,hot*.61,ICE)
		picture(rear,gradient,ft,Vector2(196.,63.)*size_k,.0,hot,SUN)
	else:
		picture(rear,gradient,model.position,Vector2(291.,159.)*size_k,.0,spark_k*.63,COPPER)

func _draw() -> void:
	if gun:
		var glow := maxf(.0,smoothstep(.02,.368,t)*(1.-smoothstep(.23,.692,fired)))
		var phi := gun_axis.angle()
		glint(muzzle,(37.+47.*hot)*size_k,ICE,glow,phi)
		light(muzzle,Vector2(193.,6.),ICE,.63*glow,.0)
		if since<.0:
			for i in range(6+4*tier):
				var a := fposmod(i*.413+3.16*t,1.)
				var p := muzzle+Vector2.from_angle(i*G+t)*(1.-a)*92.*size_k
				light(p,Vector2(18.,4.),ICE,a*.84,(p-muzzle).angle())
			return
		quench(impact,fired,ICE,214.*size_k)
		for j in range(3):
			var k := smoothstep(.0,.403,fired-.087*j)
			if k>.002 and k<.998:
				var pos := muzzle.lerp(impact,k)
				draw_set_transform(pos,phi,Vector2(.287,1.))
				draw_arc(Vector2.ZERO,(39.+57.*k)*size_k,.0,TAU,55,Color(ICE,.78*sin(PI*k)),3.,true)
				draw_set_transform(Vector2.ZERO)
		picture(self,FAULT,ft,Vector2(212.,45.)*size_k,.0,.836*fade_at(fired,.819),ICE)
		sparks(ft,fired,SUN,191.*size_k,-1.59,fade_at(fired,.67),2,3.27)
	else:
		if since>=.0:quench(ht,fired,SUN,105.*size_k)
		if frame>4. and frame<15.:
			glint(brush,23.*size_k,Color("ff7832"),.87,.31)
		var age := (frame-16.)/41.
		if age>=.0 and frame<24.:
			var ring := smoothstep(.0,.248,age)
			draw_arc(imprint,(15.+67.*ring)*size_k,.0,TAU,48,Color(SUN,.79*(1.-ring)),2.48,true)
		if t>.391:sparks(imprint,t-.391,GOLD,106.*size_k,-.46,spark_k,4,5.82)
