extends "res://verify_field_route.gd"
# Same instance and camera scale before, during and after a reload.
var f
var view_arm
var outdoor
var held_id
var saved
var slot

func physical(where):
	return where.find_child("Receiver",true,false)

func measure():
	var m=physical(g.pov_prop)
	return g.cam.global_transform.affine_inverse()*m.global_transform

func visible_count(node):
	var count=0
	for part in node.find_children("*Shells*", "MeshInstance3D",true,false):
		if part.visible:count+=1
	return count

func hold(sample,amount):
	await frame(.05)
	var pos=measure()
	var pose_ok=view_arm.posed and outdoor.posed and is_equal_approx(view_arm.joint_open,outdoor.joint_open)
	t.check(g.hand_view.visible and g.pov_prop.is_visible_in_tree() and g.pov_prop.get_instance_id()==held_id and f.views[slot]==g.hand_view and pos.basis.get_scale().distance_to(saved.basis.get_scale())<.0001,"constant geometry "+sample)
	t.check(pose_ok and maxf(view_arm.primary_error,view_arm.support_error)<.002 and maxf(outdoor.primary_error,outdoor.support_error)<.014,"same hinge and both grips "+sample)
	t.check(visible_count(g.pov_prop)==amount and visible_count(g.hand_prop)==amount,"chambers "+sample+" "+str(amount))
	if amount==2:
		var a=g.pov_prop.find_child("##Shells_0",true,false)
		var b=g.pov_prop.find_child("##Shells_1",true,false)
		var gap=(a.global_transform*a.get_aabb().get_center()).distance_to(b.global_transform*b.get_aabb().get_center())
		# A refill travels in from the palm while its neighbour
		# stays seated. Test the rib spacing once they move together.
		var mixed=f.shell_action(0)!=f.shell_action(1)
		t.check(gap>.027 and gap<(.56 if mixed else .037),"cartridges separated "+sample+" "+str(gap))
	if photos and sample.begins_with("R_double12"):await picture(sample)

func sight(on):
	var e=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_RIGHT
	e.pressed=on;f.input(e)

func line_up(label):
	var value=f.sight_weight
	t.check(value<.01,label+" begins lowered")
	sight(true)
	for j in 8:
		await frame(.02)
		var current=f.sight_weight
		t.check(current>value and current-value<.21,label+" steady raise")
		value=current
	var point=g.cam.global_transform.affine_inverse()*g.pov_prop.global_transform
	var bead=point*(Vector3(0.,.803,-.0933) if slot==3 else Vector3(0.,.591,-.0922))
	t.check(f.ads and absf(bead.x)<.002 and absf(bead.y)<.003 and bead.z<-.72,label+" sight centred "+str(bead))
	await picture(label+"_sight")
	sight(false)
	await frame(.2)
	t.check(not f.ads and is_zero_approx(f.sight_weight),label+" settles")

func series(id,left):
	g.left_hand=left
	g.actor_change()
	g.slots.buck12="p4";g.slots.slug12="p5"
	var name_=("L_" if left else "R_")+id
	await equip(id)
	f=g.guns
	view_arm=grip(g.hand_view)
	outdoor=grip(g.actor)
	held_id=g.pov_prop.get_instance_id()
	slot=f.equipped
	saved=measure()
	var row=f.supply.state(g,f.ammo,slot)
	row.rounds=0
	if slot==1:row.builtin=false;row.reserve=0
	row.loose={};row.kind="buck12";row.choice="buck12"
	f.ammo[2].packs.buck12=1
	f.ammo[2].packs.slug12=2
	await hold(name_+"_empty",0)
	await line_up(name_)
	f.reload(false)
	t.check(f.mode=="reload" and not f.kept and f.incoming==1,"one in reserve "+name_)
	await hold(name_+"_start",0)
	t.check(measure().is_equal_approx(saved),"no snap at first frame "+name_)
	f.tick(f.duration*.319)
	await hold(name_+"_break",0)
	f.tick(f.duration*.054)
	await hold(name_+"_one",1)
	f.stop()
	await hold(name_+"_interrupt",0)
	t.check(f.stock("buck12")==1 and not row.rounds,"cancel returns one "+name_)
	f.reload(false);f.tick(f.duration+.01)
	await hold(name_+"_after",1)
	t.check(measure().is_equal_approx(saved) and row.rounds==1 and not f.stock("buck12"),"closed at last frame "+name_)
	if slot!=3:return
	row.loose.buck12=1
	f.reload(false)
	t.check(f.kept==1 and f.incoming==1,"top up only empty chamber "+name_)
	var first=g.pov_prop.find_child("##Shells_0",true,false)
	var seat=first.transform
	f.tick(f.duration*.28)
	await hold(name_+"_stay",1)
	var opened=first.transform
	f.tick(f.duration*.103)
	await hold(name_+"_beside",2)
	t.check(first.transform.is_equal_approx(opened) and not opened.is_equal_approx(seat),"kept shell stays on hinge "+name_)
	f.tick(2.1)
	await hold(name_+"_loaded",2)
	row.choice="slug12"
	f.reload(false)
	f.tick(f.duration*.313)
	await hold(name_+"_change",0)
	f.tick(f.duration*.055)
	await hold(name_+"_replace",2)
	t.check(row.kind=="buck12" and f.stock("slug12")==2,"no early exchange "+name_)
	f.tick(2.2)
	await hold(name_+"_done",2)
	t.check(row.kind=="slug12" and row.loose.buck12==2 and not f.stock("slug12"),"return unfired rounds "+name_)
	f.fire();f.tick(.41)
	await hold(name_+"_fired",1)
	f.reload(true);f.tick(f.duration*.27)
	await hold(name_+"_spent",2)
	f.tick(f.duration*.44)
	await hold(name_+"_out",0)
	f.tick(2.)
	await hold(name_+"_unloaded",0)
	t.check(not row.rounds and row.loose.slug12==1,"ejected spent cartridge never becomes ammo "+name_)

func run():
	await start("breech","pair")
	g.pawn.show()
	g.pawn.position=Vector3(0.,.03,2.54)
	g.yaw=0.;g.pawn.rotation.y=.0;g.pitch=-.086
	await calendar(9,799)
	air.set_weather(g,0,true)
	g.zone.paint_sky()
	for side in [false,true]:
		for gun in ["sling2","double12"]:
			g.guns.restore({})
			await series(gun,side)
	end()
