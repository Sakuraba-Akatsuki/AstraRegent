extends "res://astra_regent/scripts/astra_cp_base.gd"
const ALT := false
# Read-only anchors. A card already in the hand can be the one returned.
# Do not bind to the local player's UI when watching another Regent.
const TWILIGHT := """
 vec2 q=uv*.896+vec2(.051,.026)+.012*gust;
 vec3 n=texture(TEXTURE,q).rgb;
 vec2 p=turn(-.273)*(pos+vec2(.086,.0));
 vec2 stream=vec2(.91*p.x-.153*t,.71*p.y);
 vec3 gas_a=texture(flow,stream+.033*gust).rgb;
 float y=p.y+.141*sin(p.x*4.1+.711*t)+.073*gas_a.r;
 float folds=pow(clamp(.359*gas.g+gas_a.g,.0,1.),4.);
 float arc=gs(y*5.41)*gs(p.x*1.6);
 col=vec3(.006,.026,.069)+n*vec3(.128,.28,.437)+glitter(uv,t)*.971;
 col+=vec3(.037,.596,.486)*arc*(.237+.527*folds);
 col+=vec3(.187,.122,.53)*gs((y-.117)*8.34)*folds;
 col+=vec3(.092,.441,.631)*gs(p.x*4.)*gs(p.y*5.)*strike;
 alpha=smoothstep(.0,.221,t)*(.817-.693*cool)*(1.-smoothstep(.828,1.641,t));
"""
var hand: Node
var pile: Control
var flying: Node
var slots := {}
var known_cards := {}
var times: Array[float]=[]
var gains: Array[int]=[]
var sparks_at: Array[Vector2]=[]
var returning: WeakRef
var path := PackedVector2Array()
var deck := Vector2.ZERO
var hand_glow := Vector2.ZERO
var active := .0
var local := false
var debug := false

func _build() -> void:
	environment(MINT,TWILIGHT,bank.v5_brine)
	debug=OS.get_environment("ASTRA_PREVIEW_TRACE")=="1"
	if _caster_layer().get_meta("astra_remote",false):return
	var room := get_node_or_null("/root/Game/RootSceneContainer/Run/RoomContainer/CombatRoom")
	if room==null:return
	hand=room.get_node_or_null("CombatUi/Hand/CardHolderContainer")
	pile=room.get_node_or_null("CombatUi/CombatPileContainer/DrawPile") as Control
	flying=room.get_node_or_null("CombatVfxContainer")
	local=hand!=null and pile!=null and flying!=null

func _sample_hand() -> void:
	deck=inverse*(pile.get_global_transform_with_canvas()*(pile.size*.5))
	var now := {}
	for item in hand.get_children():
		var panel := item as Control
		if panel==null or not panel.is_visible_in_tree() or panel.is_queued_for_deletion():continue
		var box := panel.get_node_or_null("Hitbox") as Control
		if box==null:continue
		var key := panel.get_instance_id()
		var center := inverse*panel.get_global_transform_with_canvas().origin
		var top := inverse*(box.get_global_transform_with_canvas()*Vector2(box.size.x*.5,.0))
		if not slots.has(key):
			# Names of generated controls are not stable. Keep identities for
			# this cast only and match the reparented card at move time.
			slots[key]={"born":t,"start":center,"top":top,"seen":.0,"travel":.0,"used":false}
			for child in panel.get_children():
				if child is Control and child!=box:known_cards[child.get_instance_id()]=key
		var info: Dictionary=slots[key]
		info.top=top+Vector2(0.,-29.)*size_k
		info.seen=t
		info.travel=maxf(float(info.travel),center.x-Vector2(info.start).x)
		now[key]=true
	var total := mini(10,int(sig.get("draw",0)))
	while times.size()<total:
		var choice := 0
		var best := 0.
		for key in now:
			var slot: Dictionary=slots[key]
			if slot.used:continue
			var score := float(slot.travel)
			if score>best and score>64.:
				best=score
				choice=key
		if choice!=0:slots[choice].used=true
		gains.append(choice)
		times.append(t)
		sparks_at.append(Vector2(slots[choice].top) if choice!=0 else hand_glow)
		if debug:print("ASTRA_GLEAM draw=",times.size()," holder=",choice," travel=",best)
	for i in range(gains.size()):
		if now.has(gains[i]):sparks_at[i]=slots[gains[i]].top
	if not sig.has("move"):return
	if returning==null and ready_at("move")<.319:
		for child in flying.get_children():
			var id := child.get_instance_id()
			if not known_cards.has(id) or now.has(known_cards[id]):continue
			returning=weakref(child)
			if debug:print("ASTRA_GLEAM return=",id," holder=",known_cards[id]," actual_card=true")
			break
	if returning!=null:
		var face := returning.get_ref() as Control
		if is_instance_valid(face) and face.get_parent()==flying and face.is_visible_in_tree():
			var xf := face.get_global_transform_with_canvas()
			# The card shrinks during the return. Its parent transform still
			# has hand scale, so track the visible centre, not a hand corner.
			var tip := inverse*xf.origin+Vector2.UP*17.*size_k
			path.append(tip)
			while path.size()>9:path.remove_at(0)

