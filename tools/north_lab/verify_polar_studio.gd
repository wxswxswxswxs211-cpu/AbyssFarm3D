extends "res://verify_goods_studio.gd"
# Off-screen inventory exposures. Save the full actor-space object before
# reducing the very same view to the inventory's 72 px cutout.
const Cart=preload("res://polar_goods.gd")
const ANGLES={
	"nw_compass":Vector3(.24,-.236,-.229),
	"nw_iodine":Vector3(.29,-.227,-.129),
	"nw_meter":Vector3(.16,.245,-.805),
	"nw_boost":Vector3(.26,-.232,.723),
	"nw_char":Vector3(.273,.301,-.283),
	"nw_pouch":Vector3(.177,-.39,-.191)
}
func stock():return Cart.KEY
func mount():Cart.new().build(z)
func pose(id):
	return ANGLES.get(id,Vector3(.219,-.274,.12))
func subject(id):
	var n=z.make_asset(id)
	for model in n.find_children("*","MeshInstance3D",true,false):
		if id=="nw_compass":model.set_instance_shader_parameter(&"reading",.847)
		if id=="nw_meter":model.set_instance_shader_parameter(&"reading",36.7)
	return n
func pair_value(o,key,n):
	var display=o.get_child(0)
	display.set_instance_shader_parameter(&"reading",n)
	display.set_instance_shader_parameter(&"container_kind",1. if key=="nw_char" else 2. if key=="nw_filter" else 0.)

func check_live(view,_target,mesh,key,test):
	var states={"nw_meter":[34.6,38.2],"nw_pad":[.0,1.],"nw_compass":[0.,1.57],"nw_char":[4.,2.],"nw_filter":[1.,0.]}
	if key not in states:return
	var previous
	if key=="nw_filter":mesh.rotation=Vector3(0.,-1.48,0.)
	for n in states[key]:
		pair_value(mesh,key,n)
		for i in 4:await process_frame
		await RenderingServer.frame_post_draw
		var image=view.get_texture().get_image()
		image.save_png(folder+"/probe_"+key+("_b" if previous else "_a")+".png")
		if previous:
			var total=0
			for y in range(0,768,3):
				for x in range(0,768,3):
					var a=image.get_pixel(x,y);var b=previous.get_pixel(x,y)
					if absf(a.r-b.r)+absf(a.g-b.g)+absf(a.b-b.b)>.12:total+=1
			test.check(total>35,"instrument responds "+key+" "+str(total))
		previous=image

func run():
	if DisplayServer.get_name()=="headless" or not folder:quit(2);return
	root.add_child(z)
	var keys=stock()
	mount()
	var view=SubViewport.new()
	view.size=Vector2i(768,768)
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
		var mesh=subject(id)
		stage.add_child(mesh)
		mesh.get_child(0).lod_bias=18.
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
		check.check(image.save_png(folder+"/still_"+id+".png")==OK,"full print "+id)
		image.resize(72,72,Image.INTERPOLATE_LANCZOS)
		image.fix_alpha_edges()
		var rect=image.get_used_rect()
		var valid=rect.size[rect.size.max_axis_index()]>=61 and rect.size[rect.size.min_axis_index()]>=17
		check.check(valid and rect.position.x>0 and rect.position.y>0 and rect.end.x<72 and rect.end.y<72,"bag framing "+id+" "+str(rect))
		check.check(image.save_png(folder+"/bag_"+id+".png")==OK,"write cutout "+id)
		await check_live(view,stage,mesh,id,check)
		mesh.free()
	view.queue_free()
	z.queue_free()
	await process_frame
	print("RESULT ",check.count," checks, ",check.errors," failures")
	quit(1 if check.errors else 0)
