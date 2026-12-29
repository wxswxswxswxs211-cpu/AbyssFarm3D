extends "res://verify_fleet.gd"

const BAY_FILE="user://north_bay_swap.json"
var yard
var loose=[]

func see_service(slot,index):
	var car=fleet.live[slot]
	var key="bay"+str(index)
	var tr=fleet.matrix(car)
	for distance in [2.97,3.11,3.39,2.84,3.62]:
		for x in [0.,.47,-.47,.86,-.86,1.28,-1.28]:
			var pos=Vector3(x,0.,distance*(1 if car.engine_end else -1))
			if index>=5:
				pos=Vector3((distance-1.12)*(1 if (index-5)%2 else -1),0.,(1.31 if index>=7 else -1.29)+x)
			var at=footprint(tr*pos)
			if at==null:continue
			var targets=[]
			yard.add_targets(g,car,targets,pos,fleet.opened(car,car.engine_end))
			for item in targets:
				if item[0]!=key:continue
				look_at_(at,tr*item[1])
				if g.focused()==fleet.road.service.key(slot,key):return true
	print("MISSED ",slot," ",index," active ",g.active," focused ",g.focused())
	return false

func touch(slot,i,id=""):
	var taking=id==""
	var tool="lug_11" if taking else id
	if g.active!=tool:g.kit.select(tool)
	t.check(g.active==tool,"hold "+tool)
	var ok=see_service(slot,i)
	t.check(ok,"reach "+str(slot)+" "+yard.NAMES[i])
	if not ok:return ""
	var action=g.action_hint(g.focused())
	var noise=e.noise.count
	var before=g.slots.duplicate()
	press()
	var current=yard.config(slot)
	var changed=""
	for k in g.slots:
		if g.slots[k]!=before[k] and g.owns(k):changed=k
	if taking:
		t.check(current[i]=="" and changed!="" and yard.location(changed)==mini(i,5),"loose "+changed+" "+action)
	else:
		t.check(current[i]==id and g.slots[id]=="used","installed "+id+" "+action)
	t.check(e.noise.count>noise,"audible work")
	return changed

func portrait(slot,key):
	var car=fleet.live[slot]
	var bay=car.bays[car.engine_end]
	var found=0
	for node in bay.get_children():
		if not node.has_meta("part_index"):continue
		var index=node.get_meta("part_index")
		var rack=yard.config(slot)
		if index==0:
			t.check(node.mesh==m.garage.cache[yard.ENG_ART[yard.power(slot)]],"display correct power unit "+key)
			print("ENGINE ",key," ",yard.ENG_ART[yard.power(slot)]," ",node.mesh.get_aabb())
		t.check(node.visible==(rack[index]!="" and (index!=3 or rack[0]!="")),"visual part "+key+" "+str(index))
		found+=1
	t.check(found==5,"visible sockets "+key)
	if not proof or DisplayServer.get_name()=="headless":return
	var tr=fleet.matrix(car)
	look_at_(tr*Vector3(-.255,.023,-3.209),tr*Vector3(.076,.74,-1.37))
	g.frames=751;g.prompts=g.action_hint(g.focused());g.note_time=0.;g.ui.status()
	for i in 4:await process_frame
	await RenderingServer.frame_post_draw
	t.check(root.get_texture().get_image().save_jpg(proof.path_join("exchange_"+key+".jpg"),.96)==OK,"capture "+key)

func archive():
	g.store_game(BAY_FILE)
	var data=JSON.parse_string(FileAccess.get_file_as_string(BAY_FILE))
	t.check(data is Dictionary and g.street.valid(data.duplicate(true)),"workshop archive accepted")
	return data

func trip():
	if not OS.get_cmdline_user_args().has("--motor") or FileAccess.file_exists("user://tishina_auto.json"):quit(2);return
	change_scene_to_file("res://review.tscn");await scene_changed
	for i in 9:await physics_frame
	g=current_scene;t.g=g;g.set_physics_process(false)
	port=g.region.port;m=g.motor;b=m.base;e=g.encounter
	g.running_tests=true;g.field_test=false
	proof=OS.get_environment("NORTH_QA_PROOF")
	fleet=m.fleet
	capsule.radius=.286;capsule.height=1.795
	g.zone.shift.set_day(9);g.zone.shift.set_time(766.);g.zone.shift.set_weather(g,0,true)
	g.zone.paint_sky();g.region.weather(g)
	await relocate(Sites.START[16][2]+Vector3(0.,.18,3.2))
	yard=m.garage.yard
	g.slots.lug_11=g.bag_slot();g.refresh()
	var old=archive()
	old.motor.garage.erase("exchange")
	for id in yard.spares:old.items.erase(id)
	t.check(g.street.valid(old),"migrate before stock identities")
	var front=fleet.live[16]
	hit(front,front.engine_end)
	await portrait(16,"before")
	for i in 9:
		var id=touch(16,i)
		if id=="":break
		loose.append(id)
		if i==2:await portrait(16,"open")
	if loose.size()==9:
		t.check(yard.flags(fleet.road.rows[16]).count(false)==6,"remove four independent tyres and engine systems")
		archive()
		await relocate(Sites.START[19][2]+Vector3(0.,.18,3.2))
		g.restore(BAY_FILE);m.tick(1.)
		t.check(yard.config(16).count("")==9,"empty rack after reload")
		for id in loose:t.check(g.owns(id),"player retained "+id)
		for i in range(8,0,-1):touch(16,i,loose[i])
		t.check(yard.missing(16)==0,"missing motor only")
		if target_service(fleet.live[16],"seat0"):
			press()
			t.check(not m.ready_to_move(),"no start with engine removed")
			if m.seat>=0:m.leave(g)
		else:t.check(false,"seat while vehicle incomplete")
		await relocate(Sites.START[19][2]+Vector3(0.,.18,3.2))
		hit(fleet.live[19],fleet.live[19].engine_end)
		var other=touch(19,0)
		if other:
			t.check(yard.original(other)=="unit_eight","donor V8")
			touch(19,0,loose[0])
			await relocate(Sites.START[16][2]+Vector3(0.,.18,3.2))
			touch(16,0,other)
			t.check(yard.power(16)==2 and yard.power(19)==0 and yard.missing(16)==-1,"engine transfer both directions")
			var data=archive()
			for prop in ["twice","in_pocket","mismatch","skip","tyre"]:
				var copy=data.duplicate(true)
				var rows=copy.motor.garage.exchange.rows
				match prop:
					"twice":rows[0][1][0]=rows[1][1][0]
					"in_pocket":copy.items[other]=g.bag_slot()
					"mismatch":rows[0][1][0]="exchange_coolant_3"
					"skip":copy.motor.garage.erase("exchange")
					"tyre":rows[0][1][7]=rows[0][1][5]
				t.check(not g.street.valid(copy),"reject "+prop)
			await relocate(Vector3.ZERO)
			g.restore(BAY_FILE);m.tick(1.)
			t.check(yard.power(16)==2 and yard.power(19)==0,"two engines held through a region change")
			await portrait(16,"after")
			hit(fleet.live[16],0)
			if target_service(fleet.live[16],"seat0"):
				press()
				t.check(m.seat==0 and m.garage.tune(m)==2 and m.ready_to_move(),"replacement engine drives the car")
				m.leave(g)
			else:t.check(false,"access after refit")
			hit(fleet.live[16],0)
			var donor=touch(16,0)
			t.check(donor==other,"detaching part returns the original identity")
	print("RESULT %d checks, %d failures"%[t.count,t.errors])
	await t.finish()
