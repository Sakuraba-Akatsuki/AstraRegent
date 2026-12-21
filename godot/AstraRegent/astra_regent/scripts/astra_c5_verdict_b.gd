extends "res://astra_regent/scripts/astra_cp_base.gd"

const REG := preload("res://astra_regent/scripts/astra_rp_v5b_regalia_sky.gd")
const AMBER := Color("ffad47")
const VIOLET := Color("ae69ff")

# The sky moves past a close-up of the dragon. The original WATCH
# material is layered over the cheek, with the same local unit radius.
const PROFILE := CP+"""
vec3 horn(vec2 p,float bend,float breadth,float drift){
 float u=clamp(-p.x,.0,1.);
 float v=p.y+bend*(.62*u+.38*sin(3.3*u))+.047*sin(5.4*u);
 float w=.006+breadth*pow(1.-u,.82)*(.91+.09*cos(19.*u));
 float h=abs(v)-w;
 float mask=smoothstep(-.02,.19,-p.x)*(1.-smoothstep(.93,1.,-p.x));
 vec3 grain=texture(mineral,vec2(u*1.91,v*.62+drift)).rgb;
 float top=gaussian((v+.41*w)/w*2.8);
 float crest=glow(h+.004,156.);
 float groove=.5+.5*cos(v*93.+u*4.+10.*grain.b);
 vec3 enamel=vec3(.025,.028,.115)+vec3(.24,.36,.7)*top*(.29+.91*grain.b);
 enamel+=vec3(.27,.11,.39)*groove*(.45+grain.g);
 enamel+=vec3(.89,.49,.32)*crest*(.37+grain.r);
 return mask*(enamel*(1.-smoothstep(-.004,.006,h))+vec3(.26,.19,.49)*glow(h,28.));
}
void fragment(){
 vec2 p=(UV-vec2(.65,.5))*vec2(4.8,2.);
 float t=state.x;
 float awake=state.y;
 float scorch=state.z;
 float drift=state.w;
 vec3 grit=texture(mineral,vec2(.273,.569)+p*vec2(.443,.62)).rgb;
 vec3 wash=cloud(UV*.72+.119+.052*grit.rg+vec2(.013,-.011)*t);
 float x=max(-p.x,.0);
 // Horns emerge behind the brow. They pass through the star field
 // more slowly than the near scales as the view draws in.
 vec2 q=p+vec2(.57+.21*drift,.097+.05*drift);
 vec3 horns=horn(q*vec2(.473,1.),.47,.225,t*.031);
 horns+=horn((q-vec2(-.16,.22))*vec2(.533,1.),.205,.162,.61-t*.021)*.81;
 horns+=horn((q+vec2(.23,.182))*vec2(.67,1.),.392,.161,.42)*.91;
 float brow=.084*p.x-.072*p.x*p.x;
 float arc=p.y-brow;
 float edge=abs(arc)-(.367-.185*min(x*x,1.));
 float sweep=p.y+.138*x*x-.32*x;
 float silhouette=max(-sweep-.813+.41*x,sweep-.739+.374*x);
 float mask=(1.-smoothstep(-.175,.016,silhouette+.048*grit.g))*smoothstep(-1.86,-1.23,p.x);
 // Tapered, staggered scales follow the orbital ridge and stream back
 // toward the crest. Only the lip facing the eye catches its fire.
 float side=sign(arc);
 float along=abs(arc)+.161*p.x*p.x;
 vec2 st=vec2(3.87*p.x+1.98*along,6.7*along+.265*grit.r);
 float row=floor(st.y);
 vec2 cell=fract(st+vec2(.5*mod(row,2.),.0))-.5;
 float slope=cell.x+.126*cell.y;
 float ridge=cell.y+.95*slope*slope+.32*abs(slope)-.367;
 float bevel=glow(ridge,19.);
 float ivory=gaussian((ridge+.129)*7.)*gaussian((slope+.174)*3.);
 float facets=(.16+.84*gaussian(slope*3.3))*(.34+.69*smoothstep(-.51,.34,cell.y));
 float flicker=.64+.36*sin(2.8*t+row*1.731+p.x*4.6);
 float burn=glow(edge+.014,5.)*(.53+scorch*.51);
 vec3 enamel=vec3(.017,.019,.072)+vec3(.093,.13,.32)*facets+wash*.44;
 enamel+=vec3(.16,.15,.39)*(bevel+.54*ivory)*(.46+.81*grit.b);
 enamel+=vec3(.89,.41,.116)*burn*(.16+.68*bevel+ivory)*(.77+grit.r);
 enamel+=vec3(.146,.103,.34)*glow(silhouette+.073,12.)*flicker;
 enamel+=space(UV*.85+.064+vec2(-.036,.0)*t)*(.48+.32*side);
 float depth=clamp(.69+wash.b+.061*grit.g,.0,.94);
 float flame=max(horns.r,max(horns.g,horns.b));
 vec3 shade=mix(horns,enamel,mask);
 float alpha=max(smoothstep(.007,.16,flame),mask*depth);
 alpha*=1.-smoothstep(.63,.98,abs(p.y));
 alpha*=1.-smoothstep(.89,1.62,p.x);
 COLOR=vec4(shade,alpha*intensity*awake);
}
"""

