extends "res://astra_regent/scripts/astra_rp_v3_lights.gd"
# The game sets 'since' on the sole real contact. Only the ejecta continue
# after impact. The shock and tidal glow never write to combat state.
const SPACE := """
 vec2 q=pos;
 float front=gs((r-.047-.641*phase_id)*62.);
 vec3 filament=texture(TEXTURE,clamp(UV*.79+.067+gust*.029+q*.079*gs(r*2.6)*strike,vec2(.003),vec2(.997))).rgb;
 vec2 w=turn(-.212)*q;
 float shadow=fade(.08,.38,r);
 float disk=gs(w.y*5.3);
 vec3 hue=mix(vec3(.068,.277,.621),vec3(.814,.197,.053),smoothstep(-.28,.24,w.x));
 float ragged=pow(.501+.487*cos(43.*a+filament.g*5.11+t*.641),5.);
 col=vec3(.009,.013,.057)+hue*(.439*filament.g+.431*filament.r*filament.b)*(.462+disk);
 col+=glitter(UV*.86+.064+.018*gust,t)*(.815+.42*disk);
 col+=vec3(.41,.147,.053)*shadow*filament.g;
 col+=vec3(.998,.379,.117)*(front*.274+.893*gs(r*5.4)*strike+.17*ragged*strike);
 col+=vec3(1.,.513,.146)*gs(w.x*29.)*gs(w.y*3.)*strike*.69;
 alpha=.948*smoothstep(.0,.082,t)*(1.-.211*cool);
"""
const SURFACE := """
shader_type canvas_item;
render_mode unshaded;
uniform sampler2D cirrus:filter_linear,repeat_disable;
uniform sampler2D gale:filter_linear,repeat_enable;
uniform sampler2D field:filter_linear,repeat_disable;
uniform vec4 phase;
uniform vec2 towards;
uniform float state;
varying vec4 tint;
void vertex(){tint=COLOR;}
mat2 spin(float a){return mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)));}
float bell(float r){return exp(-r*r);}
float sat(float x){return clamp(x,0.,1.);}
void fragment(){
 vec2 p=(UV-.5)*2.38;
 float radius=length(p);
 float z=sqrt(max(.00001,1.-radius*radius));
 float t=phase.x;
 float hit=phase.y;
 float ke=phase.z;
 float cold=phase.w;
 float landed=step(.0,hit);
 float dt=max(.0,hit);
 vec2 axis=towards;
 float side=dot(p,axis);
 vec3 local=vec3(p,z);
 vec3 body=local;
 body.xy=spin(.312+.643*cold)*body.xy;
 body.xz=spin(-.531+.88*cold+(.341-.849*cold)*t)*body.xz;
 vec2 map=vec2(.561-.091*cold,.413+.133*cold)+body.xy*vec2(.318,.405);
 vec3 layer=texture(field,map).rgb;
 vec2 tilt=vec2(.00164,.00189);
 vec2 deriv=vec2(layer.r-texture(field,map+vec2(tilt.x,.0)).r,layer.r-texture(field,map+vec2(.0,tilt.y)).r);
 vec3 normal=normalize(local+vec3(deriv,0.)*1.814);
 vec2 curl=texture(gale,body.xy*1.67+vec2(.107,-.028)*t).rg-.5;
 vec3 weather=texture(cirrus,map+.052*curl+vec2(.029*t,.017*sin(t))).rgb;
 float edge=1.-z;
 float facing=sat((side+.093*z)*.916+.102);
 vec3 source=normalize(vec3(axis,.293));
 float skylight=sat(dot(normal,normalize(vec3(-.476,-.812,.519))));
 float heat=sat(dot(source,normal));
 float density=layer.x;
 float cells=layer.z;
 float crack=1.-smoothstep(.018,.148,layer.g);
 float grain=pow(sat(density*1.49-.169),1.86);
 float sea=1.-smoothstep(.424,.524,density);
 vec3 blue=mix(vec3(.171,.267,.283)+vec3(.491,.396,.326)*grain,vec3(.014,.109,.245)+vec3(.037,.272,.417)*density,sea);
 float mist=smoothstep(.319,.739,weather.r*.419+weather.g*.553+weather.b*.234+.238*curl.r);
 blue=mix(blue,vec3(.895,.942,.993),mist*.887);
 vec3 stone=mix(vec3(.061,.034,.041),vec3(.672,.328,.151),grain);
 stone*=.69+.317*weather.r;
 vec3 surface=mix(stone,blue,cold);
 surface*=.102+.861*skylight+.516*heat*ke;
 surface+=vec3(.334,.464,.571)*pow(sat(dot(normal,normalize(vec3(-.396,-.726,.542)))),43.)*sea*cold;
 vec3 atmosphere=mix(vec3(.973,.272,.051),vec3(.099,.597,1.),cold);
 float rim=pow(edge,2.73)*(.169+.783*skylight+.331*ke);
 surface+=atmosphere*rim;
 float distance_to_site=length(local-vec3(axis,.0));
 float spread=dt*2.332+.074;
 float molten=(1.-smoothstep(spread-.29,spread+.36,distance_to_site+curl.y*.231))*landed;
 float gap=1.-smoothstep(.159,1.37,dt);
 float tidal=bell((1.-side)*3.81)*(.413+.87*ke);
 float ignition=1.-smoothstep(spread+.28,spread+.791,distance_to_site);
 float magma=crack*(1.26*ignition+.209*(1.-cold))*(.53+.84*cells);
 float flare=(.27*heat*ke+.64*tidal+.139*molten)*(.54+.77*density);
 vec3 fire=vec3(1.,.238,.047);
 surface+=fire*flare+vec3(1.,.498,.094)*magma*1.53;
 surface+=vec3(1.,.794,.349)*pow(molten,2.)*(.132+.349*grain)*gap;
 surface+=fire*bell((distance_to_site-spread+.121*curl.x)*15.)*.596*landed;
 float shatter=dt*(.912-.146*cold)+.266*side+.056*curl.x;
 float gone=smoothstep(.711,.929,shatter+.373*cells)*landed;
 float compression=smoothstep(.0,.63,dt);
 float bite=.975-compression*(.253+.173*(1.-cold))+.061*curl.x+.044*(density-.5);
 float fissure=bell((side-bite)*14.);
 float broken=(1.-smoothstep(.818,1.,gone))*(1.-smoothstep(bite-.052,bite+.032,side)*landed);
 float flicker=bell((gone-.656)*5.)*ignition;
 surface+=vec3(1.,.461,.088)*(flicker+.41*molten*crack+landed*fissure*1.419);
 float solid=1.-smoothstep(.984+.008*curl.x,1.0,radius);
 float edge_air=bell((radius-.991)*23.)*(.242+.457*skylight+.471*heat*ke);
 float total=solid+(1.-solid)*edge_air;
 vec3 rgb=mix(atmosphere*.88+fire*tidal,surface,solid);
 COLOR=vec4(rgb,clamp(total*broken*state,0.,1.)*tint.a);
}
"""
var globes: Array[Sprite2D]=[]
var mats: Array[ShaderMaterial]=[]
var nexus := Vector2.ZERO
var axis := Vector2.RIGHT
var shock := .0
var size := 1.
var heat := .0
var cooling := 1.
var contact := false
func _build() -> void:
	environment(HOT,SPACE,bank.iv_cirrus)
	for j in range(2):
		var globe := Sprite2D.new()
		globe.name="AstraD_Planet_"+str(j)
		globe.texture=bank.vd_crust
		globe.show_behind_parent=true
		var m := ShaderMaterial.new()
		m.shader=program("vd_colliding_planets",SURFACE)
		m.set_shader_parameter("field",bank.vd_crust)
		m.set_shader_parameter("cirrus",bank.iv_cirrus)
		m.set_shader_parameter("gale",FLOW)
		globe.material=m
		globe.hide()
		add_child(globe)
		globes.append(globe)
		mats.append(m)
