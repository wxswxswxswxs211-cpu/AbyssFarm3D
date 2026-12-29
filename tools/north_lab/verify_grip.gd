extends "res://verify_contact.gd"
var ride
var trail

func lane(speed=0.,wet=0.,ice=0.):
	park(speed)
	trail.reset()
	var weather=g.zone.shift
	weather.set_day(25 if ice>.5 else 9);weather.set_time(795.)
	weather.ice=ice;weather.wetness=wet;weather.snow_depth=.235 if ice>.5 else 0.
	weather.set_weather(g,0,true);g.zone.paint_sky();g.region.weather(g)
	m.ride.weigh(g,m)

func step_(steer=0.,power=0.,brake=false,time=DT):
	m.drive(g,time,Vector2(steer,-power),brake)
	m.tick(time)

func brake_(road,wet,ice,brief=false):
	lane(14.,wet,ice)
	var start=trail.placed;var from=m.position
	var sounds=[];var nod=0.;var height_error=0.;var track=0.
	var counts=trail.counts.duplicate()
	var trigger=ride.sound.triggers
	for i in 275:
		step_(0.,0.,true)
		if ride.sound.choice and not ride.sound.choice in sounds:sounds.append(ride.sound.choice)
		nod=minf(nod,ride.offset.x)
		if ride.contact.size()==4:
			for n in 4:
				var hub=m.shell.mounts[n+2]
				height_error=maxf(height_error,absf(hub.global_position.y-ride.contact[n].y-.338))
			if trail.marked_at[0]!=null and trail.marked_at[1]!=null:track=trail.marked_at[0].distance_to(trail.marked_at[1])
		if is_zero_approx(m.speed):break
	var gap=from.distance_to(m.position)
	print("STOP ",road," m ",gap," stamp ",trail.placed-start," sound ",sounds," track ",track," pitch ",nod," hub gap ",height_error," wheel ",ride.surface)
	t.check(ride.surface==road and m.speed==0. and gap>5. and gap<26.,"correct ground and complete stop "+str(road))
	t.check(ride.sound.triggers>trigger and (["skid","wet","snow","grit"][road] in sounds),"braking tone by surface "+str(road))
	t.check(ride.sound.voices.all(func(p):return not p.playing and not p.stream),"stopped tyres go silent "+str(road))
	t.check(trail.placed-start>=16 and trail.counts[0]>counts[0] and trail.counts[1]>counts[1] and trail.counts[2]>counts[2] and trail.counts[3]>counts[3],"lockup produces four tyre streams "+str(road))
	t.check(absf(track-1.64)<.018 and height_error<.01,"track follows hubs through pitch "+str(road))
	t.check(nod<-.009 and nod>=-.065,"nose dips under braking "+str(road))
	var end=trail.placed
	for i in 65:step_()
	t.check(end==trail.placed and ride.offset.length()<.001,"settle at standstill, no repeated print "+str(road))
	if not brief:
		var len_=minf(gap,11.)
		var camera=from+Vector3(3.3,2.71,1.41)
		var aim=from+Vector3(-len_*.73,.17,-.21)
		await snap("brake"+str(road),camera,aim)
		if DisplayServer.get_name()!="headless":
			print("SHEET ",trail.sheet.get_aabb()," pose ",trail.sheet.get_instance_transform(2)," channels ",trail.sheet.get_instance_custom_data(2)," time ",trail.elapsed," visible ",trail.mark.is_visible_in_tree())
			trail.mark.hide()
			await snap("bare"+str(road),camera,aim)
			trail.mark.show()
			if proof:
				var on=Image.load_from_file(proof.path_join("road_brake"+str(road)+".jpg"))
				var off=Image.load_from_file(proof.path_join("road_bare"+str(road)+".jpg"))
				var changed=0
				for x in range(int(on.get_width()*.34),int(on.get_width()*.73),2):
					for y in range(int(on.get_height()*.45),int(on.get_height()*.91),2):
						if off.get_pixel(x,y).get_luminance()-on.get_pixel(x,y).get_luminance()>.05:changed+=1
				print("TREAD visible ",road," changed samples ",changed)
				t.check(changed>320,"marks survive the actual camera filter "+str(road))
	return gap