# A fault below the victim vents a cold, ascending nebula. No hit flash
# or damage ring. The two actual power confirmations drive the grip.
const ASCENT := """
 vec2 q=pos;
 q.x+=.097*sin(7.7*q.y-.69*t)*q.y;
 float drift=.125*t+.098*phase_id;
 vec2 st=clamp(.08+uv*.74+vec2(.0,drift)+.039*gust,vec2(.005),vec2(.995));
 vec3 mist=texture(TEXTURE,st).rgb;
 vec3 cells=texture(flow,q*vec2(2.68,.67)+vec2(.0,drift)).rgb;
 float w=abs(q.x)-.13+.245*q.y+.053*(cells.r-.5);
 float rise=gs((q.y+.169)*2.9)*gs(w*9.);
 col=vec3(.009,.008,.044)+mist*vec3(.68,.43,.91)+glitter(st,t)*.84;
 col+=vec3(.32,.106,.506)*rise*(.24+cells.b+gas.b);
 col+=vec3(.094,.428,.47)*haze(w,41.)*cells.g*(.43+.71*strike);
 col+=vec3(.087,.351,.512)*gs(r*5.)*(.37+.61*strike);
 alpha=.94*smoothstep(.0,.156,t)*(1.-.57*cool);
"""

const RIFT := CP+"""
void fragment(){
 vec2 p=(UV-.5)*vec2(2.2,1.);
 float t=state.x;
 float lift=state.y;
 float grip=state.z;
 float x=p.x;
 vec3 coarse=texture(mineral,vec2(x*.82+.13,.516)).rgb-.5;
 vec3 sharp=texture(mineral,vec2(x*4.6,.196)).rgb-.5;
 float d=p.y+.095*coarse.r+.039*sharp.b-.063*x*x;
 float w=.006+(.101+.099*coarse.g)*lift*(1.-smoothstep(.05,1.,abs(x)));
 float seam=abs(d)-w;
 float rim_k=glow(seam,86.);
 float mist=glow(seam,13.);
 vec3 plasma=cloud(vec2(.56+x*.42,.33+.12*sin(4.*t)+p.y*.69));
 vec3 ink=vec3(.013,.006,.057)+plasma*.32;
 ink+=vec3(.22,.074,.52)*mist+vec3(.27,.84,.93)*rim_k*(.77+.52*grip);
 ink+=vec3(.42,.26,.78)*glow(seam-.032-.031*sharp.r,133.);
 ink+=space(UV+vec2(.0,.09*t))*(1.-smoothstep(-.04,.0,seam));
 float cover=(1.-smoothstep(.0,.093,seam))+.71*mist;
 COLOR=vec4(ink,sat(cover)*intensity*(1.-smoothstep(.68,1.,abs(x))));
}
"""