func _tick() -> void:
	active=smoothstep(.0,.149,t)*(1.-smoothstep(1.14,1.741,t))
	hand_glow=HAND+Vector2(104.,-74.)*size_k
	emitter(hand_glow)
	power=maxf(beats("draw",.264),beats("move",.473))
	if t>1.65 and is_instance_valid(sky):sky.hide()
	if t>1.742 and not sig.has("move"):return
	if local and is_instance_valid(hand) and is_instance_valid(pile) and is_instance_valid(flying):
		_sample_hand()
	else:local=false

func _distant() -> void:
	# A faint arc reaches from the character to the draw pile. No marker
	# is placed on another player's hand or on an unconfirmed card.
	if not local:return
	if active<.01:return
	var end := deck+Vector2.UP*63.
	for j in range(22+13*tier):
		var k := fposmod(.38197*j+t*.729,1.)
		var p := hand_glow.bezier_interpolate(hand_glow+Vector2(-223.,-131.),end+Vector2(19.,-334.),end,k)
		var v := Vector2.from_angle(G*j+t*.857)*37.*size_k*sin(PI*k)
		picture(rear,gradient,p+v,Vector2(8.+j%9,3.)*size_k,-k*1.62,active*sin(PI*k)*.78,MINT)

func _draw() -> void:
	var dt := ready_at("move")
	if active<.01 and dt<.0:return
	var fall := 1.-smoothstep(.0,.343,dt)
	light(hand_glow,Vector2(124.,82.)*size_k,MINT,active*(.251+.281*power))
	glint(hand_glow,(17.+21.*power)*size_k,IVORY,active,.36*t)
	if not local:
		for i in range(mini(6,int(sig.get("draw",0)))):
			glint(hand_glow+Vector2(24.+21.*i,-28.*sin(.67*i))*size_k,17.*size_k,MINT,active*fall,.13)
		return
	var origin := deck+Vector2(26.,-38.)*size_k
	var strength := active*fall
	light(origin,Vector2(119.,91.)*size_k,MINT,strength*(.41+.32*power))
	for key in slots:
		var info: Dictionary=slots[key]
		if t-float(info.seen)>.051 or float(info.travel)<64.:continue
		var age := t-float(info.born)
		if age>.541:continue
		var to: Vector2=info.top
		var q := origin+Vector2(279.,-67.)*size_k
		var r := to+Vector2(-222.,-119.)*size_k
		var f := smoothstep(.0,.309,age)
		var p := origin.bezier_interpolate(q,r,to,f)
		var a := strength*fade_at(age,.526)
		trail(origin,q,r,to,clampf(age/.294,.0,1.47),MINT,29.*size_k,a,.41)
		glint(p,(27.+18.*f)*size_k,ICE,a,.19)
		for j in range(5+5*tier):
			var u := maxf(.0,f-.281*fposmod(j*.631,1.))
			var v := Vector2(17.*cos(G*j),28.*sin(G*j))*size_k
			var dust := origin.bezier_interpolate(q,r,to,u)+v
			glint(dust,(3.+2.*(j%4))*size_k,IVORY,a,.19)
	for i in range(times.size()):
		var age := t-times[i]
		var point := sparks_at[i]
		var light_k := (1.-smoothstep(.164,.733,age))*active
		light(point,Vector2(141.,59.)*size_k,MINT,.91*light_k)
		glint(point,(34.+33.*fade_at(age,.267))*size_k,IVORY,light_k,.19)
		light(point,Vector2(89.,4.)*size_k,ICE,light_k,-.012)
		for j in range(4+3*tier):
			var u := smoothstep(.0,.471,age)
			var v := Vector2.from_angle(-.19-j*2.714/(4.+3.*tier))
			var p := point+v*u*(41.+51.*fposmod(.783*j,1.))*size_k
			glint(p,8.4*size_k,MINT,sin(PI*u)*active,.16)
	if dt<.0:return
	if not path.is_empty():
		var back := fade_at(dt,.941)
		for j in range(1,path.size()):
			var k := float(j)/float(path.size())
			streak(path[j-1],path[j],(6.+13.*k)*size_k,SUN,k*back)
		glint(path[-1],33.*size_k,IVORY,back,-.27)
		light(path[-1],Vector2.ONE*62.*size_k,SUN,.66*back)
	var done_k := sin(PI*smoothstep(.523,.933,dt))
	glint(deck+Vector2.UP*49.,71.*size_k,SUN,done_k,.26)
