extends RefCounted
# Screen-space actors from a single real combat frame. Each actor has its own
# alpha channel. Nothing here queries or mutates combat state.
const CANVAS := Vector2(1920.0,1080.0)
const CENTER := CANVAS * 0.5
const ROLL := -0.323
var subjects: Array[Dictionary] = []
var focal := CENTER
var zoom := 1.0
var orientation := 0.0
var tilt := 0.0
var shards := 0

func accept(img: Image, view: Vector2, label: String) -> bool:
	if img == null or img.is_empty():
		return false
	if img.get_format() != Image.FORMAT_RGBA8:
		img.convert(Image.FORMAT_RGBA8)
	# The render may include nearly transparent cast shadows and hit particles.
	var size := img.get_size()
	var s := mini(440,size.x)
	var sample := img.duplicate() as Image
	sample.resize(s,maxi(1,roundi(float(s)*size.y/size.x)),Image.INTERPOLATE_BILINEAR)
	var ratio := Vector2(size)/Vector2(sample.get_size())
	var lo := sample.get_size()
	var hi := Vector2i(-1,-1)
	var mass := Vector2.ZERO
	var count := 0
	var pts := PackedVector2Array()
	for y in sample.get_height():
		for x in sample.get_width():
			if sample.get_pixel(x,y).a < 0.38:
				continue
			lo.x=mini(x,lo.x)
			lo.y=mini(y,lo.y)
			hi.x=maxi(hi.x,x)
			hi.y=maxi(hi.y,y)
			var here:=Vector2(x+0.5,y+0.5)
			pts.append(here)
			mass+=here
			count+=1
	if count < 8 or count > int(0.72*sample.get_width()*sample.get_height()):
		return false
	var target := (mass/count).lerp((Vector2(lo)+Vector2(hi))*0.5,0.27)
	# Anchor the blade to an actual opaque pixel, including hollow/winged bodies.
	var best:=INF
	for pt in pts:
		var d:=pt.distance_squared_to(target)
		if d<best:
			best=d
	var delta:=Vector2.ZERO
	for pt in pts:
		var d:=pt.distance_squared_to(target)
		if d<=best+0.0001:
			delta=pt
			break
	var p0:=Vector2i((Vector2(lo)*ratio).floor())
	var p1:=Vector2i(((Vector2(hi)+Vector2.ONE)*ratio).ceil())
	var rect:=Rect2i(p0,p1-p0).grow(maxi(6,ceili(3.0*ratio.x))).intersection(Rect2i(Vector2i.ZERO,size))
	if rect.size.x<6 or rect.size.y<6:
		return false
	var unit:=view/Vector2(size)
	var start:=CENTER-view*0.5
	var pivot:=start+delta*ratio*unit
	var corner:=start+Vector2(rect.position)*unit
	var crop:=img.get_region(rect)
	subjects.append({"name":label,"tex":ImageTexture.create_from_image(crop),"box":Rect2(corner,Vector2(rect.size)*unit),"anchor":pivot,"unit":unit})
	return true

func arrange() -> void:
	if subjects.is_empty():
		return
	var mid:=Vector2.ZERO
	for u in subjects:
		mid+=Vector2(u.anchor)
	mid/=subjects.size()
	var sum:=Vector2.ZERO
	for u in subjects:
		var rel:=Vector2(u.anchor)-mid
		sum+=Vector2(rel.x*rel.x,rel.x*rel.y)
	orientation=clampf(atan2(sum.y,maxf(1.,sum.x)),-0.49,0.22) if subjects.size()>1 else ROLL
	tilt=ROLL-orientation
	var axis:=Vector2.RIGHT.rotated(orientation)
	var lower:=INF
	var upper:=-INF
	for u in subjects:
		var b:Rect2=u.box
		for point in [b.position,b.end,Vector2(b.position.x,b.end.y),Vector2(b.end.x,b.position.y)]:
			var xx:=axis.dot(Vector2(point)-mid)
			lower=minf(lower,xx)
			upper=maxf(upper,xx)
	focal=mid+axis*(lower+upper)*0.5
	var extent:=Vector2(1.,1.)
	for u in subjects:
		var b:Rect2=u.box
		var anchor:Vector2=u.anchor
		var span:=axis.dot(anchor-focal)
		u["span"]=span
		for point in [b.position,b.end,Vector2(b.position.x,b.end.y),Vector2(b.end.x,b.position.y)]:
			var dst:Vector2=((Vector2(point)-anchor).rotated(-orientation)+Vector2(span,0.0)).rotated(ROLL)
			extent.x=maxf(extent.x,absf(dst.x))
			extent.y=maxf(extent.y,absf(dst.y))
	zoom=clampf(minf(815./extent.x,434./extent.y),0.42,3.65)

