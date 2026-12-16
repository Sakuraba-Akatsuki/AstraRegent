extends "res://astra_regent/scripts/astra_rp_v3_13.gd"
const POLISH := preload("res://astra_regent/scripts/astra_rp_v4_finish.gd")
const LENS := preload("res://astra_regent/scripts/astra_rp_v4_lens.gd")
const MAGNETIC := """
 vec3 cold=texture(TEXTURE,UV*.788+.12+.041*gust+vec2(-.018,.019)*t).rgb;
 vec2 q=turn(.983+.117*sin(t*4.5))*pos;
 float w=.007+abs(q.y)*.14;
 float jets=gs((q.x+.008*gust.x)/w)*gs(q.y*1.43);
 float rings=gs((length(vec2(q.x,q.y*3.981))-.237+.052*cold.r)*32.);
 float glow=gs((length(vec2(q.x,q.y*2.346))-.249)*9.);
 float curl=cos(atan(q.y,q.x+.00001)*2.);
 float field=gs((r-.157-.139*curl+.011*gust.x)*54.);
 float pulse1=.67+.289*sin(t*9.61-abs(q.y)*57.+cold.r*3.96);
 col=vec3(.012,.026,.087)+vec3(.081,.266,.529)*cold.r*cold.b;
 col+=vec3(.073,.338,.981)*glow*(.31+cold.g*.749);
 col+=vec3(.126,.64,.991)*(rings*.614+.327*field)*pulse1;
 col+=vec3(.223,.738,.992)*jets*2.*pulse1;
 col+=vec3(.667,.947,1.)*gs(q.x*142.)*jets;
 col+=glitter(UV*.899+.027,t)*.89+vec3(.134,.573,1.)*gs(r*8.)*(.68+.64*strike);
 alpha=.945-.341*cool;
"""
const MINT_SKY := """
 vec3 dust=texture(TEXTURE,UV*.847+.064+.028*gust+vec2(.009,.021)*t).rgb;
 float n=pow(.48+.47*cos(43.*a+2.8*dust.b+t*.612),7.);
 float glow=gs(r*2.68);
 float shade=pow(.061+.57*dust.r+.37*dust.g,2.);
 float rays=pow(.484+.478*cos((pos.x+.393*pos.y)*55.+dust.g*4.31),6.);
 col=vec3(.036,.019,.068)+vec3(.376,.102,.038)*shade;
 col+=vec3(.711,.345,.084)*glow*(.53+.533*shade+.28*n+.492*strike);
 col+=vec3(.596,.362,.179)*rays*glow*dust.r;
 col+=vec3(1.,.746,.35)*glitter(UV*.91+.037,t);
 alpha=.932-.364*cool;
"""
const FIELD_GLASS := """
shader_type canvas_item;
render_mode unshaded;
uniform vec4 life;
void fragment(){
 vec2 p=UV*2.-1.;
 float r=length(p);
 float z=sqrt(max(.0,1.-r*r));
 float edge=pow(1.-z,2.25);
 float t=life.x;
 vec2 h=p/(1.+z);
 vec3 fil=texture(TEXTURE,.493+h*.42+vec2(.014,-.019)*t).rgb;
 float streak=exp(-abs(r-.968+.011*fil.g)*113.);
 float wave=pow(.48+.461*sin(37.*r-8.*t+fil.r*4.),4.);
 float strut=exp(-abs((p.y-.214*p.x)-.271*cos(p.x*4.17+t*1.41))*35.);
 float frost=smoothstep(.106,.594,r);
 float glint=pow(max(.0,dot(normalize(vec3(p,z)),normalize(vec3(-.37,-.71,.461)))),49.);
 vec3 c=vec3(.056,.289,.646)+vec3(.113,.44,.611)*fil.g;
 c+=vec3(.73,.951,1.)*(streak+glint+edge*.67);
 float strength=edge*.69+.61*streak+.138*wave*fil.g+.171*strut+.538*glint;
 COLOR=vec4(c,(.019+strength*frost)*life.y*(1.-smoothstep(.97,1.,r))*COLOR.a);
}
"""
var props: Array[Sprite2D]=[]
var ember: Sprite2D
var shell: Sprite2D
var mantle: ShaderMaterial
var core_pos := Vector2.ZERO
var engage := .0
var soar := .0
func _build() -> void:
	if kind=="pale_blue_dot":
		super._build()
		return
	if kind=="neutron_aegis":
		environment(ICE,MAGNETIC,bank.iv_cirrus)
		ember=LENS.new()
		ember.install(self,2,bank.iv_cirrus,bank.iv_cirrus)
		if not (is_trigger or is_deferred):
			shell=Sprite2D.new()
			shell.texture=bank.iv_cirrus
			shell.show_behind_parent=true
			mantle=ShaderMaterial.new()
			mantle.shader=program("iv_shell",FIELD_GLASS)
			shell.material=mantle
			add_child(shell)
	else:environment(GOLD,MINT_SKY,bank.iv_cirrus)
	for i in range(2):
		var piece := POLISH.new()
		piece.install(self)
		props.append(piece)
