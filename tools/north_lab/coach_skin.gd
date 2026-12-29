extends RefCounted
# Cut the original textured door and window out of the fixed body in road
# coordinates. Reuse the shared UV/normal clipper used for the two lids.
const Coach=preload("res://wagon_body.gd")
# x at hinge, front seam, rear seam, sill, belt, rain gutter,
# leading / trailing window slopes, wheel arch bevel, minimum X.
const CUTS={
	"car":[[.988,-.798,.114,.378,.974,1.435,.84,.034,.0,.594],[.984,.151,.994,.378,.98,1.42,.01,.47,.29,.603]],
	"quay_renault":[[.876,-.914,.054,.385,.959,1.416,.98,.0,.0,.545],[.866,.086,.976,.378,.948,1.402,.0,.65,.278,.557]],
	"quay_bmw":[[.868,-.796,.566,.326,.874,1.262,1.18,.18,.0,.54]],
	"quay_porsche":[[.796,-.742,.586,.311,.839,1.227,1.01,.27,.0,.462]]
}
var library={}
var areas={}

func pin(row,side):
	return Vector3(row[0]*side,row[4]-.165,row[1])

func slope(normal,bound):
	return Plane(normal.normalized(),bound/normal.length())

func edges(row,side):
	var cuts=[Plane(Vector3.RIGHT*side,row[9]),Plane(Vector3.UP,row[3]),Plane(Vector3.DOWN,-row[5]),
		Plane(Vector3.BACK,row[1]),Plane(Vector3.FORWARD,-row[2])]
	if row[6]>.001:cuts.append(slope(Vector3(0.,-row[6],1.),row[1]-row[6]*row[4]))
	if row[7]>.001:cuts.append(slope(Vector3(0.,-row[7],-1.),-row[2]-row[7]*row[4]))
	if row[8]>.001:cuts.append(slope(Vector3(0.,.83,-1.),.83*row[3]-row[2]+row[8]))
	return cuts

func bake(clip,id,base):
	var array=base.surface_get_arrays(0)
	var points=array[Mesh.ARRAY_VERTEX]
	var normals=array[Mesh.ARRAY_NORMAL]
	var uvs=array[Mesh.ARRAY_TEX_UV]
	var order=array[Mesh.ARRAY_INDEX] if array[Mesh.ARRAY_INDEX] else range(points.size())
	var corners=[]
	for i in points.size():corners.append([points[i],normals[i],uvs[i]])
	var plans=[]
	var batches=[SurfaceTool.new()]
	var areas_before=0.
	var areas_after=0.
	for cut in CUTS[id]:
		for side in [-1.,1.]:
			plans.append([edges(cut,side),pin(cut,side),cut,side])
			batches.append(SurfaceTool.new())
	for surface in batches:surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(0,order.size(),3):
		var a=corners[order[i]]
		var b=corners[order[i+1]]
		var c=corners[order[i+2]]
		areas_before+=(b[0]-a[0]).cross(c[0]-a[0]).length()*.5
		var left=[[a,b,c]]
		var low=a[0].min(b[0]).min(c[0])
		var high=a[0].max(b[0]).max(c[0])
		# Don't split the floor and broad underbody sheets between axles.
		if high.y>.32 and low.y<1.44 and not (high.x-low.x>1.146 and high.y<.816):
			for j in plans.size():
				var plan=plans[j]
				var row=plan[2]
				if low.z>row[2] or high.z<row[1] or (high.x if plan[3]>0. else -low.x)<row[9]:continue
				var scraps=[]
				for polygon in left:
					areas_after+=clip.add_face(batches[1+j],clip.divide(polygon,plan[0],scraps),plan[1])
				left=scraps
				if left.is_empty():break
		for polygon in left:areas_after+=clip.add_face(batches[0],polygon,Vector3.ZERO)
	var model=[]
	for batch in batches:
		batch.index();model.append(batch.commit())
	areas[id]=Vector2(areas_before,areas_after)
	return model

func return_edges(door,trim,side):
	# Fill the cut edge between the UV shell and the back face. Merge
	# duplicate UV seam positions before counting unpaired edges.
	var ar=door.mesh.surface_get_arrays(0)
	var pts=ar[Mesh.ARRAY_VERTEX]
	var order=ar[Mesh.ARRAY_INDEX] if ar[Mesh.ARRAY_INDEX] else range(pts.size())
	var keys={}
	var rim={}
	for i in range(0,order.size(),3):
		for j in 3:
			var a=pts[order[i+j]]
			var b=pts[order[i+(j+1)%3]]
			var u=Vector3i((a*10000.).round())
			var v=Vector3i((b*10000.).round())
			if u==v:continue
			if not keys.has(u):keys[u]=keys.size()
			if not keys.has(v):keys[v]=keys.size()
			var key=Vector2i(mini(keys[u],keys[v]),maxi(keys[u],keys[v]))
			if rim.has(key):rim.erase(key)
			else:rim[key]=[a,b]
	var inset=Vector3(-.041*side,0.,0.)
	for edge in rim.values():
		var a=edge[0]
		var b=edge[1]
		if absf(a.direction_to(b).x)<.998:
			trim.quad(a,b,b+inset,a+inset,"494747",1)