# Local X runs along the chord from the submerged knuckle to its tip.
# Side controls handedness. Curl and chord both change during a grasp.
const TALON := CP+"""
void fragment(){
 vec2 p=(UV-vec2(.189,.5))*vec2(1.48,1.66);
 float t=state.x;
 float curl=state.y;
 float cold=state.z;
 float side=state.w;
 float x=p.x;
 float u=clamp(x,.0,1.);
 float arc=u*(1.-u)*(.88+1.25*u)*(.81+.55*curl);
 float y=p.y*sign(side)-arc;
 float w=.002+.175*abs(side)*pow(1.-u,.704)*(.91+.41*gaussian((u-.32)*5.));
 float slope=(.88+.74*u-3.75*u*u)*(.81+.55*curl);
 float v=y/w;
 float z=sqrt(max(.0,1.-v*v));
 float d=(abs(y)-w)/sqrt(1.+slope*slope);
 vec2 st=vec2(x*.68-.048*t,atan(v,z+.16)*.079+.246);
 vec3 grit=texture(mineral,st+vec2(.03,side*.467)).rgb;
 vec3 rock=texture(mineral,st*vec2(3.1,4.5)+.018*grit.rg).rgb;
 vec3 fumes=cloud(UV*.71+.091+.11*grit.rg+vec2(-.091*t,.0));
 float grain=.68+.32*cos(46.*v+grit.g*9.+u*5.);
 float fire=pow(sat(z*.82+.58*v),8.)*(.42+.58*grain);
 float edge=glow(d,129.);
 float crest=gaussian((v+.39-.23*u)*12.);
 float collar=gaussian((u-.342+.092*v*v+.02*rock.b)*61.);
 float quartz=smoothstep(.236,.49,u);
 float tip=smoothstep(.611,.991,u);
 vec3 core=vec3(.035,.012,.11)+fumes*.39;
 core+=vec3(.36,.16,.61)*(.35+grit.b)*(.26+fire+crest*.51);
 core+=vec3(.23,.65,.72)*quartz*(fire+.32*crest+.38*grain*z);
 core+=vec3(.61,.34,.99)*collar*(.34+.56*rock.g);
 core+=vec3(.24,.69,.88)*tip*(.66+.34*grain);
 core+=space(UV*.83+.04)*(.87-.55*quartz);
 float solid=1.-smoothstep(-.005,.005,d+.013*(rock.g-.5)*(1.-quartz));
 vec3 shade=core*solid+vec3(.16,.063,.54)*glow(d,21.);
 shade+=mix(vec3(.52,.21,.86),vec3(.58,.98,1.),quartz)*edge*(.61+grit.r+.43*cold);
 float opacity=solid+.79*glow(d,25.)+.42*glow(d,9.)*fumes.b;
 opacity*=smoothstep(-.245,.069,x)*(1.-smoothstep(.986,1.009,x));
 opacity*=1.-smoothstep(.692,.827,abs(p.y));
 COLOR=vec4(shade,sat(opacity)*intensity);
}
"""

var iris: Sprite2D
var face: Sprite2D
var fissure: Sprite2D
var claws: Array[Sprite2D]=[]
var tips: Array[Vector2]=[]
var focus := Vector2.ZERO
var pupil := Vector2.ZERO
var first_stamp := -1.
var second_stamp := -1.
var fill := .0
var rise := .0
var grasp := .0
var sink := .0
var fade := .0

func _build() -> void:
	if kind=="monarchs_gaze":
		environment(AMBER,REG.DUSK,bank.v5_galaxy)
		if tier>0:face=field("DragonProfile",PROFILE,true)
		iris=Sprite2D.new()
		iris.name="StarAbyss"
		iris.texture=bank.v5_turbine
		var mat := ShaderMaterial.new()
		mat.shader=program("regalia5b_gaze",REG.WATCH)
		mat.set_shader_parameter("nebula",bank.v5_galaxy)
		mat.set_shader_parameter("cells",bank.v5_turbine)
		iris.material=mat
		iris.hide()
		if is_instance_valid(rear):
			rear.add_child(iris)
		else:
			add_child(iris)
			iris.show_behind_parent=true
	else:
		environment(MINT,ASCENT,bank.v5_galaxy)
		fissure=field("VoidRift",RIFT,true)
		for i in range(6):
			claws.append(field("VoidTalon",TALON,i<4))
			tips.append(Vector2.ZERO)

func _tick() -> void:
	if moment.has("power"):
		var stamp := float(moment.power)
		if first_stamp<.0:first_stamp=stamp
		elif stamp>first_stamp and second_stamp<.0:second_stamp=stamp
	var dt := t-first_stamp if first_stamp>=.0 else -1.
	fade=1.-smoothstep(.17,.997,finish)
	if kind=="monarchs_gaze":_observe(dt)
	else:_bind(dt)
	emitter(focus)

