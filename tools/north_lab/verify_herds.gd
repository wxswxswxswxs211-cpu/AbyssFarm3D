extends "res://verify_field_route.gd"
var herd
const P=preload("res://coast_plan.gd")
const PATH="user://herds.json"
var picked={}

func step(seconds):
	for i in ceili(seconds/.05):
		zoo.calls.update(g,.05)
		herd.tick(g,.05,zoo.calls)

func locate(site):
	var q=Vector3(site[1],P.height(site[1],site[2]),site[2])
	herd.next_update=.0
	await warp(q+Vector3(0.,.06,32.))
	var key=site[0]+"."+str(int(q.x))+"."+str(int(q.z))+"."
	for i in 3:
		if herd.active.has(key+str(i)):return herd.active[key+str(i)]
	return null

func picture_of(a,label):
	var shape=a.data
	var center=a.model.position+U*shape.height*.625*a.scale_
	var f=a.direction()
	var eye=center+f*2.7+f.cross(U)*4.1+U*.55
	if g.cast(eye,center):eye=center+f*2.7-f.cross(U)*4.1+U*.55
	await show_at(label,eye,center,32. if a.kind=="stag" else 24.)

func survey():
	for i in herd.HOME.size():
		var site=herd.HOME[i]
		var animal=await locate(site)
		t.check(animal!=null,"real population "+str(site))
		if animal==null:continue
		print("HOME ",site[0]," ",animal.home," ",P.road_gap(animal.home.x,animal.home.z)," m")
		t.check(herd.active.size()<=herd.LIMIT,"small live set "+str(i))
		t.check(absf(g.region.ground_at(animal.model.position.x,animal.model.position.z)-animal.model.position.y)<.034,"walkable floor "+str(i))
		if picked.has(animal.kind):continue
		picked[animal.kind]=true
		animal.state("rest",3.)
		step(1.23)
		await picture_of(animal,animal.kind)
		for a in herd.active.values():t.check(a.model.position.is_finite() and a.health>0,"landed "+a.id)
		animal.state("browse",3.)
		step(1.53)
		var head=animal.head.global_position
		var nose=animal.head.to_global(animal.data.nose-animal.data.head)
		t.check(nose.y<animal.model.position.y+.56 and nose.y>=animal.model.position.y-.13,"grazing muzzle "+animal.kind)
		await picture_of(animal,animal.kind+"_feed")
		var eye=head+animal.direction()*.829+animal.direction().cross(U)*1.46+U*.206
		await show_at(animal.kind+"_head",eye,head.lerp(nose,.4),26.)
		t.check(animal.health==animal.pattern[0],"fresh "+animal.id)
	t.check(picked.has_all(["stag","boar","bear","cow"]),"four species inclusive of both deer profiles")

