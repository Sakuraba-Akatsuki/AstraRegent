extends "res://astra_regent/scripts/astra_eclipse.gd"
# Reuse the existing VoidFormPower reader and the Moon renderer. Only the
# two wing planes and the local horizon are changed. The row of charge
# jewels is still drawn by AstraEclipse from the real remaining counter.
const PLUME := "res://astra_regent/vfx/rp_v3_vd_nightwing.png"
const SKYMAP := "res://astra_regent/vfx/rp_v3_iv_cirrus.png"
const DUST := "res://astra_regent/vfx/rp_v2_stars.png"
const MEMBRANE := """
shader_type canvas_item;
render_mode unshaded;
uniform sampler2D smoke: filter_linear,repeat_disable;
uniform sampler2D lights:source_color,filter_linear,repeat_disable;
uniform vec4 phase;
void fragment(){
 float t=phase.x;
 vec2 p=UV;
 vec3 albedo=texture(TEXTURE,p).rgb;
 vec2 q=clamp(p*.74+vec2(.059+.037*sin(t*.917),.113+.061*cos(t*.637)),vec2(.0),vec2(1.));
 vec3 veil=texture(smoke,q).rgb;
 vec4 stars=texture(lights,q).rgba;
 float iris=smoothstep(.031,.168,albedo.b-max(albedo.r*.848,albedo.g));
 float front=exp(-abs(p.x-.245-.472*phase.y-.114*p.y)*21.);
 float liquid=.618+.256*cos(7.14*p.x+3.631*p.y+2.9*veil.g-t*2.04);
 vec3 night=vec3(.029,.019,.131)+vec3(.39,.11,.914)*veil.g*liquid;
 night+=vec3(.123,.593,.751)*veil.r*veil.b*1.51+stars.rgb*stars.a*1.641;
 vec3 c=mix(albedo*.873,night,.781*iris);
 c+=vec3(.236,.514,1.)*front*phase.z*(.443+.671*iris);
 c+=vec3(.737,.286,.876)*phase.w*max(.0,.73*iris+.866*albedo.r);
 COLOR=vec4(c,COLOR.a);
}
"""
const HORIZON := """
shader_type canvas_item;
render_mode unshaded;
uniform sampler2D smoke: filter_linear,repeat_disable;
uniform sampler2D lights:source_color,filter_linear,repeat_disable;
uniform vec4 phase;
float bell(float x){return exp(-x*x);}
mat2 rot(float x){return mat2(vec2(cos(x),sin(x)),vec2(-sin(x),cos(x)));}
void fragment(){
 float t=phase.x;
 vec2 q=(UV-.5)*vec2(4.42,2.93);
 vec2 p=rot(.19+.106*sin(t*1.167))*q;
 float r=length(p);
 float a=atan(p.y,p.x+.0001);
 vec2 field=rot(.09*t-.486/max(.32,r))*p;
 vec2 uv=.5+field*min(.426,.435/max(.034,r));
 vec3 dust=texture(smoke,uv).rgb;
 vec4 star=texture(lights,uv).rgba;
 float turbulence=dust.r*.54+dust.g*.61+dust.b*.151;
 float ring=bell((r-.713-.019*turbulence)*52.);
 float bend=bell((r-.737-.018*turbulence)*12.);
 // The far side of the disc is lensed over the shadow; the near
 // surface crosses it. Wind the emission into broad irregular bands.
 float floor_y=p.y-.167*bell(p.x*1.042);
 float lane=length(vec2(p.x,floor_y*4.75));
 float radius=lane-.137*turbulence;
 float filament=.52+.46*sin(44.*radius+t*5.78+.893*sin(11.*a-t*4.126));
 float ribbon=bell((radius-1.019)*3.79)*smoothstep(-.114,.081,floor_y);
 float near=bell((floor_y-.08*bell(p.x)) *10.5)*bell(p.x*.79);
 float upper=bell((r-.793-.086*turbulence)*17.)*(1.-smoothstep(-.24,.138,p.y));
 float arc=pow(.491+.491*sin(5.*a+t*2.67+turbulence*3.2),2.);
 float corona=bell((r-.919+.134*dust.b)*3.164);
 vec3 c=vec3(.016,.018,.079)+vec3(.256,.027,.557)*corona*(.43+turbulence);
 c+=vec3(.316,.383,.976)*bend*(.421+1.72*arc)+vec3(.833,.707,1.)*ring;
 c+=vec3(.186,.274,.939)*corona*dust.g+.894*star.rgb*star.a;
 c+=vec3(.13,.69,.992)*arc*phase.w*corona;
 c=mix(vec3(.008,.005,.049),c,smoothstep(.656,.731,r));
 vec3 warm=mix(vec3(.317,.241,.989),vec3(1.,.321,.594),smoothstep(-.783,.482,p.x));
 c+=warm*(ribbon+.629*upper)*(.347+turbulence+filament);
 c+=vec3(.694,.652,.98)*near*(.31+.644*filament);
 c+=vec3(.533,.612,.94)*bell((floor_y-.032*turbulence)*28.)*bell(p.x*.792);
 float alpha=1.-smoothstep(.297,.497,length((UV-.5)*vec2(1.,.937)));
 COLOR=vec4(c,COLOR.a*alpha);
}
"""
var veil: ShaderMaterial
var lens: ShaderMaterial
var compact_void := false
func _prepare() -> void:
	if is_instance_valid(veil):return
	var art: Texture2D=load(PLUME)
	var map: Texture2D=load(SKYMAP)
	var speck: Texture2D=load(DUST)
	veil=_material(MEMBRANE)
	lens=_material(HORIZON)
	for m in [veil,lens]:
		m.set_shader_parameter("smoke",map)
		m.set_shader_parameter("lights",speck)
	for w in _wings:
		w.texture=art
		w.material=veil
		w.centered=false
		w.offset=Vector2(-82.,-482.)
	_hole.material=lens
