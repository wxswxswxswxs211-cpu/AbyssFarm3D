extends "res://verify_armory.gd"
const Arc=preload("res://shot_path.gd")
const Reply=preload("res://shot_response.gd")
const Shots=preload("res://range_supply.gd")
const Line=preload("res://fireline.gd")
var row=[]
var origin=Vector3(0.,66.,-11.)
var target=Vector3.ZERO
var flash_names=["pistol","ns_gold","ns_silver","sling1","sling2","ns_akm","ns_mosin","barrett","ns_cross"]

func get_load(id,pellets=""):
	if pellets:return Shots.SHOTS[pellets]
	if id in Book.GUNS:return Book.params(id)
	return Shots.SHOTS.get(id,Shots.SHOTS.rifle if id=="sling1" else Shots.SHOTS.pistol)

func model(id,pellets="",quiet=false):
	var key=pellets if pellets else "pistol" if id=="pistol" else id
	return Reply.make(id,key,get_load(id,pellets),quiet)

func trace(id,from,dir,pellets=""):
	var unit=get_load(id,pellets)
	return Reply.packet(model(id,pellets),from,dir*unit.speed,unit.power)

func curve():
	var families=[]
	var waves=[]
	var keys={}
	for id in Book.GUNS.keys()+["pistol","sling1","sling2","eagle","awm","barrett"]:
		var p=model(id,"buck12" if id in Book.MIXED or id=="sling2" else "")
		if p.family not in families:families.append(p.family)
		var sequence=Vector3(p.skew,p.settle,p.depth)
		if sequence not in waves:waves.append(sequence)
		keys[id]=p
		t.check(p.settle>.06 and p.recover<1. and p.damage>0 and p.width>0. and (p.glow>0.)==(p.family!="arrow"),"profile "+id)
	print("PROFILES ",families," combinations ",waves.size())
	t.check(waves.size()>65 and families.size()>=12,"action profiles plus shared finishes")
	t.check(keys.ns_silver.damage==keys.ns_gold.damage and keys.ns_silver.settle==keys.ns_gold.settle,"plating carries no damage advantage")
	t.check(keys.ns_gold.depth>keys.pistol.depth*2. and keys.ns_gold.glow>keys.sling1.glow and keys.barrett.glow>keys.ns_gold.glow,"light groups")
	t.check(model("ns_gold","",true).glow<keys.ns_gold.glow*.08,"muffled emission")
	t.check(keys.pistol.width<keys.sling1.width and keys.sling1.width<keys.ns_gold.width and keys.ns_gold.width<keys.awm.width and keys.awm.width<keys.barrett.width,"mark family order")
	t.check(keys.sling1.damage<keys.ns_akm.damage and keys.ns_akm.damage<keys.ns_gold.damage and keys.ns_gold.damage<keys.ns_mosin.damage,"cartridge and action damage")
	var sample=[]
	for steps in [1,3,8,16]:
		f.response.clear();f.kick=0.;g.pitch=.0;g.yaw=.0
		f.response.impulse(f,keys.eagle,.093,.043)
		for i in steps:f.response.advance(f,.193/steps)
		var result=Vector3(g.pitch,g.yaw,f.kick)
		if not sample.is_empty():t.check(result.distance_to(sample.front())<.000001,"recoil substeps "+str(steps))
		sample.append(result)
	t.check(sample.front().x>0. and sample.front().x<.043 and sample.front().z<.02,"partial climb and smooth return")
	f.response.advance(f,2.)
	t.check(f.kick==0.,"settled after shot")

func clear_mob():
	for z in row:
		g.encounter.mob.erase(z)
		z.free()
	row.clear()

func fresh():
	f.live.clear();f.impacts.clear()
	for z in row:z.hp=500

func rounds(id,step):
	fresh()
	var bullet=trace(id,target+Vector3.BACK*1.68,Vector3.FORWARD)
	f.live.append(bullet)
	var n=0
	while not f.live.is_empty() and n<400:
		f.flight(step)
		n+=1
	var spent=[]
	for z in row:spent.append(500-z.hp)
	return spent

