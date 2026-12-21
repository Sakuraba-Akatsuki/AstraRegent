extends "res://astra_regent/scripts/astra_cp_base.gd"
const ALT := false

# The lightning leaders live in local space. A leader and every return
# stroke share a fixed path until the actual contact has faded.
const CLOUD_BANK := """
 vec2 q=uv*.846+vec2(.087-.019*t,.066+t*.022)+.019*gust;
 vec3 matter=texture(TEXTURE,q).rgb;
 vec3 nearer=texture(TEXTURE,uv*.93+.025+vec2(.021,-.018)*t+.043*gust).rgb;
 float y=pos.y-.13*pos.x;
 float back=gs(4.17*(y+.133))*.83;
 float focus=gs((pos.x+.169*sin(3.41*phase_id))*3.27)*gs(y*7.);
 float slit=haze(y-.017+.068*gas.g,21.)*gs(pos.x*1.91);
 col=vec3(.012,.008,.039)+glitter(uv,t)*.56;
 col+=matter*vec3(.37,.174,.738)*(.51+back+.92*strike*focus);
 col+=nearer*vec3(.233,.278,.631)*(.44+.86*gas.b);
 col+=vec3(.264,.361,.864)*focus*(.21+.96*strike)*(1.-nearer.g);
 col+=vec3(.988,.493,.224)*slit*(.286+strike);
 col+=vec3(.886,.63,.341)*haze(pos.x+.01-.165*pos.y,15.)*gs((pos.y-.22)*4.1)*strike;
 alpha=smoothstep(.0,.092,t)*(.966-.581*cool);
"""
const FUNNEL := """
 vec2 p=turn(.206)*pos;
 vec2 q=vec2(p.x,p.y*2.79);
 float d=length(q);
 float ang=atan(q.y,q.x+.001);
 float swirl=.87/(d+.237)-t*.97;
 vec2 dir=turn(swirl)*q;
 vec3 sky=texture(TEXTURE,uv*.932+.03+.018*gust).rgb;
 vec3 neb=texture(clouds,clamp(.5+dir*.58+.088*gust,vec2(.001),vec2(.999))).rgb;
 vec3 grain=texture(flow,vec2(ang*.95493+.481*swirl,d*.652-t*.136)+.017*gust).rgb;
 float plume=gs((d-.431+.132*grain.g)*3.714);
 float band=pow(clamp(neb.r+grain.b*.63,.0,1.),3.);
 float throat=haze(d-.119+.052*neb.g,18.);
 float storm=gs(p.x*6.8)*gs((p.y-.174)*5.84);
 float wisps=pow(clamp(.48+.5*sin(ang*5.+swirl*4.8-1.23*t+1.11*grain.b),.0,1.),3.);
 col=vec3(.004,.029,.097)+sky*.48+glitter(uv,t);
 col+=vec3(.051,.247,.384)*(plume*(.381+band*1.07)+throat*.741+wisps*plume*.49);
 col+=vec3(.39,.76,.91)*(.55*band*plume+.49*throat+.149*wisps)*(.521+.68*strike);
 col+=vec3(.21,.316,.724)*storm*(.34+.89*strike);
 col=col/(vec3(1.)+.43*col);
 col*=.97-.82*gs(d*9.);
 alpha=smoothstep(.0,.131,t)*(.97-.61*cool);
"""
var root := Vector2.ZERO
var hue := Color("ffd576")

func _build() -> void:
	hue=Color("92f9ff") if ALT else Color("ffd576")
	environment(hue,FUNNEL if ALT else CLOUD_BANK,bank.v5_galaxy if ALT else bank.squall)

func _tick() -> void:
	root=wall(clampf(screen_uv(ht).x-(.062 if ALT else .0),.178,.824),.207 if ALT else .162)
	emitter(root)
	pulse=float(steps)
	power=beats_at(last)

func beats_at(age: float) -> float:
	if age<.0:return .0
	return (1.-smoothstep(.011,.218,age))*(.8+.2*cos(131.*age))

func _source(step: int) -> Vector2:
	if ALT:return root+Vector2(37.*sin(step*2.47),19.*cos(1.25*step))
	return root+Vector2(233.*sin(2.148*step+.119)+72.,26.*cos(3.844*step))

