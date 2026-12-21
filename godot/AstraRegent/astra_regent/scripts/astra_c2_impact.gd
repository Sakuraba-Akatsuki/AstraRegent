extends "res://astra_regent/scripts/astra_cp_base.gd"
# The sky and the moving plates use the same coordinates, in screen heights.
# At rest the planetary radius, spin axis and cloud latitudes match Pass 01.
const SKY := CP+"""
uniform float ratio;
void fragment(){
 vec2 uv=UV*vec2(1.04,.82)-vec2(.02,.018);
 float t=state.x;
 float age=state.y;
 float base=state.z;
 vec2 p=vec2((uv.x-state.w)*ratio,uv.y-base);
 vec2 spin=texture(mineral,uv*1.79+vec2(.018,-.077)*t).rg-.5;
 vec3 col=vec3(.019,.015,.07)+cloud(uv*.93+.02+spin*.045)*.64+space(uv)*.89;
 float shock=smoothstep(.008,.164,age);
 float exposed=smoothstep(.136,.318,age);
 float hot=shock*(1.-smoothstep(.431,.829,age));
 float r=length(p+vec2(0.,1.004))-1.004;
 vec2 vent=p+vec2(.0,.066+.159*smoothstep(.23,.561,age));
 float sweep=length(vent*vec2(1.,.87));
 float front=.045+1.55*max(.0,age-.055);
 float shroud=1.-smoothstep(.124,.611,age);
 float angle=atan(vent.y,vent.x+.00001);
 float crest=glow(r,19.)+.64*glow(r,83.);
 float rings=p.y-.09+.26*p.x*p.x+.203*p.x;
 float threads=gaussian(rings*78.)*.43+gaussian(rings*436.)+.46*gaussian((rings+.027)*293.);
 col+=vec3(.067,.399,.952)*crest*shroud;
 col+=vec3(.68,.78,1.)*threads*gaussian(p.x*1.38)*shroud;
 vec2 polar=vec2(angle*.795,sweep-.392*age);
 vec3 n=texture(mineral,polar+spin*.027).rgb;
 float rays=pow(sat(texture(mineral,polar*vec2(3.77,.38)).g*1.09),4.);
 float wake=gaussian((sweep-front+spin.x*.049)*12.)*hot;
 float dome=glow(sweep,.87+1.91*age)*hot;
 float nova=glow(sweep,4.63)*hot;
 float width=1.-smoothstep(.32,.84,sweep);
 // A blue blast front overtakes the hot, torn interior. Let the stars
 // show through once the core is spent, well before the last rocks fall.
 col+=vec3(.157,.498,1.)*wake*(.21+n.b+rays)*.83;
 col+=vec3(.14,.29,.82)*dome*width*(rays*2.1+n.b*.23);
 float jet=texture(mineral,vec2(angle*4.961,sweep*.46-.58*age)).r;
 float stream=pow(sat(jet+.23*n.g),5.);
 float corona=glow(sweep-.22+.093*n.r,19.)*exposed*hot;
 col+=vec3(1.,.26,.06)*nova*(1.64*n.r+.96*rays+.88)*exposed;
 col+=vec3(1.,.88,.61)*nova*nova*(2.78+n.b)*exposed;
 col+=vec3(1.,.57,.18)*(corona*(.247+.67*n.g)+2.62*stream*nova);
 col+=vec3(.39,.66,1.)*dome*width*stream*1.23;
 col+=vec3(1.,.94,.7)*gaussian(vent.y*136.)*glow(vent.x,3.68)*exposed*hot;
 float rim=glow(sweep-front+.05*n.g,86.)*hot;
 col+=vec3(.41,.7,1.)*rim*pow(sat(1.63*n.g),4.)*.86;
 // Roll off only the erupting core. Preserve the blue atmosphere and
 // retain warm streaks instead of clipping every channel to white.
 vec3 over=max(col-.62,vec3(0.));
 vec3 mapped=min(col,vec3(.62))+.38*over/(over+.38);
 col=mix(col,mapped,exposed*(1.-smoothstep(.077,.438,sweep))*.92);
 float top=smoothstep(.01,.075,uv.y);
 float lower=1.-smoothstep(.485,.723,uv.y);
 float fade=1.-smoothstep(.474,1.01,age);
 COLOR=vec4(col,intensity*top*lower*smoothstep(.0,.127,t)*fade);
}
"""

