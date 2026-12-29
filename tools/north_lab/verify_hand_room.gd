extends SceneTree
# Fresh user profile only. Run with -- --hand-room. No player save is read.
var g
var t=preload("res://checks.gd").new()
var panel
var fp
var field
var photos=false
var album=OS.get_environment("NORTH_QA_PROOF")
var filter=""
func _initialize():call_deferred("run")

func grip(root_node):
	for mod in root_node.find_children("*","SkeletonModifier3D",true,false):
		if mod.has_method("supports_grip"):return mod
	return null

func press(key):
	var e=InputEventKey.new()
	e.keycode=key
	e.pressed=true
	g.route_input(e)

func picture(id):
	if not photos:return
	g.ui.hide()
	await RenderingServer.frame_post_draw
	var im=root.get_texture().get_image()
	t.check(im.save_jpg(album+"/"+filter+id+".jpg",.95)==OK,"picture "+filter+id)
	g.ui.show()

func frame(dt=.25):
	g.camera_tick(dt)
	await t.wait_pose()

func equip(id):
	if g.lock:g.cancel()
	g.play.clear()
	g.first=true
	g.slots[id]="p1"
	g.active=id
	g.refresh()
	g.guns.tick(.85)
	await frame()
	await frame(.12)

func round_trip():
	var path="user://hand_test.json"
	var old="user://old_hand.json"
	var bad="user://bad_hand.json"
	var active=g.active
	var inv=g.slots.duplicate()
	press(KEY_Y)
	t.check(g.left_hand and g.sock.bone_name=="hand_l" and g.active==active and inv==g.slots,"swap preference in ordinary play")
	t.check(g.store_game(path),"write left preference")
	var data=JSON.parse_string(FileAccess.get_file_as_string(path))
	t.check(data.left_hand==true,"explicit side only")
	press(KEY_Y)
	g.restore(path)
	t.check(g.left_hand and g.sock.bone_name=="hand_l" and g.note.begins_with("已恢"),"left-hand reload "+g.note)
	var out=FileAccess.open(bad,FileAccess.WRITE)
	data.left_hand="yes"
	out.store_string(JSON.stringify(data))
	out.close()
	g.restore(bad)
	t.check(g.left_hand and g.note.contains("不完整"),"reject non-boolean preference")
	out=FileAccess.open(old,FileAccess.WRITE)
	data.erase("left_hand")
	out.store_string(JSON.stringify(data))
	out.close()
	var before=FileAccess.get_file_as_string(old)
	g.restore(old)
	t.check(not g.left_hand and g.sock.bone_name=="hand_r" and g.note.begins_with("已恢"),"old save defaults to right")
	t.check(before==FileAccess.get_file_as_string(old),"old file unchanged")
	await frame()

func paired(id):
	var expected=field.last_left if g.left_hand else field.last_right
	var world_transform=field.get_skeleton().global_transform*field.last_model
	var delta=world_transform.origin.distance_to(g.hand_prop.global_position)
	t.check(delta<.004 and field.posed and expected.is_finite(),"world hand and prop share a transform "+id+" %.4f"%delta)
	t.check(g.hand_prop.global_basis.determinant()>.3 and field.primary_error<.012,"positive world scale and reach "+id)
	if g.hand_view.visible:
		t.check(fp.posed and fp.primary_error<.012 and g.pov_prop.transform.is_equal_approx(fp.last_model),"view hand and prop share a transform "+id)
	elif g.guns.equipped>=0:
		var basis=g.guns.views[g.guns.equipped].basis
		t.check(g.guns.views[g.guns.equipped].visible and ((basis.determinant()<0.)==g.left_hand),"authored arms use selected side "+id)

