extends RefCounted

# Transmission towers remain in the valley. The surrounding ridges are
# now part of the walkable height field instead of an enclosing screen.
static func build(z):
	var steel=[]
	var cable=[]
	for x in [-37.,37.]:
		for n in 8:
			var p=Vector3(x,0.,-28.+n*35.)
			tower(steel,p)
			if n==7:continue
			for h in [12.,16.]:
				for side in [-1.,1.]:
					var start=p+Vector3(side*(5.1 if h==12. else 4.1),h-.6,0.)
					var prev=start
					for j in range(1,13):
						var t=j/12.
						var end=start+Vector3(0.,-6.8*t*(1.-t),35.*t)
						bar(cable,prev,end,.067)
						prev=end
	batch(z,steel,z.surf("6f4433","steel"))
	batch(z,cable,z.surf("272825"))

static func bar(list,a,b,width):
	var delta=b-a
	var up=Vector3.UP if absf(delta.normalized().y)<.99 else Vector3.RIGHT
	var basis=Basis.looking_at(delta,up)*Basis.from_scale(Vector3(width,width,delta.length()))
	list.append(Transform3D(basis,(a+b)*.5))

static func tower(list,p):
	var corners=[Vector3(1,0,1),Vector3(-1,0,1),Vector3(-1,0,-1),Vector3(1,0,-1)]
	var widths=[2.2,1.65,1.12,.86,.76,.11]
	for i in 5:
		var a=p+Vector3.UP*4.*i
		var b=a+Vector3.UP*4.
		for j in 4:
			var u=corners[j]
			var v=corners[(j+1)%4]
			bar(list,a+u*widths[i],b+u*widths[i+1],.18)
			bar(list,a+u*widths[i],a+v*widths[i],.135)
			bar(list,a+u*widths[i],b+v*widths[i+1],.087)
			bar(list,a+v*widths[i],b+u*widths[i+1],.087)
	for h in [12.,16.]:
		for s in [-1.,1.]:
			var tip=p+Vector3((5.1 if h==12. else 4.1)*s,h,0.)
			for k in [-1.,1.]:
				var a=p+Vector3(.8*s,h,.72*k)
				bar(list,a,tip,.164)
				bar(list,a+Vector3.UP*1.12,tip,.122)
				bar(list,a+Vector3.UP*1.12,a.lerp(tip,.5),.084)
			bar(list,tip,tip-Vector3.UP*.62,.105)
			for i in 4:bar(list,tip-Vector3.UP*(.16+i*.115),tip-Vector3.UP*(.22+i*.115),.25)

static func batch(z,list,material):
	var cluster=MultiMeshInstance3D.new()
	cluster.layers|=preload("res://impacts.gd").SURFACE_LAYER
	var group=MultiMesh.new()
	group.transform_format=MultiMesh.TRANSFORM_3D
	group.mesh=BoxMesh.new()
	group.instance_count=list.size()
	for i in list.size():group.set_instance_transform(i,list[i])
	cluster.multimesh=group
	cluster.material_override=material
	cluster.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	z.add_child(cluster)