const MANTLE := """
shader_type canvas_item;
render_mode unshaded,blend_mix;
uniform sampler2D geoid : source_color,filter_linear,repeat_disable;
uniform sampler2D fault_map : filter_linear,repeat_enable;
uniform vec4 clockwork;
uniform float front_layer;
varying vec2 original;
varying vec2 current;
varying vec4 face;
varying vec3 motion;
float sat(float x){return clamp(x,0.,1.);}
float glow(float x,float k){return exp(-abs(x)*k);}
mat2 rot(float a){return mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)));}
void vertex(){
 original=VERTEX;
 face=COLOR;
 float age=clockwork.y;
 vec2 pivot=UV;
 vec2 v=pivot+vec2(.0,.059);
 float id=face.r;
 float delay=.124+.321*length(v)+.062*id;
 float h=max(.0,age-delay);
 float release=smoothstep(.0,.173,h);
 float turn=(id-.5)*4.36*h*release;
 float depth=1.-face.a;
 vec2 offset=VERTEX-pivot;
 vec2 pull=vec2(.86*v.x+.327*(id-.5)+.076*sign(v.x),.035+.102*id);
 offset.x*=cos(turn*.89);
 offset.y*=cos(turn*.54);
 offset+=depth*vec2(-.012*sign(v.x),-.012-.035*id)*release;
 vec2 slide=pull*h*release+vec2(.0,h*h*(.69+1.18*id));
 VERTEX=pivot+rot(turn)*offset+slide;
 current=VERTEX;
 motion=vec3(h,release,turn);
 COLOR=vec4(1.);
}
void fragment(){
 float t=clockwork.x;
 float age=clockwork.y;
 float y=current.y+clockwork.z;
 float h=motion.x;
 float id=face.r;
 float d=face.g*.39;
 vec2 g=rot(.108)*(original+vec2(.0,1.004));
 float above=length(g)-1.004;
 vec3 sph=vec3(g/1.004,sqrt(max(.0,1.-dot(g,g)/(1.004*1.004))));
 vec2 geo=vec2(atan(sph.x,sph.z+.0001)*.158+.56+.018*t,acos(clamp(sph.y,-1.,1.))*.58);
 vec3 warps=texture(geoid,geo).rgb;
 float belt=geo.y+.023*(warps.g-.5)+.0014*sin(529.*geo.y);
 vec3 ch=texture(geoid,vec2(geo.x,belt*1.26+.12)).rgb;
 float band=.5+.25*sin(76.*belt+2.1*ch.r)+.15*cos(282.*belt+3.1*warps.g)+.1*sin(36.*belt);
 vec3 giant=mix(vec3(.055,.034,.16),vec3(.34,.44,.78),band*.94);
 giant+=ch.g*vec3(.038,.13,.25)+vec3(.51,.37,.25)*smoothstep(.64,.91,warps.b);
 float lightness=.21+.87*pow(sat(dot(sph,normalize(vec3(-.94,.48,.22)))),.67);
 vec3 col=giant*lightness;
 float dist=length(original+vec2(.0,.054));
 vec3 rock=texture(fault_map,2.1*original).rgb;
 vec3 grain=texture(fault_map,original*7.63+.014*rock.rg).rgb;
 float grit=rock.g*.67+grain.b*.33;
 float major=smoothstep(.014,.079,face.b);
 float wave=age-.119+.062*major-.366*dist+.056*(grit-.5);
 float heated=smoothstep(-.022,.072,wave);
 float flame=heated*(1.-smoothstep(.141,.496,wave));
 float flare=glow(wave-.044,13.6)*smoothstep(.027,.114,age);
 float haze=glow(above,22.)+.74*glow(above,112.);
 col+=vec3(.095,.54,1.)*haze*(.65+.56*smoothstep(.0,.151,age));
 col+=vec3(.94,.93,1.)*glow(above,337.);
 col*=1.-motion.y*(.21+.53*id);
 col+=vec3(.157,.606,1.)*(.38*flare+glow(wave+.021,80.)*.335*heated);
 float fissure=d*(.61+.84*grain.g)*(1.78-.89*major);
 float vein=glow(fissure,456.)+glow(fissure,127.)*.61;
 float halo=glow(fissure,35.);
 float lava=pow(sat(rock.g+.31*grain.b),3.);
 vec3 fire=vec3(1.,.234,.038);
 vec3 core=vec3(1.,.842,.51);
 float stress=flame*(.43+.57*rock.b)*(.53+.66*major)+.15*motion.y;
 col+=fire*halo*stress*(.7+lava);
 col+=core*vein*(stress+.36*flare);
 col+=vec3(.31,.76,1.)*vein*motion.y*(.58+.38*id);
 col+=fire*glow(dist,5.6)*flame*(.57+lava);
 float veins=glow(grit-.446,99.)*glow(d,23.)*flame;
 col+=vec3(.96,.53,.19)*veins*.68;
 if(face.b>.104){
   float layer=1.-face.a;
   vec2 rock_uv=original*4.6+vec2(.07,.32)*layer+.04*rock.xy;
   float fault=texture(fault_map,rock_uv).b;
   float strata=sat(.74*fault+.48*grit);
   float molten=sat((strata*1.36-.29)*(1.07-layer*.38));
   col=vec3(.11,.081,.219)*strata+fire*(.12+molten)*(.58+.65*flame);
   col+=core*pow(molten,3.)*(.36+.51*flame);
   col*=.46+.64*face.b;
   col+=vec3(.24,.63,1.)*glow(layer-.04,17.);
 }
 float rim=1.-smoothstep(-.001,.002,above);
 float erosion=h+.124*id-.231*grit+.096*glow(d,23.);
 float tear=1.-smoothstep(.308,.506,erosion);
 col+=vec3(1.,.375,.107)*glow(erosion-.398,24.)*(.34+.73*grain.g);
 float floor_mask=1.-smoothstep(clockwork.w-.084,clockwork.w+.017,y);
 float gain=smoothstep(.0,.125,t)*smoothstep(.011,.071,y);
 // Without a separate sky layer keep the actors readable through the cap.
 float clear_zone=1.-smoothstep(clockwork.w-.304,clockwork.w-.018,y);
 gain*=mix(1.,.61*clear_zone,front_layer);
 float fade=1.-smoothstep(.69,1.06,age);
 COLOR=vec4(col,rim*floor_mask*gain*tear*fade*COLOR.a);
}
"""

