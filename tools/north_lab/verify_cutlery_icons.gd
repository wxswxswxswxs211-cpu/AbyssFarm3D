extends SceneTree
# Orthographic study of actual in-world inventory assets. Kept out of release.
const Pantry=preload("res://pantry.gd")
const Blades=preload("res://hand_tools.gd")
const OBJECTS=["lighter","flip","opener","tin0","tin3","tin6","cleaver","paring","hunter","folding","lug","glass","soda","soda_pine"]
var t=preload("res://checks.gd").new()
var camera:Camera3D
var booth:SubViewport
var world
var stage:Node3D
var folder=""
var prefix=""

func _initialize():call_deferred("run")

func prepare():
	world=preload("res://district.gd").new()
	root.add_child(world)
	Pantry.new().build(world)
	Blades.new().build(world)
	preload("res://drink_art.gd").new().build(world)
	booth=SubViewport.new()
	booth.size=Vector2i(512,512)
	booth.transparent_bg=true
	booth.own_world_3d=true
	booth.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(booth)
	camera=Camera3D.new()
	booth.add_child(camera)
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.environment=Environment.new()
	var env=camera.environment
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("e2eff9")
	env.ambient_light_energy=.708
	for angle in [Vector3(-37.,25.,.0),Vector3(-29.,-138.,.0)]:
		var lamp=DirectionalLight3D.new()
		booth.add_child(lamp)
		lamp.rotation_degrees=angle
		lamp.light_color=Color("ffe5ce") if angle.y>0 else Color("c9e1fb")
		lamp.light_energy=1.314 if angle.y>0 else 1.45
	stage=Node3D.new()
	booth.add_child(stage)

const MM=[
	Vector3(32,76,17),Vector3(80,87,17),Vector3(149,56,44),
	Vector3(120,91,120),Vector3(120,91,120),Vector3(120,91,120),
	Vector3(94,297,27),Vector3(28,189,21),Vector3(55,276,30),Vector3(32,204,23),Vector3(141,517,40),
	Vector3(78,267,78),Vector3(66,127,66),Vector3(66,127,66)]
var shared
var seen={}
func geometry(key,meshes,volume,count,tris):
	t.check((volume.size*1000.).distance_to(MM[OBJECTS.find(key)])<1.3 and volume.position.y>=-.0261,"scale and origin "+key)
	t.check(count<=4 and tris<5200,"surface budget "+key)
	var ok=true
	var art=true
	var plated=false
	for inst in meshes:
		var mesh=inst.mesh
		var mat=mesh.surface_get_material(0)
		if not mat or not mat.albedo_texture or not mat.albedo_texture.get_image().has_mipmaps():art=false
		if mat and mat.resource_name=="Galley":
			plated=true
			if not shared:shared=mat
			if not mat.normal_texture or mat.normal_texture!=shared.normal_texture or mat.roughness_texture!=mat.normal_texture or mat.metallic_texture!=mat.normal_texture:art=false
		var a=mesh.surface_get_arrays(0)
		var vertices=a[Mesh.ARRAY_VERTEX]
		var idx=a[Mesh.ARRAY_INDEX]
		var uv=a[Mesh.ARRAY_TEX_UV]
		var normals=a[Mesh.ARRAY_NORMAL]
		var tangents=a[Mesh.ARRAY_TANGENT]
		if not idx or idx.size()%3!=0 or uv.size()!=vertices.size() or tangents.size()!=vertices.size()*4:ok=false
		for i in vertices.size():
			var frame=Vector3(tangents[4*i],tangents[4*i+1],tangents[4*i+2])
			if not vertices[i].is_finite() or not normals[i].is_normalized() or not uv[i].is_finite() or not (frame.is_finite() and frame.length_squared()>.8):ok=false
			if uv[i].x<-.0001 or uv[i].x>1.0001 or uv[i].y<-.0001 or uv[i].y>1.0001:ok=false
		for i in range(0,idx.size(),3):
			var x=vertices[idx[i]]
			var y=vertices[idx[i+1]]
			var z=vertices[idx[i+2]]
			if (z-x).cross(y-x).length_squared()<1.e-19:ok=false
		if inst.name=="Body" and key.begins_with("tin"):
			var foil=inst.get_active_material(0)
			if foil is ShaderMaterial:
				var sheet=foil.get_shader_parameter("dies")
				var cell=foil.get_shader_parameter("product")
				if sheet and sheet.get_size()==Vector2(2048,2608) and sheet.get_image().has_mipmaps() and cell in [20.,21.,22.]:
					seen[key]=cell
	t.check(ok,"nondegenerate mesh and finite tangent frames "+key)
	t.check(plated and art,"shared metal, normal, roughness and mipmaps "+key)

