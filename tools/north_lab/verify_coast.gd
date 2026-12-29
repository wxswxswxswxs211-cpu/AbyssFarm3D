extends SceneTree
# Run only in a copied review tree with APPDATA pointing at a disposable profile.
const P=preload("res://coast_plan.gd")
const DT=1./60.
var g
var t=preload("res://checks.gd").new()

func _initialize():call_deferred("trip")

func survey():
	var land=0
	var top=P.SEA
	for x in range(-7975,8000,50):
		for z in range(-6975,6750,50):
			var h=P.height(x,z)
			if h>P.SEA:land+=1
			top=maxf(top,h)
	var distance=0.
	var slope=0.
	for path in P.roads():
		for i in range(1,path.size()):
			var a=path[i-1]
			var b=path[i]
			var length=a.distance_to(b)
			distance+=length
			var n=ceili(length/5.)
			var prev=P.height(a.x,a.y)
			for j in n:
				var p=a.lerp(b,float(j+1)/n)
				var h=P.height(p.x,p.y)
				slope=maxf(slope,absf(h-prev)*n/length)
				prev=h
	print("SURVEY land ",land*.0025," sea ",220.-land*.0025," sampled top ",top-P.SEA," roads ",distance," max grade ",slope)
	t.check(P.REGION.get_area()==220000000. and land>77000 and land<80000 and top>880.,"region contains both open sea and alpine terrain")
	t.check(distance>100000. and slope<.08,"road centre heights every five metres")
	var most=0
	for tile in P.tiles.values():most=maxi(most,tile.size())
	t.check(most<=16,"every road fits the shader segment table")

func settle():
	for k in 5:
		g.travel(DT,Vector2.ZERO,false,false)
		g.region.tick(g,DT)

func face(p):
	var dir=g.eye().direction_to(p)
	t.head(g.pawn.position,atan2(-dir.x,-dir.z),asin(dir.y))
	return g.focused()

func place(p):
	g.pawn.position=p
	g.pawn.velocity=Vector3.ZERO
	g.kit.previous=p
	g.region.ensure(g)
	await t.wait_frames(2)
	settle()

func stations():
	var fuel=g.region.stations
	t.check(fuel.limits.size()==15 and fuel.reserves.size()==15,"exactly fifteen separate station inventories")
	for i in range(1,16):
		var id="petrol_"+str(i)
		var key=str(i)
		var type="pump:"+key
		var cap=fuel.limits[id]
		var pt=fuel.defaults[id]-Vector3(.087,.213,5.448)
		await place(pt+Vector3(0.,.018,6.40))
		t.check(g.region.landmarks.has(i) and absf(g.pawn.position.y-pt.y)<.02 and g.pawn.is_on_floor(),"streamed station floor "+key)
		g.kit.weather(true);g.kit.tick(.24)
		t.check(g.region.covered(g.pawn.position) and not g.kit.outdoors,"dry canopy in rain "+key)
		g.kit.weather(false)
		var got=face(g.drops[id].position+Vector3.UP*g.WORLD[id][3]*.5)
		t.check(got==id and g.near(id),"focus jug "+key+" found "+got)
		if got!=id:continue
		t.press_key(KEY_F);g.timeline(1.21)
		t.check(g.owns(id) and not g.drops[id].visible,"F takes jug "+key)
		if i%2==0:
			t.check(g.move_item(id,"grip") and g.active==id,"hold two-litre jug "+key)
			g.preview(id);g.timeline(1.85)
		var before=g.burden.update(g)
		var start=fuel.reserves[key]
		got=face(pt+fuel.TARGET)
		t.check(got==type,"aim pump "+key+" found "+got)
		if got!=type:continue
		t.press_key(KEY_F);g.timeline(.12);g.cancel()
		t.check(fuel.litres[id]==0 and start==fuel.reserves[key],"cancel before contact "+key)
		t.press_key(KEY_F);g.timeline(.96)
		t.check(fuel.litres[id]==cap and start-cap==fuel.reserves[key] and is_equal_approx(g.burden.mass-before,.745*cap),"litres and carried weight "+key)
		t.press_key(KEY_F);g.timeline(.96)
		t.check(start-cap==fuel.reserves[key],"full jug cannot empty pump "+key)
		if i%2==0:
			g.active="";g.refresh()
		t.head(pt+Vector3(0.,.018,11.),0.,-.05)
		t.check(not g.region.covered(g.pawn.position) and fuel.focus(g)=="","range gate "+key)
		t.check(g.region.cells.size()<140,"unload distant ground "+key)
		if i==6:
			t.check(g.region.local_air(g)<g.zone.shift.air-5. and g.region.powder(g)>.11,"snow and altitude at pass shoulder")
			t.head(pt+Vector3(0.,.018,28.),0.,0.)
			t.check(g.region.wet_road(g)>.5 and g.region.powder(g)<.01,"ice on cleared high road")
	t.check(g.region.landmarks.size()<5 and not g.region.landmarks.has(1),"distant landmarks unloaded")
	var total=0
	for id in fuel.litres:total+=fuel.litres[id]
	t.check(total==22,"fifteen filled cans persist while stations unload")

