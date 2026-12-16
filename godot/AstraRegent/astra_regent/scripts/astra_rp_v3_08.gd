extends "res://astra_regent/scripts/astra_rp_v3_lights.gd"
const ROSE_WINDOW := """
 vec2 k=UV*vec2(.816,.883)+vec2(.056+.011*t,.008);
 vec4 wall=texture(TEXTURE,k);
 vec2 delta=pos;
 float z=length(delta);
 float beam=pow(.57+.412*cos(57.*(uv.x+.31*uv.y)+1.14*gas.r+1.3*t),6.);
 float shine=gs(z*2.46);
 col=vec3(.061,.026,.127)+gas.r*pigment*.23;
 col=mix(col,wall.rgb*mix(vec3(.88,.77,.96),pigment,.29),wall.a*.692);
 col+=glitter(UV*.92+.03,t)*.79;
 col+=pigment*(.19+.37*beam)*shine*(.88+.44*strike);
 alpha=.807-.39*cool;
"""
const NEST := """
 vec4 leaf=texture(TEXTURE,clamp(UV*.932+.044+.019*gust,vec2(.002),vec2(.998)));
 float rays=pow(.5+.5*cos(13.*a+gas.r*2.+t*.49),6.);
 col=vec3(.027,.089,.163)+vec3(.251,.51,.481)*gas.g;
 col=mix(col,leaf.rgb,leaf.a);
 col+=vec3(.932,.61,.389)*gs(r*3.46)*(.613+.36*rays);
 col+=glitter(UV*.83+.074,t)*.62;
 alpha=.751-.39*cool;
"""
var site := Vector2.ZERO
var rise := .0
var fade := 1.
var pillar := false
var unseen := .0
func _build() -> void:
	var actor := get_parent().get_parent()
	pillar=is_instance_valid(actor) and actor.has_node("AstraEmblem_pillar_of_creation")
	match kind:
		"bundle_of_joy":
			if not pillar: environment(tint,NEST,bank.bower)
		"manifest_authority":
			if not pillar:environment(GOLD,ROSE_WINDOW,bank.chapel)
		"foregone_conclusion":environment(GOLD,ROSE_WINDOW,bank.shelves)
		"decisions_decisions":environment(Color("d391fa"),ROSE_WINDOW,bank.chapel)
func _tick() -> void:
	site=hero()
	rise=smoothstep(.0,.213,t)
	fade=1.-finish
	power=maxf(beats("generate",.53),beats("power",.56))
	if kind in ["manifest_authority","decisions_decisions"]:
		emitter(wall(.266,.24))
	else: emitter(site)
func _draw() -> void:
	if is_deferred:
		icon("sandglass",site,45.*size_k,PI*t*2.,fade)
		afterimage("deferred",HAND,IVORY,site,.63)
		return
	match kind:
		"bundle_of_joy": _nest()
		"manifest_authority": _coronation()
		"foregone_conclusion": _contract()
		"decisions_decisions": _mirrors()
func _nest() -> void:
	var s := size_k*(.721 if pillar else 1.)*rise
	var basket := HAND+Vector2(146.+(39. if pillar else 0.),-7.+8.*sin(6.2*t))
	var num := mini(6,int(sig.get("generate",0)))
	light(basket,Vector2(174.,138.)*s,ROSE,.63*fade)
	icon("basket",basket,139.*s,-.116*sin(5.71*t),fade)
	for j in range(num):
		var age := maxf(.0,ready_at("generate")-.071*j)
		var k := smoothstep(.0,.39,age)
		var theta := (j-(num-1.)*.5)*.704
		var h := smoothstep(.399,.95,age)
		var q := basket+Vector2(171.*sin(theta),-163.*cos(theta))*k*s
		q+=Vector2(-32.*h,-111.*h)
		var a := fade*(1.-h)
		var wing := .23+.16*cos(31.*t+j)
		for side in [-1.,1.]:
			var signum: float=side
			picture(self,bank.plumes,q+Vector2(40.*signum,-4.)*s,Vector2(33.*signum,31.)*s,-signum*wing,a)
		icon("crystal",q,42.*s,.94*age+j,a)
		glint(q+Vector2(-13.,-21.)*s,s*23.,IVORY,a)
	motes(basket,Vector2(131.,117.)*s,IVORY,fade,.781)
