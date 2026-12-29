extends "res://verify_freight.gd"
# In an isolated profile: --headless -s verify_crossing.gd -- --quay
func left(down):
	var mouse=InputEventMouseButton.new()
	mouse.pressed=down;mouse.button_index=MOUSE_BUTTON_LEFT
	g.route_input(mouse)

func bottle_input():
	for id in g.WATER:
		if not g.owns(id):g.slots[id]=g.bag_slot()
		g.active=id;g.loads[id]=true;g.refresh()
		g.hydration=27
		var original=g.slots[id]
		var vessel=g.supplies.stock.get(id)
		var expected=27+(48 if vessel=="nw_pouch" else 39 if vessel=="nw_filter" else 32)
		t.check(g.action_hint("").contains("饮水"),"full vessel has mouse hint "+id)
		left(true);g.play.advance(.51);left(false);g.play.advance(.3)
		t.check(not g.lock and not g.play.holding and g.loads[id],"release before threshold "+id)
		left(true);g.play.advance(.53);left(false)
		t.check(g.lock=="drink" and g.event==id,"same threshold as food "+id)
		g.timeline(1.27);t.press_key(KEY_ESCAPE)
		t.check(not g.lock and g.loads[id] and g.hydration==27,"cancel before swallowing "+id)
		left(true);g.play.advance(.53);t.press_key(KEY_H)
		g.timeline(1.33);g.timeline(.05);left(false);g.timeline(2.)
		t.check(g.hydration==expected and not g.loads[id] and g.slots[id]==original and g.owns(id) and g.goals[6],"exactly one drink, keep vessel "+id)
		left(true);g.play.advance(.8);left(false)
		t.check(not g.lock and g.hydration==expected and not g.play.holding,"empty vessel cannot re-drink "+id)
	g.active="glass";g.loads.glass=true;g.refresh()
	t.press_key(KEY_F)
	t.check(not g.lock and g.loads.glass,"no F drink away from interactables")
	if g.lock:g.cancel()
	left(true);g.play.advance(.35)
	t.press_key(KEY_TAB);left(false);t.press_key(KEY_TAB)
	g.play.advance(.29)
	t.check(not g.lock and g.loads.glass and not g.play.holding,"bag cancels pending drink")
	left(true);g.play.advance(.4);g.street.select("flask");g.play.advance(.2);left(false)
	t.check(not g.lock and g.loads.glass,"switch hand item before threshold")
	g.slots.can_a=g.bag_slot();g.active="can_a";g.opened.can_a=true;g.refresh()
	left(true);g.play.advance(.53);left(false)
	t.check(g.lock=="eat","food input still shared")
	if g.lock:g.cancel()

func material_test():
	var total=0
	for holder in port.road.find_children("*","Node3D",true,false):
		if holder.get_meta("street_asset","")!="quay_renault":continue
		for mesh in holder.find_children("*","MeshInstance3D",true,false):
			for i in mesh.mesh.get_surface_count():
				var mat=mesh.get_active_material(i)
				if not mat is StandardMaterial3D or "RegularWhite" not in mat.resource_name:continue
				total+=1
				t.check(mat.transparency==BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR and is_equal_approx(mat.alpha_scissor_threshold,.5) and mat.albedo_texture!=null,"wheel opening uses atlas cutout "+str(total))
	t.check(total==7,"seven matching cars at east street")

func attacks():
	var encounter=g.encounter
	var z=encounter.spawn(0,g.pawn.position+Vector3.BACK*.81)
	g.hp=100
	for seat in 4:
		encounter.recovery=0.;encounter.breathing_room=0.
		var hp=g.hp
		var events=encounter.incoming
		z.position=g.pawn.position+Vector3.BACK*.81
		z.rotation.y=0.;z.enter("strike");z.phase=.56
		m.sit(g,seat)
		z.position=g.pawn.position+Vector3.BACK*.81
		z.tick(z.SWING[0]*.06)
		t.check(g.hp==hp and z.phase>.6,"board during windup, seat "+str(seat))
		z.state="chase";z.cooldown=0.;z.velocity=Vector3.ZERO
		z.tick(DT)
		t.check(z.state!="strike","no new strike while seated "+str(seat))
		encounter.hurt(z.position,5,0.,"late hit")
		t.check(g.hp==hp and encounter.incoming==events and encounter.recovery==0.,"protected contact "+str(seat))
		m.leave(g)
		t.check(m.seat<0,"leave seat "+str(seat))
		visit_at(541.,3.)
		z.position=g.pawn.position+Vector3.BACK*.81
		z.rotation.y=0.;z.enter("strike");z.phase=.56
		z.tick(z.SWING[0]*.06)
		t.check(g.hp<hp and encounter.incoming==events+1,"actual strike after leaving "+str(seat))
		g.hp=100
	encounter.mob.erase(z);z.free()

func stride_test():
	for who in [0,1]:
		g.identity.use_style(g.identity.choose(who));g.actor_change()
		var player=g.anim
		var sk=g.rig
		player.play("stride/sprint",0.);player.advance(0.);player.pause()
		var head=sk.find_bone("head")
		var heights=[]
		var sole=[]
		var abrupt=0.
		for i in 129:
			player.seek(player.current_animation_length*i/128.,true)
			var y=sk.get_bone_global_pose(head).origin.y
			if i:abrupt=maxf(abrupt,absf(y-heights[-1]))
			heights.append(y)
			var ground=INF
			for side in ["_l","_r"]:
				var ball=sk.get_bone_global_pose(sk.find_bone("ball"+side))
				var foot=sk.get_bone_global_pose(sk.find_bone("foot"+side))
				ground=minf(ground,minf(ball.origin.y-.022,foot.origin.y-.086))
			sole.append(ground)
		t.check(heights.max()-heights.min()<.062 and abrupt<.0041,"stable head height "+str(who))
		t.check(sole.min()>-.003 and sole.min()<.01 and sole.max()<.098,"ground contact and short flight "+str(who))
		t.check(absf(heights[0]-heights[-1])<.0001,"loop join "+str(who))

func trip():
	if not OS.get_cmdline_user_args().has("--quay"):quit(1);return
	change_scene_to_file("res://review.tscn")
	for i in 8:await physics_frame
	g=current_scene;t.g=g;g.set_physics_process(false)
	port=g.region.port;m=g.motor;b=m.base;gates=port.shutters;cargo=port.freight
	exit_car()
	visit_at(541.,3.)
	await t.wait_frames(4)
	material_test()
	bottle_input()
	attacks()
	stride_test()
	print("RESULT ",t.count," checks, ",t.errors," failures")
	await t.finish()
