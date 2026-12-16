extends "res://astra_regent/scripts/astra_rp_v3_07.gd"
# The actor layer of Convergence and Glitterstream is inherited unchanged.
# Only the rear skies, parallax and light shafts are replaced.
const POLISH := preload("res://astra_regent/scripts/astra_rp_v4_finish.gd")
const GALACTIC := """
 vec2 at=vec2(.303,.223);
 vec2 p=(uv-at)*vec2(aspect,1.);
 float dist=length(p);
 float age=smoothstep(.0,1.34,t);
 vec2 q=turn(-.032+.054*age)*p*(.799+.133*age);
 vec2 map=vec2(.317,.331)+q*vec2(.543,1.);
 vec3 ash=texture(extra,UV*.819+.07+gust*.047+vec2(.021,.016)*t).rgb;
 vec2 field=clamp(map+.012*gust*min(1.,dist*8.),vec2(.002),vec2(.998));
 vec3 deep=texture(TEXTURE,field).rgb;
 float haze2=gs((p.y-.22*p.x)*5.37);
 float inward=gs((dist-.671+.43*t)*18.);
 vec3 dust=vec3(.162,.37,.82)*ash.g*ash.r*haze2;
 col=deep*(.917+.118*strike)+dust*.96+vec3(.016,.019,.069);
 col+=vec3(.74,.489,.371)*haze2*glitter(UV*.844+.021,t);
 col+=vec3(.39,.588,.979)*gs(dist*9.)*(.703+.661*strike);
 col+=vec3(.794,.791,.934)*gs(p.y*179.)*gs(p.x*3.69)*(.37+.56*strike);
 col+=deep*inward*.39;
 alpha=.961-.241*cool;
"""
const DAWN := """
 vec2 q=vec2(UV.x*.856+.054+.048*t,uv.y*.858+.141);
 vec3 mist=texture(extra,UV*.77+.086+vec2(.011,.014)*t).rgb;
 float curl=.028*cos(q.y*4.95+q.x*17.81-t*1.91);
 q.y+=curl+.031*gust.g+.046*sin(q.x*4.107-t*.79);
 vec3 sheet=texture(TEXTURE,q).rgb;
 float lightwave=.5+.47*sin(q.x*12.588+mist.g*1.78-t*3.39);
 col=sheet*vec3(.744,1.02,.951)*(.731+.47*lightwave)+vec3(.008,.018,.112);
 col+=vec3(.361,.731,.72)*mist.g*mist.r*.656;
 col+=glitter(UV*.831+vec2(.071,.046),t)*vec3(.884,.93,.79);
 col+=vec3(.147,.517,.441)*gs(r*3.1)*strike;
 alpha=.963-.281*cool;
"""
const JEWEL := """
 vec4 m=texture(TEXTURE,UV*.731+.051+vec2(.011,.038)*t+.019*gust);
 float dust=smoothstep(.012,.71,m.r*m.b);
 float shaft=pow(.505+.471*cos(a*39.+gas.r*3.3+t*.57),6.);
 col=vec3(.026,.016,.096)+vec3(.347,.124,.292)*m.r*m.b;
 col+=vec3(.766,.276,.11)*dust+glitter(UV*.87+.031,t)*vec3(1.,.89,.63);
 col+=vec3(1.,.49,.13)*gs(r*3.86)*(.164+strike*(.414+shaft*.873));
 col+=vec3(.69,.413,.119)*gs((pos.y+.29*pos.x)*26.)*gs(pos.x*3.)*strike;
 alpha=.889-.28*cool;
"""
const OVERTONE := """
 vec2 p=pos;
 float r1=length(p+vec2(.216,.0));
 float r2=length(p-vec2(.216,.0));
 float a1=sin(r1*87.-t*11.4);float a2=sin(r2*87.-t*11.4);
 float bend=.004*(a1-a2)*gs(r*1.31);
 vec3 m=texture(TEXTURE,UV*.835+vec2(.078+bend,.056+.015*t)+gust*.019).rgb;
 vec3 ice=mix(vec3(.594,.165,.981),vec3(.016,.641,.92),smoothstep(-.47,.36,p.x));
 float chord=pow(abs(.492*(a1+a2)),5.)*gs(p.y*3.);
 col=vec3(.012,.024,.084)+ice*(m.g*.51+m.r*m.b*.24);
 col+=glitter(UV*.902+.017,t)*.871;
 col+=ice*(.25*chord*gs(r*1.46)+.271*(gs(r1*6.)+gs(r2*6.)));
 col+=vec3(.762,.742,.984)*gs(p.y*26.)*(.094+.316*chord+.189*strike);
 alpha=.916-.35*cool;
"""
var layers: Array[Sprite2D]=[]
var landed := .0
var mini := false
func _build() -> void:
	match kind:
		"convergence":environment(MINT,GALACTIC,bank.iv_confluence,bank.iv_cirrus)
		"glitterstream":environment(MINT,DAWN,bank.iv_aurora,bank.iv_cirrus)
		"hidden_cache":environment(GOLD,JEWEL,bank.iv_cirrus)
		"resonance":environment(ICE,OVERTONE,bank.iv_cirrus)
	for i in range(2 if kind=="resonance" else (1 if kind=="hidden_cache" else 0)):
		var layer := POLISH.new()
		layer.install(self)
		layers.append(layer)
