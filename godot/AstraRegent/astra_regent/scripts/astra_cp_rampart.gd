extends "res://astra_regent/scripts/astra_cp_base.gd"
# The Cycles render uses a camera looking almost down the long axis of the
# rampart. Its eight segments extend into depth, normal towards the monsters.
const FIRE := preload("res://astra_regent/scripts/astra_rp_v5b_forge_fire.gd")
const SUNRISE := """
 vec2 g=(uv-vec2(.674,1.886))*vec2(aspect,1.);
 float d=length(g)-1.538+.015*sin(2.49*t);
 float longit=atan(g.x,-g.y);
 vec2 geo=vec2(.459+.638*longit-.019*t,.071+.913*sqrt(max(.0,-d)));
 vec3 rock=texture(extra,geo).rgb;
 vec3 cloudtop=texture(extra,fract(geo*vec2(2.438,1.86)+rock.bg*.049+vec2(-.026*t,.0))).rgb;
 vec2 q=uv*vec2(.94,.88)+vec2(.016,.06)+gust*.031;
 vec3 dusk=texture(TEXTURE,q).rgb;
 float fire=clamp(phase_id,.0,1.);
 float day=gs((longit+.133)*3.45);
 vec3 earth=vec3(.012,.031,.09)+vec3(.063,.158,.374)*rock.g*rock.g;
 earth+=vec3(.134,.24,.41)*smoothstep(.61,.91,rock.b+.358*cloudtop.r);
 float veins=smoothstep(.79,.953,cloudtop.g+.147*rock.r);
 earth+=vec3(1.,.423,.081)*veins*(.55+.67*day);
 vec3 deep=vec3(.009,.011,.063)+.68*dusk+.94*glitter(q,t);
 deep+=vec3(.313,.09,.43)*pow(gas.r,2.)*(.61+day);
 col=mix(earth*(.224+day),deep,smoothstep(-.001,.001,d));
 float air=haze(d,21.)+.53*haze(d,117.);
 vec3 atm=mix(vec3(.027,.31,.864),vec3(1.,.32,.068),gs((longit+.133)*4.8)*(.68+.32*fire));
 col+=atm*air+vec3(.86,.91,1.)*(.77+.44*strike)*haze(d,347.);
 float belt=uv.y-.43+.219*uv.x-.19*uv.x*uv.x;
 col+=vec3(.21,.52,1.)*(.274*haze(belt,42.)+.7*haze(belt,557.)+.33*haze(belt-.014,734.))*gs((uv.x-.25)*2.);
 vec2 star=(uv-vec2(.56,.335))*vec2(aspect,1.);
 float ray=haze(length(star),9.)*(.47+.57*fire)+haze(length(star),23.);
 col+=vec3(1.,.559,.225)*ray+vec3(1.,.879,.65)*gs(star.y*352.)*gs(star.x*3.3);
 alpha=.953*smoothstep(.0,.167,t)*(1.-.675*cool);
"""

# Interpolate between adjacent physical poses for displays faster than 30 Hz.
# Premultiply before interpolation to preserve the fine edges of the armour.
const FACING := CP+"""
vec2 tile(vec2 uv,float n){
 vec2 p=clamp(uv,vec2(.002),vec2(.998));
 return (p+vec2(mod(n,5.),floor(n/5.)))/vec2(5.,4.);
}
void fragment(){
 float frame=state.x;
 float time=state.y;
 float fire=state.z;
 float shed=state.w;
 vec4 a=texture(TEXTURE,tile(UV,floor(frame)));
 vec4 b=texture(TEXTURE,tile(UV,min(19.,floor(frame)+1.)));
 float opacity=mix(a.a,b.a,fract(frame));
 vec3 c=mix(a.rgb*a.a,b.rgb*b.a,fract(frame))/max(.001,opacity);
 vec3 grain=texture(mineral,UV*vec2(1.31,.79)+vec2(-.077*time,.026*time)).rgb;
 vec3 fog=cloud(UV+.08*grain.rg);
 vec3 frost=crystal((UV-.5)*.764,.5,time);
 float edge=smoothstep(.06,.371,c.b-c.r)*smoothstep(.171,.39,c.b);
 float pass=UV.x+.325*UV.y+fire*1.52-1.29;
 float flowing=gaussian(pass*6.9);
 float blue=glow(UV.y+.717*UV.x-1.74+time*1.67,12.);
 c+=edge*(frost*.65+fog*.42+space(UV)*.79);
 c+=vec3(.38,.78,1.)*(edge*.84+.121)*blue;
 float gold=smoothstep(.03,.46,c.r-c.b);
 c+=vec3(1.,.465,.087)*flowing*(.25+.697*gold+.29*grain.g);
 float dissolve=1.86*shed-.469*UV.y-.71*grain.b-.061;
 c+=vec3(.49,.81,1.)*glow(dissolve,12.)*smoothstep(.03,.21,shed);
 opacity*=1.-smoothstep(.0,.226,dissolve);
 COLOR=vec4(c,opacity*intensity);
}
"""

