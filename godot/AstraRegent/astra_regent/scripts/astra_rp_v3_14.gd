extends "res://astra_regent/scripts/astra_rp_v3_lights.gd"
const GEM := """
 vec2 q=turn(.41)*pos;
 vec2 v=UV+gust*.051;
 float ray=pow(.5+.49*cos(89.*(uv.x+.53*uv.y)+7.*gust.x),8.);
 col=vec3(.04,.027,.13)+vec3(.339,.128,.486)*gas.b*gas.g;
 col+=vec3(.157,.734,.914)*gs(q.y*14.)*strike+glitter(v*.83+.064,t)*.66;
 col+=vec3(.379,.21,.81)*ray*gs(r*2.2);
 alpha=(.542+.387*gs(r*3.))*fade(.48,1.,cool);
"""
const ARCTIC := """
 vec4 ridges=texture(TEXTURE,UV*.91+.037+vec2(.0,.126));
 vec3 evening=vec3(.029,.082,.181)+gas.b*vec3(.036,.224,.489);
 col=mix(evening,ridges.rgb*.87,ridges.a);
 col+=glitter(UV*.86+.056,t)+vec3(.78,.56,.32)*gs(r*4.12);
 alpha=.794-.493*cool;
"""
const CRYPT := """
 vec4 bridge=texture(TEXTURE,UV*.9+.056);
 col=vec3(.031,.017,.11)+gas.r*vec3(.086,.204,.31);
 col=mix(col,bridge.rgb*vec3(.36,.587,.848),bridge.a);
 col+=vec3(.352,.144,.711)*gs(r*3.72)*(.47+.41*gas.r);
 col+=glitter(UV*.86+.041,t)*.861;
 alpha=.711-.27*cool;
"""
var q := Vector2.ZERO
var a := .0
var k := .0
var fade := 1.
func _build() -> void:
	match kind:
		"photon_cut": environment(ICE,GEM)
		"guiding_star":environment(GOLD,ARCTIC,bank.peaks)
		"make_it_so":environment(Color("de9f55"))
		"begone":environment(ROSE,CRYPT,bank.ruins)
func _tick() -> void:
	a=maxf(since,.0)
	k=smoothstep(.0,.149,t)
	fade=1.-finish
	q=hero()
	if kind=="guiding_star":q=wall(.33,.243)
	if kind=="begone":q=HAND+Vector2(137.,109.)
	emitter(q if kind in ["guiding_star","begone"] else ht+Vector2.UP*119.)
func _distant() -> void:
	if kind=="photon_cut":
		for j in range(12):
			var v := wall(.089+.087*j,.126+.123*sin(j*5.78))
			var w := 49.+31.*sin(j*2.39)
			picture(rear,bank.shard,v,Vector2(w,w*2.76)*size_k,.67*sin(t+j),.67*fade,ROSE if j%3==1 else ICE)
func _draw() -> void:
	if is_trigger or is_deferred:
		glint(HAND,54.*size_k,IVORY,fade)
		afterimage("deferred",HAND,tint,q,.556)
		return
	match kind:
		"photon_cut":
			var angle := -.51
			var v := Vector2.from_angle(angle)
			var f := smoothstep(.021,.417,a)
			var p := HAND.lerp(ht-Vector2(94.,0.),k) if since<0. else ht+v*(202.*f-52.)
			icon("shard",p,55.*size_k,angle+1.54,(1.-f)*k)
			if since<0.:return
			var c := ht+Vector2(0.,-47.)
			picture(self,bank.slash,c,Vector2(281.,132.)*size_k,angle,1.-f)
			streak(c-v*218.,c+v*187.,48.*size_k,ICE,1.-f)
			glint(c+v*(173.*f-35.),78.*size_k,ICE,1.-f,angle)
			flash_ray(ht,ht+Vector2(271.,-132.),IVORY,132.*size_k,1.-f,bank.prismbeam)
			for j in range(8+tier*3):
				var shift := Vector2.from_angle(j*G)*Vector2(161.,73.)*sqrt(f)
				var face := c+shift+Vector2.UP*28.*sin(PI*f)
				icon("shard",face,(7.+j%6)*size_k,.86+j*G+7.*a,.94*(1.-f))
			sparks(ht,a,ICE,128.*size_k,.02,1.,7,3.31)
			afterimage("draw",HAND,ICE,ht,.471)
			if sig.has("move"):afterimage("move",HAND+Vector2(-153.,77.),ROSE,HAND,.41)
		"guiding_star":
			var r := 107.*size_k*k
			icon("dial",q,r,-.13,fade)
			icon("needle",q+Vector2.DOWN*r*.056,r*.194,(ht-q).angle()+1.57+1.48*(1.-k)+.34*sin(27.*t)*exp(-4.*t),fade)
			glint(q,27.*size_k,GOLD,fade,.13)
			if since<0.:return
			var p := ht+Vector2.UP*7.
			for j in range(12):
				var v := p.lerp(q,j/12.)
				glint(v,(6.+7.*absf(sin(j*.84+t*8.1)))*size_k,IVORY,fade,.04)
			glint(p,92.*size_k,IVORY,fade,.08)
			motes(p,Vector2(115.,69.)*size_k,IVORY,fade,1.86,23)
			streak(q,p,13.*size_k,GOLD,.64*fade)
			trail(q,q+Vector2(217.,-221.),p+Vector2(-134.,-26.),p,a*2.4,ICE,16.,fade)
		"make_it_so":
			var p := HAND.lerp(ht-Vector2(0.,54.),k)
			var f := smoothstep(.0,.32,a)
			icon("edict",p,117.*size_k*k,-.266+.54*f,fade)
			if since<0.:return
			icon("wax",p+Vector2(29.,11.),(49.+22.*surge)*size_k,.038,fade)
			motes(p,Vector2(147.,91.)*size_k,GOLD,fade,2.96,26)
			glint(p,76.*size_k,IVORY,surge,-.211)
			sparks(ht,a,GOLD,127.*size_k)
		"begone":
			var u := smoothstep(.0,.23,ready_at("transform"))
			icon("hatch",q,139.*size_k,.0,k*fade)
			light(q,Vector2(156.,57.)*size_k,ROSE,fade)
			if u>.0:
				var p := q+Vector2(-31.*sin(t*7.7),-149.*u+13.*sin(19.*t))
				icon("spirit",p,86.*size_k*u,.191*sin(t*7.),fade)
				motes(p,Vector2(113.,85.)*size_k,ROSE,fade,.92,17)