func _coronation() -> void:
	var height := 1.-smoothstep(.067,.418,t)
	var s := size_k*rise
	# Respect the separate passive above the throne: the crown is compact
	# at the brow, the native block animation remains on the normal UI.
	var crown := Vector2(1.,-334.-height*(34. if pillar else 137.)+3.*sin(4.*t))
	var w := (61.+height*38.)*s*(.79 if pillar else 1.)
	if not pillar:
		for side in [-1.,1.]:
			var signum: float=side
			var pos := crown+Vector2(signum*(80.+42.*rise),-36.)
			picture(self,bank.plumes,pos,Vector2(84.*signum,94.)*s,signum*(.37-height*.46),.84*fade)
	if sig.has("block"):
		light(crown,Vector2(174.,99.)*s,GOLD,.721*fade)
		light(Vector2(0.,-29.),Vector2(212.,44.)*s,GOLD,.51*fade)
	icon("diadem",crown,w,.023*sin(8.*t),fade)
	glint(crown+Vector2(.0,-.417*w),s*37.,IVORY,fade)
	if not pillar:motes(crown,Vector2(171.,99.)*s,GOLD,fade,.44,29)
	if sig.has("generate"):
		var q := HAND+Vector2(123.,-21.)
		var a := ready_at("generate")
		var u := clampf(a*1.56,.0,1.)
		var p := HAND.lerp(q,u)+Vector2(.0,-88.*sin(PI*u))
		glint(p,42.*s,IVORY,sin(PI*u))
		for k in range(5+tier*5):
			var v := fposmod(.618*k+.93*t,1.)
			var spot := p+Vector2.from_angle(k*G)*v*66.*s
			glint(spot,11.*s,GOLD,sin(PI*u)*sin(PI*v))
func _contract() -> void:
	var p := site+Vector2(.0,74.)
	var hold := smoothstep(.097,.61,t)
	var s := size_k*rise
	var mark := p+Vector2(61.,14.)
	icon("edict",p,151.*s,-.318,fade)
	icon("sandglass",p+Vector2(-87.,-169.),57.*s,PI*hold,fade)
	var pen := mark+Vector2(47.+63.*(1.-hold),-97.+18.*sin(7.*t))
	icon("quill",pen,73.*s,-.09-.11*sin(11.*t),fade)
	if sig.has("power"):
		var dt := ready_at("power")
		var f := smoothstep(.116,.467,dt)
		picture(self,bank.wax,mark,Vector2(43.,28.)*s*f,-.32,fade)
		glint(mark,47.*s,HOT,fade*sin(PI*f))
		for j in range(11+tier*7):
			var k := fposmod(j*.613+t*1.4,1.)
			light(mark+Vector2(41.*sin(7.2*j),-146.*k),Vector2(6.,12.)*s,GOLD,fade*sin(PI*k))
func _mirrors() -> void:
	var source := CROWN+Vector2.UP*94.
	var s := rise*size_k
	var count := mini(3,int(sig.get("draw",0)))
	for i in [-1.,1.]:
		var dir: float=i
		var k := t*3.31+.31*dir
		var q := source+Vector2(dir*(113.+61.*rise),19.*cos(k))
		picture(self,bank.plumes,q+Vector2(dir*82.,0.),Vector2(dir*101.,96.)*s,dir*.239,.74*fade)
		var w := 61.*s
		picture(self,bank.prismcard,q,Vector2(w*cos(k),w*1.59),dir*.27,fade,ICE if dir<0. else Color("ffdaaf"))
		light(q,Vector2(114.,166.)*s,ICE if dir<0. else ROSE,.433*fade)
		glint(q+Vector2(17.,-56.),31.*s,IVORY,fade,k)
	for i in range(count):
		var p := source+Vector2((i-1)*67.,0.)
		glint(p,46.*s,ICE if i%2 else GOLD,fade,.21*t)
		trail(p,p+Vector2(122.,-76.),HAND+Vector2(146.,-21.),HAND,(t-.431-.083*i)*1.45,IVORY,14.*s,fade)