var bulk: Sprite2D
var mark: Sprite2D
var age := -1.
var heat := -1.
var gate := Vector2.ZERO
var scale_k := 1.
var bright := .0
var closing := .0
var dest := Vector2.ZERO
var carried := false
var heat_front := .0

func _build() -> void:
	environment(ICE,SUNRISE,bank.v5_brine,bank.v5_turbine)
	bulk=field("DragonSpine",FACING,false,bank.cp_rampart0)
	bulk.show_behind_parent=true
	mark=field("Anneal",FIRE.MARK,false,BLADE)
	mark.material.set_shader_parameter("grain",bank.v5_turbine)
	mark.material.set_shader_parameter("curl",FLOW)

func _tick() -> void:
	age=ready_at("block")
	heat=ready_at("forge")
	scale_k=size_k*1.012
	bright=smoothstep(.0,.15,age)
	closing=smoothstep(.165,.94,finish)
	heat_front=smoothstep(.163,.962,heat)
	power=beats("block",.55)
	pulse=sin(PI*heat_front)
	gate=Vector2(124.+132.*size_k,-255.*size_k)
	emitter(gate)
	var n := clampf(age*30.,.0,38.)
	bulk.texture=bank.cp_rampart0 if n<19. else bank.cp_rampart1
	place(bulk,gate,Vector2(448.,542.)*scale_k,.0,bright,Vector4(n if n<19. else n-19.,t,heat_front,closing))
	mark.hide()
	carried=blade_anchor()
	dest=_blade_tip if carried else HAND
	if heat>.47 and heat<1.32 and carried:
		var k := smoothstep(.47,1.32,heat)
		mark.transform=_blade_xf
		mark.modulate.a=sin(k*PI)
		mark.material.set_shader_parameter("state",Vector4(.98-1.06*k,t,.0,.0))
		mark.show()

func _ground(f: float) -> Vector2:
	return gate+Vector2(-77.+264.*f+22.*sin(PI*f),227.-139.*f+12.*sin(PI*f))*scale_k

func _outer_face() -> void:
	# Project a shock front down the receding wall. It contracts on the far side.
	var impact := gate+Vector2(91.,-12.)*scale_k
	var dur := smoothstep(.379,.87,heat)
	var a := sin(PI*dur)*(1.-closing)
	if a>.006:
		for i in range(2):
			var r := (63.+dur*198.-i*23.)*scale_k
			var pts := PackedVector2Array()
			var shades := PackedColorArray()
			for j in range(53):
				var theta := TAU*float(j)/52.
				var n := Vector2.from_angle(theta)
				var pt := impact+Vector2(.542*n.x,n.y*.842-n.x*.362)*r*(1.-n.x*.19)
				var gain := clampf(.56+.22*n.x-.37*n.y,.13,.982)
				pts.append(pt)
				shades.append(Color(ICE if i else SUN,gain*a))
				if j%3==0:light(pt,Vector2(24.,6.)*scale_k,ICE if i else SUN,a*.49,theta+1.47)
			draw_polyline_colors(pts,shades,2.17 if i==0 else 1.31,true)
		light(impact,Vector2(193.,52.)*scale_k,SUN,.68*a,-.31)
	for i in range(3+tier*3):
		var f := float(i)/float(2+tier*3)
		var p := _ground(f)+Vector2(33.+17.*sin(i*G),-96.-78.*sin(f*PI))*scale_k
		var q := p+Vector2(140.+i*4.,-247.+54.*cos(G*i))*scale_k
		var u := smoothstep(.13+.35*(1.-f),.508+.33*(1.-f),heat)
		if u<=.0 or u>=1.:continue
		var v := sin(PI*u)*scale_k
		light(p.lerp(q,u),Vector2(69.,6.)*v,IVORY,.94*v,(q-p).angle())

