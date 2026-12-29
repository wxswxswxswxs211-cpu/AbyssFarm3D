extends SceneTree
const Beard=preload("res://chin.gd")
const Head=preload("res://visage.gd")
var total=0
var failed=0
func test(ok,title):
	total+=1
	if not ok:failed+=1
	print("PASS  " if ok else "FAIL  ",title)

func _initialize():
	var root_offset=Vector3(.0,1.634,-.076)
	var layer=Beard.new()
	layer.fit(root_offset)
	test(Beard.atlas().get_width()==1024,"1024 linear root and strand map")
	for family in 2:
		var heads=Beard.pattern(family)
		print("ROOTS ",family," ",heads.size())
		test(heads.size()>=800 and heads.size()<=1600,"coverage budget "+str(family))
		for j in range(0,5):
			var shape=j*.25
			var label=" "+str(family)+"/"+str(j)
			layer.renew(1,0.,shape,family,1)
			test(layer.mesh==null,"thin hairs stay on skin"+label)
			layer.renew(2,0.,shape,family,1)
			var cards=layer.mesh
			if not cards:
				test(false,"long cut has no cards"+label)
				continue
			var count=layer.root_count
			var face=cards.surface_get_arrays(0)
			var v=face[Mesh.ARRAY_VERTEX]
			var uv=face[Mesh.ARRAY_TEX_UV]
			var cells=true
			var gap=.0
			var max_width=.0
			for i in count:
				var p=i*6
				var centre=root_offset+(v[p]+v[p+1])*.5
				var measured=heads[i][0]+heads[i][2]*shape
				gap=maxf(gap,centre.distance_to(measured))
				max_width=maxf(max_width,v[p+1].distance_to(v[p]))
				for k in range(p,p+6):
					if (uv[k]*8.).floor()!=(uv[p]*8.).floor():cells=false
			test(v.size()==count*6 and face[Mesh.ARRAY_INDEX].size()==count*12 and cells,"two curved segments in one atlas region"+label)
			test(gap<=.00015 and max_width<.006,"roots on jaw and cheeks"+label+" "+str(gap*1000.))
			layer.renew(2,1.,shape,family,1)
			test(cards==layer.mesh,"no frame by frame rebuild"+label)
			var short_reach=layer.max_reach
			layer.renew(3,259200.,shape,family,1)
			print("LOWEST ",layer.min_height," FIBRE ",short_reach," to ",layer.max_reach)
			test(layer.min_height>1.481 and short_reach<.012 and layer.max_reach>.016 and layer.max_reach<=.045,"aged length bounds"+label)
			layer.renew(0,0.,shape,family,1)
			test(layer.mesh==null,"no stale beard after shaving"+label)
	layer.free()
	print("RESULT ",total," checks, ",failed," failures")
	quit(int(failed>0))