func begin_cast(card_id: String,aim: Vector2,tier: int,compat: bool) -> void:
	if card_id=="void_form":compact_void=compat
	super.begin_cast(card_id,aim,tier,compat)
func _sync_rear(delta: float) -> void:
	super._sync_rear(delta)
	if not is_instance_valid(_hole) or not (_void_active or _opening>.0):return
	_prepare()
	var time := 1.18-_opening
	var open := smoothstep(.046,.561,time)
	var full := sin(PI*smoothstep(.13,1.168,time))
	var quiet := smoothstep(.0,.291,_quiet)
	var fraction := float(_remaining)/maxf(1.,float(_total))
	var discharge := 1.-smoothstep(.012,.537,_status_age) if _spent>=0 else .0
	var lift := sin(2.467*_clock)
	var size: float=[.703,.873,1.][_voidlevel]
	var arc := .414+.103*full+.019*lift
	var tall := clampf((.74+.261*fraction+full*.241)*size,.487,1.083)
	var fade := _weight*(.758+.159*full+.065*fraction)*(1.-.41*quiet)
	var stacked := bool(get_parent().get_parent().get_meta("astra_cp_orbit",false))
	if compact_void:fade*=.18
	var phase := Vector4(_clock,open,full,discharge)
	veil.set_shader_parameter("phase",phase)
	lens.set_shader_parameter("phase",phase)
	for i in range(2):
		var side := i*2.-1.
		var wing := _wings[i]
		wing.rotation=side*(.418*(1.-open)+.064*lift-.112*full)
		wing.position=Vector2(side*27.,-191.+6.*lift)
		wing.scale=Vector2(side*arc*tall*(.12+.88*open),(.41+.096*full)*tall*(.63+.37*open))
		wing.modulate=Color(1.,1.,1.,fade*(.74 if stacked else 1.))
		wing.visible=is_instance_valid(_back) and not compact_void and fade>.006
	var k := open*(.637+.349*full+.174*fraction)*size*(1.-.411*quiet)
	_hole.position=Vector2(.0,-461.+8.*lift+86.*(1.-open))
	if stacked:k*=.76+.24*full
	_hole.scale=Vector2(522.,346.)*k/_hole.texture.get_size()
	_hole.modulate=Color(1.,1.,1.,fade)
	_hole.visible=not compact_void and k>.006 and fade>.006
func clear_fx() -> void:
	super.clear_fx()
	compact_void=false
