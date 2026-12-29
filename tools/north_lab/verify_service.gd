extends SceneTree
# The fitted engine reuses only the mesh. Check that the baked contact map
# and two-sided badges survive a swap, and test the actual closed bonnet.
const Stock=preload("res://service_stock.gd")
const Art=preload("res://engine_models.gd")
const Body=preload("res://wagon_body.gd")
const Car=preload("res://coach_detail.gd")
const Garage=preload("res://garage_spares.gd")
const Y=Vector3.UP
var bins={}
var t=preload("res://checks.gd").new()

func _initialize():call_deferred("run")

func cell(point):return Vector2i(floori(point.x*16.),floori(point.z*16.))

func prepare_bonnet():
	var part=Car.shapes("quay_estate").Bonnet
	var tris=part[0].get_faces()
	for i in range(0,tris.size(),3):
		var p=tris[i]+Body.HINGES[0]
		var q=tris[i+1]+Body.HINGES[0]
		var r=tris[i+2]+Body.HINGES[0]
		var lo=cell(p.min(q).min(r));var hi=cell(p.max(q).max(r))
		for x in range(lo.x,hi.x+1):
			for z in range(lo.y,hi.y+1):
				var b=Vector2i(x,z)
				if not b in bins:bins[b]=[]
				bins[b].append([p,q,r])
	print("LID ",part[0].get_aabb()," ",part[1]," bins ",bins.size())

func clearance(item,offset,key):
	var gap=10.
	var at=Vector3.ZERO
	var found=0
	var total=0
	for v in item.mesh.surface_get_arrays(0)[0]:
		var p=v+offset
		var b=cell(p)
		total+=1
		if b not in bins:continue
		var cap=20.
		for tri in bins[b]:
			var hit=Geometry3D.ray_intersects_triangle(Vector3(p.x,0.,p.z),Y,tri[0],tri[1],tri[2])
			if hit!=null:cap=minf(cap,hit.y)
		if cap==20.:continue
		found+=1
		if cap-p.y<gap:
			at=p;gap=cap-p.y
	print("BONNET ",key," ",found,"/",total," minimum mm ",snappedf(gap*1000.,.001)," above ",at)
	t.check(found>.98*total and gap>.005,"no part through closed service bonnet "+key)

func stamps(mesh,key):
	var index=Stock.DRIVES.find(key)
	var expected=[Vector2(.25,.5586),Vector2(.75,.5586),Vector2(.25,.6836),Vector2(.75,.6836)][index]
	var a=mesh.surface_get_arrays(0)
	var tex=a[Mesh.ARRAY_TEX_UV]
	var tile=a[Mesh.ARRAY_TEX_UV2]
	var points=a[Mesh.ARRAY_INDEX]
	var found=0
	var wrong=0
	for j in range(0,points.size(),3):
		var label=points[j]
		if floori(tile[label].x)!=27:continue
		var pos=(tex[label]+tex[points[j+1]]+tex[points[j+2]])/3.
		if pos.y<.5 or pos.y>.75:continue
		if absf(pos.x-expected.x)<.101 and absf(pos.y-expected.y)<.026:found+=1
		else:wrong+=1
	t.check(found==(2 if index==0 else 4) and wrong==0,"correct nameplate on each bank "+key)

func run():
	var z=preload("res://district.gd").new()
	root.add_child(z)
	prepare_bonnet()
	var records={}
	var bay=Art.piece(z,"motor_block")
	for id in Stock.PARTS:
		var obj=Art.piece(z,id)
		var spare=Stock.sample(z,id)
		var original=spare.get_node("Body")
		t.check(obj.mesh==original.mesh and obj.mesh.resource_name==id,"identical workshop and mounted mesh "+id)
		t.check(obj.material_override==null and obj.mesh.get_surface_count()==1,"one removable surface "+id)
		var material=obj.mesh.surface_get_material(0)
		var light=material.get_shader_parameter("cavities")
		t.check(light!=null and light.resource_name=="Cabinet_"+id and not records.has(light),"own light field "+id)
		records[light]=true
		t.check(material.get_shader_parameter("dies").get_size()==Vector2(2048.,2048.),"plate sheet "+id)
		if id in Stock.DRIVES:
			bay.mesh=obj.mesh
			t.check(bay.get_active_material(0)==material,"installed surface switches with block "+id)
			stamps(obj.mesh,id)
			clearance(obj,Body.MOUNTS[0],id)
		elif id in ["motor_rad","hoses"]:
			clearance(obj,Body.MOUNTS[1] if id=="motor_rad" else Vector3.ZERO,id)
		elif id in ["carrier","battery","reservoir","plugs"]:
			var slot=["carrier","battery","reservoir","plugs"].find(id)
			clearance(obj,Garage.AUX_AT[slot],id)
		elif id=="motor_wheel":
			var op=preload("res://motor_parts.gd").model(z,3)
			t.check(op.mesh==obj.mesh and op.basis.x.dot(obj.basis.x)<-.9999,"opposite outside faces")
			var r=op.get_aabb()
			t.check(absf(r.size.x-.205)<.004 and absf(r.size.y-.66)<.004 and absf(r.size.z-.66)<.004,"axle and rolling size")
			op.free()
		else:
			var b=obj.get_aabb()
			t.check(absf(b.size.y-(.245 if id=="jug_1" else .317))<.001 and absf(b.position.y)<.0001,"jug sits on foot "+id)
		obj.free();spare.free()
	bay.free()
	z.free()
	print("RESULT ",t.count," checks, ",t.errors," failures")
	quit(1 if t.errors else 0)