func facing(door,side,row,zone):
	var trim=Coach.new()
	trim.materials(zone)
	var liner=trim.section(door,"Hem",Vector3.ZERO)
	return_edges(door,trim,side)
	var width=row[2]-row[1]
	var u=Vector3(-.073*side,.084,width*.42)
	var walnut=row[0]>.951
	var depth=.469 if width<1. else .658
	trim.block(u-Vector3.UP*.121,Vector3(.037,.205,depth),"59483c" if walnut else "37383a")
	trim.block(u+Vector3(0.,-.023,.006),Vector3(.042,.029,depth),"8c6a52" if walnut else "717270")
	trim.block(u+Vector3(-.03*side,-.142,.016),Vector3(.095,.044,depth*.84),trim.BLACK)
	trim.block(u+Vector3(-.014*side,-.072,-.104),Vector3(.032,.052,.118),trim.SEAL)
	trim.block(u+Vector3(-.036*side,-.069,-.091),Vector3(.012,.019,.078),"a8a8a2")
	trim.finish(liner)

func fit(fleet,car):
	if car.has("leaves"):return
	fleet.ensure_rig(car)
	var id=car.model
	var metal=car.rig.get_node("Fixed")
	if not library.has(id):library[id]=bake(fleet.skin,id,metal.mesh)
	var shell=library[id]
	car.unbroken=metal.mesh
	car.split=shell[0]
	car.leaves=[]
	car.swing=[]
	for row in CUTS[id]:
		for side in [-1.,1.]:
			var index=car.leaves.size()
			var door=fleet.skin.part(car.rig,"PassengerDoor"+str(index),shell[1+index],pin(row,side))
			door.material_override=metal.material_override
			var inside=fleet.skin.part(door,"Liner",door.mesh,Vector3(-.041*side,0.,0.))
			var felt=car.zone.coating("313133","enamel").duplicate()
			felt.cull_mode=BaseMaterial3D.CULL_FRONT
			felt.uv1_world_triplanar=false
			inside.material_override=felt
			if shell.size()<=index+1+CUTS[id].size()*2:
				facing(door,side,row,car.zone)
				shell.append(door.get_node("Hem").mesh)
			else:fleet.skin.part(door,"Hem",shell[index+1+CUTS[id].size()*2])
			door.hide()
			car.leaves.append(door);car.swing.append(0.)
	var last=1+CUTS[id].size()*4
	if shell.size()<=last:
		car.seating=interior(car)
		shell.append(car.seating.mesh)
	else:
		car.seating=fleet.skin.part(car.rig,"Seats",shell[last])
		car.seating.hide()

func interior(car):
	var trim=Coach.new()
	trim.materials(car.zone)
	var shell=trim.section(car.rig,"Seats",Vector3.ZERO)
	var rows=CUTS[car.model]
	var width=rows[0][0]
	var top=rows[0][5]-.058
	var base=rows[0][3]
	var seatmat="554b43" if car.model=="car" else "3b4041"
	trim.block(Vector3(0.,base-.018,.029),Vector3(width*1.79,.052,2.35),trim.BLACK)
	trim.block(Vector3(0.,.669,rows[0][1]-.067),Vector3(1.421,.297,.252),trim.SEAL)
	trim.block(Vector3(0.,base+.115,.091),Vector3(.18,.23,1.368),trim.BLACK)
	for side in [-1.,1.]:
		for i in rows.size():
			var row=rows[i]
			var z=lerpf(row[1],row[2],.62)
			var x=.435*side
			var y=base+.143
			var h=(top-y)*.59
			trim.block(Vector3(x,y,z),Vector3(.558,.133,.482),seatmat)
			trim.block(Vector3(x,y+h*.51,z+.216),Vector3(.548,h,.108),seatmat,Basis(Vector3.RIGHT,.132))
			for a in [-1.,1.]:
				trim.block(Vector3(x+a*.234,y+h*.494,z+.148),Vector3(.08,h*.89,.114),trim.BLACK,Basis(Vector3.RIGHT,.14))
				trim.bar(Vector3(x+a*.088,y+h,z+.249),Vector3(x+a*.088,y+h+.12,z+.25),.017,trim.EDGE)
			for seam in [-.148,.148]:
				trim.bar(Vector3(x+seam,y+.028,z+.135),Vector3(x+seam,y+h-.028,z+.226),.011,"8b8174")
				trim.bar(Vector3(x+seam,y+.068,z+.106),Vector3(x+seam,y+.068,z-.223),.009,"877c71")
			trim.block(Vector3(x,y+h+.108,z+.253),Vector3(.324,.172,.118),seatmat,Basis(Vector3.RIGHT,.115))
			trim.block(Vector3(side*(width-.057),base-.017,(row[1]+row[2])*.5),Vector3(.106,.046,row[2]-row[1]),trim.SEAL)
	for i in 12:
		var hub=Vector3(-.431,.768,rows[0][1]+.166)
		var a=TAU*i/12.
		var b=a+TAU/12.
		trim.bar(hub+Vector3(cos(a),sin(a),.27*sin(a))*.15,hub+Vector3(cos(b),sin(b),.27*sin(b))*.15,.021,trim.BLACK)
	trim.finish(shell)
	shell.hide()
	return shell

func show(car,active):
	var fixed=car.rig.get_node("Fixed")
	fixed.mesh=car.split if active else car.unbroken
	car.seating.visible=active
	for door in car.leaves:door.visible=active