func saves():
	var pump=g.region.stations
	var sample=pump.record()
	var filename="user://coast_round.json"
	g.running_tests=true;g.field_test=false
	g.store_game(filename)
	var original=FileAccess.get_file_as_string(filename)
	var saved=JSON.parse_string(original)
	t.check(saved is Dictionary and saved.has("fuel"),"v4 stores fuel")
	if saved is Dictionary:
		g.pawn.position=g.START
		pump.litres.petrol_1=0
		g.restore(filename)
		t.check(pump.litres.petrol_1==1 and pump.record()==sample and g.region.landmarks.has(15) and g.pawn.position.x< -6000.,"restore pump, jugs and terrain before next tick")
		for n in [-1,1.5,150]:
			var bad=saved.duplicate(true)
			bad.fuel.reserves["15"]=n
			t.check(not g.street.valid(bad),"reject bad reserve "+str(n))
		var bad=saved.duplicate(true)
		bad.fuel.litres.petrol_1=2
		t.check(not g.street.valid(bad),"reject overfilled one litre jug")
		saved.erase("fuel")
		t.check(not g.street.valid(saved.duplicate(true)),"reject partially truncated new fuel record")
		for id in pump.litres:
			saved.items.erase(id);saved.scene.drops.erase(id)
		saved.active="";saved.quick=["","","","",""]
		saved.p=[2.045,0.,9.19]
		var legacy=JSON.stringify(saved)
		var f=FileAccess.open(filename,FileAccess.WRITE)
		f.store_string(legacy);f.close()
		g.restore(filename)
		t.check(g.pawn.position.distance_to(g.START)<.1 and pump.litres.petrol_1==0 and g.slots.petrol_1=="world" and g.drops.petrol_1.visible,"pre-coast v4 adds empty jugs at station bases")
		t.check(legacy==FileAccess.get_file_as_string(filename),"reading old save does not rewrite it")
	g.field_test=true;g.running_tests=false

func commute():
	await place(Vector3(30.,.018,12.15))
	g.yaw=-PI*.5
	var floor_misses=0
	for i in 10500:
		g.travel(DT,Vector2.UP,false,false)
		if i%10==0:g.region.tick(g,DT*10.)
		if not g.pawn.is_on_floor():floor_misses+=1
		if g.pawn.position.x>385.:break
	print("WALK ",g.pawn.position," floor misses ",floor_misses)
	t.check(g.pawn.position.x>385. and floor_misses<6 and g.region.landmarks.has(1),"on foot across old town limit and 250 m cell seam to station one")

func trip():
	if not OS.get_cmdline_user_args().has("--coast"):
		push_error("Run with -- --coast");quit(1);return
	if FileAccess.file_exists("user://tishina_auto.json") or FileAccess.file_exists("user://automated_auto.json"):
		push_error("Use an empty test profile");quit(2);return
	change_scene_to_file("res://review.tscn")
	for i in 8:await physics_frame
	g=current_scene;t.g=g;g.set_physics_process(false)
	survey()
	for i in g.region.ROUTE.size():
		if i:t.press_key(KEY_F4)
		await t.wait_frames(2)
		settle()
		var row=g.region.ROUTE[i]
		var site=P.SITES[row[0]]
		var xz=Vector2(site[2],site[3])+row[1]
		t.check(Vector2(g.pawn.position.x,g.pawn.position.z).distance_to(xz)<.06 and g.pawn.is_on_floor(),"grounded preview "+site[0])
		if i in [1,2]:
			var h=g.region.landmarks[row[0]].position
			var deck=h+Vector3(54.,.145,0.)
			var hit=g.cast(deck+Vector3.UP,deck-Vector3.UP)
			t.check(hit and hit.position.distance_to(deck)<.01,"walkable deck over sea "+site[0])
			var last=g.pawn.position
			var water=h+Vector3(120.,-3.29,30.)
			g.pawn.position=water
			g.region.tick(g,DT)
			t.check(g.pawn.position.distance_to(water)<.01 and g.Sea.swimming(g),"deep water keeps the swimmer at contact instead of warping")
			g.pawn.position=last
	for n in [25,26,27,25]:
		t.press_key(KEY_F6)
		await t.wait_frames(2)
		settle()
		t.check(g.region.stop==n and g.region.airport.p and g.pawn.is_on_floor(),"direct airport stop "+str(n))
	var shifted=InputEventKey.new()
	shifted.keycode=KEY_F6;shifted.pressed=true;shifted.shift_pressed=true
	for n in g.region.RURAL_TOUR+[32]:
		g._unhandled_input(shifted)
		await t.wait_frames(2)
		settle()
		t.check(g.region.stop==n and g.pawn.is_on_floor(),"direct rail stop "+str(n))
	await commute()
	await stations()
	saves()
	print("RESULT ",t.count," checks, ",t.errors," failures")
	await t.finish()
