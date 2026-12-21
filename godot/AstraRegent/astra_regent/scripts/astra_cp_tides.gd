extends "res://astra_regent/scripts/astra_cp_base.gd"
# Event-driven ordnance: the large discs are in the rear pass; foreground
# contacts are drawn at the observed hit/foot positions, one per actual hit.
const GIANT := """
 vec2 g=(uv-vec2(.706,-.711+phase_id*.23))*vec2(aspect,1.);
 g=turn(.108)*g;
 float R=1.004;
 float above=length(g)-R;
 vec3 sph=vec3(g/R,sqrt(max(.0,1.-dot(g,g)/(R*R))));
 vec2 geo=vec2(atan(sph.x,sph.z+.0001)*.158+.56+.018*t,acos(clamp(sph.y,-1.,1.))*.58);
 vec3 warps=texture(extra,geo).rgb;
 float belt=geo.y+.023*(warps.g-.5)+.0014*sin(529.*geo.y);
 vec3 ch=texture(extra,vec2(geo.x,belt*1.26+.12)).rgb;
 float band=.5+.25*sin(76.*belt+2.1*ch.r)+.15*cos(282.*belt+3.1*warps.g)+.1*sin(36.*belt);
 vec3 giant=mix(vec3(.055,.034,.16),vec3(.34,.44,.78),band*.94);
 giant+=ch.g*vec3(.038,.13,.25)+vec3(.51,.37,.25)*smoothstep(.64,.91,warps.b);
 float lightness=.21+.87*pow(clamp(dot(sph,normalize(vec3(-.94,.48,.22))),.0,1.),.67);
 vec3 night=vec3(.019,.015,.07)+texture(TEXTURE,uv*.93+.02+gust*.045).rgb*.64+glitter(uv,t);
 col=mix(giant*lightness,night,smoothstep(-.002,.001,above));
 col+=vec3(.095,.54,1.)*(haze(above,23.)+.7*haze(above,111.))*(.65+.68*phase_id);
 col+=vec3(.94,.93,1.)*haze(above,337.);
 float shell=g.y-1.107+g.x*g.x*.18+.12*g.x;
 float fringe=gs(shell*79.)*.45+gs(shell*460.)+.4*gs((shell+.027)*314.);
 col+=vec3(.68,.78,1.)*fringe*gs((uv.x-.69)*2.52);
 float rain=texture(flow,vec2(uv.x*2.81,uv.y*.34-t*.34)).r;
 float rays=pow(clamp(.17+.84*rain,.0,1.),5.)*gs((uv.x-.75)*3.75)*gs((uv.y-.47)*5.2);
 col+=vec3(.18,.35,.67)*rays*(.45+strike)*phase_id;
 alpha=.96*smoothstep(.0,.127,t)*(1.-cool*.78);
"""

const PYRE := """
 vec2 turnp=turn(.24)*pos;
 vec2 q=turnp*vec2(.88,1.21);
 float arc=length(q)-.263-.014*gust.x;
 float fold=.031/(.065+length(q));
 vec2 d=vec2(.456,.538)+q*(.784-fold*(.7+strike))+.035*gust;
 vec3 saffron=texture(TEXTURE,clamp(d,vec2(.0),vec2(1.))).rgb;
 vec3 night=vec3(.019,.01,.052)+vec3(.32,.071,.174)*gas.r;
 col=night+vec3(1.54,.46,.141)*saffron.bgr+glitter(uv+.009*gust,t);
 col+=vec3(.55,.101,.033)*(haze(arc,12.)+.34*haze(arc,202.))*(.59+.43*strike);
 col+=vec3(1.,.47,.17)*gs(turnp.y*23.)*gs(turnp.x*2.3)*(.28+.27*strike);
 alpha=.95*smoothstep(.0,.119,t)*(1.-.78*cool);
"""

const PULSAR := """
 vec2 d=turn(-.57)*pos;
 vec2 q=vec2(.522,.551)+pos*vec2(.42,.8)+.023*gust;
 vec3 arms=texture(TEXTURE,clamp(q,vec2(.001),vec2(.999))).rgb;
 float v=length(d)*10.-t*4.63;
 float sheet=gs((d.y+.034*sin(d.x*7.1-t)*d.x)*14.)*gs(d.x*1.87);
 col=vec3(.009,.016,.065)+.51*arms.bgr+.31*gas.bgr*vec3(.57,.59,1.)+glitter(uv,t);
 col+=vec3(.069,.274,.59)*sheet*(.56+.32*sin(3.5*v));
 col+=vec3(.14,.59,.99)*haze(r,8.)*(.64+.29*cos(a*3.-5.*t+v));
 alpha=smoothstep(.0,.16,t)*(.86-.53*cool);
"""

