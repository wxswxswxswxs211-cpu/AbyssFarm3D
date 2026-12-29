extends "res://verify_hand_room.gd"
# On-foot camera, ordinary materials and the same skeleton as the character.
# The extra render mesh is never allowed to cast a second shadow.
func frame_feet(name_,clip,phase,pitch=-1.47):
	g.anim.play(clip,0.)
	g.anim.seek(g.anim.get_animation(clip).length*phase,true)
	g.anim.advance(.0)
	g.anim.pause()
	g.pitch=pitch
	await frame(.32)
	await t.wait_frames(3)
	var b=g.lower_view
	t.check(b.host.visible and b.copy.mesh.get_surface_count()==4 and b.copy.get_node(b.copy.skeleton)==g.rig,"live legs "+name_)
	var match_=b.copy.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for j in b.parts.size():
		match_=match_ and b.copy.get_active_material(j)==g.skin.get_active_material(b.parts[j])
	for j in b.copy.mesh.get_blend_shape_count():
		match_=match_ and is_equal_approx(b.copy.get_blend_shape_value(j),g.skin.get_blend_shape_value(j))
	t.check(match_,"same garments and body shape "+name_)
	var visible=0
	var error=.0
	for pair in b.pieces:
		var item=pair[2]
		if not item.visible:continue
		visible+=1
		error=maxf(error,pair[1].global_position.distance_to(item.global_position))
		t.check(item.mesh==pair[1].mesh and item.material_override==pair[1].material_override and item.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,"same uppers "+name_)
	t.check(visible==(2 if g.kit.equipped("feet") else 0) and error<.001,"soles on foot bones "+name_+" gap %.5f"%error)
	await picture(name_)

func run():
	var flags=OS.get_cmdline_user_args()
	if not flags.has("--tread") or FileAccess.file_exists("user://tishina_auto.json") or FileAccess.file_exists("user://street_01.json"):quit(2);return
	photos=album!="" and DisplayServer.get_name()!="headless"
	change_scene_to_file("res://review.tscn")
	await scene_changed
	g=current_scene;t.g=g
	await t.wait_frames(4)
	await t.wait_frames(4)
	g.set_physics_process(false)
	for sex in 2:
		filter="feet_"+str(sex)+"_"
		g.female=sex==1
		g.identity.style.height=155 if sex else 195
		g.identity.style.weight=0 if sex else 4
		g.actor_change()
		await t.wait_frames(3)
		g.pawn.position=Vector3(0.,.03,2.54)
		g.pawn.rotation.y=0.;g.yaw=0.;g.pitch=-1.47
		g.zone.shift.set_time(800.)
		g.first=true
		g.active=""
		g.play.posture(0,true)
		g.refresh()
		var seen=[]
		for id in g.WORLD:
			if g.WORLD[id][1] in ["sneakers","boots","wraps"]:seen.append(id)
		var wrap=""
		for id in seen:
			if g.WORLD[id][1]=="wraps":wrap=id;break
		for selected in ["shoes","boots",wrap,""]:
			for id in seen:g.slots[id]="feet" if selected==id else "used"
			g.refresh()
			await frame_feet("idle_"+(selected if selected else "bare"),"idle",.28)
		g.slots.shoes="feet"
		g.slots.trousers="p5";g.slots.winter_pants="legs"
		g.refresh()
		await frame_feet("pants","idle",.33)
		await frame_feet("notice","idle",.5,-.83)
		t.check(absf(g.cam.position.z-g.pawn.position.z)<.01,"counter aiming has no parallax")
		for p in [1.12,1.21,1.31,1.4]:
			await frame_feet("tilt"+str(p),"idle",.34,-p)
		await frame_feet("sprint","stride/sprint",.20)
		await frame_feet("jog","stride/jog",.75)
		g.play.posture(1,true)
		await frame_feet("low","stride/low",.62)
		await frame_feet("duck","stride/crouch",.43)
		g.play.posture(2,true);await frame()
		t.check(not g.lower_view.host.visible,"no headless trousers when prone")
		g.play.posture(0,true)
		g.first=false;await frame()
		t.check(not g.lower_view.host.visible and g.actor.visible,"world view")
		g.first=true;g.pitch=-.14;await frame()
		t.check(not g.lower_view.host.visible,"level gaze")
		g.pitch=-1.47
		await equip("pistol")
		await frame_feet("grip","idle",.34)
		await equip("sling1")
		await frame_feet("rifle","idle",.37)
		g.active="";g.refresh()
		var wall=g.zone.collide(g.zone,g.eye()+Vector3.FORWARD*.225,Vector3(1.45,1.6,.03))
		await t.wait_frames(2)
		var old_fov=g.pref.fov
		for vf in [60,86]:
			g.pref.fov=vf
			await frame_feet("wall"+str(vf),"idle",.41)
			t.check(g.eye().z-g.cam.position.z<.12 and g.cam.position.z>wall.global_position.z+.104,"safe forehead at a wall "+str(vf))
		g.pref.fov=old_fov
		wall.free()
		await t.wait_frames(2)
		for k in [-1.,1.]:
			g.street.glance=k*1.41
			await frame_feet("turn"+str(k),"stride/jog",.2)
		g.street.glance=0.
		g.portrait=true;await frame()
		t.check(not g.lower_view.host.visible,"no doubling in portrait")
		g.portrait=false
		var old=g.lower_view.host
		g.actor_change()
		t.check(not is_instance_valid(old),"previous rig released")
	print("RESULT ",t.count," checks, ",t.errors," failures")
	quit(0 if t.errors==0 else 1)
