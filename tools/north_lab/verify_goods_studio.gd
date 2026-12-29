extends SceneTree
const Pantry=preload("res://pantry.gd")
const Set=preload("res://field_kit.gd")
const Tailor=preload("res://tailor_mesh.gd")
var folder=OS.get_environment("NORTH_QA_PROOF")
var z=preload("res://district.gd").new()
func _initialize():call_deferred("run")
const BENCH=["lighter","flip","opener","paring","cleaver","folding","hunter","lug","Flashlight","scissors","utility","tool_fire_axe","tool_baseball_bat","hengdao"]
const LARDER=["tin0","tin3","tin6","glass","soda","soda_pine","pet","flask","apple","pear","prune","plum","venison","logpiece","pole","skewer","spit","supper"]
const OUTFIT=["MedKit_Gdt","PillBottle_Gdt","gauze","chart","watchcap","GasMask","mitts","fold_red","fold_green","fold_blue","fold_pants","sneakers","boots","wraps","ruck","dispatch_11","fold_tee","fold_winter","mitt_linen"]
const TAILORED=["mitt_linen","watchcap","GasMask","mitts","boots","sneakers","ruck"]
const SERVICE=preload("res://service_stock.gd")
const PARTS=["jug_1","jug_2","motor_block","motor_rad","motor_wheel","v6","v8","v12","carrier","battery","reservoir","plugs"]
func pose(key):
	if key=="motor_wheel":return Vector3(.216,-1.124,.07)
	if key=="motor_rad":return Vector3(.274,-.327,.0)
	if key.begins_with("jug"):return Vector3(.31,-.397,.0)
	if key in PARTS:return Vector3(.551,-.729,.0)
	if key=="dispatch_11":return Vector3(.466,.32,-.025)

	if key in ["lighter","flip"]:return Vector3(.216,-.28,-.16)
	if key in ["tin0","tin3","tin6"]:return Vector3(.35,.13,.0)
	if key in ["soda","soda_pine","glass"]:return Vector3(.29,.17,-.15)
	if key=="opener":return Vector3(.43,-.19,.647)
	if key in ["paring","cleaver","folding","hunter","lug","utility","tool_fire_axe","tool_baseball_bat","hengdao"]:return Vector3(.211,-.32,-.95 if key in ["tool_baseball_bat","hengdao"] else -.71)
	if key.begins_with("fold_") or key in ["mitts","mitt_linen"]:return Vector3(1.034,-.211,-.137)
	if key in ["boots","sneakers","wraps"]:return Vector3(.49,.61,-.135)
	if key in Tailor.STOCK:return Vector3(.17,.324,-.024)
	if key=="chart":return Vector3(1.033,PI,-.243)
	if key=="MedKit_Gdt":return Vector3(.621,PI-.42,.0)
	if key=="gauze":return Vector3(.583,PI-.32,.032)
	if key=="venison":return Vector3(.76,.341,.275)
	if key in ["skewer","spit","supper","pole"]:return Vector3(.21,.22,-.873)
	if key=="logpiece":return Vector3(.392,.342,-.966)
	if key=="Flashlight":return Vector3(.834,PI+.211,-.737)
	if key=="scissors":return Vector3(.209,PI+.23,-.422)
	return Vector3(.163,PI-.175,-.153)

# Use the rotated vertices, not the corners of a long empty bounding box.
# A blade needs to read as a blade even to the side of a stock number.
func frame(stage):
	var box=AABB()
	var first=true
	for obj in stage.find_children("*","MeshInstance3D",true,false):
		for i in obj.mesh.get_surface_count():
			for p in obj.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]:
				var v=obj.global_transform*p
				if first:box=AABB(v,Vector3.ZERO);first=false
				else:box=box.expand(v)
	return box

func run():
	if DisplayServer.get_name()=="headless" or not folder:quit(2);return
	root.add_child(z)
	var keys=LARDER.duplicate() if "--larder" in OS.get_cmdline_user_args() else BENCH.duplicate()
	var sel=OS.get_environment("NORTH_SELECT")
	if "--outfit" in OS.get_cmdline_user_args():keys=OUTFIT.duplicate()
	if "--motor" in OS.get_cmdline_user_args():keys=PARTS.duplicate()
	if sel:keys=Array(sel.split(","))
	Pantry.new().build(z)
	Set.new().build(z)
	Tailor.new().build(z)
	preload("res://hand_tools.gd").new().build(z)
	preload("res://drink_art.gd").new().build(z)
	var view=SubViewport.new()
	view.size=Vector2i(512,512)
	view.msaa_3d=Viewport.MSAA_4X
	view.transparent_bg=true
	view.own_world_3d=true
	view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var cam=Camera3D.new()
	view.add_child(cam)
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	cam.far=5.
	cam.environment=Environment.new()
	cam.environment.background_mode=Environment.BG_COLOR
	cam.environment.background_color=Color("62696c")
	cam.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	cam.environment.ambient_light_color=Color("e2eff9")
	cam.environment.ambient_light_energy=.75
	for angle in [Vector3(-48.,-47.,0.),Vector3(-28.,137.,0.)]:
		var key=DirectionalLight3D.new()
		view.add_child(key)
		key.rotation_degrees=angle
		key.light_color=Color("ffe2c1") if angle.y<0 else Color("b5dcfb")
		key.light_energy=1.246 if angle.y<0 else 1.03
	var stage=Node3D.new()
	view.add_child(stage)
	var check=preload("res://checks.gd").new()
	for id in keys:
		var mesh=SERVICE.sample(z,id) if id in PARTS else z.make_asset(id)
		stage.add_child(mesh)
		mesh.rotation_order=EULER_ORDER_ZXY
		mesh.rotation=pose(id)
		var box=frame(stage)
		var center=box.get_center()
		cam.size=maxf(box.size.x,box.size.y)*1.10
		cam.look_at_from_position(center+Vector3(.0,.0,2.12),center)
		for j in 3:await process_frame
		await RenderingServer.frame_post_draw
		var image=view.get_texture().get_image()
		image.fix_alpha_edges()
		image.resize(72,72,Image.INTERPOLATE_LANCZOS)
		image.fix_alpha_edges()
		var rect=image.get_used_rect()
		var valid=rect.size[rect.size.max_axis_index()]>=61 and rect.size[rect.size.min_axis_index()]>=19
		check.check(valid and rect.position.x>0 and rect.position.y>0 and rect.end.x<72 and rect.end.y<72,"bag framing "+id+" "+str(rect))
		check.check(image.save_png(folder+"/bag_"+id+".png")==OK,"write cutout "+id)
		mesh.free()
	view.queue_free()
	z.queue_free()
	await process_frame
	print("RESULT ",check.count," checks, ",check.errors," failures")
	quit(1 if check.errors else 0)