const WATCH := """
 vec2 q=uv-vec2(.825,.869);
 q.x*=aspect;
 float limb=length(q)-.635;
 vec2 path=turn(-.19)*pos;
 float lane=path.y+.19*path.x*path.x;
 vec3 sky=texture(TEXTURE,clamp(uv*.93+.032*gust,vec2(.0),vec2(1.))).rgb;
 col=vec3(.017,.025,.087)+sky.bgr*vec3(.66,.43,.62)+glitter(uv,t);
 col=mix(col,vec3(.016,.02,.053)+gas*vec3(.18,.25,.37),fade(-.001,.001,limb));
 col+=vec3(.147,.317,.81)*(haze(limb,24.)+.82*haze(limb,269.));
 col+=vec3(1.,.56,.21)*(haze(lane,83.)*.53+haze(lane,557.)+.26*haze(lane+.021,434.));
 col+=vec3(1.,.55,.11)*haze(r,9.)*(.6+.41*strike);
 alpha=.93*smoothstep(.0,.119,t)*(1.-cool*.79);
"""

# Analytic sphere with two opposing tidal fractures. Texture coordinates
# rotate on the sphere. Plates separate perpendicular to each fracture.
const MOON := CP+"""
void fragment(){
 vec2 p=(UV-.5)*2.91;
 float tn=state.x;
 float fall=state.y;
 float crack=state.z;
 float throb=state.w;
 vec2 dir=rot(-.287)*p;
 float seam=dir.x-sin(dir.y*7.4+.1)*.092+.038*sin(23.*dir.y)+.017*sin(dir.y*61.);
 float rimdist=abs(seam);
 vec2 warped=dir-vec2(sign(seam)*.177*fall,sign(dir.y)*.037*fall);
 warped=rot(-sign(seam)*fall*.173)*warped;
 float r=length(warped);
 float z=sqrt(max(0.,1.-r*r));
 vec3 N=vec3(warped,z);
 vec2 mercator=vec2(.46+.318*atan(N.x,N.z+.001)+tn*.084,.5+.31*asin(clamp(N.y,-1.,1.)));
 vec3 cell=texture(mineral,mercator).rgb;
 vec3 rock=texture(mineral,mercator*2.7+cell.rb*.087).rgb;
 float fault=abs(cell.b*.67+rock.r*.26+cell.g*.31-.561);
 float lava=(.19+.81*crack)*(glow(fault,55.)+.32*glow(fault,10.));
 float side=sat(dot(N,normalize(vec3(.72,-.47,.32))));
 float f=glow(r-1.,29.)+.58*glow(r-1.,157.);
 float fissure=glow(rimdist-.18*fall,19.)*crack;
 float light=pow(sat(.51+.48*sin(atan(p.y,p.x+.0001)*12.+5.*cell.b+tn)),2.);
 vec3 ash=vec3(.017,.011,.039)+vec3(.52,.204,.077)*side*(rock.b+.59*cell.r);
 ash+=vec3(.379,.229,.211)*pow(rock.g,3.)*side;
 vec3 fire=vec3(1.,.19,.012)*lava+vec3(1.,.66,.21)*pow(lava,3.);
 vec3 c=ash+fire*(.72+.41*throb)+vec3(1.,.41,.11)*f*(.57+.48*light);
 c+=vec3(1.,.24,.018)*fissure*(.6+.35*cell.b)+vec3(1.,.779,.231)*fissure*fissure;
 float body=(1.-smoothstep(.987,1.005,r))*smoothstep(.16*fall,.18*fall+.01,rimdist);
 float core=glow(length(dir*vec2(2.6,.87)),2.34)*crack;
 vec3 outside=vec3(1.,.284,.063)*(.62+light*f)+vec3(.23,.38,.61)*f;
 c=mix(outside,c,body)+vec3(1.,.69,.33)*(core+throb*.45*glow(dir.y,84.));
 float opacity=max(body,max(core,sat(f*.75+glow(r-1.,7.)*.32)));
 COLOR=vec4(c,opacity*intensity*(1.-smoothstep(1.314,1.45,length(p))));
}
"""

