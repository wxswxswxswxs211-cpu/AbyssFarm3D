extends "res://verify_quay.gd"
# Consistent street/eye-level camera poses for material and interior checks.
var prefix=""
func frame(at:Vector3,eye:Vector3,dest:Vector3,key:String,fov=70.,body=false):
	g.pawn.position=at+eye-Vector3.UP*1.6
	g.kit.previous=g.pawn.position
	g.first=false;g.actor.show();g.body_shadow.sync(g)
	g.pawn.visible=body
	if body:
		g.pawn.position=at+Vector3(-.58,.03,eye.z-1.56)
		g.pawn.rotation.y=0.
		g.actor.show()
		g.anim.play("idle",0);g.anim.advance(.1);g.anim.pause()
	g.kit.weather(true)
	g.cam.fov=fov
	g.cam.look_at_from_position(at+eye,at+dest)
	for i in 4:await process_frame
	await RenderingServer.frame_post_draw
	var image=root.get_texture().get_image()
	var file=ProjectSettings.globalize_path("res://../proof/"+prefix+key+".jpg")
	t.check(image.save_jpg(file,.96)==OK,"saved "+prefix+key)
func sun(night):
	var shift=g.zone.shift
	shift.set_day(10);shift.set_time(1325. if night else 842.)
	shift.set_weather(g,1,true)
	for i in 10:
		g.region.tick(g,.2)
		shift.tick(g,.19)
	g.zone.paint_sky();g.region.weather(g)
	for node in g.zone.find_children("*","Node3D",true,false):
		if node.has_method("update_weather") and node.get_script()==preload("res://coast_props.gd"):node.update_weather()
func trip():
	if DisplayServer.get_name()=="headless" or not OS.get_cmdline_user_args().has("--ward"):quit(1);return
	prefix="old_" if OS.get_cmdline_user_args().has("--before") else "new_"
	change_scene_to_file("res://review.tscn")
	for i in 11:await physics_frame
	g=current_scene;t.g=g;g.set_physics_process(false)
	port=g.region.port;m=g.motor;b=m.base
	m.release(g)
	g.pawn.hide();g.ui.hide();g.hand_view.hide()
	g.pawn.position=M.ORIGIN+M.DOORS[M.HOSPITAL]
	g.region.ensure(g)
	for j in [M.HOSPITAL,M.SHOP]:
		port.opened[j]=true;port.angles[j]=1.58;port.leaves[j].rotation.y=1.58
	var ward=M.ORIGIN+M.DOORS[M.HOSPITAL]
	var store=g.region.landmarks[11].position
	var shop=M.ORIGIN+M.DOORS[M.SHOP]
	await t.wait_frames(2)
	for night in [false,true]:
		var key="night" if night else "day"
		sun(night)
		await frame(store,Vector3(-2.,1.73,-2.77),Vector3(0.,1.49,-8.4),key+"front",65.,true)
		await frame(store,Vector3(-.15,1.7,-8.72),Vector3(-.52,1.29,-13.88),key+"till")
		await frame(ward,Vector3(.05,1.65,-1.22),Vector3(0.,1.56,-13.),key+"entry",68.)
		await frame(ward,Vector3(.41,1.65,-6.65),Vector3(-3.2,1.39,-14.),key+"hall",66.)
		if not night:
			await frame(ward,Vector3(-1.22,1.66,-3.14),Vector3(-9.,1.21,-4.),"left")
			await frame(ward,Vector3(-.88,1.62,-17.4),Vector3(.3,1.86,-1.),"back")
			await frame(ward,Vector3(1.24,1.59,-11.84),Vector3(3.45,1.41,-16.3),"right")
			await frame(ward,Vector3(.47,1.64,1.81),Vector3(.04,1.37,-6.1),"threshold",66.,true)
			await frame(store,Vector3(3.82,1.63,-12.26),Vector3(-1.22,1.38,-9.17),"till2")
			await frame(store,Vector3(.284,1.644,-9.437),Vector3(3.434,1.094,-11.281),"gondola")
			await frame(store,Vector3(4.34,1.594,-12.562),Vector3(.231,1.334,-9.538),"exit")
			await frame(shop,Vector3(.38,1.62,-1.25),Vector3(-1.04,1.28,-6.88),"market")
			await frame(ward,Vector3(8.57,1.646,12.),Vector3(0.,4.,0.),"architecture",60.)
	print("RESULT ",t.count," checks, ",t.errors," failures")
	await t.finish()