func _distant() -> void:
	var gain := bright*(1.-closing)
	var far := _ground(1.)
	var near := _ground(.0)
	picture(rear,gradient,gate,Vector2(315.,309.)*scale_k,.0,gain*.45,BLUE)
	picture(rear,CAUSTIC,near.lerp(far,.5),Vector2(327.,95.)*scale_k,-.486,gain,ICE)
	for j in range(8):
		var progress := float(j)/7.
		var p := _ground(progress)
		var v := smoothstep(.0,.286,age-.039*(7-j))
		var flash := sin(PI*v)
		var s := p+Vector2.UP*(138.+47.*sin(progress*PI))*scale_k
		picture(rear,gradient,s,Vector2(34.+8.*flash,252.)*scale_k,.09,gain*(flash+.092),ICE)
		picture(rear,gradient,p,Vector2(139.,48.)*scale_k,.0,gain*(.23+.64*flash),SUN)
		var trailhead := p+Vector2(65.,-143.+56.*sin(j*2.4))*scale_k
		var wind := smoothstep(.08,.576,age-.032*(7-j))
		picture(rear,gradient,trailhead+Vector2(179.*wind,.0),Vector2(204.,4.1)*scale_k,.027,gain*.87*sin(PI*wind),ICE)

func _draw() -> void:
	var remaining := bright*(1.-closing)
	if remaining<.004:return
	for j in range(8):
		var f := float(j)/7.
		var p := _ground(f)
		var dt := age-.036*(7-j)
		if dt>.0:
			var k := smoothstep(.013,.399,dt)
			light(p,Vector2(98.,36.)*scale_k,COPPER,remaining*(.12+.74*sin(PI*k)))
			if j%2==0:sparks(p,dt-.117,SUN,106.*scale_k,-.79,.83*remaining,j,1.47)
			for i in range(2+tier*2):
				var u := smoothstep(.1,.64,dt-.06*(i%3))
				if u<=.001 or u>.997:continue
				var dir := Vector2.from_angle(-.849+.691*sin(G*i+j))
				var q := p+dir*u*Vector2(104.,176.)*scale_k+Vector2.DOWN*86.*u*u
				shard(7*j+i,q,scale_k*(3.+1.9*(i%4))*sin(PI*u),G*i+u*5.,remaining,Color("ffc47d"))
		if heat<0.:continue
		var top := p-Vector2(0.,(261.+132.*sin(PI*f))*scale_k)
		var lightup := exp(-pow((heat-.215-.31*(1.-f))/.086,2.))
		glint(top,(13.+28.*lightup)*scale_k,IVORY,lightup,.0)
	if heat<.0:return
	_outer_face()
	if not carried:return
	for i in range(2+tier):
		var p := _ground(.18+.18*i)+Vector2(33.,-172.-47.*sin(i))*scale_k
		var feed := smoothstep(.19+.024*i,1.052+.033*i,heat)
		trail(p,p+Vector2(77.+14.*i,-193.),dest+Vector2(112.-i*48.,-133.),dest,feed*1.36,IVORY if i==0 else SUN,(19.-1.7*i)*scale_k,remaining*sin(PI*feed),.437)
	quench(dest,heat-.73,SUN,76.*scale_k)
