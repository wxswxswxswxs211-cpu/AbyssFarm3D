extends SceneTree
const Gear=preload("res://issued_kit.gd")
const Fit=preload("res://fever_fit.gd")
func _initialize():
	call_deferred("run")

func run():
	var dest=OS.get_environment("NORTH_QA_PROOF")
	if not dest or not "--issued-icons" in OS.get_cmdline_user_args() or DisplayServer.get_name()=="headless":quit(2);return
	var stage=SubViewport.new()
	stage.own_world_3d=true
	stage.transparent_bg=true
	stage.msaa_3d=Viewport.MSAA_4X
	stage.size=Vector2i(512,512)
	stage.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(stage)
	var camera=Camera3D.new()
	stage.add_child(camera)
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	preload("res://north_light.gd").studio(stage,camera)
	var cache={}
	Fit.library(cache,false)
	var bank=Gear.shapes(cache,false)
	for u in ["patrol","plates","service","kevlar","trail","toque","daypack","bib"]:
		var row=MeshInstance3D.new()
		stage.add_child(row)
		var a=bank.parts[u+"0"].surface_get_arrays(0)
		a[Mesh.ARRAY_BONES]=null;a[Mesh.ARRAY_WEIGHTS]=null
		row.mesh=ArrayMesh.new()
		row.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
		var mat=ShaderMaterial.new()
		row.material_override=mat
		mat.shader=cache.tailoring[3]
		var job=2 if u in ["patrol","service"] else 8 if u in ["plates","kevlar"] else 9 if u in ["trail","daypack"] else 10
		Gear.tune(mat,job,Color(["344863","555b42","475667","c6c2b1"][[2,8,9,10].find(job)]),.417,false)
		mat.set_shader_parameter("scavenged",true)
		var box=row.mesh.get_aabb()
		var soft=u in ["patrol","plates","daypack","bib"]
		var eye=Vector3(.76,.39,1.63) if soft else Vector3(.98,.77,1.31)
		if u=="daypack":eye.z*=-1.
		camera.look_at_from_position(box.get_center()+eye,box.get_center(),Vector3.UP)
		var span=.0
		for pt in a[Mesh.ARRAY_VERTEX]:
			var q=camera.to_local(pt)
			span=maxf(span,maxf(absf(q.x),absf(q.y)))
		camera.size=2.09*span
		for i in 5:await process_frame
		await RenderingServer.frame_post_draw
		var image=stage.get_texture().get_image()
		image.fix_alpha_edges()
		image.resize(144,144,Image.INTERPOLATE_LANCZOS)
		var rc=image.save_png(dest.path_join("item_issued_"+u+".png"))
		print("PASS ",u," ",image.get_used_rect())
		if rc!=OK or image.get_used_rect().size.y<30:quit(1);return
		row.free()
	stage.free()
	await process_frame
	print("RESULT 8 checks, 0 failures")
	quit(0)
