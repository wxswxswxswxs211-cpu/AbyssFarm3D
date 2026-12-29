extends "res://verify_west.gd"
const Wayside=preload("res://wayside.gd")
const Registry=preload("res://west_beats.gd")
const Z_=Vector3.BACK

func supplies(group,spots,title):
	var gathered=[]
	for id in group:
		var site=group[id][1]
		t.check(g.slots[id]=="world" and g.drops[id].visible and g.drops[id].position.distance_to(site)<.01,title+" item "+id)
		var support=g.cast(site+U*.066,site-U*.041)
		t.check(support.get("position",Vector3.ZERO).distance_to(site)<.024,"physical shelf "+id)
		var foot=spots[id]
		var aim=site+U*g.drop_height(id)*.49
		look_at_(foot,aim)
		t.check(g.near(id),"within reach "+id)
		use(id,aim)
		t.check(g.owns(id) and not g.drops[id].visible and g.ui.icon_for(id)!=null,"take "+id)
		if g.owns(id):gathered.append(id)
	return gathered

func files(group,kept):
	var path="user://before_district.json"
	t.check(g.store_game(path)==true,"save after collecting")
	var d=JSON.parse_string(FileAccess.get_file_as_string(path))
	g.restore(path)
	for id in kept:t.check(g.owns(id) and not g.drops[id].visible,"kept on load "+id)
	d.wayside=Wayside.POSTS.find(group)
	for batch in Wayside.POSTS.slice(d.wayside):
		for id in batch:
			for row in [d.items,d.scene.drops,d.opened,d.loads,d.wild.ages,d.wild.clocks]:row.erase(id)
	d.active="";d.quick=["","","","",""]
	d.erase("town_stage")
	d.p=[W.A.x+70.5,W.A.y+.045,W.A.z-4.]
	var fout=FileAccess.open(path,FileAccess.WRITE)
	fout.store_string(JSON.stringify(d));fout.close()
	var prior=FileAccess.get_file_as_bytes(path)
	g.restore(path)
	await t.wait_frames(2)
	for id in group:
		t.check(g.slots[id]=="world" and g.drops[id].visible and g.drops[id].position.distance_to(group[id][1])<.01,"migrated once to its own shelf "+id)
	t.check(prior==FileAccess.get_file_as_bytes(path),"migration read only")
	var bad=d.duplicate(true)
	bad.items[group.keys()[0]]="world"
	t.check(not Wayside.adapt(bad),"reject a partly forged group")

func examine():
	var spots={}
	for id in Registry.STOCK:
		var point=Registry.STOCK[id][1]
		var end=-67.754 if id.ends_with("foyer") else -74.65
		spots[id]=W.A+Vector3(point.x-W.A.x,1.061,end)
	await view("desk",Vector3(67.34,2.79,-74.36),Vector3(67.24,2.28,-76.44))
	var goods=await supplies(Registry.STOCK,spots,"registry")
	await files(Registry.STOCK,goods)

func trip():
	if not OS.get_cmdline_user_args().has("--motor") or FileAccess.file_exists("user://tishina_auto.json"):quit(2);return
	change_scene_to_file("res://review.tscn");await scene_changed
	for i in 9:await physics_frame
	g=current_scene;t.g=g;g.set_physics_process(false)
	port=g.region.port;m=g.motor;b=m.base;e=g.encounter
	g.running_tests=true;g.field_test=false
	proof=OS.get_environment("NORTH_QA_PROOF")
	fleet=m.fleet;city=g.region.west
	g.zone.shift.set_day(39)
	await relocate(W.A+Vector3(70.,1.068,-72.))
	light(12.)
	await t.wait_frames(3)
	await examine()
	print("RESULT %d checks, %d failures"%[t.count,t.errors])
	await t.finish()
