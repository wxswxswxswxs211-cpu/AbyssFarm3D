extends "res://verify_watch.gd"

var spotted=[]
var births=0
var worst=0
var maxima=0
var last_seen={}
var departures=[]
var nearest=999.
var delayed=0
func observe():
	var c=g.cam
	var eye=c.global_position
	var ignore=[g.motor.body] if g.motor.seat>=0 else []
	var row={}
	for id in e.residents:
		var z=e.residents[id]
		var dist=z.position.distance_to(g.pawn.position)
		row[id]=[z.get_instance_id(),dist,z.state]
		if e.outpost_kind(id)<0 or z.hp<=0:continue
		if id in last_seen and last_seen[id][0]==z.get_instance_id():continue
		births+=1
		nearest=minf(nearest,dist)
		if z.model.reveal<1.:delayed+=1
		if dist>76.:continue
		var pt=z.position+Vector3.UP*z.voice.position.y
		if c.is_position_in_frustum(pt) and g.cast(eye,pt,ignore).is_empty():
			spotted.append([id,dist])
		if dist<3.6:spotted.append([id,dist])
	for id in last_seen:
		if id not in row and last_seen[id][1]<60.:departures.append([id,last_seen[id]])
	last_seen=row
	maxima=maxi(maxima,e.blocks.live.size())
func settle():
	for i in 30:
		e.near_outposts()
		await physics_frame
	last_seen={}
	observe()
	births=0;nearest=999.;spotted=[];departures=[];delayed=0
func curb_impact():
	# An earlier shoulder run stopped at x=479.38 with the right headlight
	# against pole 477. Keep it as a control distinct from the lane drive.
	var car=g.motor
	var start=where(554.,-4.51)
	car.position=start;car.heading=PI*.5;car.parts.fill(true);car.fuel=6.
	await arrive(start)
	car.sync_body()
	car.sit(g,0)
	var peak=0.
	for i in 520:
		car.drive(g,D,Vector2.UP,false)
		peak=maxf(peak,car.speed)
		if car.speed==0.:break
	var q=PhysicsShapeQueryParameters3D.new()
	q.shape=car.obstacle
	q.transform=car.matrix().translated_local(Vector3(0.,.906,-.32))
	q.collision_mask=3
	q.exclude=[car.body.get_rid(),g.pawn.get_rid()]
	var pole=false
	for hit in g.get_world_3d().direct_space_state.intersect_shape(q,5):
		var at=hit.collider.global_position-P.ORIGIN
		if at.distance_to(Vector3(477.,3.89,-5.32))<.05:pole=true
	print("CURB pole=",pole," at=",car.position-P.ORIGIN," km/h=",peak*3.6)
	t.check(pole and peak>17. and car.speed==0. and absf(car.position.x-P.ORIGIN.x-479.38)<.17,"shoulder clips actual lamp post")
	car.release(g)