func _observe(dt: float) -> void:
	var aim_x := clampf(screen_uv(ht).x,.28,.87)
	var lean := smoothstep(.061,.627,t)
	var lock := smoothstep(.188,.493,t)
	var breathe := sin(PI*smoothstep(.0,.674,dt))
	var approach := .77*lean+.23*smoothstep(.0,.566,dt)
	var close := smoothstep(1.191,1.772,t)
	var gap := smoothstep(.043,.402,t)*(1.-close)
	var roll := lerpf(-.154,.049,lean)+.044*breathe
	power=breathe
	pulse=gap
	focus=wall(clampf(.353+.482*aim_x,.651,.738)+.057*(1.-lean),.236+.044*approach)
	if tier==0:focus=ht+Vector2(-58.,-224.)
	var span := (461. if tier>0 else 264.)*size_k*(.61+.39*approach-.083*close)
	var heading := focus.direction_to(ht).rotated(-roll)
	var shift := Vector2(-.204,-.063).lerp(heading*Vector2(.177,.09+.014*breathe),lock)
	pupil=focus+shift.rotated(roll)*span
	var alpha := smoothstep(.0,.141,t)*fade
	if is_instance_valid(face):
		var offset := Vector2(-.72*span,.0).rotated(roll)
		place(face,focus+offset,Vector2(4.8,2.)*span,roll,alpha,Vector4(t,smoothstep(.0,.31,t),breathe,1.-approach))
	iris.position=focus
	iris.rotation=roll
	iris.scale=Vector2(2.48,1.33)*span/iris.texture.get_size()
	iris.modulate.a=alpha
	iris.visible=alpha>.007
	var mat := iris.material as ShaderMaterial
	mat.set_shader_parameter("gaze",Vector4(t,gap,power,lock))
	mat.set_shader_parameter("shift",shift)

func _bind(dt: float) -> void:
	var later := t-second_stamp if second_stamp>=.0 else -1.
	var s := size_k
	fill=smoothstep(.0,.178,t)
	rise=smoothstep(.065,.51,t)
	grasp=smoothstep(.0,.205,dt)
	sink=smoothstep(.0,.227,later)
	var retreat := smoothstep(.19,.976,finish)
	power=sin(PI*smoothstep(.0,.361,dt))+.63*sin(PI*smoothstep(.0,.315,later))
	pulse=.53*rise+.23*grasp+.24*sink
	focus=ft+Vector2.UP*(77.*rise-55.*sink)*s
	place(fissure,ft-Vector2.DOWN*11.,Vector2(691.*fill,147.+128.*rise)*s,-.026,fade*fill,Vector4(t,rise,power,.0))
	for i in range(6):
		var side := -1. if i%2==0 else 1.
		var row := floorf(i*.5)
		var delay := .038*row+.017*side
		var lift := smoothstep(.045+delay,.438+delay,t)
		var hold := smoothstep(.0,.18+delay,dt)
		var front := row>1.
		var width := (1.-.18*row+.17*hold)*side
		var root := ft+Vector2(side*(60.+34.*row+74.*lift-35.*hold),-17.-18.*lift+8.*row)*s
		var high := (311.-65.*row+27.*side+12.*sin(row*2.1))*lift
		var press := (62.-10.*row)*sink
		var reach := 141.+42.*row
		var tip_x := lerpf(reach,33.-7.*row+side*(31.-12.*row),hold)
		var tip := ft+Vector2(side*tip_x,(-high+press)*(1.-retreat))*s
		tip.y-=sin(7.51*t+row+side)*5.*s*lift
		tips[i]=tip
		var chord := tip-root
		var alpha := lift*fade*(.89 if front else .97)
		if tier==0:alpha*=.78
		place(claws[i],root+.46*chord,Vector2(1.48,1.66)*chord.length(),chord.angle(),alpha,Vector4(t,hold,power,width))

func _draw() -> void:
	if kind=="monarchs_gaze":
		glint(pupil,61.*size_k,AMBER,power*.39,.013)
		return
	if fill<.01:return
	var alpha := fill*fade
	light(ft,Vector2(267.,39.)*size_k,VIOLET,alpha*.54,-.026)
	for i in range(6):
		var pt := tips[i]
		var hue := MINT if i%2==0 else ICE
		var a := alpha*rise
		light(pt,Vector2.ONE*26.*size_k,hue,a*.78)
		glint(pt,12.*size_k,hue,a*(.53+.42*power),-.37)
	# Luminous filaments drawn from the fault stretch up the flanks,
	# trailing behind each leading claw as it folds over the target.
	for i in range(12+11*tier):
		var side := -1. if i%2==0 else 1.
		var seed := fposmod(.618034*i,1.)
		var u := fposmod(.3987*i+t*(.73+.34*seed),1.)
		var a := alpha*sin(PI*u)*rise
		var x := (117.+113.*seed-81.*grasp)*side
		var p := ft+Vector2(x,2.)*size_k
		var q := tips[i%6]
		var b := p+Vector2(93.*side,-157.*seed)*size_k
		var c := q+Vector2(142.*side,-47.)*size_k
		var pt := p.bezier_interpolate(b,c,q,u)
		var prev := p.bezier_interpolate(b,c,q,maxf(.0,u-.11))
		streak(prev,pt,3.5*size_k,VIOLET,a*.79)
		draw_circle(pt,(.92+1.93*seed)*size_k,Color(ICE,a))