# Split each half into irregular convex cells. Duplicate the boundary vertices
# between pieces so the GPU can move them apart independently without stretching.
func _cell(site: Vector2, points: PackedVector2Array, box: PackedVector2Array) -> PackedVector2Array:
	var poly:=box
	for q in points:
		if q==site or poly.size()<3:
			continue
		var normal:=q-site
		var edge:=normal.dot((q+site)*.5)
		var clipped:=PackedVector2Array()
		var prev:=poly[poly.size()-1]
		var d0:=normal.dot(prev)-edge
		for p in poly:
			var d1:=normal.dot(p)-edge
			if (d0<0.)!=(d1<0.):
				clipped.append(prev.lerp(p,d0/(d0-d1)))
			if d1<=0.:
				clipped.append(p)
			prev=p
			d0=d1
		poly=clipped
	return poly

func fragment_mesh(index:int, tier:int) -> ArrayMesh:
	var u:Dictionary=subjects[index]
	var b:Rect2=u.box
	var pivot:Vector2=u.anchor
	var rng:=RandomNumberGenerator.new()
	rng.seed=81047+index*7313
	var vs:=PackedVector2Array()
	var uv:=PackedVector2Array()
	var col:=PackedColorArray()
	var indices:=PackedInt32Array()
	var rot:=Transform2D(-orientation,Vector2.ZERO)
	var inv:=rot.inverse()
	# Original crop in coordinates parallel to the cut. Clip its exact edges, never sample neighbours.
	var corners:=PackedVector2Array([rot*(b.position-pivot),rot*(Vector2(b.end.x,b.position.y)-pivot),rot*(b.end-pivot),rot*(Vector2(b.position.x,b.end.y)-pivot)])
	var cells:=clampi(int(b.get_area()*zoom*zoom/13400.),11,43)
	if tier==0:
		cells=8
	elif tier==2:
		cells+=8
	for side in [-1,1]:
		var outline:=PackedVector2Array()
		var prev:=corners[3]
		for p in corners:
			if (prev.y<0.)!=(p.y<0.):
				var cross_pt:=prev.lerp(p,prev.y/(prev.y-p.y))
				outline.append(Vector2(cross_pt.x,0.))
			if p.y*side>=0.:
				outline.append(p)
			prev=p
		if outline.size()<3:
			continue
		var points:=PackedVector2Array([Vector2(0.,side*2.)])
		for j in range(cells*4):
			var point:=rot*(b.position+Vector2(rng.randf(),rng.randf())*b.size-pivot)
			if point.y*side>0.:
				points.append(point)
			if points.size()>=cells:
				break
		for site in points:
			var poly:=_cell(site,points,outline)
			if poly.size()<3:
				continue
			var ctr:=Vector2.ZERO
			for p in poly:
				ctr+=p
			ctr/=poly.size()
			var start:=vs.size()
			var tag:=Color(clampf(ctr.x/2200.+.5,0.,1.),clampf(ctr.y/1800.+.5,0.,1.),rng.randf(),.85 if side>0 else .15)
			for p in poly:
				vs.append(p)
				uv.append((inv*p+pivot-b.position)/b.size)
				col.append(tag)
			for j in range(1,poly.size()-1):
				indices.append(start)
				indices.append(start+j)
				indices.append(start+j+1)
			shards+=1
	var arrays:=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=vs
	arrays[Mesh.ARRAY_TEX_UV]=uv
	arrays[Mesh.ARRAY_COLOR]=col
	arrays[Mesh.ARRAY_INDEX]=indices
	var result:=ArrayMesh.new()
	if indices.size()>0:
		result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{},Mesh.ARRAY_FLAG_USE_2D_VERTICES)
		result.custom_aabb=AABB(Vector3(-4096.,-4096.,-1.),Vector3(8192.,8192.,2.))
	return result
