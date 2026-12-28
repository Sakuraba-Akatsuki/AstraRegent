extends "res://astra_regent/scripts/astra_meteor.gd"
# The fall list belongs to the combat bridge. Only these entries produce an impact.
var BURN: Texture2D:
	get:
		if BURN == null:
			BURN = load("res://astra_regent/vfx/rp_v3_v5b_entry.png") as Texture2D
		return BURN
const CINDER := preload("res://astra_regent/vfx/rp_v3_vd_spall.png")
const EMBER := Color("ff5b19")
const TAIL := Color("ffbf72")
func hit(at:Vector2,primary:bool) -> void:
	super.hit(at,primary)
	if not _compat and _tier>0:
		_ttl=maxf(_ttl,1.72)

func _chunk(i:int,p:Vector2,r:float,a:float) -> void:
	if r<.64 or a<=.006:return
	draw_set_transform(p,_age*(3.+i%7)+i)
	draw_texture_rect_region(CINDER,Rect2(-r,-r,2.*r,2.*r),Rect2((i%4)*240.,floorf((i%12)/4.)*240.,240.,240.),Color(1.,.865,.723,a))
	draw_set_transform(Vector2.ZERO)

func _plunge(p:Vector2,r:float,stretch:float,a:float,tilt:float,seed:int) -> void:
	if r<.7 or a<.004:return
	var axis := DIRECTION.rotated(tilt)
	var wing := axis.orthogonal()
	var f := (int(_age*16.)+seed)%8
	_halo(p,Vector2.ONE*r*3.7,EMBER,.61*a)
	draw_set_transform(p,axis.angle(),Vector2(stretch,1.)*r/73.)
	draw_texture_rect_region(BURN,Rect2(-943,-160,1120,320),Rect2(0.,320.*f+1.,1120,318),Color(1.,1.,1.,a))
	draw_set_transform(Vector2.ZERO)
	if r<17.:return
	var n := 4+_tier*4
	for i in range(n):
		var u := fposmod(_age*(1.4+.31*(i%3))+i*.618,1.)
		var side := 1. if i%2==0 else -1.
		var q := p+wing*side*r*(.59+u*(.6+1.76*absf(cos(i*4.852))))-axis*u*r*6.4
		var k := sin(PI*u)*a
		draw_line(q-axis*r*(.11+u*.79),q,Color(TAIL,k),maxf(1.,.031*r),true)
		if i%3==0:_chunk(i+seed,q,.18*r*(1.-u),k)
	var tip := p+axis*r*.8
	_halo(tip,Vector2.ONE*r*.82,Color("fff3a4"),.79*a)

func _shower() -> void:
	var a := smoothstep(.0,.102,_age)*smoothstep(.0,.5,_ttl-_age)
	if _tier>0:
		# Far, nearly parallel stream with a slow radiant drift.
		for i in range(17+17*_tier):
			var f := fposmod(_age*(.55+.085*(i%7))+i*.4142,1.)
			var axis := DIRECTION.rotated(-.18+.13*sin(i*5.5))
			var q := Vector2(-356.+fmod(i*517.94,1993.),-705.+fmod(i*89.74,225.))+axis*f*397.
			if q.x<145. and q.y>-350.:continue
			var b := a*sin(PI*f)*(.39+.49*absf(cos(i*3.731)))
			var ray := axis*(77.+27.*(i%5))
			draw_polyline_colors(PackedVector2Array([q-ray,q]),PackedColorArray([Color(EMBER,0.),Color(PEARL,b)]),.92+.61*(i%4),true)
			_halo(q,Vector2.ONE*(6.+i%8),TAIL,b)
		for i in range(4+_tier*3):
			var f := (_age-fmod(.317*i,.68))/(.54+.064*(i%4))
			if f<0. or f>1.:continue
			var p := Vector2(266.+fmod(i*357.86,1375.),-702.)+DIRECTION.rotated(-.107)*f*618.
			_plunge(p,(6.+3.*(i%4))*(1.+f),1.15,sin(PI*f)*a*.84,-.107,i)
		# A near bolide skims the air to the right of the actor. Split off
		# larger fragments at a common point with divergent angular velocity.
		var u := clampf((_age-.133)/.96,0.,1.)
		var dir := DIRECTION.rotated(.315)
		var home := Vector2(1006.,-733.)
		var loc := home+dir*(517.*u+366.*u*u)
		var radius := 35.+70.*u
		var light := a*smoothstep(.0,.14,u)*(1.-smoothstep(.535,.827,u))
		var split := maxf(0.,u-.46)
		_plunge(loc,radius*(1.-smoothstep(.49,.865,u)*.79),1.03,light,.315,2)
		if split>.0:
			for j in range(4):
				var p := loc+dir.orthogonal()*split*(j-1.53)*298.-dir*split*(j*73.)
				var intensity := a*smoothstep(.0,.147,split)*(1.-smoothstep(.317,.518,split))
				_plunge(p,37.-j*5.,.94,intensity,.51-j*.146,j)
	if not _struck:
		var u := clampf(_age/.166,0.,1.)
		_plunge(_aim-DIRECTION*(625.-552.*u*u),23.+27.*u,1.,a*(1.-smoothstep(.22,.43,_age)),.0,0)

func _contact(f:Fall) -> void:
	var p := f.point
	var t := f.age
	var size := (.56 if _tier==0 else 1.)*(1. if f.main else .83)
	var strength := 1.-smoothstep(.034,.347,t)
	_plunge(p,53.*size*(1.-smoothstep(.0,.32,t)*.84),1.26,strength,.0,3 if f.main else 1)
	_halo(p,Vector2(188.,96.)*size,EMBER,strength*.88)
	_halo(p,Vector2(206.,24.)*size,PEARL,strength*.85)
	var base := p+Vector2.DOWN*49.
	var a := 1.-smoothstep(.128,1.,t)
	for j in range(7+_tier*5):
		var u := j*2.39996+f.seed
		var v := Vector2(sin(u)*363.-84.,-162.-332.*absf(cos(u*3.19)))*size
		var q := p+t*(v+Vector2.DOWN*t*637.)
		if q.y>base.y:continue
		draw_line(q,q-(v+Vector2.DOWN*1274.*t)*.068,Color(TAIL,a*.91),1.63,true)
		_chunk(j,q,(6.+3.*(j%5))*size*a,a)
	for j in range(12+_tier*5):
		var v := sin(j*7.9+f.seed)
		var spread := (1.-exp(-3.44*t))*(267.+72.*sin(j*1.14))*size
		var q := base+Vector2(spread*v,-t*size*(56.+86.*absf(sin(j*1.39))))
		var fog := a*(1.-exp(-8.4*t))
		_halo(q,Vector2(46.+67.*t,20.+65.*t)*size,Color("ab765f"),fog*.265)
		_halo(q,Vector2(39.,14.)*size,EMBER,fog*.32)

