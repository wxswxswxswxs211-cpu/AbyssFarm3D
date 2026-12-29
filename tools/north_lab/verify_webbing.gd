extends "res://verify_fever_fits.gd"
const Gear=preload("res://issued_kit.gd")
const SAMPLE=[["camp_watch",2],["camp_radio",0],["camp_orderly",1],["camp_perimeter",3],["port_duty",0],["port_police",1],["guard_evidence",2],["dock_hall",0],["watch_tea",3],["watch_queue",0],["west_street",1],["port_bus",3],["platform",4],["crossing",5],["west_lane_0_1",2]]

func base_height(b,layer):
	var bind=b.fit.book.skin
	var trans=[]
	for id in bind.get_bind_count():
		var j=bind.get_bind_bone(id)
		if j<0:j=b.sk.find_bone(bind.get_bind_name(id))
		trans.append(b.sk.get_bone_global_pose(j)*bind.get_bind_pose(id))
	var low=1000.
	var a=layer.mesh.surface_get_arrays(0)
	if layer.mesh.get_blend_shape_count()>0 and layer.get_blend_shape_value(0)>.999:
		a[Mesh.ARRAY_VERTEX]=layer.mesh.surface_get_blend_shape_arrays(0)[0][Mesh.ARRAY_VERTEX]
	for j in a[Mesh.ARRAY_VERTEX].size():
		var v=a[Mesh.ARRAY_VERTEX][j]
		var p=Vector3.ZERO
		for n in 4:p+=(trans[a[Mesh.ARRAY_BONES][j*4+n]]*v)*a[Mesh.ARRAY_WEIGHTS][j*4+n]
		low=minf(p.y,low)
	return low

func run():
	if not OS.get_cmdline_user_args().has("--webbing") or FileAccess.file_exists("user://tishina_auto.json"):
		quit(2);return
	photos=album!="" and DisplayServer.get_name()!="headless"
	prefix="duty_"
	mount()
	var faces={}
	for j in SAMPLE.size():
		var id=SAMPLE[j][0]
		var k=SAMPLE[j][1]
		var b=actor(id,k)
		var fit=b.fit
		var gear=fit.gear
		if j==SAMPLE.size()-1 and gear.layers.is_empty():
			b.outfit("west_street")
		faces[fit.face_key+"_"+str(fit.profile)]=true
		var ids=gear.names.keys()
		t.check(ids.size()==2 and Gear.HEAD in ids and not fit.frames[2].visible,"paired gear "+id)
		var count=[]
		for level in 3:
			fit.show_level(level)
			var amount=0
			for part in ids:
				var layer=gear.layers[part]
				t.check(layer.visible and layer.mesh.resource_name.ends_with(str(level)) and layer.skin==fit.book.skin and layer.get_node(layer.skeleton)==b.sk,"same pose "+id+" "+str(level))
				amount+=layer.mesh.surface_get_array_index_len(0)/3
			count.append(amount)
			t.check(amount>=164 and amount<5400 and (level==0 or count[level-1]>amount),"falloff "+id+" "+str(level))
		fit.show_level(0)
		for phase in [.1,.43,.62,.84]:
			b.pose("strike",phase,1.,.04)
			t.check(b.sk.get_bone_global_pose(b.head_id).is_finite(),"head follows attack "+id+" "+str(phase))
		b.pose("idle",0.,0.,.055)
		if j in [0,1,2,4,5,6,7,8,9,10,14]:
			var v=b.head_point()
			var q=v+Vector3.DOWN*.266
			await view(id,q,q+Vector3(.29,.032,-1.32),43.)
			if j in [0,1,4,9,10]:
				await view(id+"_back",q,q+Vector3(-.874,.172,1.47),37.)
			if j in [1,5,7,9]:
				b.pose("strike",.54,.0,.06)
				q=b.head_point()+Vector3.DOWN*.122
				await view(id+"_attack",q,q+Vector3(.615,.12,-.953),39.)
		b.pose("dead",1.,.0,.43)
		var values=[]
		for key in ids:values.append(base_height(b,gear.layers[key]))
		var landed=supports(b)
		print("LOAD ",id," ",count," ",values," ",landed)
		t.check(values.min()>-.005 and values.max()<.023 and landed.low>-.023,"floor at hat and shoulders "+id)
		if Gear.PACK in ids:
			b.fit.show_level(1);b.fit.show_level(0)
			var pressure=gear.layers[Gear.PACK].get_blend_shape_value(0)
			t.check(is_equal_approx(pressure,1. if k<4 else 0.),"only compress when on back "+id)
		if j in [0,1,5,7,9,11,13]:
			await view(id+"_rest",b.joint("spine_02")+Vector3(0.,0.,.22),Vector3(1.1,1.334,-.2),46.)
		gear.apply(fit,Gear.HEAD)
		var check1=supports(b)
		gear.apply(fit,ids[1])
		var check2=supports(b)
		var crown=base_height(b,gear.layers[Gear.HEAD])
		t.check(check1.head<.056 and check1.low>-.025 and check2.low>-.025 and crown>-.006 and crown<.025,"neck rests with either layer removed "+id)
		gear.apply(fit,Gear.HEAD)
		t.check(not gear.layers[Gear.HEAD].visible and fit.frames[2].visible and gear.layers[ids[1]].visible,"independent cap "+id)
		gear.apply(fit,Gear.HEAD|ids[1]);fit.show_level(1);fit.show_level(0)
		t.check(not gear.layers[ids[1]].visible and gear.layers[ids[1]].mesh==null,"removed across detail levels "+id)
		clear()
	t.check(faces.size()>=7,"distinct fitted faces "+str(faces.size()))
	for j in [0,1,2,3]:
		var line=SAMPLE[[4,1,7,10][j]]
		var b=actor(line[0],line[1],Vector3((j-1.5)*.86,.0,.0))
		b.rotation.y=float(j-1.5)*.27
		b.pose("idle",.0,.0,.143*j)
	await view("rollcall",Vector3(0.,.955,.0),Vector3(.07,1.279,-4.33),29.)
	clear()
	for j in 4:
		var line=SAMPLE[[0,2,5,9][j]]
		var b=actor(line[0],line[1],Vector3((j-1.5)*.79,.0,.0))
		b.rotation.y=float(j-1.5)*.23
		b.pose("idle",.0,.0,.219*j)
	await view("section",Vector3(0.,1.01,.0),Vector3(.047,1.203,-4.22),30.)
	clear()
	stage.free()
	await process_frame
	print("RESULT ",t.count," checks, ",t.errors," failures")
	quit(0 if t.errors==0 else 1)
