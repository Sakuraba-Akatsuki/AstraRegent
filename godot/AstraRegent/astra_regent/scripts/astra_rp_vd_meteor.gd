extends "res://astra_regent/scripts/astra_meteor.gd"
# Keep the original target list, lifetimes, primary designation and compact
# renderer. Near bodies and the ejected crust are new material passes.
const CRUST := preload("res://astra_regent/vfx/rp_v3_vd_spall.png")
func _stone(i: int,where: Vector2,radius: float,yaw: float,power: float) -> void:
	if radius<1. or power<.008:return
	var col := i%4
	var row := floorf((i%12)/4.)
	draw_set_transform(where,yaw)
	draw_texture_rect_region(CRUST,Rect2(-radius,-radius,radius*2.,radius*2.),Rect2(col*240.,row*240.,240.,240.),Color(1.,1.,1.,clampf(power,0.,1.)))
	draw_set_transform(Vector2.ZERO)
func _meteor(p: Vector2,r: float,length_px: float,alpha: float,tilt: float) -> void:
	if r<8.:
		super._meteor(p,r,length_px,alpha,tilt)
		return
	if alpha<.012:return
	var axis := DIRECTION.rotated(tilt)
	var h := r*1.59
	var norm := axis.orthogonal()
	var deg := axis.angle()
	# The wake and its fragmented outer envelope have different burn rates.
	draw_set_transform(p,deg)
	draw_texture_rect(_flare,Rect2(-length_px,-h*1.341,length_px+h*.371,h*2.682),false,Color(SKY,.691*alpha))
	draw_texture_rect(_flare,Rect2(-length_px*.921,-h*.492,length_px*.971,h*.984),false,Color(PEARL,.914*alpha))
	draw_set_transform(Vector2.ZERO)
	var points := PackedVector2Array([p-axis*length_px,p-norm*h*.873-axis*h*.44,p+axis*h*.488,p+norm*h*.873-axis*h*.44])
	draw_polygon(points,PackedColorArray([Color(SKY,.0),Color(ICE,.311*alpha),Color(PEARL,.944*alpha),Color(ICE,.316*alpha)]))
	for side in [-1.,1.]:
		var sign_x: float=side
		var pts := PackedVector2Array()
		var pigment := PackedColorArray()
		for j in range(13):
			var u := j/12.
			var q := p+norm*h*sign_x*(.614+.133*sin(_age*25.+7.*u))*(1.-u)-axis*u*length_px*.938
			pts.append(q)
			pigment.append(Color(AMBER_ICE.lerp(SKY,smoothstep(.071,.49,u)),alpha*(1.-u)))
		draw_polyline_colors(pts,pigment,maxf(1.3,r*.13),true)
	for j in range(2+_tier*2):
		var f := fposmod(j*.674+_age*2.062,1.)
		var shift := norm*r*(1.1+.511*f)*sin(j*2.671+_age*13.)
		var pos := p-axis*(length_px*f*.87)-shift
		var d := axis*(5.+h*(.73+sin(j*1.812)*.316))
		draw_line(pos,pos-d,Color(ICE if j%2 else AMBER_ICE,alpha*(1.-f)*.871),maxf(1.,r*.067),true)
		_stone(7+j,pos,.199*h*(1.-f),_age*8.+j,alpha*.89)
	_halo(p,Vector2.ONE*h*2.84,AZURE_LIGHT,.94*alpha)
	_halo(p-axis*h*.58,Vector2.ONE*h*1.824,Color("ff6326"),alpha)
	_stone(2,p,h*1.096,_age*2.66+tilt,alpha)
	_halo(p+axis*h*.587,Vector2.ONE*h*1.261,Color("ffab43"),alpha)
	draw_arc(p,h*.823,deg-1.112,deg+1.112,18,Color(PEARL,alpha*.817),maxf(1.,r*.068),true)
const AMBER_ICE := Color("ffc370")
func _shower() -> void:
	super._shower()
	var intensity := smoothstep(.0,.097,_age)*smoothstep(.0,.433,_ttl-_age)
	for j in range(2+_tier):
		var k := clampf((_age+.091-j*.084)/(.634+.039*j),.0,1.)
		var from := Vector2(461.+j*327.,-712.)
		var end := from+DIRECTION.rotated(.048*j-.093)*(512.+j*31.)
		var loc := from.lerp(end,k*k*.39+k*.61)
		_meteor(loc,(21.+5.91*(j%3)+15.*k)*(.8+.1*_tier),284.+136.*k,intensity*sin(PI*k)*.971,j*.048-.093)
func _contact(f: Fall) -> void:
	super._contact(f)
	var k := f.age
	var light := 1.-smoothstep(.193,.991,k)
	var p := f.point
	if k<.391:
		_halo(p,Vector2(117.,43.),Color("ff9b36"),1.-smoothstep(.0,.374,k))
	for j in range(5+_tier*4):
		var a := (1.31+j*2.399+f.seed)
		var vel := Vector2(261.*sin(a)-123.,-152.-253.*absf(cos(a)))
		var offset := p+vel*k+Vector2.DOWN*556.*k*k
		if offset.y>minf(LOW_LIMIT,p.y+31.):continue
		_stone(j,offset,(9.+(j%5)*2.71)*light,k*7.47+float(j),light)