func loose():
	lane(9.)
	var point=LANE+Vector3(176.,0.,88.)
	point.y=g.region.ground_at(point.x,point.z)+.008
	m.position=point;m.sync_body()
	g.pawn.transform=m.matrix().translated_local(m.SEATS[0])
	g.region.ensure(g)
	var heard=false;var peak=0.;var gap=0.
	for i in 50:
		step_(0.,0.,true)
		if ride.sound.choice=="grit":heard=true
		peak=maxf(peak,absf(ride.offset.z))
		if ride.contact.size()==4:
			for n in 4:gap=maxf(gap,absf(m.shell.mounts[2+n].global_position.y-ride.contact[n].y-.338))
	print("GRAVEL ",m.position-point," road ",ride.surface," marks ",trail.paint," sound ",heard," bounce ",peak," gap ",gap)
	t.check(heard and ride.surface==ride.GRAVEL and trail.paint>0 and peak>.0002 and gap<.047,"loose ground rumble and compression follow actual contact")

func turn():
	lane(16.)
	var n=trail.placed
	var heard=false;var slip=0.;var tilt=0.;var lag=0.
	var footprint=[]
	for i in 49:
		step_(-1.,.88)
		if ride.sound.choice=="slide":heard=true
		tilt=maxf(tilt,absf(ride.offset.y))
		slip=maxf(slip,ride.sideways);lag=maxf(lag,absf(ride.slip))
		if trail.marked_at[2]!=null:footprint.append(trail.marked_at[2])
	print("TURN pos ",m.position-LANE," level ",slip," rad ",lag," bank ",tilt," speed ",m.speed," marks ",trail.placed-n)
	t.check(heard and slip>.43 and absf(ride.curve)<.084 and m.speed>7.,"demand exceeds available grip")
	t.check(tilt>.021 and tilt<.06 and m.heading>PI*.5,"body leans and steering has actual yaw")
	t.check(footprint.size()>4 and footprint[0].distance_to(footprint[-1])>2.,"rear wheel moves through arc")
	t.check(trail.max_gap<.58 and trail.placed>n+12,"no distant connectors")
	await snap("slide",LANE+Vector3(2.3,2.24,-2.4),LANE+Vector3(-8.29,.23,.73))
	for i in 47:step_(1. if i<16 else 0.,.65)
	print("RECOVERY ",ride.slip," speed ",m.speed," sound ",ride.sound.choice)
	t.check(absf(ride.slip)<.055 and not ride.sound.choice,"centering recovers from side slip")
	var n2=trail.placed
	for i in 55:step_(0.,0.,true)
	for i in 90:step_(1.)
	t.check(is_zero_approx(m.speed) and absf(ride.offset.y)<.001 and trail.placed>=n2,"no yaw at standstill")
	var yaw=m.heading
	for i in 24:step_(-1.)
	t.check(m.heading==yaw and not ride.sound.choice,"cannot rotate parked car with steering")

func cargo():
	var accel=[]
	for full in [false,true]:
		lane()
		for i in 3:
			g.slots[["unit_six","unit_eight","unit_twelve"][i]]="car"+str(i) if full else "world"
		ride.weigh(g,m)
		var y_max=0.
		for i in 98:
			step_(0.,1.)
			y_max=maxf(y_max,ride.offset.x)
		print("LOAD ",ride.load_kg," factor ",ride.mass_scale," speed ",m.speed," pitch ",y_max)
		accel.append(m.speed)
		t.check(y_max>.007 and m.speed>5. and not ride.sound.choice and trail.paint==0,"no slip when driving straight "+str(full))
		var slope=m.speed
		for i in 3:step_()
		t.check(m.speed<slope and m.speed>slope-.23,"rolling inertia "+str(full))
	t.check(accel[1]<accel[0]*.935,"moving three spare engines affects acceleration")