const EJECTA := CP+"""
void fragment(){
 vec2 p=vec2((UV.x-.5)*2.,1.-UV.y);
 float age=state.x;
 float spread=state.y;
 float hot=state.z;
 float x=abs(p.x);
 vec3 plume=texture(mineral,p*vec2(.91,.57)+vec2(-.184*spread*sign(p.x),-.4*age)).rgb;
 vec3 fog=texture(mineral,p*vec2(2.62,1.35)+plume.rg*.191+vec2(.11*age,-.61*age)).rgb;
 float grit=plume.g*.67+fog.g*.33;
 float billow=glow(x-spread*.66,5.)*(.22+.44*spread);
 float head=(.08+.25*spread+billow)*(.29+grit);
 float mist=1.-smoothstep(-.26,.07,p.y-head);
 float edge=1.-smoothstep(spread-.15,spread+.067,x);
 float ring=glow(p.y-.145,18.)*hot;
 float splash=glow(x-spread+.08,21.)*glow(p.y-.163,6.);
 float cover=sat(mist*.82+ring+splash)*smoothstep(.0,.095,p.y)*edge;
 vec3 c=mix(vec3(.053,.061,.154),vec3(.518,.598,.808),grit);
 c+=vec3(.205,.672,.973)*(ring+1.2*splash+pow(sat(grit),3.));
 c+=vec3(1.,.297,.068)*hot*(mist*grit+.966*ring);
 COLOR=vec4(c,cover*intensity);
}
"""

const FOCUS_X := .706
const MESH_PATH := "res://astra_regent/vfx/cp3_crush.meshbin"
static var _cap: ArrayMesh
var globe: MeshInstance2D
var heavens: Sprite2D
var cloudbank: Sprite2D
var contact := Vector2.ZERO
var elapsed := .0
var limb := .293
var flash := .0
var spread := .0
var floor_y := .686