func following():
	g.encounter.reset()
	for i in 4:row.append(g.encounter.spawn(0,origin+Vector3.FORWARD*i*1.33))
	await t.wait_frames(3)
	for z in row:z.rotation.y=0.
	target=g.encounter.targets(row.front())[1][1]
	for id in ["pistol","ns_g19","eagle","ns_gold","ns_silver","sling1","ns_akm","ns_mosin","awm","barrett","ns_cross"]:
		var profile=model(id)
		var one=rounds(id,.057)
		var many=rounds(id,.0018)
		print("CONTACT ",id," ",one," ",many)
		t.check(one==many,"no repeated hit on successive frames "+id)
		t.check(one[0]>0 and one.count(0)==3-profile.bodies,"targets in line "+id)
		t.check(one[0]<=profile.damage and (profile.bodies==0 or one[0]>one[1] and one[1]>0),"energy at exit "+id)
	var panel=g.zone.collide(g.zone,target+Vector3.FORWARD*.646,Vector3(2.,2.,.08))
	panel.set_meta("surface","wood")
	await t.wait_frames(1)
	var plain=rounds("sling1",.06)
	t.check(plain[0]>0 and plain[1]==0 and f.impacts.count==1,"wall after first victim")
	var heavy=rounds("barrett",.06)
	t.check(heavy[0]>0 and heavy[1]>0 and heavy[0]>heavy[1] and f.impacts.count==2,"charged cover after first victim")
	panel.free()
	clear_mob()

func panel_case(surface,thickness,yaw,through,id="barrett"):
	fresh()
	var point=origin+Vector3.UP*1.33
	var wall=g.zone.collide(g.zone,point,Vector3(3.91,2.,thickness))
	wall.set_meta("surface",surface)
	wall.rotation.y=yaw
	var stop=g.zone.collide(g.zone,point+Vector3.FORWARD*1.1,Vector3(3.,2.,.921))
	stop.set_meta("surface","stone")
	wall.force_update_transform();stop.force_update_transform()
	var shell=trace(id,point+Vector3.BACK*1.5,Vector3.FORWARD)
	f.live.append(shell)
	f.flight(.05)
	var marks=f.impacts
	var label=surface+" "+id+" "+str(thickness)+" "+str(yaw)
	t.check(f.live.is_empty() and marks.count==(3 if through else 1),label+" obstruction")
	t.check(is_instance_valid(marks.latest) and marks.latest.get_parent()==(stop if through else wall),label+" stops at correct surface")
	if through and marks.count==3:
		var a=marks.pool[0];var b=marks.pool[1]
		t.check(b.get_meta("exit_face",false) and b.global_basis.y.dot(a.global_basis.y)<-.985 and a.size.x<b.size.x and a.texture_albedo!=b.texture_albedo,label+" reverse face and exit crater")
		t.check(absf((a.global_position-b.global_position).dot(wall.global_basis.z)-thickness-.024)<.003,label+" shape thickness")
	fresh()
	wall.free();stop.free()

func cover():
	panel_case("wood",.07,.52,true)
	panel_case("stone",.115,.0,true)
	panel_case("metal",.062,.51,true)
	panel_case("stone",.184,.98,false)
	panel_case("earth",.05,.0,false)
	panel_case("stone",.78,.0,false)
	panel_case("metal",.46,.0,false)
	panel_case("wood",.12,.0,false,"pistol")
	panel_case("wood",.12,.0,false,"sling1")
	panel_case("wood",.12,.0,false,"eagle")
	var pos=origin+Vector3.UP*1.34
	var plate=g.zone.collide(g.zone,pos,Vector3(2.,2.,.17))
	plate.set_meta("surface","wood")
	plate.force_update_transform()
	for action in ["finish","moved","released","overlap"]:
		fresh()
		var other=null
		if action=="overlap":
			other=g.zone.collide(g.zone,pos,Vector3.ONE*.12);other.force_update_transform()
		var shot=trace("barrett",pos+Vector3.BACK*.47,Vector3.FORWARD)
		f.live.append(shot);f.flight(.446/341.)
		t.check(f.impacts.count==1 and f.live.size()==(0 if other else 1) and (other or shot.has("pending")),"sub-frame entry "+action)
		if action=="moved":plate.position.y+=.38;plate.force_update_transform()
		if action=="released":plate.free()
		f.flight(.006)
		t.check(f.impacts.count==(2 if action=="finish" else 1) and f.live.size()==(1 if action=="finish" else 0),"bounded exit "+action)
		if is_instance_valid(plate):plate.position=pos;plate.force_update_transform()
		if is_instance_valid(other):other.free()
		if action=="released":
			plate=g.zone.collide(g.zone,pos,Vector3(2.,2.,.17));plate.set_meta("surface","wood");plate.force_update_transform()
	plate.free()
	fresh()