# A short pulse runs from the emitter to the confirmed impact position.
# The drill narrows towards the tip, with two counter-rotating helical bands.
const FLUX := CP+"""
void fragment(){
 float x=UV.x;
 float y=UV.y*2.-1.;
 float time=state.x;
 float charge=state.y;
 float v=state.z;
 float beat=state.w;
 vec3 noise=texture(mineral,vec2(x*.92-time*.46,y*.68+.41)).rgb;
 float pulse=1.-smoothstep(v-.13,v,x);
 float u=y+(noise.g-.5)*.036;
 float rad=(.54+.13*beat)*pow(max(.001,1.-x),.74);
 float scroll=28.*x-13.*time+noise.b*.32;
 float az=cos(scroll);
 float wave=sin(scroll);
 float coil=glow(u-rad*wave,39.)*(.69+.38*az);
 float alt=glow(u+rad*wave,39.)*(.69-.38*az);
 float plasma=glow(u,11.)*(.38+noise.b);
 float bolt=glow(u,72.)+.66*glow(y,178.);
 vec3 c=vec3(1.);
 float opacity;
 if(charge>.5){
  float shell=glow(abs(u)-rad,13.);
  float inside=1.-smoothstep(rad-.09,rad+.013,abs(u));
  float twist=gaussian((u-rad*sin(scroll+1.72))*11.);
  float fins=smoothstep(.21,.98,.53+.46*cos(scroll+.3*wave+u*7.+noise.r*.459));
  float tower=(.34+.9*noise.g)*shell+.38*inside;
  c=vec3(.055,.222,.79)*(plasma+tower)+vec3(.55,.933,1.)*(coil+.38*plasma);
  c+=vec3(.83,.53,1.)*alt+vec3(.76,.94,1.)*bolt+vec3(.19,.35,.79)*shell;
  c+=vec3(.24,.77,1.)*(.52*twist+inside*fins*pow(noise.b+.28,2.72));
  c+=vec3(1.,.715,.31)*glow(abs(u)-rad*.97,113.)*fins;
  opacity=sat(coil+alt+plasma+bolt+tower+.37*twist+.34*inside);
 }else{
  float steam=glow(u,5.)*(.44+.85*noise.g);
  float ray=glow(abs(y)-.108-.071*(noise.r-.43),29.);
  c=vec3(.93,.24,.022)*(steam+ray)+vec3(1.,.71,.2)*plasma+vec3(.93,.95,1.)*(bolt+glow(y,18.));
  opacity=sat(steam+ray*.84+plasma+bolt);
 }
 COLOR=vec4(c,opacity*smoothstep(.0,.038,x)*pulse*intensity);
}
"""

var moon: Sprite2D
var column: Sprite2D
var origin := Vector2.ZERO
var end := Vector2.ZERO
var kick := .0
var drive := .0
var sink := .0
var armed := .0

func _build() -> void:
	match kind:
		"crush_under": environment(ICE,GIANT,bank.v5_brine,bank.v5_geoid)
		"devastate":
			environment(HOT,PYRE,bank.v5_brine)
			moon=field("Cinder",MOON,true)
		"heavenly_drill","bombardment":
			environment(ICE,PULSAR if kind=="heavenly_drill" else WATCH,bank.v5_galaxy)
			column=field("Flux",FLUX,true)

func _tick() -> void:
	var drill := kind=="heavenly_drill"
	var h := maxf(0.,since)
	kick=beats("power",.43) if kind=="crush_under" else surge
	drive=smoothstep(.0,.134,t)
	armed=1.-finish
	var aim := screen_uv(ht)
	end=ht
	match kind:
		"crush_under":
			sink=smoothstep(.0,.257,h)*(1.-smoothstep(.461,1.11,h))
			pulse=sink
		"devastate":
			origin=cast_point(aim.x-.038,.277+.067*drive)
			sink=smoothstep(.11,1.14,h)
			var crack := smoothstep(.013,.26,h)
			var r := (342.+91.*drive-293.*sink)*size_k
			origin=origin.lerp(ht,pow(sink,2.)*.78)
			place(moon,origin,Vector2.ONE*r*1.455,.0,drive*(1.-smoothstep(.69,.98,sink)),Vector4(t,sink,crack,surge))
		"heavenly_drill","bombardment":
			origin=cast_point(aim.x-(.164 if drill else -.069),.201 if drill else .188)
			if drill:
				origin+=Vector2(15.*sin(3.05*t),14.*cos(3.98*t))
				end=ht+Vector2(-22.,-30.)*(1.-surge)
			else:
				end=ft-Vector2(0.,6.)
			var delta := end-origin
			var w := (439.-63.*surge if drill else 302.-108.*smoothstep(.19,.68,h))*size_k
			var gain := (.78+.17*kick)*armed if drill else fade_at(h,.715,.0)
			place(column,(origin+end)*.5,Vector2(delta.length(),w),delta.angle(),gain*drive,Vector4(t,float(int(drill)),1.14*drive,kick))
	if kind!="crush_under":emitter(origin)

