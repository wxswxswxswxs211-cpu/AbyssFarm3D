extends MeshInstance3D

# Comb the beard along the jaw line in the neutral head frame. Stubble
# and short beards are paint on the skin. A longer cut grows an apron
# under the lower lip. The upper row tucks into the painted area.
var last=Vector3i(-1,-1,-1)
var rest:Vector3
var brush=SurfaceTool.new()

func fit(origin:Vector3):
	rest=origin
	var dye=StandardMaterial3D.new()
	dye.vertex_color_use_as_albedo=true
	dye.albedo_color=Color("46352d")
	dye.cull_mode=BaseMaterial3D.CULL_DISABLED
	dye.metallic_specular=.104
	dye.roughness=.967
	material_override=dye

func renew(cut:int,age:float,chin:float):
	var wear=clampi(floori(age/14580.),0,17)
	var growth=wear+[0,3,11,23][cut]
	var key=Vector3i(cut,wear,roundi(chin*4.))
	if key==last:return
	last=key
	if growth<10:
		mesh=null
		return
	# Millimetres. The end of a mature full beard sits forward of
	# the shirt collar. Middle and edge bunches taper independently.
	var length=clampf(4.+1.78*(growth-10),4.,53.)
	var strength=clampf(length/28.,.33,1.)
	brush.clear()
	brush.begin(Mesh.PRIMITIVE_TRIANGLES)
	for s in [-1,1]:
		var previous=[]
		for j in 9:
			var u=j/8.
			var arc=sin(u*PI*.5)
			var side=pow(u,2.17)
			var x=s*arc*(57.8-chin*13.)
			var top=1571.+29.*side+8.*arc+chin*9.*arc
			var height=1540.+25.*side+chin*12.*arc
			var z=39.6-31.*arc*arc-39.*side
			var point=length*(1.-.84*pow(u,1.81))+[.0,1.0,-.6,1.8,-1.4,.2,1.6,-.4,.0][j]*strength
			var row=[
				Vector3(x*.94,top,z-4.8),
				Vector3(x*1.017,top-9.,z+3.7+strength),
				Vector3(x*1.048,height+7.-point*.48,z+2.7+strength*4.7),
				Vector3(x*(1.02-.20*strength),height-point,z+3.-arc*8.+length*.12),
				Vector3(x*.74,height-point+4.,z-12.-length*.19),
				Vector3(x*.63,1556.+side*21.,z-21.)
			]
			if j>0:
				var tone=[.83,.95,.88,.78,1.01,.86,.91,.75][j-1]
				for k in range(1,row.size()):
					var value=tone*[.0,.93,1.,.886,.65,.41][k]
					facet(previous[k-1],row[k-1],row[k],value)
					facet(previous[k-1],row[k],previous[k],value*.95)
				if j==8:
					for k in range(2,row.size()):facet(row[0],row[k-1],row[k],.59)
			previous=row
	mesh=brush.commit()

func facet(a:Vector3,b:Vector3,c:Vector3,tone:float):
	var normal=(c-a).cross(b-a).normalized()
	var outward=(a+b+c)/3.-Vector3(0,1571,-19.)
	var flip=normal.dot(outward)<0.
	brush.set_normal(-normal if flip else normal)
	brush.set_color(Color(tone,tone,tone))
	for v in [a,c if flip else b,b if flip else c]:
		brush.add_vertex(v*.001-rest)