func simulate_drive():
	var car=g.motor
	var start=where(554.,-2.33)
	car.position=start;car.heading=PI*.5;car.parts.fill(true);car.fuel=6.
	await arrive(start)
	car.sync_body()
	car.sit(g,0)
	g.first=true
	car.camera(g)
	await settle()
	var speed=0.
	var stalls=0
	var peak=0
	var drops=0
	var hp=g.hp
	var counts={}
	var frame_cost=[]
	for i in 2050:
		car.drive(g,D,Vector2.UP,false)
		if i%10==0:g.region.tick(g,10.*D)
		if i%2==0:car.camera(g)
		var then=Time.get_ticks_usec()
		e.tick(D)
		var us=Time.get_ticks_usec()-then
		frame_cost.append(us)
		if us>worst:
			worst=us
			drops=i
		speed=maxf(speed,car.speed*3.6)
		if car.speed==0.:stalls+=1
		observe()
		peak=maxi(peak,e.mob.size())
		var x=car.position.x-P.ORIGIN.x
		for point in [430.,364.,195.,100.,62.]:
			if x<point and point not in counts:
				counts[point]=[e.blocks.live.size(),e.mob.size()]
		if stalls>3 or x<46.:break
		if i%60==0:await physics_frame
	frame_cost.sort()
	print("DRIVE distance=",car.position.distance_to(start)," end=",car.position-P.ORIGIN," peak km/h=",speed," stopped=",stalls," near=",nearest," births=",births," faded=",delayed," in_sight=",spotted," vanished=",departures," peak_total=",peak," peak_extra=",maxima," district_counts=",counts)
	print("AI MICROSECONDS p50=",frame_cost[frame_cost.size()/2]," p99=",frame_cost[int(frame_cost.size()*.99)]," worst=",worst," worst_tick=",drops)
	t.check(car.position.distance_to(start)>485. and speed>61. and stalls==0,"drive past repair, emergency and shops")
	t.check(g.hp==hp and car.seat==0,"protected cabin during drive")
	t.check(spotted.is_empty() and departures.is_empty() and nearest>4. and births>=18,"no near materialization or vanish during continuous drive")
	t.check(maxima<=S.MAX_ACTIVE and counts.size()==5 and counts[195.][0]<counts[100.][0],"contract between activity clusters")
	car.release(g)
func approach_watch():
	var tag="watch_queue"
	await arrive(where(-139.,-16.5))
	await arrive(where(68.85,-3.8))
	var p=where(68.85,-3.8)
	var row=S.CITY[tag]
	# Simulate a late stream release while both endpoints are in view.
	e.archive(tag)
	e.blocks.live.erase(tag)
	set_player(p)
	for frame in 32:e.near_outposts()
	t.check(not tag in e.residents,"no late build in view")
	t.check(e.blocks.sighted(g,S.point(row,1)),"pavement inside active view")
	t.check(not e.blocks.possible(e,S.point(row,1)),"do not create at a watched corner")
	t.check(not e.blocks.possible(e,p+Vector3.BACK*3.),"protect player even looking away")
	set_player(p,PI)
	for frame in 35:e.near_outposts()
	t.check(not e.blocks.sighted(g,S.point(row,1)) and not tag in e.residents,"no close actor after turning away")
	var m=g.motor
	var parked=m.position
	m.position=S.point(row,1)
	t.check(not e.blocks.possible(e,m.position) and not e.blocks.clear_of_car(g,m.position+Vector3.RIGHT*1.6),"protect body of parked vehicle")
	m.position=parked
	set_player(p+Vector3.BACK*5.,PI)
	for frame in 32:e.near_outposts()
	t.check(tag in e.residents,"return only when out of view and outside the turn buffer")
	if tag not in e.residents:return
	var a=e.residents[tag]
	var count=e.mob.size()
	for n in 12:
		set_player(p,PI*n)
		e.near_outposts()
	t.check(a==e.residents[tag] and count==e.mob.size(),"looking back keeps one identity")
func run():
	if FileAccess.file_exists("user://tishina_auto.json") or FileAccess.file_exists("user://street_01.json"):
		printerr("FRESH PROFILE ONLY");quit(2);return
	change_scene_to_file("res://review.tscn")
	await scene_changed
	g=current_scene;e=g.encounter;t.g=g
	await t.wait_frames(4)
	t.check(g.identity.locked and g.portrait_stage==null and not g.running_tests and not g.field_test,"ordinary world for drive")
	await t.wait_frames(5)
	g.set_physics_process(false)
	g.zone.shift.set_day(10);g.zone.shift.set_time(780.)
	g.zone.shift.set_weather(g,0,true);g.zone.shift.snow_depth=0.
	e.breathing_room=0.
	await simulate_drive()
	await curb_impact()
	await approach_watch()
	print("RESULT %d checks, %d failures"%[t.count,t.errors])
	await t.finish()
