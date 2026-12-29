extends SceneTree
# Check the actual compressed index streams, the two articulated shapes
# and the support of the outer contour at 90 viewing angles.
const Comb=preload("res://hair_styles.gd")
const Shape=preload("res://visage.gd")
var t=preload("res://checks.gd").new()
var axes=PackedVector3Array()
var lengths={}
var projections={}
var peak_loss=0.
var failed_id=""

func span(vertices:PackedVector3Array,used:PackedByteArray):
	var bounds=PackedFloat32Array()
	bounds.resize(axes.size())
	bounds.fill(-1000.)
	for i in vertices.size():
		if used.size()>0 and not used[i]:continue
		var point=vertices[i]
		for k in axes.size():
			bounds[k]=maxf(bounds[k],point.dot(axes[k]))
	return bounds

func read_stream(s,indices:PackedInt32Array,count:int,level:int):
	var ok=indices.size()%3==0 and indices.size()<count*8
	var used=PackedByteArray()
	used.resize(count)
	for i in indices:
		if i<0 or i>=count:ok=false;break
		used[i]=1
	for k in range(0,indices.size(),3):
		if indices[k]==indices[k+1] or indices[k+2]==indices[k] or indices[k+1]==indices[k+2]:ok=false;break
	t.check(ok,"index stream "+s+" "+str(level))
	return used

func inspect(id:int):
	var marker="visage_under" if id<0 else "visage_cut"+str(id)
	var model=Shape.read_shape(marker)
	var index=model.get_meta("extras")
	var combo=Comb.lock(id)
	var sections=combo.mesh.get_meta("triangles")
	var rings=[]
	for level in 3:
		rings.append(sections[0][level]+sections[1][level])
		t.check(rings[-1]>0 and (level==0 or rings[-1]<rings[level-1]*.58),"reduced coverage mesh "+marker+" "+str(level))
	lengths[id]=rings
	var samples=[]
	for group in 2:
		var a=model.surface_get_arrays(group)
		var shape=model.surface_get_blend_shape_arrays(group)[0]
		var bind=a[Mesh.ARRAY_VERTEX]
		var posed=shape[Mesh.ARRAY_VERTEX]
		var n=bind.size()
		var label=marker+" "+str(group)
		var valid=model.blend_shape_mode==Mesh.BLEND_SHAPE_MODE_NORMALIZED and posed.size()==n
		for i in n:
			var delta=bind[i].distance_to(posed[i])
			var uv=a[Mesh.ARRAY_TEX_UV2][i]
			if not bind[i].is_finite() or not posed[i].is_finite() or delta>.086:valid=false;break
			if not uv.is_finite() or minf(uv.x,uv.y)<-.001 or maxf(uv.x,uv.y)>1.001:valid=false;break
			if minf(bind[i].y,posed[i].y)<1.08 or maxf(bind[i].y,posed[i].y)>2.02:valid=false;break
		t.check(valid,"paired guides and local coverage UV "+label)
		var bound=combo.mesh.surface_get_arrays(group)
		var actual=bound[Mesh.ARRAY_VERTEX]
		var distant=combo.mesh.surface_get_blend_shape_arrays(group)[0][Mesh.ARRAY_VERTEX]
		var domain=bound[Mesh.ARRAY_TEX_UV]
		var expected=id>=0 and group==0
		var offset_ok=actual.size()==distant.size() and ((actual.size()>n)==expected)
		var book=[]
		for lod in 3:
			var ids=a[Mesh.ARRAY_INDEX]
			if lod>0:
				var entry=index["strand%d%d"%[group,lod]]
				ids=Marshalls.base64_to_raw(entry[1]).decompress(int(entry[0]),FileAccess.COMPRESSION_DEFLATE).to_int32_array()
			var used=read_stream(label,ids,n,lod)
			t.check(ids.size()/3==sections[group][lod],"live counts "+label+" "+str(lod))
			if lod==2 and expected:
				var seen=PackedByteArray()
				seen.resize(n)
				var vertex=n
				for original in ids:
					if seen[original]:continue
					seen[original]=1
					if vertex>=actual.size() or domain[vertex].y<=1. or domain[vertex].y>2.:
						offset_ok=false;break
					if bind[original].distance_to(actual[vertex])>.00002 or posed[original].distance_to(distant[vertex])>.00002:
						offset_ok=false;break
					vertex+=1
				offset_ok=offset_ok and vertex==actual.size()
				print("RETAINED ",id," distinct far points ",actual.size()-n)
			book.append([span(bind,used),span(posed,used)])
		t.check(offset_ok,"projected tip domain and original paired positions "+label)
		samples.append(book)
	projections[id]=samples
	combo.free()

func envelope(id:int,lod:int,sex:int):
	var support=PackedFloat32Array()
	for k in axes.size():
		var high=-100.
		for index in [-1,id]:
			for layer in projections[index]:high=maxf(high,layer[lod][sex][k])
		support.append(high)
	return support

func compare(id:int,sex:int):
	var full=envelope(id,0,sex)
	for layer in [1,2]:
		var label=str(id)+" "+str(sex)+" "+str(layer)
		var lod=envelope(id,layer,sex)
		var difference=.0
		var mean=.0
		for i in axes.size():
			var d=abs(full[i]-lod[i])*1000.
			mean+=d
			difference=maxf(difference,d)
		mean/=axes.size()
		if difference>peak_loss:peak_loss=difference;failed_id=label
		print("CONTOUR ",label," max ",snappedf(difference,.01)," mm mean ",snappedf(mean,.01)," mm")
		t.check(mean<(1.62 if layer==1 else 3.5) and difference<(7.5 if layer==1 else 11.),"combined outer profile "+label)

func _initialize():
	for i in [-1,0,1]:
		for j in [-1,0,1]:
			for k in [-1,0,1]:
				var axis=Vector3(i,j,k)
				if axis!=Vector3.ZERO:axes.append(axis.normalized())
	# Independent projections, separate from the guide generator.
	for j in 64:
		var yaw=TAU*(float(j)+.37)/64.
		var tilt=.69*cos(13.*yaw)-.144
		axes.append(Vector3(sin(yaw)*cos(tilt),sin(tilt),cos(yaw)*cos(tilt)))
	Comb.prepare()
	t.check(Comb.atlas.combed.get_size()==Vector2(2048,1024),"true strand plate")
	for n in range(-1,10):inspect(n)
	for n in 10:
		var profile=[]
		for j in 3:profile.append(lengths[n][j]+lengths[-1][j])
		print("COST ",n," ",profile)
		t.check(profile[0]<27500 and profile[1]<11900 and profile[2]<4200,"total surface budget "+str(n))
		for sex in 2:compare(n,sex)
	print("PEAK ",peak_loss," mm at ",failed_id)
	print("RESULT ",t.count," checks, ",t.errors," failures")
	quit(int(t.errors>0))
