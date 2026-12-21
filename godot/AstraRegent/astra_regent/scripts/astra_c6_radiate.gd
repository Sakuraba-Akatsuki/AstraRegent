extends "res://astra_regent/scripts/astra_cp_base.gd"
const ALT := true
const ORIGINAL := preload("res://astra_regent/scripts/astra_rp_v3_02.gd")
# The old eclipse has a dark occulting disk out to .162 screen heights.
# Retain the outer plumes, remove the occluder and overlap the photosphere
# with the light of the corona. Both surfaces now share the same aspect.
const SURFACE := CP+"""
void fragment(){
 vec2 p=(UV-.5)*2.34;
 float t=state.x;
 float flash=state.y;
 float plasma=state.z;
 float d=length(p);
 float z=sqrt(max(.0,1.-d*d));
 vec2 geo=vec2(atan(p.x,z+.003)*.391-.071*t,asin(clamp(p.y,-1.,1.))*.49);
 vec3 n=texture(mineral,geo).rgb;
 vec3 small=texture(mineral,geo*3.82+.064*n.rg+vec2(.032,.015)*t).rgb;
 vec3 granular=texture(mineral,geo*12.4+.097*small.rg).rgb;
 float cells=.38*n.r+.41*small.g+.21*granular.g;
 float lip=glow(d-.972+.026*(small.g-.5),18.)+.24*glow(d-.988+.041*(granular.b-.5),44.);
 vec3 ember=vec3(1.,.238,.022);
 vec3 gold=vec3(1.,.673,.184);
 vec3 quiet=vec3(.077,.019,.039)+vec3(.58,.126,.028)*cells*cells*(.527+1.71*d*d);
 vec3 c=quiet+ember*lip*.776;
 vec3 star=ember*(.43+.84*cells)+gold*(cells*cells+.18+.224*flash);
 star+=vec3(.74,.58,.379)*pow(sat((cells-.476)*4.36),4.);
 c=mix(c,star*(.748+.349*z)+gold*.538*lip,plasma);
 c+=gold*flash*(.134+.44*cells)*glow(d-.86,9.);
 COLOR=vec4(c,(1.-smoothstep(.923,1.036,d))*intensity);
}
"""
const FLUX := CP+"""
void fragment(){
 vec2 p=vec2(UV.x,UV.y*2.-1.);
 float age=state.x;
 float sign_y=state.y;
 float seed=state.z;
 float wide=state.w;
 float bow=sin(p.x*3.141593);
 vec2 uv=vec2(.76*p.x-1.49*age,1.56*p.y+seed*.274);
 vec3 n=texture(mineral,uv).rgb;
 vec3 threads=texture(mineral,uv*vec2(2.36,3.1)+n.rg*.076).rgb;
 float bend=sign_y*bow*(.48-.24*wide);
 float y=p.y-bend+.14*bow*(n.g-.53);
 float u=y/(.27+.73*bow);
 float veil=glow(u,5.7-3.17*wide)*(.196+1.06*n.r);
 float spark=glow(y+.092*bow*(threads.r-.34),27.)+glow(u-.177*n.b,41.)*.68;
 float tail=glow(p.x-age*3.58,5.3);
 float bands=glow(y+.148*sin(3.14*p.x)*sin(p.x*14.3+seed-13.*age),31.);
 vec3 c=vec3(1.,.148,.014)*veil+vec3(1.,.548,.118)*(spark+.77*bands+tail*veil);
 c+=vec3(1.,.962,.772)*(pow(sat(spark),3.)+.397*tail);
 float mask=smoothstep(.0,.076,p.x)*(1.-smoothstep(.754,.997,abs(p.y)));
 COLOR=vec4(c,intensity*sat(veil+spark+.52*bands)*mask);
}
"""
var core: Sprite2D
var origin := Vector2.ZERO
var radius := .0
var active := .0
var plumes: Array[Sprite2D]=[]