func _distant() -> void:
	if kind=="crush_under":
		for e in hits:
			var age := age_of(e)
			var a := fade_at(age,.93)
			var pt: Vector2=e.p
			var foot: Vector2=e.foot
			for i in range(9):
				var p := pt+Vector2((i-4.)*32.,-319.+smoothstep(.0,.34,age)*183.)
				picture(rear,gradient,p,Vector2(8.+11.*sin(i*2.41)**2,225.),.019*(i-4),a*(.18+.28*sink),ICE)
			picture(rear,gradient,foot,Vector2(241.,43.)*size_k,.0,a,ICE)
	elif kind=="devastate":
		picture(rear,gradient,origin,Vector2(395.,276.)*size_k,.0,armed*.63,COPPER)
	else:
		picture(rear,gradient,origin,Vector2(341.,23.),.0,armed*.81,IVORY)

func _draw() -> void:
	if kind=="devastate":
		var a := armed*drive
		var r := 182.*size_k*(1.-sink*.62)
		corona(origin,Vector2(1.38,.46)*r,-.26,-2.48*t,a,COPPER,52)
		if hits.is_empty():return
		for j in range(10+9*tier):
			var dt := maxf(.0,since-.035*(j%9))
			var u := smoothstep(.0,.784+.047*(j%5),dt)
			var v := Vector2.from_angle(G*j+sin(j)*t)
			var start := origin+v*r*.83
			var far := origin+v*r*1.64
			var q := start.bezier_interpolate(far,ht+Vector2(176.*v.x,-100.),ht,u)
			var k := sin(u*PI)
			shard(j,q,(6.+3.*(j%7))*k*size_k,dt*(3.+j%6)+G*j,a,Color("ffb18a"))
			light(q,Vector2(19.,52.)*k,HOT,.62*k*a,-.52*v.x)
		if since>=0.:quench(ht,since,COPPER,178.*size_k)
		glint(ht+Vector2.UP*36.,(1.-smoothstep(.761,1.15,since))*93.*sink,SUN,a,.5)
		return
	if kind=="heavenly_drill" or kind=="bombardment":
		var drill := kind=="heavenly_drill"
		var col := ICE if drill else SUN
		var r := (65.+13.*drive)*size_k
		var a := drive*armed
		var dir := (end-origin).angle()
		for j in range(3):
			var step := (j+1)*.081
			var p := origin.lerp(end,step)
			var s := r*(1.-step)
			draw_set_transform(p,dir,Vector2(.32,1.))
			draw_arc(Vector2.ZERO,s,t*3.+j,t*3.+j+5.56,57,Color(col,a*.73),2.6,true)
			draw_set_transform(Vector2.ZERO)
		glint(origin,(72.+35.*kick)*size_k,col,a,dir)
		corona(origin,Vector2(r*1.33,r*.39),dir+1.57,t*2.,a,col,35)
		if not hits.is_empty():
			sparks(end,last,col,154.*size_k,-1.8,a,steps,3.4)
			glint(end,(35.+68.*surge)*size_k,IVORY,a,-.36)
			light(end,Vector2(157.,71.)*size_k,col,a*.58)
		return
	for e in hits:
		var age := age_of(e)
		var p: Vector2=e.foot
		var a := fade_at(age,.831)
		if a<=.01:continue
		var w := (87.+93.*smoothstep(.0,.37,age))*size_k
		for j in range(3):
			var u := smoothstep(.034*j,.31+.04*j,age)
			var q := p-Vector2(0.,(273.-42.*j)*(1.-u))
			var r := w*(1.-j*.107)
			draw_set_transform(q,.0,Vector2(1.,.196))
			draw_arc(Vector2.ZERO,r,.0,TAU,67,Color(ICE,a*.89),3.,true)
			draw_set_transform(Vector2.ZERO)
			light(q,Vector2(w*1.28,19.),ICE,a*.71)
		sparks(p,age-.177,ICE,127.*size_k,-1.571,a,2,3.)
		glint(p,89.*a,IVORY,a,.0)
