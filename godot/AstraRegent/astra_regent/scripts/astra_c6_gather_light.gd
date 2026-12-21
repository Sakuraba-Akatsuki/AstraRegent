extends "res://astra_regent/scripts/astra_cp_base.gd"
const ALT := false
const SKIES := """
 vec2 q=uv*.901+vec2(.023,.071)+gust*.011;
 vec3 n=texture(TEXTURE,q).rgb;
 float f=gs((pos.y+.057-.178*pos.x)*5.6);
 float ray=texture(flow,vec2(a*1.748,r*.484+t*.219)).r;
 float mist=pow(clamp(gas.b+.28*n.g,.0,1.),3.);
 col=vec3(.023,.013,.071)+n*vec3(.796,.462,.544)+glitter(uv,t);
 col+=pigment*(.213*mist+.31*f*gas.r+.327*gs(r*3.1));
 col+=vec3(.986,.527,.163)*haze(r,4.81)*(.327+pow(ray,3.)*1.4)*(.4+strike);
 if(phase_id>.5){
  col=vec3(.019,.021,.078)+n*vec3(.31,.254,.621)+glitter(uv,t);
  col+=vec3(.17,.337,.987)*mist*gs((pos.y+.169*abs(pos.x))*4.83);
  col+=vec3(.284,.413,.826)*gs(r*3.)*(.37+strike*.31);
 }
 alpha=.921*smoothstep(.0,.139,t)*(1.-.673*cool);
"""
const WINGS := CP+"""
void fragment(){
 vec2 p=(UV-.5)*vec2(2.,2.);
 float t=state.x;
 float rise=state.y;
 float shut=state.z;
 float beat=state.w;
 float x=abs(p.x);
 float height=.318-(.823+.23*rise)*pow(x,.83)+.151*sin(4.*x);
 float d=p.y-height;
 vec3 cloud=texture(mineral,vec2(x*.65-.267*t,p.y*.74)).rgb;
 vec2 q=vec2(x-.247*d+.019*cloud.g,1.71*d+.087*t);
 vec3 dusts=texture(mineral,q).rgb;
 float barb=fract((x-.484*d+.197*d*d+.014*dusts.g)*11.8);
 float k=x+.224*d;
 float length_f=.121+.49*sqrt(x)+.281*barb;
 float strip=d+.013*cloud.b;
 float tip=1.-smoothstep(length_f*.473,length_f,strip);
 float fin=smoothstep(-.034,.139,strip)*tip;
 float vane=fin*pow(sat(1.-abs(barb-.47)*1.71),1.31);
 float edge=glow(strip,40.)+.37*glow(strip+.048,87.);
 float root=glow(x-.093,17.)*glow(p.y-.399,11.);
 float mount=(1.-smoothstep(.027+.81*rise,.169+.825*rise,k))*smoothstep(.027,.173,x);
 float wisps=glow(strip+.126*(cloud.g-.62),8.1);
 float glitter=fin*pow(sat(dusts.g+.35*cloud.r),4.);
 float glow_k=glow(k-.86+shut*.748,14.);
 vec3 c=vec3(.151,.096,.684)*wisps+vec3(.174,.541,1.)*(vane+.36*fin);
 c+=vec3(.964,.576,.193)*(vane+.46*glitter+.483*glow_k+.19*wisps);
 c+=vec3(.822,.813,.49)*(edge+.64*glitter+.42*root+glow_k*fin);
 float a=sat(edge+vane+.24*fin+.39*wisps+glitter+root)*mount;
 a*=(1.-smoothstep(.84,.992,abs(p.y)))*(1.-smoothstep(.88,.989,x));
 COLOR=vec4(c/(vec3(1.)+.28*c),a*intensity);
}
"""
const LENS := CP+"""
void fragment(){
 vec2 p=(UV-.5)*2.5;
 float t=state.x;
 float r=length(p);
 float phi=atan(p.y,p.x+.001);
 float turn=phi*.63662-.477*t+r*.32;
 vec3 n=texture(mineral,vec2(turn,r*.462+.433*t)).rgb;
 float flow=pow(sat(n.g+.116),4.);
 float flame=glow(r,3.37)*(.731+flow*4.11);
 float core=glow(r,10.21);
 float spike=gaussian(p.y*36.)*glow(p.x,2.13)+gaussian(p.x*31.)*glow(p.y,3.);
 float dust_ring=glow(r-.34+.087*n.b,19.)*flow;
 vec3 c=vec3(1.,.363,.053)*(1.818*flame+1.183*dust_ring);
 c+=vec3(.998,.793,.385)*(core*2.41+flame+spike);
 c+=vec3(.871,.941,1.)*(core+spike+flow*flame);
 COLOR=vec4(c,sat(flame*1.74+spike+dust_ring)*intensity);
}
"""
var hub := Vector2.ZERO
var gather := .0
var light_k := .0
var shield := .0
var active := .0
var wing: Sprite2D
var seed: Sprite2D