func _tick() -> void:
	super._tick()
	if kind=="pale_blue_dot":return
	var s := scale_amt
	var phase := fposmod(1.719*tick,1.951)-.417
	if kind=="neutron_aegis":
		engage=smoothstep(.02,.463,ready_at("power")) if not quick else open
		if not quick:center=HEART+Vector2.UP*47.
		core_pos=center+Vector2.UP*(222.+23.*engage)*s
		if quick:core_pos=center+Vector2.UP*32.*s
		emitter(core_pos)
		var rad := (45.+14.*engage+3.*sin(14.*tick))*s*open
		ember.pose(core_pos,Vector2.ONE*rad,-.41,tick,power,fade)
		if is_instance_valid(shell):
			shell.position=center
			shell.scale=Vector2(464.,447.)*s*engage/shell.texture.get_size()
			mantle.set_shader_parameter("life",Vector4(t,engage*fade,.0,.0))
		for j in range(2):
			var side := -1. if j==0 else 1.
			var a := side*(.31*(1.-engage)+.037*sin(tick*4.))
			var loc := center+Vector2(side*(278.-132.*engage),0.)*s
			if quick:loc=center+Vector2(side*109.,13.)*s
			var half := Vector2(118.*side,235.)*s*open
			if quick:half*=.71
			props[j].pose(bank.iv_aegis,loc,half,a,fade,phase-.25*j,.941,power,ICE,-.266)
	elif kind=="royalties":
		soar=smoothstep(.013,.501,ready_at("power")) if not quick else .0
		if not quick:center=Vector2(298.,-218.)
		emitter(center+Vector2.UP*112.)
		var at := center+Vector2(0.,65.*s-21.*soar)
		if not quick:
			props[0].pose(bank.iv_platform,at,Vector2(212.,109.)*s*open,.0,fade*open,phase,1.131,power,GOLD)
			var dim := smoothstep(.0,.37,soar)
			var w := (.614+.386*soar)*s
			var skyline := at+Vector2.UP*(92.+41.*soar)*w
			props[1].pose(bank.iv_citadel,skyline,Vector2(198.,193.)*w,.0,fade*dim,phase-.14,1.063,power,IVORY,-.496)
func _atom() -> void:
	var w := scale_amt
	if quick:
		glint(core_pos,43.*w,WHITE,open*fade,.671)
		afterimage("trigger",HAND,ICE,center,.527)
		return
	glint(core_pos,(32.+55.*power)*w,IVORY,(.47+.29*power)*fade,.241)
	var n := Vector2.from_angle(.59-.14*sin(4.5*t))
	for j in range(2):
		var side := float(j*2-1)
		var p := center+Vector2(187.*side,.0)*w
		var bridge := center+Vector2(119.*side,-123.)*w
		var axis := n*side
		streak(core_pos+axis*48.*w,core_pos+axis*225.*w,14.*w,ICE,.79*fade)
		glint(p,43.*w,ICE,engage*fade,.0)
		for i in range(2):
			var f := fposmod(t*1.172+.5*i,1.)
			trail(core_pos,core_pos+Vector2(161.*side,-96.),bridge,p,f,ICE,9.*w,fade*sin(PI*f))
		if engage>.4:
			var a := .53+.35*cos(t*26.+j*1.527)
			picture(self,bank.bolt,bridge,Vector2(29.,79.)*w,side*.911,a*fade,ICE)
	motes(center,Vector2(224.,215.)*w,ICE,fade,.74,33)
func _decree() -> void:
	var s := scale_amt
	var p := center+Vector2(0.,65.*s-21.*soar)
	if quick:
		icon("iv_sovereign",center,64.*s,.0,fade)
		glint(center,52.*s,GOLD,fade)
		return
	light(p+Vector2.DOWN*54.*s,Vector2(217.,34.)*s,GOLD,.671*open*fade)
	for j in range(3+tier*3):
		var u := fposmod(t*.73+j*.764,1.)
		var a := j*G+t*2.41
		var rad := 158.+61.*sin(PI*u)
		var loc := p+Vector2(cos(a)*rad,sin(a)*63.-206.*u)*s
		var size := 5.+8.*(1.-u)
		glint(loc,size*s,GOLD,sin(PI*u)*fade,a)
	var seal := p+Vector2.UP*(57.+304.*soar)*s
	var r := (79.-42.*soar)*s*open
	icon("iv_sovereign",seal,r,-.721*(1.-soar),open*fade)
	glint(seal+Vector2(-.53,-.52)*r,56.*s,GOLD,open*fade,.372)
	if sig.has("power"):
		sparks(p,ready_at("power")-.156,GOLD,181.*s,-1.561,.79,31,3.6)
		motes(center+Vector2.UP*81.*s,Vector2(227.,174.)*s,GOLD,fade,-.876,23)
# Preserve the V3 planet, pull-back, stellar dust, and timing; omit its frame.
func _earth() -> void:
	var u := smoothstep(.104,1.14,tick)
	var p := center+Vector2(0.,-51.+58.*u)*scale_amt
	var r := (99.-93.*u)*scale_amt
	light(p,Vector2.ONE*(r*2.14+47.),ICE,.77)
	icon("ocean",p,r,-tick*.23,open)
	glint(p,(14.+13.*u)*scale_amt,ICE,u,.371)
	if quick:
		afterimage("trigger",HAND,ICE,p,.517)
	else:
		for j in range(21):
			var f := fposmod(j*.713-.48*tick,1.)
			var v := Vector2.from_angle(j*G)
			var q := p+v*Vector2(92.,123.)*f*scale_amt
			light(q,Vector2(21.-19.*u,2.33),IVORY,sin(PI*f)*.61,v.angle())