func test_item(key):
	var item=world.make_asset(key)
	stage.add_child(item)
	var volume=world.bounds(stage)
	var meshes=item.find_children("*","MeshInstance3D",true,false)
	var count=0
	var tris=0
	for m in meshes:
		count+=m.mesh.get_surface_count()
		for i in m.mesh.get_surface_count():
			var arrays=m.mesh.surface_get_arrays(i)
			var idx=arrays[Mesh.ARRAY_INDEX]
			tris+=idx.size()/3 if idx and idx.size()>0 else arrays[Mesh.ARRAY_VERTEX].size()/3
	if prefix=="set_":geometry(key,meshes,volume,count,tris)
	print("SHAPE ",key," ",count," ",tris," ",volume)
	var rotation=Vector3(.207,-.36,-.686)
	if key in ["lighter","flip"]:rotation=Vector3(.216,-.28,-.16)
	if key.begins_with("tin"):rotation=Vector3(.35,.13,.0)
	if key in ["soda","soda_pine","glass"]:rotation=Vector3(.29,.17,-.15)
	if key=="opener":rotation=Vector3(.43,-.19,.647)
	item.rotation_order=EULER_ORDER_ZXY
	item.rotation=rotation
	await snap(key,item,true)
	if key.begins_with("tin"):
		var lid=item.find_child("Seal",true,false)
		t.check(lid!=null and lid.position.distance_to(Vector3(0,.09,-.058))<.0001,"hinge "+key)
		Pantry.state(item,false,true)
		lid.rotation.x=-2.19
		item.rotation=Vector3(.77,-.51,.0)
		await snap("open_"+key,item,false)
	if key in ["flip","opener","paring"]:
		item.rotation=rotation+Vector3(.0,PI,.0)
		await snap("back_"+key,item,false)
	item.free()

func snap(key,item,icon):
	var bound=world.bounds(stage)
	var centre=bound.get_center()
	camera.size=maxf(bound.size.x,bound.size.y)*1.1
	camera.look_at_from_position(centre+Vector3(.0,.0,1.346),centre)
	for i in 3:await process_frame
	await RenderingServer.frame_post_draw
	var card=booth.get_texture().get_image()
	var ready=card.save_png(folder+"/"+prefix+key+".png")==OK
	var rect=card.get_used_rect()
	t.check(ready and rect.size.x>82 and rect.size.y>75 and rect.position.x>=5 and rect.end.x<=507 and rect.position.y>=5 and rect.end.y<=507,"cutlery study "+key)
	if icon and prefix=="set_":
		card.resize(72,72,Image.INTERPOLATE_LANCZOS)
		card.fix_alpha_edges()
		t.check(card.save_png(folder+"/item_"+key+".png")==OK,"inventory render "+key)

func run():
	folder=OS.get_environment("NORTH_QA_PROOF")
	if not folder or DisplayServer.get_name()=="headless":quit(2);return
	prefix="was_" if OS.get_cmdline_user_args().has("--before") else "set_"
	prepare()
	for key in OBJECTS:await test_item(key)
	if prefix=="set_":
		t.check(seen.size()==3 and seen.tin0<seen.tin3 and seen.tin3<seen.tin6,"separate recipe prints")
	t.check(t.count==(94 if prefix=="set_" else 23),"complete set")
	booth.queue_free()
	world.queue_free()
	await process_frame
	print("RESULT ",t.count," checks, ",t.errors," failures")
	quit(1 if t.errors else 0)