func combat():
	var a=await locate(herd.HOME[0])
	if not a:return
	g.pawn.position=a.model.position+U*.012+Vector3.RIGHT*16.
	var old=a.model.position
	g.encounter.delay=.0;g.encounter.breathing_room=.0;g.encounter.recovery=.0
	g.encounter.alert(.6)
	t.check(a.mode=="flee" and a.alarm>0.,"startled")
	step(2.8)
	t.check(a.model.position.distance_to(old)>3. and a.model.position.distance_to(g.pawn.position)>16.,"flight away from firearm")
	a.model.position=old
	a.model.rotation=Vector3.ZERO
	a.state("rest",8.);a.stiff=81.;a.alarm=35.
	a.speed=.0
	a.animate(.3)
	var x=a.head.global_position
	var left=x+Vector3.LEFT*1.42
	var right=x+Vector3.RIGHT*1.42
	var test=g.encounter.trace(left,right)
	t.check(test and test.target==a.model and test.zone=="head","first head contact")
	if not test:return
	g.encounter.apply_hit(test.target,test.point,Vector3.RIGHT,"head",15,true)
	t.check(a.health==a.pattern[0]-40,"head multiplier")
	var near=a.targets()[1][1]
	var cover=g.zone.collide(g.zone,near+Vector3.LEFT*.79,Vector3(.24,1.88,1.62))
	await t.wait_frames(3)
	var hit=g.cast(near+Vector3.LEFT*1.82,near)
	t.check(hit and not g.encounter.trace(near+Vector3.LEFT*1.82,hit.position),"wall clips hunting ray")
	cover.free()
	g.pawn.position=old+Vector3.LEFT*1.08
	g.yaw=-PI*.5;g.pitch=-.502
	g.active="axe"
	g.slots.axe="p17"
	t.check(g.encounter.melee(3.),"axe reaches live shoulder")
	t.check(a.health==0 and a.mode=="down","melee follows shot")
	var instance=a.id
	var meat=g.drops.meat3.position
	t.check(g.slots.meat3=="world" and g.slots.meat4=="world" and g.drops.meat3.visible and meat.distance_to(old)<.96,"meat on site")
	g.encounter.apply_hit(a.model,test.point,Vector3.RIGHT,"head",50,true)
	t.check(g.slots.meat5=="used","no double harvesting")
	g.active="";g.slots.axe="world"
	g.refresh()
	step(1.5)
	await picture_of(a,"resting")
	t.check(g.store_game(PATH),"write forage save")
	var d=JSON.parse_string(FileAccess.get_file_as_string(PATH))
	t.check(herd.valid(d) and d.herds.has(instance) and d.herds[instance][0]==0. and d.scene.drops.has("meat3"),"timer and meat persisted")
	await warp(Vector3(-762.,1.,-345.))
	step(.52)
	t.check(not herd.active.has(instance),"released with cell")
	herd.losses.clear()
	g.restore(PATH)
	await t.wait_frames(4)
	step(.4)
	t.check(not herd.active.has(instance) and herd.losses.has(instance),"no duplicate after load")
	t.check(g.slots.meat3=="world" and g.drops.meat3.position.distance_to(meat)<.002,"preserves drop")
	if herd.losses.has(instance):
		herd.losses[instance][1]=.18
		step(.84)
		t.check(herd.active.has(instance) and not herd.losses.has(instance),"later recruitment")
	var modern=d.duplicate(true)
	modern.items.erase("meat17")
	t.check(not g.street.valid(modern),"missing current harvest slot is corruption")
	var saved=d.herds[instance]
	for bad in [-1.,"1",2.35,null,{},[12],[12345.,1.],[-4,7],[0,4000],[1.2,2.]]:
		d.herds[instance]=bad
		t.check(not herd.valid(d),"reject malformed "+str(bad))
	d.herds[instance]=saved
	d.erase("herds")
	for i in range(6,18):d.items.erase("meat"+str(i))
	var path="user://old_herd.json"
	var out=FileAccess.open(path,FileAccess.WRITE)
	out.store_string(JSON.stringify(d));out.close()
	var sum=FileAccess.get_sha256(path)
	g.hp=7;g.restore(path)
	t.check(g.hp==d.hp and not herd.losses and g.slots.meat17=="used" and FileAccess.get_sha256(path)==sum,"old data adapted in memory")

func danger():
	for index in [1,4]:
		var beast=await locate(herd.HOME[index])
		if not beast:continue
		beast.model.rotation=Vector3.ZERO
		g.pawn.position=beast.model.position+Vector3.FORWARD*1.24
		g.hp=90;g.encounter.recovery=.0;g.encounter.breathing_room=.0
		herd.reactive(g,beast,g.pawn.position)
		t.check(beast.mode=="threat","telegraph "+beast.id)
		step(1.43)
		t.check(g.hp<90,"one contact "+beast.id)
		g.hp=90
		beast.state("maul",1.31)
		g.motor.seat=0
		step(1.35)
		t.check(g.hp==90 and beast.mode not in ["maul","hunt"],"car shelter "+beast.id)
		g.motor.seat=-1
		beast.alarm=4.;beast.state("maul",1.31)
		g.pawn.position+=Vector3.FORWARD*5.
		step(.614)
		t.check(g.hp==90,"sidestep "+beast.id)
		await picture_of(beast,"warn"+str(index))

func refuge():
	g.encounter.fx.reset()
	var den=g.region.den
	var p=den.SITE
	await warp(Vector3(p.x,g.region.ground_at(p.x,p.y-17.),p.y-17.))
	t.check(den.root and den.planted>=24,"deep woods around the den")
	var center=den.root.global_position
	var under=center+Vector3(0.,1.4,2.25)
	t.check(g.region.covered(under) and g.cast(under,under+U*5.),"collision roof and shelter")
	t.check(not g.region.covered(under+Vector3.FORWARD*7.),"rain outside")
	t.check(g.cast(under,under+Vector3.BACK*6.) and g.cast(under,under+Vector3.RIGHT*4.) and g.cast(under,under+Vector3.LEFT*4.),"back and buttress")
	for k in [-1.,0.,1.]:
		var reach=center+Vector3(k,1.57,-7.)
		t.check(not g.cast(reach,reach+Vector3.BACK*10.),"room to walk through entrance "+str(k))
	await show_at("den",center+Vector3(2.56,2.32,-18.),center+U*2.14,52.)
	await show_at("refuge",center+Vector3(-.63,1.32,2.73),center+Vector3(.16,1.05,-5.),76.)
	await warp(g.START)
	t.check(not den.root and not g.region.covered(under),"den leaves the active area")

func run():
	await start("herd","herd")
	herd=zoo.herd
	await calendar(8,1030.)
	await survey()
	await calendar(6,871.)
	await combat()
	await refuge()
	await danger()
	end()
