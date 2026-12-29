extends SceneTree
# Orthographic depth on the actual actor arrays, in bind space. The two
# rays run independently so a good back cannot mask an exposed sternum.
const Face=preload("res://visage.gd")
const Panels=preload("res://field_apparel.gd")
const W=109
const H=71
const STEP=.002
const START=Vector2(-.108,1.312)
var t=preload("res://checks.gd").new()

func raster(v:PackedVector3Array,idx:PackedInt32Array)->PackedVector2Array:
	var depth=PackedVector2Array()
	depth.resize(W*H)
	depth.fill(Vector2(-.5,.5))
	for i in range(0,idx.size(),3):
		var a=v[idx[i]]
		var b=v[idx[i+1]]
		var c=v[idx[i+2]]
		var y0=maxi(0,ceili((minf(a.y,minf(b.y,c.y))-START.y)/STEP-.0001))
		var y1=mini(H-1,floori((maxf(a.y,maxf(b.y,c.y))-START.y)/STEP+.0001))
		if y0>y1:continue
		var x0=maxi(0,ceili((minf(a.x,minf(b.x,c.x))-START.x)/STEP-.0001))
		var x1=mini(W-1,floori((maxf(a.x,maxf(b.x,c.x))-START.x)/STEP+.0001))
		if x0>x1:continue
		b-=a
		c-=a
		var den=b.x*c.y-b.y*c.x
		if absf(den)<1.e-11:continue
		for y in range(y0,y1+1):
			var dy=START.y+y*STEP-a.y
			for x in range(x0,x1+1):
				var dx=START.x+x*STEP-a.x
				var u=(dx*c.y-dy*c.x)/den
				var w=(dy*b.x-dx*b.y)/den
				if u<-.00001 or w<-.00001 or u+w>1.00001:continue
				var z=a.z+u*b.z+w*c.z
				var k=y*W+x
				depth[k]=Vector2(maxf(z,depth[k].x),minf(z,depth[k].y))
	return depth

func gap(skin,cloth):
	var low=Vector2(1.,1.)
	var seen=Vector2i.ZERO
	var where=Vector2i.ZERO
	for i in skin.size():
		var h=skin[i]
		var c=cloth[i]
		if h.x>-.072 and c.x>-.072:
			seen.x+=1
			if c.x-h.x<low.x:
				low.x=c.x-h.x
				where.x=i
		if h.y<-.078 and c.y<-.078:
			seen.y+=1
			if h.y-c.y<low.y:
				low.y=h.y-c.y
				where.y=i
	return [low*1000.,seen,where]

func section(piece,map,weights):
	var v=piece[0][Mesh.ARRAY_VERTEX]
	var p=v.duplicate()
	for k in map.size():
		var target=piece[1][map[k]][Mesh.ARRAY_VERTEX]
		for j in v.size():p[j]+=(target[j]-v[j])*weights[k]
	return raster(p,piece[0][Mesh.ARRAY_INDEX])

func verify_seat(data):
	var before=data.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var after=data.head.a[Mesh.ARRAY_VERTEX]
	var raw=data.mesh.surface_get_blend_shape_arrays(0)
	var max_error=0.
	var shifted=0
	var fixed=true
	for k in after.size():
		var delta=after[k]-before[k]
		if before[k].y>=1.485:fixed=fixed and delta==Vector3.ZERO
		if delta!=Vector3.ZERO:shifted+=1
		for i in data.head.poses.size():
			var d=data.head.poses[i][Mesh.ARRAY_VERTEX][k]-raw[i][Mesh.ARRAY_VERTEX][k]
			max_error=maxf(max_error,delta.distance_to(d))
	t.check(shifted>30 and fixed,"no change to jaw, eyes or cranial landmarks")
	t.check(data.head.poses.size()==5 and max_error<.0000005,"preserve five expression deltas")
	var index=data.head.a[Mesh.ARRAY_INDEX]
	return [raster(before,index),raster(after,index)]

func _initialize():
	var samples=[Vector3.ZERO]
	for chest in [-.37,1.]:
		for mass in [-1.,1.]:
			for height in [-1.,1.]:samples.append(Vector3(chest,mass,height))
	for female in [false,true]:
		var bank=Panels.panels(female)
		var source=bank[0]
		var order=[]
		for key in ["Chest","Build","Frame"]:
			for k in source.get_blend_shape_count():
				if source.get_blend_shape_name(k)==key:order.append(k)
		t.check(order.size()==3,"all body controls available")
		var caps=[]
		for origin in 2:caps.append(verify_seat(Face.fetch(female,origin)))
		for outer in [false,true]:
			var cut="Shell" if outer else "Cotton"
			var part=bank[1][cut]
			var raw=[source.surface_get_arrays(part),source.surface_get_blend_shape_arrays(part)]
			var piece=Panels.pattern(source,"Shirt",female,outer,true)
			for shape in samples:
				var cloth=section(piece,order,shape)
				for origin in 2:
					var title=str(female,"/",origin," ",cut," ",shape)
					var new_gap=gap(caps[origin][1],cloth)
					if shape==samples[1]:
						var old=gap(caps[origin][0],section(raw,order,shape))
						print("LEAN ",title," raw ",old," fitted ",new_gap)
					if minf(new_gap[0].x,new_gap[0].y)<.5:print("THIN ",title," ",new_gap)
					# Only count rays covered by the source skin. The smaller
					# neck projects onto a smaller fraction of the grid.
					var front=0
					var back=0
					for ray in caps[origin][1]:
						if ray.x>-.072:front+=1
						if ray.y<-.078:back+=1
					t.check(mini(front,back)>W*H/3 and new_gap[1].x>front*.91 and new_gap[1].y>back*.91,"both panels sampled "+title)
					t.check(minf(new_gap[0].x,new_gap[0].y)>.25,"positive clearance in mm "+title)
	print("RESULT ",t.count," checks, ",t.errors," failures")
	quit(int(t.errors!=0))
