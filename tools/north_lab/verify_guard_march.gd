extends "res://verify_field_route.gd"
const Fit=preload("res://guard_fit.gd")
const Shelf=preload("res://guard_shelf.gd")
const STOCK=preload("res://outfitter.gd")
func run():
	await start("lite","shell")
	await calendar(163,881.)
	await warp(Vector3(-.22,.04,2.08))
	g.yaw=.0
	g.pawn.rotation.y=.0
	g.pitch=-.101
	g.pawn.show()
	g.first=true
	if not OS.get_cmdline_user_args().has("--poses"):
		fp=grip(g.hand_view)
		field=grip(g.actor)
		for key in Shelf.KEY:
			var id=g.outfitter.stock.find_key(key)
			await equip(id)
			for left in [false,true]:
				if g.left_hand!=left:press(KEY_Y)
				await frame(.24)
				paired(id+" "+str(left))
				var box=g.pov_prop.get_meta("hand_box")
				var bounds=(g.cam.global_transform.affine_inverse()*g.pov_prop.global_transform)*box
				t.check(bounds.end.z<-.05 and fp.support_error<.014 and field.support_error<.014,"eye clearance and second hand "+id+" "+str(left))
				if not left:await picture("held_"+key)
			press(KEY_Y)
			g.preview(id)
			g.timeline(.63)
			await frame(.33)
			await picture("inspect_"+key)
			g.cancel()
			g.slots[id]="world"
	g.active=""
	g.refresh()
	for k in 4:await layers(k)
	end()

func layers(k):
	var sex=k%2
	var style=g.identity.choose(sex,int(k/2))
	style.id=sex
	var large=k in [1,2]
	# These simulate the old extreme save values from the reported poses.
	style.height=194 if large else 155
	style.weight=4 if large else 0
	style.chest=4 if k!=0 else 0
	g.identity.fitted=true
	g.identity.use_style(style)
	t.check(g.identity.style.height==179 and g.identity.style.chest==2 and g.identity.style.weight==2,"legacy extreme maps to neutral "+str(k))
	g.slots.merge({"shirt":"p0" if large else "top","cloth1":"top" if large else "world","trousers":"p2","winter_pants":"legs","glove":"hands","cap":"world","ruck":"world","mask":"face" if k==3 else "world"},true)
	g.actor_change()
	g.first=false
	g.pawn.show()
	g.actor.show()
	g.body_shadow.sync(g)
	g.hand_view.hide()
	for j in 3:
		var coat=["ng_patrol","ng_plate_hangar","ng_press_records"][j]
		var hat=["ng_riot_duty","ng_mich_hangar","ng_cross_apron"][j]
		g.slots[coat]="vest"
		g.slots[hat]="head"
		g.slots.ruck="pack" if j==1 else "world"
		g.refresh()
		var piece=g.skin.get_node("ProtectiveVest")
		var shell=g.looks.head.get_node("ProtectiveHeadgear")
		t.check(not g.cap.visible and not g.looks.hair.visible and piece.visible and shell.visible,"cover "+str(k)+coat)
		t.check(not piece.mesh.resource_name.is_empty() and piece.skin==g.skin.skin and piece.get_node(piece.skeleton)==g.rig and piece.get_blend_shape_count()==0,"live bind "+coat)
		t.check(piece.mesh.has_meta("counts") and piece.mesh.get_meta("counts").size()==5 and shell.get_node("Body").mesh.has_meta("counts"),"LOD "+coat)
		for morph in ["Chest","Build","Frame"]:
			var idx=g.skin.find_blend_shape_by_name(morph)
			t.check(idx>=0 and g.skin.get_blend_shape_value(idx)==0.,"neutral "+morph+" "+coat)
		if j==1:t.check(g.skin.get_node("PackYoke").get_blend_shape_count()==0,"single harness")
		g.anim.play(["idle","brace","run"][j],0.)
		g.anim.advance(.24)
		g.anim.pause()
		await t.wait_frames(3)
		await detail(str(k)+"_"+coat,Vector3(.71,.145,-1.34))
		if j==1:
			await detail(str(k)+"_back",Vector3(-.804,.34,1.28))
			if photos:await ready(k)
		if k==1 and j==1:
			g.toggle_bag()
			await t.wait_frames(7)
			var doll=g.ui.mannequin
			t.check(doll.find_child("ProtectiveVest",true,false)!=null and doll.find_child("ProtectiveHeadgear",true,false)!=null,"inventory replica")
			t.check(g.ui.thumbs.vest.texture==g.ui.icon_for(coat) and g.ui.thumbs.head.texture==g.ui.icon_for(hat),"inventory thumbnails")
			if photos:
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_jpg(album+"/shell_bag.jpg",.96)
			g.toggle_bag()
			g.actor.show()
			g.body_shadow.sync(g)
		g.slots[coat]="world"
		g.slots[hat]="world"
	g.slots.mask="world"
	g.refresh()
	t.check(not g.skin.get_node("ProtectiveVest").visible and not g.looks.head.has_node("ProtectiveHeadgear") and g.looks.hair.visible,"bare head restored")
	if not OS.get_cmdline_user_args().has("--poses") and k==0:
		g.slots.ng_plate_hangar="vest";g.slots.ng_mich_hangar="head";g.slots.ruck="pack"
		fp=grip(g.hand_view);field=grip(g.actor)
		if not g.first:press(KEY_V)
		if not g.left_hand:press(KEY_Y)
		await frame(.24)
		await reload_pair("pistol")
		t.check(g.skin.get_node("ProtectiveVest").visible and g.kit.equipped("head")=="ng_mich_hangar","reload kept equipment")
		g.slots.ng_mich_hangar="world"
		g.slots.ng_riot_duty="head"
		g.refresh()
		g.outfitter.visor_up=false
		press(KEY_I)
		await frame(.4)
		t.check(g.outfitter.visor_up and g.guns.equipped>=0 and not g.guns.mode,"visor available while armed")
		g.slots.ng_riot_duty="world"
		g.slots.ng_plate_hangar="world";g.slots.ng_mich_hangar="world";g.slots.ruck="world"
		g.active=""
		g.refresh()
func ready(k):
	var gun="ns_akm" if k%2==0 else "sling1"
	var before=g.slots[gun]
	g.active=gun
	g.slots[gun]="p1"
	g.refresh()
	g.anim.play(g.play.clip(false),0.)
	g.anim.seek(.126,true)
	g.anim.pause()
	g.guns.tick(.92)
	g.first=false
	g.actor.show()
	for n in 4:
		g.guns.tick(.11);g.pose(.11)
		await frame(.11)
	var field_gun=g.guns.equipped>=0 and g.actor.is_visible_in_tree()
	t.check(field_gun,"actual third person carry "+gun)
	await detail(str(k)+"_sling",Vector3(1.218,.152,-1.098))
	await detail(str(k)+"_strap",Vector3(1.148,.126,.342))
	g.active=""
	g.slots[gun]=before
	g.refresh()

func detail(id,offset):
	if not photos:return
	var idx=g.rig.find_bone("spine_03")
	var p=g.rig.global_transform*(g.rig.get_bone_global_pose(idx)*g.rig.get_bone_global_rest(idx).affine_inverse()*Vector3(.0,1.396,-.039))
	g.cam.fov=41.
	g.cam.near=.016
	g.cam.look_at_from_position(p+offset,p)
	await t.wait_frames(4)
	await picture(id)