func interruption():
	lane(3.1)
	step_(0.,0.,true)
	t.check(ride.sound.choice=="pad" and not trail.paint,"gentle brake without lockup")
	m.speed=14.;step_(0.,0.,true)
	t.press_key(KEY_ESCAPE)
	t.check(g.frozen and ride.sound.voices.all(func(v):return not v.stream and not v.playing),"menu interrupts skid voices")
	t.press_key(KEY_ESCAPE)
	m.position.y+=3.2;m.sync_body()
	var n=trail.placed
	step_(0.,0.,true)
	t.check(m.speed==0. and not ride.sound.choice and trail.placed==n,"absent support cannot skid")
	lane(13.)
	for i in 8:step_(0.,0.,true)
	n=trail.placed
	m.position.x-=17.;m.sync_body()
	step_(0.,0.,true)
	# A physics step can contain multiple sweeps. The first one resets
	# the gap and a second one may legitimately draw at the new location.
	var detached=trail.last.all(func(point):return point==null or point.distance_to(m.position)<2.28)
	# The headless rendering stub returns identity for every instance.
	# Verify the submitted geometry as well on the real renderer.
	if DisplayServer.get_name()!="headless":
		for i in range(trail.placed-n):
			var p=trail.sheet.get_instance_transform(posmod(trail.cursor-1-i,trail.LIMIT))
			if p.origin.distance_to(m.position)>2.28 or p.basis.z.length()>.31:detached=false
	t.check(detached and trail.max_gap<.58,"teleport does not connect two distant skid marks")
	m.water.depth=.3
	ride.support(m,m.matrix().basis,[m.position.y,m.position.y,m.position.y,m.position.y],m.position.y)
	t.check(trail.last.all(func(x):return x==null),"wading ends the previous line")
	var pose=m.record()
	m.release(g)
	t.check(not ride.sound.choice and trail.paint>0,"shutdown leaves short-lived marks for inspection")
	m.restore(g,{"motor":pose})
	t.check(not trail.paint and not trail.sheet.visible_instance_count and not ride.sound.choice,"reload clears transient lines and sounds")

func rings():
	lane()
	var motion=[Vector3.ZERO,Vector3.ZERO,Vector3.ZERO,Vector3.ZERO]
	for j in 1900:
		for k in 4:motion[k]=Vector3(5140.+k*1.63,30.,1490.+.12*j)
		trail.stamp(motion,1.,.5,0,1.)
	t.check(trail.paint==trail.LIMIT and trail.sheet.visible_instance_count==trail.LIMIT and trail.max_gap<.58,"bounded buffer after 7500 emissions")
	trail.tick(54.)
	t.check(trail.paint==0 and trail.last[2]==null and not trail.sheet.visible_instance_count,"expire even when parked")

func trip():
	if not OS.get_cmdline_user_args().has("--motor") or FileAccess.file_exists("user://tishina_auto.json"):
		printerr("only isolated --motor");quit(2);return
	change_scene_to_file("res://review.tscn")
	await scene_changed
	for i in 8:await physics_frame
	g=current_scene;t.g=g;g.set_physics_process(false)
	port=g.region.port;m=g.motor;b=m.base;e=g.encounter
	g.running_tests=true;g.field_test=false
	proof=OS.get_environment("NORTH_QA_PROOF")
	ride=m.ride;trail=ride.marks
	var dry=await brake_(0,0.,0.)
	var wet=await brake_(1,.9,0.,true)
	var ice=await brake_(2,.9,1.)
	t.check(dry<wet and wet<ice,"dry stops sooner than wet, wet sooner than ice")
	loose()
	await turn()
	interruption()
	cargo()
	rings()
	m.release(g)
	print("RESULT %d checks, %d failures"%[t.count,t.errors])
	await t.finish()
