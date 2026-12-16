extends "res://astra_regent/scripts/astra_rp_v3_lights.gd"
const SPIRIT := preload("res://astra_regent/scripts/astra_rp_v4_spirit.gd")
const VAULT := """
 vec2 field=UV*.739+.061+vec2(-.028,.021)*t;
 vec3 stardust=glitter(field,t)*vec3(.74,.82,1.);
 float bank=gs((pos.y+.26*pos.x+.042*gas.g)*7.);
 vec3 deep=vec3(.018,.019,.096)+gas.b*gas.g*pigment*.327;
 col=deep+stardust+.39*bank*gas.r*pigment+.33*gs(r*3.9)*pigment;
 col+=vec3(.947,.637,.189)*gs((r-.192)*15.)*(.07+.15*strike+.24*gas.b*gas.b);
 alpha=.864-.371*cool;
"""
var cast := false
var quantity := 0
var sprites: Array[Node2D]=[]
var trace: Array[Vector2]=[]
var born: Array[float]=[]
var released := -1.
var end := Vector2.ZERO
var base := Vector2.ZERO
var hue := GOLD
func _build() -> void:
	cast=kind=="charge"
	hue=Color("bc93ff") if cast else Color("6bdfff")
	environment(hue,VAULT)
func _tick() -> void:
	power=beats("transform",.61)
	base=Vector2(-232.,-278.) if cast else Vector2(195.,-227.)
	end=wall(.042,.83) if cast else wall(.452,.818)
	emitter(base)
	var count := clampi(int(sig.get("transform",0)),0,10)
	# One origin and birth time per successful transformation. Several
	# callbacks may be in one frame, or separated by hand animations.
	while sprites.size()<count:
		var spirit := SPIRIT.new()
		spirit.name="AstraV4_Spirit_"+str(sprites.size())
		add_child(spirit)
		spirit.bind("dive" if cast else "aegis",tier)
		sprites.append(spirit)
		trace.append(HAND)
		born.append(t+minf(.087,.043*float(sprites.size()-1-quantity)))
	if quantity!=count:
		quantity=count
		if OS.get_environment("ASTRA_PREVIEW_TRACE")=="1":
			print("ASTRA_IV formation ",kind," token=",("MINION_DIVE_BOMB" if cast else "MINION_SACRIFICE")," count=",count," pile=",("draw" if cast else "hand"))
	if done and count>0 and released<.0:
		released=maxf(t,born.back()+.293)
	for j in range(count):
		var f := _time(j)
		var grow := smoothstep(.0,.183,f)
		var fall := smoothstep(.414,.887,f)
		var p := _path(j,f)
		var angle := -.11+.12*sin(5.*f+j)+(.586 if cast else .196)*fall
		var size := _size_for(j)*grow*(1.-.912*fall)
		if cast: size*=1.049
		sprites[j].pose(p,angle,size,f+.081*j,1.-smoothstep(.716,.881,f),smoothstep(.55,.823,f))
		trace[j]=p
func _time(j: int) -> float:
	var dwell := t-born[j]
	if released<.0:return minf(.366,dwell)
	var time_out := t-released-.037*minf(j,4)
	return minf(.361,dwell)+maxf(.0,time_out)
func _size_for(j: int) -> float:
	return size_k*(.953 if cast else (1.065 if j<3 else .736))
func _home(j: int) -> Vector2:
	if cast:return end
	return end+Vector2((j-.5*(quantity-1))*minf(119.,603./quantity),.0)
func _formation(j: int) -> Vector2:
	if cast:
		return base+Vector2(-61.+172.*(j%2),-109.+37.*(j%2)+137.*floorf(j/2.))
	var slots := [Vector2(.366,.412),Vector2(.14,.395),Vector2(.246,.203),Vector2(.328,.253),Vector2(.159,.239),Vector2(.062,.343),Vector2(.086,.531),Vector2(.202,.565),Vector2(.298,.566),Vector2(.388,.536)]
	var spot: Vector2=slots[j]
	return wall(spot.x,spot.y)
func _path(j: int,f: float) -> Vector2:
	var up := smoothstep(.0,.229,f)
	var down := smoothstep(.414,.887,f)
	var pp := _formation(j)+Vector2.UP*13.*sin(j*2.42+f*5.+t*5.)
	var src := pp+Vector2(16.,57.)
	var q := _home(j)
	return src.lerp(pp,up).bezier_interpolate(pp+Vector2(-91. if cast else 74.,-42.),q+Vector2(107. if cast else -82.,-131.),q,down)
func _draw() -> void:
	var rise := smoothstep(.0,.214,t)
	var strength := (1.-finish)*rise
	var q := HAND
	if quantity==0:
		glint(q,39.*size_k,hue,strength,.263)
		return
	for j in range(quantity):
		var f := _time(j)
		var arch := _formation(j)
		var r := _size_for(j)
		var vis := smoothstep(.0,.146,f)*(1.-smoothstep(.359,.621,f))
		var track := trace[j]
		light(arch,Vector2(156.,173.)*r,hue,vis*.723)
		light(arch+Vector2.DOWN*76.*r,Vector2(114.,19.)*r,GOLD,vis)
		var gate := arch+Vector2.UP*103.*r
		if cast and vis>.012:
			for k in range(2):
				var pts := PackedVector2Array()
				for a in range(39):
					pts.append(gate+Vector2.from_angle(a*TAU/38.)*Vector2(102.-k*6.,32.-k*3.)*r)
				draw_polyline(pts,Color(ICE if k==0 else IVORY,vis*.76),1.657,true)
			glint(gate+Vector2.from_angle(5.*t)*Vector2(102.,32.)*r,24.*r,IVORY,vis)
		if f>.41 and f<.953:
			var last_p := track
			var factor := 1.-smoothstep(.82,.964,f)
			for k in range(1,9):
				var prev := _path(j,f-.023*k)
				streak(prev,last_p,17.*r*(1.-k*.09),hue,(1.-k*.092)*factor)
				last_p=prev
			glint(_home(j)+Vector2.UP*49.,49.*r,IVORY,smoothstep(.631,.821,f)*factor,.135)
		var age := t-born[j]
		if age>.0 and age<.476:
			sparks(track,age,GOLD,87.*r,-1.51,.62*vis,j,4.81)
	motes(base,Vector2(261.,175.)*size_k,hue,strength,.746,19)
