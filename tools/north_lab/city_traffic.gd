extends RefCounted
# When a street car is closed, its panels can be drawn in a single opaque
# pass plus one glass pass. Preserve the body, tyres and all original joints
# for aiming and short-range use. Never merge a car with a replaced part.
const Levels=preload("res://detail_levels.gd")
const SEDANS="res://finishes/closed_traffic.bin"
static var cache={}
static var library={}
static var penumbra:ShaderMaterial

static func revision(car):
	var src="res://art/press_"+car.kind
	return [FileAccess.get_sha256(src+".glb"),FileAccess.get_sha256(src+"_levels.txt"),str(car.profile),str(car.layout.axles)]

static func from_disk(car):
	if library.is_empty() and FileAccess.file_exists(SEDANS):
		var f=FileAccess.open_compressed(SEDANS,FileAccess.READ,FileAccess.COMPRESSION_ZSTD)
		if f:
			var baked=f.get_var(false)
			if baked is Dictionary:library=baked
			f.close()
	if not library.has(car.kind):return null
	var packet=library[car.kind]
	if packet.size()<2 or packet[0]!=revision(car):return null
	var mesh=ArrayMesh.new()
	for i in range(1,packet.size()):
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,packet[i])
		mesh.surface_set_material(i-1,car.paint if i==1 else car.glass)
	# Cache holds the mesh. Do not retain a second copy of its vertex data.
	library[car.kind]=[packet[0]]
	return mesh

static func reduce(car):
	var key=car.kind
	if cache.has(key):return cache[key]
	var ready=from_disk(car)
	if not ready:ready=combine(car)
	cache[key]=ready
	return ready

static func combine(car):
	var key=car.kind
	var steps=Levels.new()
	steps.load_for("press_"+key)
	var paint=SurfaceTool.new()
	var glass=SurfaceTool.new()
	var glass_count=0
	for element in car.find_children("*","MeshInstance3D",true,false):
		var n=String(element.name)
		if n in ["Speed","Tacho","Propeller"] or n.begins_with("Caliper"):continue
		var pane=n.ends_with("_Glass")
		var pose=element.transform
		var parent=element.get_parent()
		while parent!=car:
			pose=parent.transform*pose
			parent=parent.get_parent()
		var mesh=element.mesh
		var id="Wheel" if n.begins_with("Wheel") else n
		var rows=steps.entries.get(id,[])
		if rows:
			var last=rows[-1]
			var count=int(last[0])
			var indices=Marshalls.base64_to_raw(last[1]).decompress(count*4,FileAccess.COMPRESSION_DEFLATE).to_int32_array()
			if indices.size()==count:
				var a=mesh.surface_get_arrays(0)
				a[Mesh.ARRAY_INDEX]=indices
				mesh=ArrayMesh.new()
				mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
		if pane:
			glass.append_from(mesh,0,pose)
			glass_count+=1
		else:paint.append_from(mesh,0,pose)
	paint.deindex()
	paint.index()
	var solid=paint.commit()
	solid.surface_set_material(0,car.paint)
	if glass_count>0:
		glass.deindex()
		glass.index()
		glass.commit(solid)
		solid.surface_set_material(1,car.glass)
	return solid

static func enable(shell):
	var detail=shell.detail
	var far=MeshInstance3D.new()
	far.name="ClosedStreetCar"
	far.mesh=reduce(detail)
	shell.body.add_child(far)
	far.layers|=detail.IMPACT
	far.set_instance_shader_parameter("lacquer",detail.dye)
	far.set_instance_shader_parameter("signals",detail.indicators)
	far.visible=not detail.close
	detail.far.append(far)
	detail.focus()

static func release(detail):
	if not detail.far:return
	for item in detail.far:item.free()
	detail.far.clear()
	detail.focus()

static func shade(shell):
	var d=shell.entry.layout
	if d.category=="boat":return
	if not penumbra:
		penumbra=ShaderMaterial.new()
		penumbra.shader=Shader.new()
		penumbra.shader.code=FileAccess.get_file_as_string("res://tread_contact.gdshader")
		penumbra.render_priority=-16
	var q=MeshInstance3D.new()
	q.name="Underbody"
	var plane=PlaneMesh.new()
	plane.size=Vector2(d.size.x+1.,d.size.z+.82)
	q.mesh=plane
	q.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	q.material_override=penumbra
	q.position=Vector3.UP*.028
	q.visibility_range_end=79.
	var size=Vector2(d.size.x*.47,d.size.z*.483)
	if d.category=="bike":size.x*=.54
	q.set_instance_shader_parameter("chassis",size)
	q.set_instance_shader_parameter("rails",Vector3(d.profile[0],d.axles[0],d.axles[-1]))
	shell.body.add_child(q)
	shell.entry.contact=q
