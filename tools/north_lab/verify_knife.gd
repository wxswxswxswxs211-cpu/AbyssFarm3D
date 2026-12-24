extends SceneTree
# Run in an isolated art copy with --script res://verify_knife.gd -- --range.
const Knife=preload("res://knife_form.gd")
const Axe=preload("res://axe_form.gd")
var g
var test

func _initialize():
	call_deferred("run")

func grip(root_node):
	for mod in root_node.find_children("*","SkeletonModifier3D",true,false):
		if mod.has_method("supports_grip"):return mod
	return null

func attached(mod,prop):
	if not mod or not is_instance_valid(prop) or mod.primary_error>.003:return false
	var world=mod.get_skeleton().global_transform*mod.last_right
	return (prop.global_transform*Knife.HANDLE).distance_to(world)<.004

func frame():
	g.camera_tick(.24)
	await test.wait_frames(3)

func run():
	if not OS.get_cmdline_user_args().has("--range"):
		push_error("Requires -- --range to bypass regular save loading")
		quit(2);return
	g=load("res://review.tscn").instantiate()
	root.add_child(g)
	test=load("res://checks.gd").new();test.g=g
	await test.wait_frames(5)
	g.set_physics_process(false)
	g.first=true;g.pitch=-.102
	g.slots.knife="p1"
	var fp=grip(g.hand_view)
	var field=grip(g.actor)
	for id in ["knife","","axe","spear0"]:
		g.active=id;g.refresh()
		for stance in 3:
			g.play.posture(stance,true)
			g.anim.play(g.play.clip(false),0.);g.anim.advance(0.)
			var label="%s stance %d"%[id if id else "fists",stance]
			await frame()
			if id=="knife":
				test.check(attached(fp,g.pov_prop) and attached(field,g.hand_prop),"ready "+label)
				var tip=g.cam.to_local(g.pov_prop.global_transform*Knife.TIP)
				test.check(tip.x>.09 and tip.y<-.07 and tip.z<-.36,"ready below sight "+label)
			g.play.click(false,true)
			g.play.click(true,true)
			await frame()
			test.check(g.play.guarding and not g.lock,"guard excludes attack "+label)
			if id=="knife":
				test.check(fp.last_model.basis.y.x>.82 and attached(fp,g.pov_prop) and attached(field,g.hand_prop),"cross guard "+label)
			g.play.click(false,false)
			g.play.click(true,true)
			var action="swing" if g.play.long_item() else "punch"
			var body=[action,"stride/low","stride/prone"][stance]
			test.check(g.lock==action and g.anim.assigned_animation==body,"preserve body clip "+label)
			var hit=Axe.CONTACT*g.anim.get_animation(action).length if action=="swing" else Knife.CONTACT
			g.timeline(hit-.005)
			test.check(not g.play.struck,"no early contact "+label)
			g.timeline(.0051)
			await frame()
			test.check(g.play.struck and g.play.stance==stance,"contact "+label)
			if id=="knife":
				var tip=g.cam.to_local(g.pov_prop.global_transform*Knife.TIP)
				test.check(tip.length()>0.4 and Vector2(tip.x,tip.y).length()<.047 and attached(fp,g.pov_prop) and attached(field,g.hand_prop),"tip crosses aim while both handles stay attached "+label)
			g.timeline(.99)
			test.check(not g.lock and g.play.stance==stance,"recovery "+label)
	g.play.posture(0,true)
	g.active="knife";g.refresh();g.preview("knife");g.timeline(.47)
	await frame()
	test.check(not g.held and attached(fp,g.pov_prop) and attached(field,g.hand_prop),"inspect the equipped knife without a duplicate")
	g.cancel();g.toggle_bag()
	await test.wait_frames(4)
	var copy=grip(g.ui.mannequin)
	test.check(copy and copy.display and attached(copy,copy.display_prop),"inventory knife uses the same palm")
	print("KNIFE ",test.count," checks, ",test.errors," failures")
	await test.finish()