# The flat vertex buffer is built once per process. Each cast has its own
# uniforms so two Regents can break the planet at different times.
static func cap_mesh() -> ArrayMesh:
	if _cap!=null:return _cap
	var bytes := FileAccess.get_file_as_bytes(MESH_PATH)
	var n := bytes.decode_u32(0)
	var data := bytes.slice(8,8+32*n).to_float32_array()
	var pts := PackedVector2Array()
	var poles := PackedVector2Array()
	var shades := PackedColorArray()
	pts.resize(n)
	poles.resize(n)
	shades.resize(n)
	for i in range(n):
		var k := 8*i
		pts[i]=Vector2(data[k],data[k+1])
		poles[i]=Vector2(data[k+2],data[k+3])
		shades[i]=Color(data[k+4],data[k+5],data[k+6],data[k+7])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=pts
	arrays[Mesh.ARRAY_TEX_UV]=poles
	arrays[Mesh.ARRAY_COLOR]=shades
	arrays[Mesh.ARRAY_INDEX]=bytes.slice(8+32*n).to_int32_array()
	_cap=ArrayMesh.new()
	_cap.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return _cap

func _build() -> void:
	if is_instance_valid(rear):
		heavens=field("PlanetSky",SKY,true)
		heavens.show_behind_parent=true
	globe=MeshInstance2D.new()
	globe.name="FracturingPlanet"
	globe.mesh=cap_mesh()
	globe.show_behind_parent=true
	var mat := ShaderMaterial.new()
	mat.shader=program("cosmic03_crust",MANTLE)
	mat.set_shader_parameter("geoid",bank.v5_geoid)
	mat.set_shader_parameter("fault_map",bank.v5_turbine)
	mat.set_shader_parameter("front_layer",.0 if is_instance_valid(rear) else 1.)
	globe.material=mat
	globe.hide()
	if is_instance_valid(rear):
		rear.add_child(globe)
	else:
		add_child(globe)
	cloudbank=field("TidalDust",EJECTA,true)

func _tick() -> void:
	elapsed=maxf(.0,since)
	contact=ft
	if not hits.is_empty():
		contact=Vector2.ZERO
		for e in hits:contact+=Vector2(e.foot)
		contact/=float(hits.size())
	floor_y=clampf(screen_uv(contact).y,.605,.739)
	# World height never depends on the fade or on a moving enemy. End the
	# first plunge at the shared impact and continue through the shock.
	limb=.276+.076*smoothstep(.088,.344,t)+.278*smoothstep(.0,.224,elapsed)+.23*elapsed*elapsed
	spread=.13+.84*(1.-pow(1.-clampf(elapsed/.614,.0,1.),2.))
	flash=smoothstep(.0,.096,elapsed)*(1.-smoothstep(.188,.497,elapsed))
	var unit := Vector2(inverse.x.length(),inverse.y.length())*viewport_size.y
	if is_instance_valid(heavens):
		heavens.material.set_shader_parameter("ratio",aspect)
		place(heavens,wall(.5,.392),unit*Vector2(aspect*1.04,.82),.0,.984,Vector4(t,elapsed,limb,FOCUS_X))
	globe.position=wall(FOCUS_X,limb)
	globe.scale=unit
	globe.visible=elapsed<1.06
	globe.material.set_shader_parameter("clockwork",Vector4(t,elapsed,limb,floor_y))
	var opacity := .79*smoothstep(.009,.118,elapsed)*(1.-smoothstep(.485,1.046,elapsed))
	place(cloudbank,contact-Vector2(0.,127.)*size_k,Vector2(1460.,309.)*size_k,.0,opacity,Vector4(elapsed,spread,flash,.0))

