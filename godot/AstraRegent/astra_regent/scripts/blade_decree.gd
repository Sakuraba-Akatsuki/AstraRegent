extends Control
# Transparent Astra artwork plus typed live combat statistics. Top-left origin in 1920 × 1080.
const DIR:="res://astra_regent/show/blade/"
const PANEL:=Rect2(304,695,1312,375)
const FOIL:=Color("ffe2a7")
const SILVER:=Color("f5ecff")
const OUTLINE:=Color("180e31")
const INK:=Color("100b26")
const STARS:=Color("dcc8ff")
const ZH:="res://fonts/zhs/SourceHanSerifSC-Bold.otf"
const EN:="res://fonts/kreon_bold.ttf"
var wait_seconds:=10.
var _age:=0.
var _zh:=true
var _soft:=false
var _face:Font
var _digits:Font
var _name:=""
var _power:="0"
var _excess:="0"
var _turn:="1"
var _mat:ShaderMaterial
var _plaque:TextureRect
var _ink:Control
var _light:Texture2D
var _set:=false

static func decode_plaque()->Image:
	var im:=Image.new()
	if im.load_png_from_buffer(FileAccess.get_file_as_bytes(DIR+"regalia.png"))!=OK:
		push_warning("Astra: cannot read regalia")
		return null
	im.generate_mipmaps()
	return im

func configure(config:Dictionary,soft:bool,decoded:Image=null) -> void:
	_soft=soft
	_face=load(ZH) as Font if ResourceLoader.exists(ZH) else ThemeDB.fallback_font
	_digits=load(EN) as Font if ResourceLoader.exists(EN) else _face
	var im:=decoded if decoded!=null else decode_plaque()
	if im==null:
		return
	_plaque=TextureRect.new()
	_plaque.texture=ImageTexture.create_from_image(im)
	_plaque.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_plaque.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	_plaque.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_plaque.position=PANEL.position
	_plaque.size=PANEL.size
	_mat=ShaderMaterial.new()
	var sh:=Shader.new()
	sh.code=FileAccess.get_file_as_string(DIR+"decree.gdshader")
	_mat.shader=sh
	_mat.set_shader_parameter("mild",.38 if _soft else 1.)
	_plaque.material=_mat
	add_child(_plaque)
	_ink=Control.new()
	_ink.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_ink.size=size
	add_child(_ink)
	_ink.draw.connect(_lettering)
	var grad:=Gradient.new()
	grad.set_color(0,Color(1.,1.,1.,1.))
	grad.set_color(1,Color(1.,1.,1.,0.))
	grad.add_point(.4,Color(1.,1.,1.,.26))
	var spark:=GradientTexture2D.new()
	spark.gradient=grad
	spark.width=128
	spark.height=128
	spark.fill=GradientTexture2D.FILL_RADIAL
	spark.fill_from=Vector2(.5,.5)
	spark.fill_to=Vector2(1.,.5)
	_light=spark
	bind_result(config)
	_set=true

func bind_result(config:Dictionary) -> void:
	_name=str(config.get("card_title","")).strip_edges().replace("\n"," ")
	_zh=TranslationServer.get_locale().begins_with("zh")
	for ch in _name:
		if ch.unicode_at(0)>=0x4e00 and ch.unicode_at(0)<=0x9fff:
			_zh=true
			break
	if _name.is_empty():
		_name="君王之剑" if _zh else "Sovereign Blade"
	_power=str(maxi(0,int(config.get("damage",0))))
	_excess=str(maxi(0,int(config.get("overkill",0))))
	_turn=str(maxi(1,int(config.get("round",1))))

func reveal(t:float) -> void:
	if not _set:
		return
	_age=t
	_mat.set_shader_parameter("elapsed",t)
	_ink.queue_redraw()

func _gleam(loc:Vector2,r:float,c:Color) -> void:
	if r<=.1:
		return
	_ink.draw_texture_rect(_light,Rect2(loc-Vector2.ONE*r,Vector2.ONE*r*2.),false,c)
	var h:=Vector2.RIGHT*r
	var v:=Vector2.DOWN*r
	_ink.draw_colored_polygon(PackedVector2Array([loc-h*.81,loc-v*.066,loc+h*.81,loc+v*.066]),c)
	_ink.draw_colored_polygon(PackedVector2Array([loc-v,loc-h*.068,loc+v,loc+h*.068]),c)

func _diamond(loc:Vector2,w:float,h:float,c:Color) -> void:
	_ink.draw_colored_polygon(PackedVector2Array([loc+Vector2.UP*h,loc+Vector2.RIGHT*w,loc+Vector2.DOWN*h,loc+Vector2.LEFT*w]),c)

func _width(font:Font,text:String,px:int) -> float:
	return font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x