func hand_pair(id):
	await equip(id)
	var inv=g.slots.duplicate()
	var ammo=g.guns.ammo.duplicate(true)
	var quick=g.quick.duplicate()
	var hand=g.hand_prop
	var actor_scale=g.actor.scale
	var original=field.last_right
	var original_arms=fp.last_right
	paired(id+" right")
	press(KEY_Y)
	await frame()
	paired(id+" left")
	t.check(g.left_hand and g.sock.bone_name=="hand_l" and g.active==id and g.hand_prop==hand and actor_scale==g.actor.scale,"no duplication or mirrored player "+id)
	t.check(field.mirrored.reflect(original).distance_to(field.last_left)<.012,"left hand takes former primary "+id)
	if g.hand_view.visible:
		t.check(fp.mirrored.reflect(original_arms).distance_to(fp.last_left)<.012,"first person reflection "+id)
	if id in ["knife","axe","sling1","pistol","glass","kit","spear0"]:await picture("left_"+id)
	if id=="knife" or id=="sling1":
		g.toggle_bag()
		await t.wait_pose()
		var studio=grip(g.ui.mannequin)
		t.check(studio.display and studio.posed and studio.display_prop.get_parent().bone_name=="hand_l" and studio.display_prop!=hand,"inventory left socket "+id)
		press(KEY_Y)
		t.check(g.left_hand,"no action behind bag "+id)
		g.toggle_bag()
	if id in ["knife","axe"]:
		g.play.click(false,true)
		await frame()
		press(KEY_Y)
		t.check(g.left_hand and g.play.guarding,"hold guard while swapping blocked "+id)
		g.play.click(false,false)
		await frame()
		g.play.click(true,true)
		var action=g.lock
		press(KEY_Y)
		t.check(g.left_hand and action in ["punch","swing"] and g.lock==action,"attack not skipped "+id)
		g.elapsed=g.anim.get_animation(action).length*.44
		await frame()
		paired(id+" left contact")
		await picture("attack_"+id)
		g.cancel()
	if g.guns.equipped>=0:
		g.guns.inspect_weapon()
		g.guns.tick(.24)
		await frame()
		press(KEY_Y)
		t.check(g.left_hand and g.guns.mode=="inspect","keep sight side in inspection "+id)
		g.guns.stop()
		await frame()
	press(KEY_Y)
	await frame()
	t.check(not g.left_hand and g.sock.bone_name=="hand_r" and g.slots==inv and g.quick==quick and ammo==g.guns.ammo,"two swaps preserve inventory, hotkeys and rounds "+id)

func reload_pair(id):
	await equip(id)
	var fx=g.guns
	var row=fx.ammo[fx.equipped]
	row.rounds=0
	if id=="pistol":
		g.slots.mag9="p4"
		fx.reload(false)
		t.check(not fx.mode and row.rounds==0 and not row.mag,"empty magazine alone has no ammunition")
		g.slots.ammo9="p5"
	if id=="double12":g.slots.buck12="p3"
	var before=fx.ammo.duplicate(true)
	var stuff=g.slots.duplicate()
	var focus=InputEventMouseButton.new()
	focus.button_index=MOUSE_BUTTON_RIGHT
	focus.pressed=true
	fx.input(focus)
	await frame()
	press(KEY_Y)
	t.check(fx.ads and g.left_hand,"aim lock "+id)
	await picture("sights_"+id)
	focus.pressed=false
	fx.input(focus)
	fx.reload(false)
	t.check(fx.mode=="reload","begin reload "+id+" "+g.note)
	fx.tick(.36*fx.duration)
	await frame()
	press(KEY_Y)
	t.check(fx.mode=="reload" and g.left_hand and before==fx.ammo and g.slots==stuff,"hold side during reload "+id)
	paired(id+" reload")
	await picture("reload_"+id)
	press(KEY_V)
	await frame()
	t.check(not g.first and g.actor.visible and g.sock.bone_name=="hand_l" and before==fx.ammo,"world view during reload "+id)
	press(KEY_H)
	fx.stop()
	t.check(before==fx.ammo and stuff==g.slots,"cancel returns ammo "+id)
	fx.reload(false)
	fx.tick(4.)
	await frame()
	t.check(row.rounds>0 and g.left_hand and g.active==id,"ammunition committed on selected side "+id)