func _build() -> void:
	var sun_sky := ORIGINAL.ECLIPSE.replace("fade(.155,.162,x)*(1.-.13*strike)",".0")
	sun_sky=sun_sky.replace("col+=halo.rgb", "col+=vec3(1.,.439,.113)*gs((x-.151)*43.)*(.83+.24*gas.r);\n col+=halo.rgb")
	environment(SUN,sun_sky,ORIGINAL.EJECTA,bank.flare)
	core=field("SolarGranules",SURFACE,true)
	for i in range(4):
		plumes.append(field("SolarFilaments",FLUX,true))

func _tick() -> void:
	pole=Vector2(.259,.239+.009*sin(t*3.2))
	origin=wall(pole.x,pole.y)
	radius=viewport_size.y*inverse.y.length()*.165
	if tier==0:
		origin=Vector2(53.,-412.)
		radius*=.536
	power=surge
	active=smoothstep(.0,.091,t)*(1.-finish)
	place(core,origin,Vector2(1.,1./1.025)*radius*2.34,.0,.992*active,Vector4(t,surge,1. if ALT else .0,.0))
	var i := 0
	for j in range(hits.size()-1,-1,-1):
		var e: Dictionary=hits[j]
		var age := age_of(e)
		if age>.534 or i>=plumes.size():break
		var end: Vector2=e.p
		var dir := origin.direction_to(end)
		var side := -1. if (int(e.step)+(1 if e.main else 0))%2 else 1.
		var p := origin+dir.rotated(.349*side)*radius*.924
		var axis := end-p
		var w := (412.+271.*age if ALT else 248.+119.*age)*size_k
		var a := fade_at(age,.477 if ALT else .353)*(.64 if tier==0 else .928)
		place(plumes[i],(p+end)*.5,Vector2(axis.length(),w),axis.angle(),a,Vector4(age,side,float(e.step),1. if ALT else .0))
		i+=1
	while i<plumes.size():
		plumes[i].hide()
		i+=1

func _distant() -> void:
	if ALT:
		for f in range(3):
			var theta := .129+.177*f
			var pos := origin+Vector2.from_angle(theta)*572.
			picture(rear,gradient,pos,Vector2(741.,119.)*size_k,theta,.47*surge,SUN)

func _draw() -> void:
	if tier==0:icon("flare",origin,radius*1.53,-t*.15,.72*active)
	light(HAND,Vector2.ONE*84.*size_k,SUN,.563*surge)
	for j in range(3+2*tier):
		var phi := j*G+.247*t
		var v := Vector2.from_angle(phi)
		var start := origin+v.rotated(-.226)*radius
		var end := origin+v.rotated(.205)*radius
		var extent := radius*(1.19+.423*absf(sin(t*2.+j)))
		var u := fposmod(.317*j+.764*t,1.)
		trail(start,origin+v.rotated(-.191)*extent,origin+v.rotated(.23)*extent,end,u*1.35,COPPER,(11.+4.*surge)*size_k,active*sin(PI*u),.718)
	for hit in hits:
		var age := age_of(hit)
		if age>.552:continue
		var p: Vector2=hit.p
		var foot: Vector2=hit.foot
		var ray := (p-origin).normalized()
		var a := fade_at(age,.37)
		var step := int(hit.step)
		var sign_x := 1. if step%2 else -1.
		var start := origin+ray.rotated(sign_x*.273)*radius*.957
		glint(start,53.*size_k,IVORY,a,.114)
		if ALT:
			var h := smoothstep(.0,.473,age)
			light(p,Vector2(167.,197.)*size_k,COPPER,a*.61)
			for i in range(7+3*tier):
				var phi := -.32-.231*i+.133*sin(G*i+step)
				var path := Vector2.from_angle(phi)
				var point := foot+path*(47.+212.*h)*size_k
				light(point,Vector2(71.,4.)*size_k,SUN,a,phi)
			quench(foot,age,SUN,163.*size_k)
		else:
			var bend := ray.orthogonal()*sign_x*116.
			trail(start,start+ray*253.+bend,p-ray*207.+bend,p,1.+age*1.16,IVORY,16.*size_k,a,.82)
			light(p,Vector2(217.,41.)*size_k,SUN,a*.82,ray.angle())
		glint(p,74.*size_k,IVORY,a,ray.angle())
		sparks(p,age,SUN,167.*size_k,ray.angle(),a,step,3.26)
