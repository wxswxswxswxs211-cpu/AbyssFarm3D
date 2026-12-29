extends RefCounted
# Mesh operations in metres with the nose along -Z. The imported wheels,
# badges and plate meshes stay on the original nodes. Each entry is
# [half-width, hinge distance, hinge y, far edge, low cut, angle, lip y].
const PROFILE={
	"car":[1.53,[.799,.971,1.091,2.055,.786,1.31,.916],[.824,1.733,1.493,2.24,.552,1.89,.591]],
	"quay_renault":[1.49,[.667,1.029,.988,2.095,.735,1.32,.829],[.629,1.478,1.009,2.122,.812,1.39,.849]],
	"quay_bmw":[1.31,[.525,1.092,.894,1.894,.695,1.31,.722],[.512,1.687,.995,1.994,.86,1.09,.902]],
	"quay_porsche":[1.28,[.387,.858,.852,1.801,.578,1.42,.612],[.411,1.37,.953,1.914,.626,1.56,.612]]
}
const Parts=preload("res://engine_models.gd")
const Wing=preload("res://park_liner.gd")
const CUT_EPS=.000002
var templates={}
var src_areas={}
var split_areas={}

static func sign_at(end):return -1. if end==0 else 1.
static func hinge(id,end):
	var row=PROFILE[id][end+1]
	return Vector3(0.,row[2],sign_at(end)*row[1])

static func box_planes(id,end):
	var s=sign_at(end)
	var row=PROFILE[id][end+1]
	var planes=[Plane(Vector3(0.,0.,s),row[1]),Plane(Vector3.UP,row[4]),Plane(Vector3.RIGHT,-row[0]),Plane(Vector3.LEFT,-row[0]),Plane(Vector3(0.,0.,-s),-row[3])]
	# Leave wheel housings attached to the fenders, below the sloping lid.
	if id=="quay_renault" or id=="quay_bmw":
		var drop=(row[2]-row[6])/(row[3]-row[1])
		planes.append(Plane(Vector3(0.,1.,s*drop).normalized(),hinge(id,end)-Vector3.UP*.076))
	return planes

func add_face(batch,poly,origin):
	var surface_area=0.
	for k in range(1,poly.size()-1):
		var a=poly[0];var b=poly[k];var c=poly[k+1]
		var area=(b[0]-a[0]).cross(c[0]-a[0]).length()*.5
		if area<.00000003:continue
		surface_area+=area
		for q in [a,b,c]:
			batch.set_normal(q[1].normalized())
			batch.set_uv(q[2])
			batch.add_vertex(q[0]-origin)
	return surface_area

# Clip a convex polygon against a sequence of planes. A split vertex is
# shared by the two halves, including interpolated UVs and smooth normals.
func divide(poly,planes,reject):
	for plane in planes:
		if poly.size()<3:return []
		var inside=[];var outside=[];var cut=false
		var a=poly.back();var da=plane.distance_to(a[0])
		if absf(da)<CUT_EPS:da=0.
		for b in poly:
			var db=plane.distance_to(b[0])
			if absf(db)<CUT_EPS:db=0.
			if (da<0. and db>0.) or (da>0. and db<0.):
				var f=da/(da-db)
				var point=[a[0].lerp(b[0],f),a[1].lerp(b[1],f),a[2].lerp(b[2],f)]
				inside.append(point);outside.append(point)
			if db>=0.:inside.append(b)
			if db<=0.:outside.append(b)
			if db<0.:cut=true
			a=b;da=db
		# Coplanar faces belong to one piece only.
		if outside.size()>=3 and cut:reject.append(outside)
		poly=inside
	return poly