func panel_at(position_:Vector3):
	panel.global_transform=g.cam.global_transform*Transform3D(Basis.IDENTITY,position_)
	await t.wait_frames(2)

func wall(id):
	await equip(id)
	var ordinary=g.hand_view.visible
	var view=g.hand_view if ordinary else g.guns.views[g.guns.equipped]
	var world_scale=g.hand_prop.global_basis.get_scale().abs()
	var original=g.cam.global_position
	var ammo=g.guns.ammo.duplicate(true)
	await panel_at(Vector3(0.,0.,-.263))
	await frame(.016)
	await frame(.09)
	t.check(g.hand_space.depth<.38 and g.hand_space.tested>0 and g.cam.global_position.is_equal_approx(original),"instant wall tuck without moving the eye "+filter+id)
	t.check(g.cam.near<.024 and g.hand_prop.global_basis.get_scale().abs().is_equal_approx(world_scale),"arm shadow keeps world scale "+filter+id)
	if ordinary:
		var box=(g.cam.global_transform.affine_inverse()*g.pov_prop.global_transform)*g.pov_prop.get_meta("hand_box")
		t.check(box.position.z>-.24 and box.end.z<-g.cam.near,"visible prop between wall and lens "+filter+id+" %.3f %.3f"%[box.position.z,box.end.z])
	if g.guns.equipped>=0:
		g.guns.fire()
		t.check(g.guns.clearance.blocked and g.guns.ammo==ammo,"visual correction cannot shoot through wall "+filter+id)
	if id in ["knife","glass","axe","sling1","pistol","kit"]:await picture("wall_"+id)
	await panel_at(Vector3(0.,5.,-.26))
	await frame(.02)
	var partial=g.hand_space.depth
	await frame(.52)
	t.check(partial<1. and g.hand_space.depth>.999 and absf(g.cam.near-.039)<.001 and view.basis.get_scale().abs().is_equal_approx(Vector3.ONE),"smooth release and no cumulative scale "+filter+id)

func run():
	var flags=OS.get_cmdline_user_args()
	if not flags.has("--hand-room") or FileAccess.file_exists("user://tishina_auto.json") or FileAccess.file_exists("user://street_01.json"):
		quit(2)
		return
	photos=album!="" and DisplayServer.get_name()!="headless"
	change_scene_to_file("res://review.tscn")
	await scene_changed
	g=current_scene
	t.g=g
	await t.wait_frames(4)
	t.check(g.identity.locked and g.portrait_stage==null,"ordinary new game")
	await t.wait_frames(5)
	g.set_physics_process(false)
	await round_trip()
	g.pawn.position=Vector3(0,.03,2.54)
	g.yaw=0.
	g.pawn.rotation.y=.0
	g.pitch=-.11
	g.zone.shift.set_time(800.)
	g.slots.glove="world"
	fp=grip(g.hand_view)
	field=grip(g.actor)
	for id in ["glass","can_a","pills","torch","supper0","paper","kit","motor_block","knife","axe","spear0","pistol","sling1","sling2","double12"]:
		await hand_pair(id)
	panel=StaticBody3D.new()
	var cs=CollisionShape3D.new()
	cs.shape=BoxShape3D.new()
	cs.shape.size=Vector3(4.,4.,.04)
	panel.add_child(cs)
	var block=MeshInstance3D.new()
	block.mesh=BoxMesh.new()
	block.mesh.size=cs.shape.size
	block.material_override=g.zone.surf("6e8879","oil")
	panel.add_child(block)
	g.add_child(panel)
	panel.position=Vector3(0.,6.,0.)
	for side in 2:
		filter="L_" if side else "R_"
		if side:press(KEY_Y)
		for id in ["glass","kit","can_a","supper0","knife","axe","spear0","pistol","sling1","sling2","double12"]:
			await wall(id)
	t.check(g.left_hand,"both hands covered by wall pass")
	panel.free()
	for id in ["sling1","sling2","pistol","double12"]:
		await reload_pair(id)
	print("RESULT ",t.count," checks, ",t.errors," failures")
	await t.finish()