func _tick() -> void:
	contact=since>=.0
	shock=maxf(0.,since)
	size=size_k*(.87 if aspect<1.51 else 1.)
	var xf := get_global_transform_with_canvas()
	var distance := clampf((xf*ht).x/viewport_size.x,.733,.759)
	nexus=wall(distance,.303)+Vector2(18.,21.)*shock
	axis=Vector2.from_angle(.199+.097*sin(t*3.71))
	heat=.661*smoothstep(.0,.127,t) if not contact else 1.-smoothstep(.127,.916,shock)
	var approach := 1.-smoothstep(.0,.151,t)
	var compression := smoothstep(.0,.631,shock)
	cooling=1.-smoothstep(.704,1.384,shock)
	for j in range(2):
		var side := 2.*j-1.
		var radius := (174. if j==0 else 134.)*size
		var radius_now := radius*(1.-compression*(.053 if j==0 else .112))
		var gap := (12.+94.*approach)*size if not contact else (11.-51.*compression)*size
		var center := nexus+axis*side*(radius_now+gap)
		var extent := 2.38*radius_now
		globes[j].position=center
		globes[j].scale=Vector2.ONE*extent/bank.vd_crust.get_size()
		globes[j].visible=cooling>.003
		mats[j].set_shader_parameter("phase",Vector4(t,since,heat,1.-j))
		mats[j].set_shader_parameter("towards",-side*axis)
		mats[j].set_shader_parameter("state",cooling)
	power=heat
	pulse=shock
	emitter(nexus)
