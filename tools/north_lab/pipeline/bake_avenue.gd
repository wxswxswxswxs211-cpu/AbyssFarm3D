extends SceneTree
const Rack=preload("res://street_rack.gd")
const Fit=preload("res://fever_fit.gd")
func _initialize():
	call_deferred("run")

func run():
	var dest=OS.get_environment("NORTH_QA_PROOF")
	if not dest or not "--avenue-icons" in OS.get_cmdline_user_args() or DisplayServer.get_name()=="headless":quit(2);return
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
	var records=[]
	var specials="--encore" in OS.get_cmdline_user_args()
	for which in (range(Rack.Street.DAILY,Rack.Street.LOOKS.size()) if specials else range(Rack.Street.DAILY)):
		for slot in ["top","legs","feet"]:
			if slot=="feet" and which>1:continue
			records.append([which,slot])
	for entry in records:
		var which=entry[0];var slot=entry[1]
		var u=Rack.title(which,slot)
		var row=MeshInstance3D.new()
		stage.add_child(row)
		row.mesh=Rack.press(cache,which,slot)
		row.material_override=Rack.finish(cache,which,slot,Color(Rack.Street.LOOKS[which][4]))
		var a=row.mesh.surface_get_arrays(0)
		var box=row.mesh.get_aabb()
		var eye=Vector3(.31,1.92,.85) if slot!="feet" else Vector3(1.199,.96,1.48)
		camera.look_at_from_position(box.get_center()+eye,box.get_center(),Vector3.UP)
		var span=.0
		for pt in a[Mesh.ARRAY_VERTEX]:
			var q=camera.to_local(pt)
			span=maxf(span,maxf(absf(q.x),absf(q.y)))
		camera.size=2.24*span
		for i in 5:await process_frame
		await RenderingServer.frame_post_draw
		var image=stage.get_texture().get_image()
		image.fix_alpha_edges()
		image.resize(144,144,Image.INTERPOLATE_LANCZOS)
		var rc=image.save_png(dest.path_join(u+".png"))
		print("PASS ",u," ",image.get_used_rect())
		if rc!=OK or image.get_used_rect().size.y<30:quit(1);return
		row.free()
	stage.free()
	await process_frame
	print("RESULT ",records.size()," checks, 0 failures")
	quit(0)