func _tick() -> void:
	super._tick()
	mini=is_trigger or is_deferred
	if kind=="hidden_cache":
		landed=ready_at("stars")
		if mini:landed=t
		power=fade_at(landed,.759)
		site=hero()+Vector2(59.,-64.)
		if mini:site=Vector2(183.,-252.)
		emitter(site)
		var k := smoothstep(.018,.447,landed)*(1.-smoothstep(.872,1.281,landed))
		var idx := clampi(roundi(11.*k),0,11)
		var half := 228.*size_k*rise*(.512 if mini else 1.)
		layers[0].pose(bank["iv_vault%02d"%idx],site+Vector2.UP*9.*sin(5.*t),Vector2(half,.889*half),-.032+.047*sin(t*3.17),fade,fposmod(.041+1.66*t,1.8)-.31,.758,power,IVORY)
	elif kind=="resonance":
		landed=ready_at("power")
		site=HEART+Vector2(0.,-72.)
		emitter(site+Vector2.UP*64.)
		for j in range(2):
			var side := j*2.-1.
			var x := _fork_pos(side)
			var rot := side*(.138+.064*(1.-rise)+.017*cos(57.*t))
			var h := 203.*size_k*rise
			layers[j].pose(bank.iv_fork,x,Vector2(-side*.365*h,h),rot,fade,fposmod(t*1.54+.33*j,1.9)-.394,.957,power,ICE,.48*side)
func _fork_pos(side: float) -> Vector2:
	return site+Vector2(side*(254.+89.*(1.-rise)+5.5*sin(51.*t)),38.*(1.-rise))
func _distant() -> void:
	if kind=="glitterstream":
		for j in range(31+17*tier):
			var u := fposmod(j*.31015+t*.417,1.)
			var p := wall(.022+fposmod(j*.145363,.955)+.012*sin(t*3.+j),.61-.53*u)
			var c := GOLD if j%5==0 else MINT
			var amount := (.23+.8*absf(sin(89.3*j)))*sin(PI*u)
			picture(rear,gradient,p,Vector2.ONE*(3.+j%6)*size_k,.0,amount,c)
	elif kind=="convergence":
		var pt := wall(.303,.223)
		picture(rear,gradient,pt,Vector2(117.,104.)*size_k,.0,.773*fade,ICE)
		for j in range(3+tier*4):
			var f := fposmod(j*.618+t*.478,1.)
			var angle := j*TAU/3.-3.2*f
			var a := Vector2.from_angle(angle)*(1.-f)*Vector2(697.,311.)
			var loc := pt+a.rotated(.194)
			picture(rear,gradient,loc,Vector2(33.,3.)*size_k,angle+1.74,sin(PI*f)*.642,IVORY)
func _draw() -> void:
	match kind:
		"convergence","glitterstream":super._draw()
		"hidden_cache":_treasure()
		"resonance":_pair()
func _treasure() -> void:
	var k := smoothstep(.033,.375,landed)*(1.-smoothstep(.802,1.23,landed))
	var s := size_k*(.512 if mini else 1.)
	var p := site+Vector2.DOWN*48.*s
	light(p+Vector2.DOWN*113.*s,Vector2(225.,36.)*s,GOLD,fade*.581)
	light(p,Vector2(178.,74.)*s,GOLD,.621*k)
	motes(p,Vector2(157.,111.)*s,GOLD,fade*k,-.771,22)
	if landed<.0:return
	var q := p-Vector2.DOWN*135.*s*k
	glint(q,65.*s,GOLD,k,.07)
	for j in range(7+tier*9):
		var f := clampf((landed-.238-.017*j)*1.71,.0,1.)
		var spark := p+Vector2(sin(j*G)*74.,13.)*s
		spark+=Vector2(78.*cos(4.1*j)*f,-(171.+(j%5)*29.)*f)*s
		glint(spark,(5.+2.77*(j%6))*s,IVORY if j%2==0 else GOLD,sin(f*PI)*fade,.47)
	if mini:afterimage("deferred",HAND,tint,p,.601)
	else:trail(q,q+Vector2(-51.,-168.),HAND-Vector2(96.,97.),HAND,(landed-.371)*1.48,IVORY,16.*s,fade)
func _pair() -> void:
	var s := size_k
	for i in range(2):
		var side := 2.*i-1.
		var o := _fork_pos(side)
		var color := ICE if i>0 else Color("cb90ff")
		var cap := o+Vector2(side*22.,-148.)*s
		for j in range(2):
			var prong := cap+Vector2((j*2.-1.)*46.,-31.)*s
			glint(prong,29.*s,color,rise*fade*(.61+.38*sin(t*22.+j)),.21)
		light(o+Vector2.DOWN*52.*s,Vector2.ONE*58.*s,color,rise*fade*.46)
		for j in range(3):
			var u := fposmod(t*1.17+.3333*j,1.)
			var wave := 182.*s*(.06+.94*u)
			disc(self,bank.wave,cap+Vector2(-side*111.*u,34.),Vector2(wave*.314,wave),.0,.063*side,sin(PI*u)*fade*.62,color)
	if landed<.0:return
	var line_y := site+Vector2.UP*97.
	var w := smoothstep(.0,.213,landed)
	for lane in range(2):
		var pts := PackedVector2Array()
		var shades := PackedColorArray()
		for j in range(81):
			var u := j/80.
			var x := u*2.-1.
			var amp := sin(PI*6.*u)*sin(t*21.+lane*PI)
			var loc := line_y+Vector2(248.*x,amp*29.*s)
			var v := (.21+.55*absf(x))*w*rise*fade
			pts.append(loc)
			shades.append(Color(ICE if lane==0 else IVORY,v))
		draw_polyline_colors(pts,shades,2.21,true)
	var source := line_y+Vector2.RIGHT*269.
	var dest := wall(.863,.368)
	trail(source,source+Vector2(163.,-43.),dest+Vector2(-128.,23.),dest,landed*1.32,ICE,24.*s,fade,.866)
	glint(source,41.*s,ICE,fade*w,.14)
	motes(HEART,Vector2(141.,111.)*s,GOLD,fade*w)