func _distant() -> void:
	if since<.0:return
	var focus := wall(FOCUS_X,limb-.066-.159*smoothstep(.23,.561,elapsed))
	var a := smoothstep(.117,.271,elapsed)*(1.-smoothstep(.365,.642,elapsed))
	picture(rear,gradient,focus,Vector2(289.,112.),.0,a*.31,COPPER)
	picture(rear,gradient,focus,Vector2(437.,8.),.0,a*.88,IVORY)
	for e in hits:
		var dt := age_of(e)
		var foot: Vector2=e.foot
		var q := wall(FOCUS_X,limb)
		var extent := foot-q
		var pos := (q+foot)*.5
		var dir := extent.angle()
		picture(rear,gradient,pos,Vector2(extent.length()*.78,81.)*size_k,dir,fade_at(dt,.393)*.78,ICE)
		picture(rear,gradient,foot,Vector2(307.,83.)*size_k,.0,fade_at(dt,.626)*.72,ICE)
	# Short incandescent fragments leave the exposed core in a widening fan.
	for j in range(13+35*tier):
		var dt := elapsed-.222-.327*fposmod(j*.4374,1.)
		if dt<.0 or dt>.489:continue
		var v := Vector2.from_angle(-.12-2.9*fposmod(G*j,1.))
		var k := .47+1.37*fposmod(.6449*j,1.)
		var offset := v*(.027+dt*k)+Vector2.DOWN*dt*dt*.93
		var loc := wall(FOCUS_X+offset.x/aspect,.577+offset.y)
		var direction := (v*k+Vector2.DOWN*dt*1.86).angle()
		var gain := smoothstep(.0,.058,dt)*(1.-smoothstep(.142,.481,dt))
		var radius := 1.+2.7*absf(sin(31.31*j))
		var color := ICE if j%4==0 else SUN
		picture(rear,gradient,loc,Vector2(24.+15.*k,2.6*radius)*size_k,direction,gain*.73,color)
		picture(rear,gradient,loc,Vector2(17.+8.*k,.67*radius)*size_k,direction,gain,IVORY)
		rear.draw_circle(loc,radius*size_k,Color(IVORY,gain))
	# Secondary splinters trail the break front. Their lift is local to the
	# rim, while their centre of mass continues to accelerate downwards.
	for j in range(24+46*tier):
		var f := fposmod(j*.754877,1.)
		var x := sin(13.817*j)*(.126+.5*f)
		var u := elapsed-.113-.328*absf(x)-.106*fposmod(j*.613,1.)
		if u<.0:continue
		var life_k := smoothstep(.0,.061,u)*(1.-smoothstep(.249,.57,u))
		var vx := .52*x+sin(5.281*j)*.27
		var vy := -.42*cos(j*7.313)
		var y := limb-.5*x*x-.245*f+vy*u+.79*u*u
		if y>floor_y:continue
		var p := wall(FOCUS_X+(x+vx*u)/aspect,y)
		var tint_k := ICE if j%3==1 else SUN
		var rad := (4.+15.*f*f)*size_k
		var v := Vector2(vx,vy+.33+1.58*u)
		picture(rear,gradient,p-v*44.,Vector2(78.*v.length(),2.+rad*.39),v.angle(),.91*life_k,tint_k)
		picture(rear,gradient,p,Vector2.ONE*rad*1.9,.0,.68*life_k,tint_k)
		if f>.65:
			var box := Rect2(Vector2((j%4)*256.,floorf((j%8)/4.)*256.),Vector2(256.,256.))
			rear.draw_set_transform(p,u*(3.+f*11.)+G*j)
			rear.draw_texture_rect_region(ROCK,Rect2(-rad,-rad,rad*2.,rad*2.),box,Color(tint_k,life_k))
			rear.draw_set_transform(Vector2.ZERO)
		else:
			rear.draw_circle(p,1.+3.*f,Color(IVORY,life_k))

func _draw() -> void:
	if since<.0:return
	for e in hits:
		var dt := age_of(e)
		var p: Vector2=e.foot
		var force := fade_at(dt,.567)
		picture(self,FAULT,p-Vector2(0.,6.),Vector2(223.,42.)*size_k,.0,force,ICE)
		quench(p,dt,ICE,151.*size_k)
		sparks(p,dt-.073,SUN,225.*size_k,-1.61,.85*force,2,3.)
		var u := smoothstep(.0,.215,dt)
		var hit := p-Vector2(0.,194.*(1.-u))
		draw_set_transform(hit,.0,Vector2(1.,.164))
		draw_arc(Vector2.ZERO,(72.+143.*u)*size_k,.0,TAU,67,Color(ICE,.78*force),3.,true)
		draw_set_transform(Vector2.ZERO)
		light(hit,Vector2(198.,17.)*size_k,ICE,.73*force)
	var strength := fade_at(elapsed,.595)
	draw_set_transform(contact,.0,Vector2(1.,.097))
	draw_arc(Vector2.ZERO,719.*spread*size_k,.0,TAU,88,Color(IVORY,strength*.86),4.,true)
	draw_set_transform(Vector2.ZERO)
	for j in range(14+14*tier):
		var u := (elapsed-.053*fposmod(j*.764,1.))/(.364+.48*fposmod(.831*j,1.))
		if u<.0 or u>=1.:continue
		var vx := (1. if j%2==0 else -1.)*(159.+434.*absf(cos(j*9.23)))
		var h := (119.+417.*absf(sin(j*.836)))
		var p := contact+Vector2(vx*(.153+.847*u),-h*u*(1.-u))
		shard(j,p,(3.+float(j%12))*size_k,G*j+u*7.,1.-smoothstep(.52,1.,u),Color("ffca93"))