func _distant() -> void:
	var f := 1.-finish
	for i in range(12+8*tier):
		var k := fposmod(i*.627+t*.51,1.)
		var pos := wall(.073+fposmod(i*.613,.886),.109+fposmod(i*.734,.402))
		var q := pos.lerp(nexus,k*.68)
		var dir := nexus-q
		picture(rear,gradient,q,Vector2(13.+19.*k,2.),dir.angle(),sin(PI*k)*f*.647,GOLD if i%2 else ICE)
func _chip(idx: int,pos: Vector2,r: float,a: float,rot: float) -> void:
	if a<.01 or r<1.3:return
	var box := Rect2((idx%4)*240.,floorf((idx%12)/4.)*240.,240.,240.)
	draw_set_transform(pos,rot)
	draw_texture_rect_region(bank.vd_spall,Rect2(-r,-r,2.*r,2.*r),box,Color(WHITE,a))
	draw_set_transform(Vector2.ZERO)
func _draw() -> void:
	var s := size
	var angle := axis.angle()
	var normal := axis.orthogonal()
	if not contact:
		glint(nexus,54.*s,IVORY,heat,angle)
		return
	var burst := fade_at(shock,.414)
	var glow := 1.-smoothstep(.443,1.22,shock)
	for i in range(7):
		var high := i-3.
		var v := high/3.
		var p := nexus+normal*(v*(86.+108.*shock))*s+axis*(14.*sin(i+shock*14.))*s
		light(p,Vector2(94.+117.*burst,76.)*s,HOT,glow*(1.-.69*absf(v)),angle)
		light(p,Vector2(21.+74.*burst,59.)*s,IVORY,glow*.92*(1.-.617*absf(v)),angle)
	for j in range(22+tier*11):
		var age := shock-.019*float(j%21)
		var f := clampf(age*1.54,.0,1.)
		var d := normal.rotated(.97*(fposmod(j*G,1.)-.5))*(1. if j%2 else -1.)
		var reach := (114.+226.*fposmod(j*.716,1.))*s
		var pos := nexus+d*reach*(1.-pow(1.-f,2.))
		var k := sin(PI*f)*glow
		light(pos,Vector2(34.,6.)*s,HOT,k,d.angle())
		draw_line(pos,pos-d*(5.+22.*(1.-f)),Color(IVORY,k*.89),1.6*s,true)
	glint(nexus,(96.+112.*burst)*s,IVORY,.92*glow,angle)
	light(nexus,Vector2(326.,57.)*s,GOLD,.657*glow,angle+1.571)
	# A single shock connects the meeting surface to the real contact.
	streak(nexus,ht,31.*s,GOLD,.89*burst)
	glint(ht,122.*s,IVORY,burst,angle)
	picture(self,FAULT,ft-Vector2(0.,21.),Vector2(201.,36.)*s,.0,.92*glow)
	var ttl := 1.-smoothstep(.81,1.484,shock)
	for j in range(23+tier*25):
		var start := .009*float(j%28)
		var f := clampf((shock-start)/(.57+.108*(j%8)),.0,1.)
		var sign_y := -1. if j%2==0 else 1.
		var scatter := (fposmod(j*.611,1.)-.49)*3.27
		var direction := normal.rotated(scatter)*sign_y
		var eject := (139.+402.*fposmod(j*.753,1.))*s
		var delta := direction*eject*(1.-pow(1.-f,2.16))
		var pos := nexus+delta+Vector2.DOWN*114.*f*f
		if pos.y>ft.y+18. or pos.y<wall(.5,.073).y:continue
		var k := sin(PI*f)*ttl
		var r := (4.+21.*pow(fposmod(j*.176,1.),3.))*s
		light(pos-direction*r*.627,Vector2(4.*r,r*.64),HOT,k*.76,direction.angle())
		_chip(j,pos,r,k,G*j+f*5.72)
	sparks(ht,shock,HOT,172.*s,-1.58,1.,12,4.)
	if sig.has("generate"):
		trail(ht,nexus-Vector2(136.,128.),HAND+Vector2(294.,-99.),HAND,(ready_at("generate")-.267)*1.146,GOLD,13.*s,ttl*.78)
