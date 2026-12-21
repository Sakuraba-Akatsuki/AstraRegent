extends "res://astra_regent/scripts/blade_targets.gd"
# The star and floor are cinematic anchors; only the actors and their
# outlines, feet offsets and separation come from this combat.
func arrange()->void:
	if subjects.is_empty():
		return
	var outer:Rect2=subjects[0].box
	var tallest:=1.
	for enemy in subjects:
		var bounds:Rect2=enemy.box
		outer=outer.merge(bounds)
		tallest=maxf(tallest,bounds.size.y)
	focal=outer.get_center()
	# Leave room for the nearest outside weapon during the low-angle pass.
	zoom=clampf(minf(822./maxf(1.,outer.size.x),307./tallest),.18,2.04)
	orientation=0.
	tilt=0.
	for enemy in subjects:
		var b:Rect2=enemy.box
		var h:float=b.size.y*zoom
		var base_y:=665.+clampf((b.end.y-outer.end.y)*zoom*.37,-48.,0.)
		var x:float=1135.+(b.get_center().x-focal.x)*zoom
		enemy["placed"]=Vector2(x,base_y-h*.5)
		enemy["span"]=x-1135.

func _part(box:Rect2,points:PackedVector2Array,verts:PackedVector2Array,uv:PackedVector2Array,ids:PackedInt32Array,cols:PackedColorArray,seed:float)->void:
	var mid:=Vector2.ZERO
	for v in points:
		mid+=v
	mid/=points.size()
	var tag:=Color(mid.x,mid.y,seed,1.)
	var start:=verts.size()
	for v in points:
		verts.append((v-Vector2(.5,.5))*box.size)
		uv.append(v)
		cols.append(tag)
	for t in range(1,points.size()-1):
		ids.append(start)
		ids.append(start+t)
		ids.append(start+t+1)
	shards+=1

func fragment_mesh(index:int,tier:int)->ArrayMesh:
	var rng:=RandomNumberGenerator.new()
	rng.seed=94701+index*127
	var b:Rect2=subjects[index].box
	var unit:=47. if tier==0 else (33. if tier==1 else 22.)
	var w:=clampi(ceili(b.size.x*zoom/unit),5,38)
	var h:=clampi(ceili(b.size.y*zoom/unit),6,28)
	var grid:=PackedVector2Array()
	for iy in h+1:
		for ix in w+1:
			var shiftx:=rng.randf_range(-.31,.31) if ix>0 and ix<w else 0.
			var shifty:=rng.randf_range(-.31,.31) if iy>0 and iy<h else 0.
			grid.append(Vector2((float(ix)+shiftx)/float(w),(float(iy)+shifty)/float(h)))
	var verts:=PackedVector2Array()
	var uv:=PackedVector2Array()
	var cols:=PackedColorArray()
	var ids:=PackedInt32Array()
	for iy in h:
		for ix in w:
			var start:=ix+(w+1)*iy
			var a:=grid[start]
			var b0:=grid[start+1]
			var c:=grid[start+2+w]
			var z:=grid[start+1+w]
			# Adjacent cells share their exact boundaries. Split irregular facets in
			# both directions so the effect can never read as a horizontal slash.
			if rng.randf()<.5:
				_part(b,PackedVector2Array([a,b0,c]),verts,uv,ids,cols,rng.randf())
				_part(b,PackedVector2Array([a,c,z]),verts,uv,ids,cols,rng.randf())
			else:
				_part(b,PackedVector2Array([a,b0,z]),verts,uv,ids,cols,rng.randf())
				_part(b,PackedVector2Array([z,b0,c]),verts,uv,ids,cols,rng.randf())
	return _mesh(verts,uv,cols,ids)

func dust_mesh(index:int,tier:int)->ArrayMesh:
	var rng:=RandomNumberGenerator.new()
	rng.seed=69776+index*317
	var verts:=PackedVector2Array()
	var uv:=PackedVector2Array()
	var cols:=PackedColorArray()
	var ids:=PackedInt32Array()
	var count: int = [440,1320,2280][tier] if subjects.size()<4 else [280,620,910][tier]
	var corners:=PackedVector2Array([Vector2(-1.,-1.),Vector2(1.,-1.),Vector2(1.,1.),Vector2(-1.,1.)])
	for j in count:
		var p:=Vector2(rng.randf(),rng.randf())
		var tag:=Color(p.x,p.y,rng.randf(),1.)
		for v in corners:
			verts.append(v)
			uv.append(p)
			cols.append(tag)
		var first:=4*j
		for k in [0,1,2,0,2,3]:
			ids.append(first+k)
	return _mesh(verts,uv,cols,ids)

func _mesh(verts:PackedVector2Array,uv:PackedVector2Array,cols:PackedColorArray,ids:PackedInt32Array)->ArrayMesh:
	var arrays:=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=verts
	arrays[Mesh.ARRAY_TEX_UV]=uv
	arrays[Mesh.ARRAY_COLOR]=cols
	arrays[Mesh.ARRAY_INDEX]=ids
	var result:=ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{},Mesh.ARRAY_FLAG_USE_2D_VERTICES)
	result.custom_aabb=AABB(Vector3(-4096.,-4096.,-1.),Vector3(8192.,8192.,2.))
	return result
