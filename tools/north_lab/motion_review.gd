extends RefCounted

# Deterministic presentation frames for comparing grip, support and shadow.
var g
func snap(tag,angle=0):
	if not g.inspection:
		g.camera_tick(.5);g.ui.status()
		var a=g.pawn.position
		if angle==1:g.cam.look_at_from_position(a+Vector3(1.28,1.512,-1.11),a+Vector3(0,1.31,-.32))
		if angle==2:g.cam.look_at_from_position(a+Vector3(-.79,1.52,-1.45),a+Vector3(0,1.26,-.23))
	for i in 3:await g.get_tree().process_frame
	await RenderingServer.frame_post_draw
	if g.inspection:
		for sk in g.ui.mannequin.find_children("*","SkeletonModifier3D",true,false):
			if sk.has_method("preview"):print("MANNEQUIN ",tag," ",sk.display," ",sk.display_prop," ",sk.last_right," ",sk.last_left)
	if g.first and g.guns.equipped>=0 and not g.inspection:
		var view=g.guns.views[g.guns.equipped]
		for m in view.find_children("*","MeshInstance3D",true,false):
			if m.name in ["Main","Mag1","Receiver","##sosgStock_0"]:
				var local=g.cam.global_transform.affine_inverse()*m.global_transform
				print(tag," ",m.name," ",local*m.get_aabb().get_center()," size ",(local*m.get_aabb()).size)
	g.get_viewport().get_texture().get_image().save_jpg(ProjectSettings.globalize_path("res://proof/p3d_"+tag+".jpg"),.94)
func run(game):
	g=game
	g.field_test=true
	preload("res://field_test.gd").start(g)
	g.pawn.position=g.START
	g.note_time=0.
	await impact_photos()
	print("SWING ",g.anim.get_animation("swing").length)
	for b in ["upperarm_r","lowerarm_r","hand_r","hand_l","pinky_01_l","ring_01_l","thumb_01_l","head","neck_01","spine_03"]:
		var idx=g.rig.find_bone(b)
		if idx>=0:print(b," ",g.rig.get_bone_global_rest(idx).origin)
	var fx=g.guns
	for i in 2:
		var key=str(i)
		g.kit.select(fx.GUNS[i]);fx.stop()
		for obj in g.hand_prop.get_child(0).get_children():
			var p=g.hand_prop.get_child(0).transform*obj.transform
			print(obj.name," ",(p*obj.get_aabb()).get_center()," size ",(p*obj.get_aabb()).size)
		g.first=true
		await snap(key+"ready")
		g.toggle_bag();await snap(key+"bag")
		g.ui.mannequin.rotation.y=1.27;await snap(key+"bag2")
		g.toggle_bag();g.first=false;await snap(key+"pose",1)
		g.portrait=true;await snap(key+"poseO")
		g.portrait=false;fx.inspect_weapon()
		for n in [25,50,75]:
			fx.tick(fx.duration*.25)
			g.first=true;await snap(key+"look"+str(n))
			g.first=false;await snap(key+"lookside"+str(n),2)
		fx.stop()
		fx.ammo[i].rounds=0;fx.reload(false)
		var last=0
		for n in [12,24,32,42,53,62,73,88]:
			fx.tick(fx.duration*(n-last)*.01);last=n
			g.first=true;await snap(key+"r"+str(n))
			g.first=false;await snap(key+"t"+str(n),1)
		fx.tick(5.)
		g.slots.glove="hands";g.refresh();g.first=true;await snap(key+"glove")
		g.slots.glove="world";g.refresh()
	g.kit.select("axe");g.first=true
	g.pitch=-.97
	for y in 4:
		g.yaw=.5*PI*y;g.pawn.rotation.y=g.yaw
		await snap("shadow"+str(y))
	g.yaw=0.;g.pawn.rotation.y=0.;g.pitch=-.06
	g.play.guarding=true;await snap("guard")
	g.play.guarding=false;g.play.click(true,true)
	for n in [0,18,32,47,54,66,82,97]:
		g.elapsed=g.anim.get_animation("swing").length*n*.01
		g.first=true;await snap("axe"+str(n))
		g.first=false;await snap("swing"+str(n),1)
	g.cancel();g.first=true;g.preview("axe");g.elapsed=g.anim.get_animation("present").length*.5
	await snap("blade")
	g.cancel();g.slots.scissors="p2";g.looks.groom_menu("scissors")
	await snap("style")
	g.zone.stop_sounds();g.get_tree().quit()

func impact_photos():
	var fx=g.guns
	g.pawn.position=Vector3(2,0,6.8)
	g.first=true
	for i in 2:
		g.kit.select(fx.GUNS[i]);fx.stop()
		fx.ammo[i].rounds=1 if i else 30
		for aim in ([Vector3(2.12,1.373,4.09)] if i else [Vector3(1.82,1.45,4.09),Vector3(1.89,1.52,4.09),Vector3(1.95,1.439,4.09),Vector3(3.12,1.39,4.0),Vector3(3.17,1.475,4.0)]):
			g.camera_tick(.2)
			g.cam.look_at(aim)
			fx.fire();fx.tick(1.19)
	g.pitch=-.348;g.pawn.position=Vector3(2.08,0.,4.87)
	await snap("impacts")
	g.pitch=-.299;g.pawn.position=Vector3(3.215,0.,4.716)
	await snap("plaster")
	g.zone.door_goal=true
	g.zone.slide(.235,Vector3(4,0,8))
	g.pawn.position=Vector3(2.528,0.,4.412)
	g.yaw=.674;g.pitch=-.192
	await snap("open")
	g.zone.door_goal=false;g.zone.slide(1.,Vector3(4,0,8))
	g.pawn.position=Vector3(2,0,3.5);g.pitch=-.185;g.yaw=PI
	await snap("reverse")
	print("IMPACTS ",fx.impacts.count)
	fx.restore({});g.yaw=0.;g.pitch=-.08
	g.pawn.position=g.START