func fragments():
	var spray=f.impacts.spray
	var sea=Vector3(7238.,-18.,4410.)
	var basin=Vector3(-2900.,Arc.Coast.FLOW.water(-2900.,-3966.),-3966.)
	for pos in [sea,basin]:
		fresh()
		var splash=Arc.touches_water(pos+U,pos-U)
		t.check(splash.is_finite() and splash.distance_to(pos)<.001,"physical water surface "+str(pos))
		f.live.append(trace("sling1",pos+U,Vector3.DOWN));f.flight(.019)
		t.check(f.live.is_empty() and spray.last=="water" and not f.impacts.pool and spray.cloud.size()==4,"spray clears projectile without floating decal")
	t.check(not Arc.touches_water(Vector3(0,3,0),Vector3(0,-20,0)).is_finite(),"no inland ocean")
	fresh()
	for material in ["metal","stone","wood","snow","glass","plaster","earth","water","textile"]:
		spray.impact(target,Vector3.BACK,material,"rifle")
		spray.tick(.007)
		t.check(spray.last==material and spray.solid.visible_instance_count==spray.flecks.size() and spray.flecks.size()>0,"impact "+material)
	for i in 62:
		spray.impact(target,Vector3.BACK,"stone","heavy_scope")
		spray.tick(.0007)
	t.check(spray.flecks.size()==spray.LIMIT and spray.cloud.size()==spray.MOTES,"bounded particles")
	spray.tick(.74)
	t.check(not spray.flecks and not spray.cloud and not spray.solid.visible_instance_count and not spray.haze.visible_instance_count,"no residual effects after cooldown")

func contact_sheet():
	var pos=origin+Vector3.UP*4.03
	g.encounter.fx.reset()
	var bodies=[]
	var kinds=["stone","wood","metal"]
	var shots=["pistol","sling1","ns_gold","awm","barrett"]
	var colors=["968f80","856852","656967"]
	for i in 3:
		var loc=pos+Vector3.UP*(1.-i)*.318
		var surface=g.zone.box(loc,Vector3(1.82,.308,.176),colors[i],"",false)
		surface.layers|=f.impacts.SURFACE_LAYER
		var panel=g.zone.collide(surface,Vector3.ZERO,surface.mesh.size)
		panel.set_meta("surface",kinds[i]);panel.force_update_transform()
		bodies.append(surface)
		var seen=[]
		for j in 5:
			var end=loc+Vector3.RIGHT*(j-2)*.359
			var hit=g.cast(end+Vector3.BACK*.9,end)
			f.impacts.stamp(hit,false,model(shots[j]).family)
			var m=f.impacts.latest
			t.check(m!=null and m.get_parent()==panel and not m.texture_albedo in seen,"visible and distinct "+kinds[i]+" "+shots[j])
			if m:seen.append(m.texture_albedo)
	await show_at("surfaces",pos+Vector3.BACK*1.599,pos,38.)
	fresh()
	for b in bodies:b.free()

func actual():
	g.pawn.show();g.first=true
	for id in flash_names:
		reset_inventory()
		t.head(g.START,0.,-.044)
		give(id)
		if id in Book.GUNS:
			give(id+"_box")
			if Book.mag(id):give(id+"_clip")
		elif id in Line.RIG:
			give(Line.MAG[id]);give(Line.CASE[id])
		elif id=="pistol":give("mag9");give("ammo9")
		t.check(g.kit.select(id),"equip "+id)
		f.tick(1.);f.stop()
		if id not in ["sling1","sling2"]:
			f.reload(false);f.tick(6.);f.stop()
		g.camera_tick(.35)
		await frame()
		f.fire()
		var b=f.burst
		var arrow=id=="ns_cross"
		var depth=g.cam.to_local(b.origin)
		if b.follow and not arrow:
			var st=g.cam.global_transform.affine_inverse()*b.socket.global_transform
			print("BARREL ",id," ",st*b.socket_at," y ",st.basis.y.normalized()," z ",st.basis.z.normalized())
		print("SOURCE ",id," ",depth," follow ",b.follow," direction ",b.axis.dot(-g.cam.global_basis.z))
		t.check(f.live.size()>0 and b.started!=arrow and f.flash.visible!=arrow,"muzzle signature "+id)
		if not arrow:
			t.check(depth.z<-.25 and depth.z> -1.92 and absf(depth.x)<.61 and b.axis.dot(-g.cam.global_basis.z)>.46,"emission in front "+id)
			t.check(b.follow and b.fire.get_surface_count()==1,"anchored geometry "+id)
			t.check(f.live.front().family==b.profile.family,"matching shot response "+id)
		f.live.clear()
		f.tick(.007)
		await frame(.007)
		await picture(id+"_fire")
		f.tick(.074)
		await frame(.074)
		if id in ["ns_gold","sling1","barrett"]:await picture(id+"_return")
		f.tick(1.)
		t.check(not f.flash.visible and not b.started and not b.bits and not b.smoke,"clean pulse "+id)

func run():
	await start("shot-path","flight")
	f=g.guns;g.running_tests=true;g.field_test=false
	await calendar(8,845.)
	air.set_weather(g,0,true);g.zone.paint_sky()
	clean=g.slots.duplicate();keep=g.quick.duplicate()
	curve()
	await following()
	cover()
	fragments()
	await contact_sheet()
	await actual()
	reset_inventory()
	end()