func _build() -> void:
	environment(ICE if ALT else SUN,SKIES,bank.v5_galaxy)
	if ALT:wing=field("AuroraWings",WINGS,true)
	seed=field("SparkOfDay",LENS)

func _tick() -> void:
	var age := ready_at("stars")
	shield=smoothstep(.0,.253,ready_at("block"))
	gather=smoothstep(.0,.464,t)
	light_k=smoothstep(.0,.56,age)
	active=smoothstep(.0,.163,t)*(1.-smoothstep(.21,.982,finish))
	power=maxf(beats("block",.427),beats("stars",.636))
	pulse=1. if ALT else .0
	hub=HAND+Vector2(115.-65.*light_k,-167.+96.*light_k)*size_k
	emitter(hub)
	if ALT:
		var ext := Vector2(932.-264.*light_k,583.+68.*light_k)*size_k
		var pos := Vector2(.0,-299.-59.*shield+78.*light_k)
		place(wing,pos,ext,-.049,active*(.449 if tier==0 else .94),Vector4(t,smoothstep(.0,.428,t),light_k,power))
	var width := (127.+262.*gather-189.*light_k)*size_k*(.79 if ALT else 1.)
	place(seed,hub,Vector2.ONE*width,.13*t,active,Vector4(t,light_k,power,.0))

func _distant() -> void:
	for i in range(24+23*tier):
		var phi := i*G
		var r := 1.-fposmod(i*.816+t*.694,1.)
		var axis := Vector2.from_angle(phi)
		var v := Vector2(446.,293.)*size_k*axis*r
		var p := hub+v.rotated(.597*r)
		var a := sin(PI*r)*active
		picture(rear,gradient,p,Vector2(16.+i%11,2.+i%3)*size_k,phi+r*.517,a,SUN if i%3==0 else ICE)

func _draw() -> void:
	var count := (4 if ALT else 7)+tier
	for i in range(count):
		var v := i*G
		var u := smoothstep(.01*i,.567+.043*i,t)
		if u>=1.:continue
		var offset := Vector2.from_angle(v)*Vector2(469.+87.*sin(v),276.+47.*cos(v))*size_k
		var from := hub+offset
		var q := hub+offset.rotated(.743)*.751
		var r := hub+offset.rotated(.969)*.414
		var hue := SUN if i%3 else ICE
		var p := from.bezier_interpolate(q,r,hub,u)
		var a := sin(PI*u)*active
		glint(p,(13.+17.*u)*size_k,hue,a,.21)
		trail(from,q,r,hub,u,hue,14.*size_k,a,.42)
	if sig.has("block"):
		var h := ready_at("block")
		var f := fade_at(h,.823)
		var u := smoothstep(.016,.597,h)
		for i in range(19):
			var phi := lerpf(-1.363,1.037,i/18.)*u
			var p := HEART+Vector2(cos(phi)*211.,sin(phi)*227.)*size_k
			light(p,Vector2(53.,6.)*size_k,ICE,.67*f,phi+PI*.5)
		light(HEART,Vector2(217.,241.)*size_k,ICE,.34*shield*f)
	if sig.has("stars"):
		var h := ready_at("stars")
		var f := smoothstep(.124,.693,h)
		var end := wall(.05,.781)
		var q := hub+Vector2(164.,-166.)
		var r := end+Vector2(83.,-218.)
		var p := hub.bezier_interpolate(q,r,end,f)
		trail(hub,q,r,end,f*1.193,SUN,22.*size_k,active,.48)
		glint(p,36.*size_k,IVORY,active,.217)
		sparks(hub,h-.095,SUN,92.*size_k,-1.723,active,3,4.747)
