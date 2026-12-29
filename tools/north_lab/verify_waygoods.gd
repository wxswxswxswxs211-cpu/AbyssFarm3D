extends "res://verify_field_route.gd"
const WAY=preload("res://wayside.gd")
const S="user://wayside_new.json"
const O="user://wayside_old.json"
const BOARD=WAY.Base.BASE
var kit_count=0

func old_save():
	t.check(g.store_game(S),"initial fixture")
	var d=JSON.parse_string(FileAccess.get_file_as_string(S))
	var prior=d.duplicate(true)
	prior.erase("wayside")
	for batch in WAY.POSTS:
		for id in batch:
			prior.items.erase(id);prior.scene.drops.erase(id)
			prior.opened.erase(id);prior.loads.erase(id)
			prior.wild.ages.erase(id);prior.wild.clocks.erase(id)
	var file=FileAccess.open(O,FileAccess.WRITE)
	file.store_string(JSON.stringify(prior));file.close()
	var bytes=FileAccess.get_file_as_bytes(O)
	g.hp=31
	g.restore(O)
	t.check(g.hp==d.hp and bytes==FileAccess.get_file_as_bytes(O),"unmodified source")
	t.check(g.street.valid(prior) and g.street.valid(prior) and prior.items.size()==d.items.size(),"idempotent import")
	for batch in WAY.POSTS:
		for id in batch:
			t.check(g.slots[id]=="world" and g.drops[id].position.distance_to(batch[id][1])<.002,"stock "+id)
	for err in 10:
		var bad=d.duplicate(true)
		match err:
			0:bad.erase("wayside")
			1:bad.wayside=5.1
			2:bad.wayside=true
			3:bad.wayside=null
			4:bad.scene.drops.erase("kit_air")
			5:bad.items.erase("kit_air")
			6:bad.opened.can_a_tower=0
			7:bad.loads.erase("pet_air")
			8:bad.scene.drops.meds_air=[INF,0,1]
			9:bad.loads.can_a_tower=true
		t.check(not g.street.valid(bad),"reject damage "+str(err))

func get_stock(id,foot):
	var point=g.drops[id].position
	var support=g.cast(point+U*.062,point-U*.113)
	t.check(support and absf(support.position.y-point.y)<.026,"supported "+id+str(support.get("position",Vector3.ZERO)))
	var at=point+U*g.drop_height(id)*.5
	var bulk=AABB(at-Vector3(.045,.036,.048),Vector3(.09,.072,.096))
	for prop in get_nodes_in_group("small_dressing"):
		if prop.global_position.distance_to(at)>1.8:continue
		var space=prop.global_transform*prop.get_meta("dressing_box")
		t.check(not bulk.intersects(space),"clear of "+prop.name+" "+id)
	t.head(foot,.0,-.733)
	var dir=g.eye().direction_to(at)
	t.head(foot,atan2(-dir.x,-dir.z),asin(dir.y))
	t.check(g.near(id) and g.focused()==id,"sight "+id+" got "+str(g.focused())+" "+str(g.cast(g.eye(),at).get("position","")))
	if g.focused()!=id:return
	g.prompts=g.action_hint(g.focused())
	t.press_key(KEY_F);g.timeline(1.241)
	t.check(g.owns(id) and not g.drops[id].visible,"take with F "+id)
	if g.owns(id):kit_count+=1

func run():
	await start("waygoods","aid")
	g.running_tests=true;g.pawn.show()
	old_save()
	await calendar(11,838)
	air.set_weather(g,0,true)
	await warp(BOARD+Vector3(.0,.116,.0))
	g.zone.paint_sky()
	await show_at("desk",BOARD+Vector3(-11.672,1.743,.669),WAY.DESK+U*.104,51.)
	await show_at("meds",WAY.RACK+Vector3(-.912,1.091,1.06),WAY.RACK+U*.085,55.)
	await show_at("tools",WAY.SHOP+Vector3(-.328,.838,1.323),WAY.SHOP+U*.143,53.)
	await show_at("tower",WAY.TOWER+Vector3(-.356,.751,1.18),WAY.TOWER+U*.161,57.)
	g.pawn.show();g.cam.fov=74.
	var list=WAY.POSTS[0]
	for id in list:
		var p=list[id][1]
		var at=Vector3(p.x,4.108,p.z+1.07)
		if id in ["kit_air","meds_air"]:at=Vector3(2743.968,5.935,p.z+.578)
		elif id.ends_with("tower"):at=Vector3(p.x,19.787,p.z+.926)
		elif id.ends_with("apron"):at=Vector3(p.x,4.059,p.z+.923)
		get_stock(id,at)
	if kit_count==list.size():
		t.check(g.loads.pet_air and not g.opened.can_c_air and g.street.weapon("lug_apron"),"real supplies")
		g.motor.fleet.set_panel(g.motor.fleet.live[37],1,true)
		t.check(g.store_game(S),"write checked session")
		await warp(g.START)
		g.hp=17
		g.restore(S)
		t.check(g.hp!=17 and g.motor.fleet.opened(g.motor.fleet.live[37],1),"parked car open after restored visit")
		for id in list:t.check(g.owns(id) and not g.drops[id].visible,"no restock "+id)
	end()