func _write(text:String,center:Vector2,pixels:int,limit:float,tint:Color,opacity:float,numeric:bool=false)->void:
	if opacity<.005:
		return
	var face:=_digits if numeric or not _zh else _face
	var px:=pixels
	var label:=text
	while px>18 and _width(face,label,px)>limit:
		px-=1
	if _width(face,label,px)>limit:
		while label.length()>2 and _width(face,label+"…",px)>limit:
			label=label.left(label.length()-1)
		label+="…"
	var pos:=(center+Vector2(-_width(face,label,px)*.5,(face.get_ascent(px)-face.get_descent(px))*.5)).round()
	var shadow:=Color(INK,opacity*.86)
	var body:=Color(tint,opacity)
	if numeric:
		_ink.draw_string_outline(face,pos+Vector2(1,3),label,HORIZONTAL_ALIGNMENT_LEFT,-1,px,5,shadow)
		_ink.draw_string(face,pos+Vector2(0,3),label,HORIZONTAL_ALIGNMENT_LEFT,-1,px,Color("86502a",opacity))
	_ink.draw_string_outline(face,pos,label,HORIZONTAL_ALIGNMENT_LEFT,-1,px,2 if numeric else 3,Color(OUTLINE,opacity*.9))
	_ink.draw_string(face,pos,label,HORIZONTAL_ALIGNMENT_LEFT,-1,px,body)

func _lettering()->void:
	var t:=_age
	var a:=smoothstep(.13,.26,t)
	var b:=smoothstep(.22,.37,t)
	var c:=smoothstep(.29,.47,t)
	var pulse:=.5+.5*sin(t*2.6)
	var wa:=1.-pow(1.-a,3.)
	var ws:=1.-pow(1.-c,3.)
	var y:=834.
	for side:int in [-1,1]:
		var x:=960.+float(side)*168.
		for j in [1.,-1.]:
			_ink.draw_line(Vector2(x,882.+j*12.),Vector2(x,882.+j*36.),Color(FOIL,.72*b),1.28,true)
			_ink.draw_line(Vector2(x,882.+j*36.),Vector2(x,882.+j*59.),Color(FOIL,.35*b),1.08,true)
		_diamond(Vector2(x,882.),4.,10.,Color(FOIL,.82*b))
		_diamond(Vector2(x,882.),2.,6.,Color("b39af5",b))
		_gleam(Vector2(960.+side*443.,880.),11.+5.*pulse,Color("ffe2a8",.46*b))
	var roll:=sin(b*PI)
	var head:=_name+(" · 伤害" if _zh else "   /   DAMAGE")
	_write(head,Vector2(960.,y+7.*(1.-wa)),29,313.,FOIL,a)
	_write(_power,Vector2(960.,900.+8.*(1.-b)),roundi(91.+6.*roll),302.,Color("ffe199").lerp(Color("fff8d5"),.47+.18*pulse),b,true)
	for side:int in [-1,1]:
		var center:=Vector2(960.+side*(284.-14.*(1.-ws)),0.)
		var title:=("溢出伤害" if _zh else "OVERKILL") if side<0 else ("战斗回合" if _zh else "TURN")
		var n:=_excess if side<0 else _turn
		_write(title,center+Vector2(0.,y+10.+8.*(1.-ws)),28,182.,Color("deceff"),c)
		_write(n,center+Vector2(0.,904.+6.*(1.-ws)),57,186.,SILVER,c,true)
	var glint:=(1.-smoothstep(.43,.84,t))*smoothstep(.08,.32,t)
	_gleam(Vector2(960,759),19.+glint*39.+pulse*4.,Color("fff1d0",.34+glint*.56))
	if not _soft and t<.95:
		for j in 30:
			var z:=float(j)/30.
			var age:=clampf((t-.14-.11*sin(72.*z))/.67,0.,1.)
			var r:=sin(age*PI)
			if r<=.01:
				continue
			var side:float=-1. if j%2==0 else 1.
			var pt:=Vector2(960.+side*(54.+age*(350.+327.*z)),775.-(28.+77.*(1.+sin(273.*z)))*age+42.*age*age)
			_gleam(pt,1.4+z*4.4,Color("fff2c9",r*.66))
	_prompt(smoothstep(.41,.66,t),pulse)

func _prompt(a:float,pulse:float)->void:
	if a<.01:
		return
	var origin:=Vector2(1723.,999.)
	_ink.draw_texture_rect(_light,Rect2(1485,888,443,219),false,Color("0a061b",.91*a))
	var xy:=origin+Vector2(89.+pulse*5.,0.)
	_diamond(xy,11.,14.,Color(FOIL,a))
	_diamond(xy,8.,11.,Color("36224e",a))
	_gleam(xy,7.,Color("fff6ce",a*(.59+.41*pulse)))
	_write("点击继续" if _zh else "Continue",origin+Vector2(-4.,-2.),28,155.,Color("ffefd5"),a)
	var left:=origin+Vector2(-90.,24.)
	var right:=origin+Vector2(94.,24.)
	_ink.draw_line(left,right,Color(FOIL,.21*a),1.3,true)
	_ink.draw_line(left,left.lerp(right,clampf(1.-_age/wait_seconds,0.,1.)),Color(FOIL,.82*a),1.6,true)