# Midpoint displacement is deterministic per card step, so the branching
# channel stays fixed while its core flickers. The tip is the real hit point.
func _fork(layer: Node2D,p: Vector2,q: Vector2,seed_id: int,width: float,a: float,branches: bool) -> void:
	if a<.014:return
	var axis := q-p
	if axis.length()<4.:return
	var v := axis.normalized().orthogonal()
	var n := 24 if branches else 10
	var pts := PackedVector2Array()
	var seed := seed_id*1.33476
	for j in range(n+1):
		var u := float(j)/n
		var noise := sin(18.731*j+seed*7.)*.032+sin(3.349*j+seed)*.022+cos(16.4*u+seed)*.045
		var x := p.lerp(q,u)+v*axis.length()*noise*pow(maxf(.0,sin(PI*u)),.512)
		pts.append(x)
		if not branches or j<2 or j>20:continue
		if j%4==1:
			var sign_x := -1. if j%8==1 else 1.
			var end := x+axis*(.076+.174*absf(sin(seed+j)))+v*sign_x*(48.+105.*absf(cos(j+seed)))*size_k
			_fork(layer,x,end,seed_id*71+j,width*.285,a*.68,false)
	layer.draw_polyline(pts,Color(hue,a*.137),width*5.7,true)
	layer.draw_polyline(pts,Color(hue,a*.79),width*1.97,true)
	layer.draw_polyline(pts,Color(WHITE,a),width,true)

func _distant() -> void:
	if not ALT:
		for i in range(3):
			var p := _source(i+1)
			var q := p+Vector2((1. if i%2 else -1.)*306.,-44.)
			var a := (.139+.43*power)*(.5+.5*cos(t*17.441+i*5.34))
			_fork(rear,q,p,413+i,2.21*size_k,a,false)
	else:
		for j in range(17+14*tier):
			var u := fposmod(.417*j+1.92*t,1.)
			var phi := j*G-5.96*u
			var r := (1.-u)*377.*size_k
			var p := root+(Vector2.from_angle(phi)*Vector2(r,r*.328)).rotated(-.206)
			picture(rear,gradient,p,Vector2(32.,4.)*size_k,phi+.944,sin(PI*u)*.72,hue)
	for hit in hits:
		var age := age_of(hit)
		var pt: Vector2=hit.p
		var start := _source(int(hit.step))
		var dir := pt-start
		picture(rear,gradient,(pt+start)*.5,Vector2(dir.length()*.712,132.)*size_k,dir.angle(),.93*beats_at(age),hue)
		picture(rear,gradient,start,Vector2(283.,61.)*size_k,-.21,.94*fade_at(age,.38),IVORY)

func _draw() -> void:
	light(HAND,Vector2.ONE*98.*size_k,hue,.56*power)
	for hit in hits:
		var age := age_of(hit)
		if age>.665:continue
		var ix := int(hit.step)
		var pt: Vector2=hit.p
		var foot: Vector2=hit.foot
		var start := _source(ix)
		var glow := beats_at(age)
		var a := fade_at(age,.345)*(.84+.16*cos(129.*age))
		if ALT:
			var d := pt-start
			var v := d.normalized().orthogonal()
			for j in range(3):
				var prev := start
				for k in range(1,29):
					var u := k/28.
					var phi := j*TAU/3.+u*8.9-7.72*age
					var loc := start+d*u+v*sin(phi)*sin(PI*u)*(42.+27.*(1.-u))*size_k
					streak(prev,loc,16.*size_k,hue,(.48+.27*cos(phi))*a)
					prev=loc
		_fork(self,start,pt,ix,((6.14+4.61*glow) if ALT else (6.33+4.31*glow))*size_k,a,tier>0)
		if not ALT and tier>0:
			_fork(self,start+Vector2(-73.,-11.),pt,ix+52,2.76*size_k,a*.814,false)
		picture(self,FAULT,foot-Vector2(0.,10.),Vector2(206.,49.)*size_k,.0,fade_at(age,.624),hue)
		glint(start,72.*size_k,hue,a,-.122)
		quench(foot,age,hue,156.*size_k)
		glint(pt,94.*size_k,hue,glow,-.682)
		sparks(pt,age,hue,196.*size_k,-1.62,a,ix*13,3.17)