func separate(id,model,frame):
	var arrays=model.mesh.surface_get_arrays(0)
	var points=frame*arrays[Mesh.ARRAY_VERTEX]
	var normals=arrays[Mesh.ARRAY_NORMAL]
	var uvs=arrays[Mesh.ARRAY_TEX_UV]
	var ids=arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] else range(points.size())
	var basis=frame.basis.inverse().transposed()
	var v=[]
	for i in points.size():
		v.append([points[i],(basis*normals[i]).normalized(),uvs[i]])
	var groups=[SurfaceTool.new(),SurfaceTool.new(),SurfaceTool.new()]
	for batch in groups:batch.begin(Mesh.PRIMITIVE_TRIANGLES)
	var planes=[box_planes(id,0),box_planes(id,1)]
	var pins=[hinge(id,0),hinge(id,1)]
	var original=0.;var after=0.
	var wing=[Plane(Vector3.BACK,1.76),Plane(Vector3.UP,1.048)]
	for j in range(0,ids.size(),3):
		var triangle=[v[ids[j]],v[ids[j+1]],v[ids[j+2]]]
		original+=(triangle[1][0]-triangle[0][0]).cross(triangle[2][0]-triangle[0][0]).length()*.5
		# Some models have a second, untextured underbody sheet joining
		# the axles. Keep it fixed below the well instead of lifting two
		# overlapping bonnets. Leave the wheel wells and sills in place.
		var a=triangle[0][0];var b=triangle[1][0];var c=triangle[2][0]
		var width=maxf(a.x,maxf(b.x,c.x))-minf(a.x,minf(b.x,c.x))
		var deck=id!="car" and maxf(a.y,maxf(b.y,c.y))<.749 and width>1.422
		if id=="quay_porsche" and width<.001 and absf(a.x)<.01:deck=true
		var left=[triangle]
		if id=="quay_bmw" and maxf(triangle[0][0].z,maxf(triangle[1][0].z,triangle[2][0].z))>1.76:
			left=[]
			after+=add_face(groups[2],divide(triangle,wing,left),pins[1])
		for end in 2:
			if not left:break
			var body=[]
			for face in left:
				var lid=divide(face,planes[end],body)
				if deck:after+=add_face(groups[0],lid,Vector3.UP*.43)
				else:after+=add_face(groups[end+1],lid,pins[end])
			left=body
		for face in left:after+=add_face(groups[0],face,Vector3.ZERO)
	src_areas[id]=original
	split_areas[id]=after
	var pieces=[]
	for batch in groups:
		batch.index()
		pieces.append(batch.commit())
	return pieces

func part(root,label,mesh,pose=Vector3.ZERO):
	var child=MeshInstance3D.new()
	child.name=label
	child.mesh=mesh
	child.position=pose
	root.add_child(child)
	return child

func create_template(zone,id,model,frame):
	var pieces=separate(id,model,frame)
	var lining=[]
	for end in 2:
		var liner=Wing.new()
		lining.append(liner.build(zone,id,end,PROFILE[id][end+1]))
	return [pieces,lining]

func build(zone,entry):
	var root=entry.far
	var id=entry.model
	var rig=Node3D.new()
	rig.name="StreetBody"
	if id=="car":rig.rotation.y=-PI*.5
	rig.scale*=entry.height/PROFILE[id][0]
	root.add_child(rig)
	var source=entry.source
	var frame=rig.global_transform.affine_inverse()*source.global_transform
	if not templates.has(id):templates[id]=create_template(zone,id,source,frame)
	var pack=templates[id]
	var paint=source.get_active_material(0)
	entry.rig=rig
	var base=part(rig,"Fixed",pack[0][0])
	base.material_override=paint
	source.hide()
	for end in 2:
		var pin=hinge(id,end)
		var panel=part(rig,"Nose" if not end else "Tail",pack[0][1+end],pin)
		panel.material_override=paint
		entry.panels.append(panel)
		var under=part(panel,"Backing",panel.mesh,Vector3(0.,-.012,-sign_at(end)*.006))
		var felt=zone.coating("4c4e4d","enamel").duplicate()
		felt.cull_mode=BaseMaterial3D.CULL_FRONT
		felt.uv1_world_triplanar=false
		under.material_override=felt
		var liner=pack[1][end]
		var compartment=part(entry.node,"Well"+str(end),liner[0])
		compartment.transform=entry.frame
		entry.bays.append(compartment)
		part(panel,"Bracing",liner[1],-pin)
		if entry.engine_end==end:
			for i in liner[2].size():
				var item=liner[2][i]
				var block=Parts.piece(zone,item[0])
				block.set_meta("part_index",[0,1,2,4,3][i])
				compartment.add_child(block)
				block.position=item[1];block.scale*=item[2];block.rotation.y=item[3]
		pose(entry,end)

static func bracket(id,end,theta):
	# A short folding hinge raises the back edge before it turns. The
	# coupe also has to clear its raised tail wing and rear window.
	var travel=.013*sin(theta)
	if id=="quay_bmw" and end==1:travel=.082*(1.-cos(theta))+.044*sin(theta)
	return Vector3(0.,.012*sin(theta),sign_at(end)*travel)

func pose(entry,end):
	var theta=entry.angles[end]
	entry.panels[end].position=hinge(entry.model,end)+bracket(entry.model,end,theta)
	entry.panels[end].rotation.x=-sign_at(end)*theta
	entry.bays[end].visible=theta>.001
	entry.detail.lid(end,entry.panels[end].transform)
