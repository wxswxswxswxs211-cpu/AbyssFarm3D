extends "res://verify_field_route.gd"
const Grid=preload("res://ridge_cell.gd")
const R=Grid.R
const O=R.ORIGIN
const ROUTE=R.WALK
var largest=.0
var distance=.0

func land(local:Vector3):
	var p=O+local
	return Vector3(p.x,g.region.ground_at(p.x,p.z)+.035,p.z)

func segment(k):
	var dest=land(ROUTE[k])
	var previous=INF
	var idle=0
	var step=.0
	var grounded=0
	var travelled=.0
	for i in 1600:
		var p=g.pawn.position
		var v=R.xz(dest-p)
		if v.length()<=.086:break
		if v.length()<previous-.0002:idle=0
		else:idle+=1
		if idle>35:break
		previous=v.length()
		g.travel(1./60.,v.normalized(),false,false)
		if g.pawn.is_on_floor():grounded+=1
		step=maxf(step,absf(g.pawn.position.y-p.y))
		travelled+=g.pawn.position.distance_to(p)
		if i%32==0:g.region.tick(g,1./60.)
	var miss=dest.distance_to(g.pawn.position)
	if miss>.23:
		for j in g.pawn.get_slide_collision_count():
			var contact=g.pawn.get_slide_collision(j)
			print("BLOCKED ",contact.get_collider().get_path()," ",contact.get_normal()," ",contact.get_position()-O)
	distance+=travelled
	largest=maxf(largest,step)
	t.check(miss<.23,"reach bend "+str(k)+" at "+str(g.pawn.position-O)+" expected "+str(dest-O))
	t.check(step<.132 and grounded>8 and not g.Sea.swimming(g),"unbroken tread "+str(k)+" step "+str(step))
	return miss<.23

func measure():
	var samples=0
	var worst=.0
	var grade=.0
	var across=.0
	var seams=.0
	for i in range(1,ROUTE.size()):
		var a=ROUTE[i-1]
		var b=ROUTE[i]
		var side=Vector3(-(b-a).z,.0,(b-a).x).normalized()
		var prior=land(a)
		for j in range(1,65):
			var off=a.lerp(b,j/64.)
			var spot=land(off)
			var delta=spot-prior
			grade=maxf(grade,absf(delta.y)/R.xz(delta).length())
			across=maxf(across,absf((land(off+side)-land(off-side)).y)*.5)
			prior=spot
			worst=maxf(worst,absf(spot.y-.035-Grid.predicted(spot.x,spot.z)))
			seams=maxf(seams,absf(spot.y-.035-O.y-off.y))
			samples+=1
	print("EDGE ",samples," mismatch ",worst," incline ",grade," cross ",across," offset ",seams)
	t.check(worst<.002,"same surface before streaming")
	t.check(grade<.49,"walking grade")
	t.check(across<.188,"usable width")
	t.check(seams<.83,"no unexplained drops")
	var probe=PhysicsRayQueryParameters3D.new()
	probe.collision_mask=1
	var physics=g.get_world_3d().direct_space_state
	var hits=0
	var max_gap=.0
	var missed=0
	var n=RandomNumberGenerator.new();n.seed=29871
	var count=0
	for item in g.region.cells.values():
		if item.ridge:count+=item.ridge.heights.size()
	print("TERRAIN ",count," detail vertices")
	t.check(count>4000 and count<16900,"bounded local mesh")
	for j in 1060:
		var here=Vector3(n.randf_range(-199.96,199.96),0.,n.randf_range(-99.96,189.96))
		if j%7==0:here.x=-100.+.018*(1.-j%3)
		if j%13==0:here.z=-40.+.018*(1.-j%3)
		var p=land(here)-U*.035
		worst=maxf(worst,absf(Grid.predicted(p.x,p.z)-p.y))
		probe.from=p+U*.11;probe.to=p-U*.32
		var hit=physics.intersect_ray(probe)
		if hit.is_empty():missed+=1
		elif hit.collider.get_meta("surface","")=="earth":
			hits+=1
			max_gap=maxf(max_gap,absf(hit.position.y-p.y))
	print("PROBES ",hits," empty ",missed," collider delta ",max_gap," unloaded delta ",worst)
	t.check(hits>950 and missed==0 and max_gap<.013,"continuous indexed collision")
	t.check(worst<.004,"ridges, shared cell edges and border interpolation")

func side_trip(q:Vector3):
	var before=INF
	for i in 895:
		var dif=R.xz(O+q-g.pawn.position)
		if dif.length()<.095:break
		if absf(dif.length()-before)<.00012 and i>40:break
		before=dif.length()
		g.travel(1./60.,dif.normalized(),false,false)
	var miss=g.pawn.position.distance_to(O+q)
	t.check(miss<.22,"boardwalk "+str(q)+" reached "+str(g.pawn.position-O))

func overlook():
	var origin=g.pawn.position-O
	var post=g.region.falls.trail
	side_trip(Vector3(79.664,41.92,33.25))
	side_trip(post.VIEW)
	var eye=g.pawn.position+U*1.64
	var target=O+Vector3(-2.,44.,11.)
	t.check(g.cast(eye,target).is_empty(),"direct sight of split waterfall from the middle landing")
	await show_at("deck",eye,target,72.)
	side_trip(Vector3(79.664,41.92,33.25))
	side_trip(origin)

func journey():
	g.yaw=.0;g.pitch=.0
	g.pawn.position=land(ROUTE[0])
	g.pawn.velocity=Vector3.ZERO;g.kit.previous=g.pawn.position
	for i in 16:g.travel(1./60.,Vector2.ZERO,false,false)
	g.jumped=false
	for k in range(1,ROUTE.size()):
		if not segment(k):return
		if k==11:await overlook()
		if k%7==0:await physics_frame
	t.check(g.pawn.position.y>274. and not g.Sea.swimming(g),"above the upper lip")
	for k in range(ROUTE.size()-2,-1,-1):
		if not segment(k):return
		if k%7==0:await physics_frame
	print("WALK round trip ",distance," vertical step ",largest)
	t.check(distance>760. and distance<1110. and g.pawn.position.distance_to(land(ROUTE[0]))<.18,"continuous return without teleport")

func bearing():
	var hud=g.ui.condition
	g.yaw=.589;g.pitch=.348
	g.camera_tick(.1)
	g.refresh()
	hud.refresh()
	t.check(not g.ui.atlas.visible and hud.size.y<=72,"climbing keeps the map stowed")
	if photos:
		g.ui.show()
		await t.wait_frames(3)
		await RenderingServer.frame_post_draw
		t.check(g.ui.atlas.plan.outside(g.ui.atlas.here()) and not g.ui.atlas.visible and hud.is_visible_in_tree(),"ridge and banks visible without a map")
		var im=root.get_texture().get_image()
		t.check(im.save_jpg(album+"/"+filter+"map.jpg",.95)==OK,"picture map")

func perch():
	var at=g.region.falls.trail.CREST+O
	t.head(at+Vector3(0.,-.47,.961),.0,-.739)
	t.check(g.rest_seat.target(g),"sight on summit bench")
	g.rest_seat.enter(g)
	t.check(g.rest_seat.sitting and g.rest_seat.at_ridge,"sit above falls")
	if g.rest_seat.sitting:
		g.energy=39.
		g.rest_seat.tick(g,.816)
		t.check(g.rest_seat.sitting and g.energy>43.,"recover on summit")
		g.rest_seat.leave(g)

func pending():
	var f="user://before_ridge.json"
	var fresh="user://current_ridge.json"
	var upper=land(ROUTE[29])
	await warp(upper)
	t.check(g.store_game(fresh)==true,"store current terrain")
	var d=JSON.parse_string(FileAccess.get_file_as_string(fresh))
	g.pawn.position=g.START;g.restore(fresh)
	t.check(upper.distance_to(g.pawn.position)<.012,"exact summit reload")
	d.ridge_path=1.
	var file=FileAccess.open(f,FileAccess.WRITE)
	file.store_string(JSON.stringify(d));file.close()
	g.pawn.position=g.START;g.restore(f)
	t.check(g.pawn.position==g.START,"reject malformed ridge flag")
	d.erase("ridge_path")
	var swimmer=O+Vector3(0.,0.,45.)
	swimmer.y=Grid.P.waterline(swimmer.x,swimmer.z)-1.09*g.identity.factor()
	var old=O+Vector3(99.,6.49,46.)
	for pos in [swimmer,old]:
		d.p=[pos.x,pos.y,pos.z]
		var content=JSON.stringify(d)
		file=FileAccess.open(f,FileAccess.WRITE)
		file.store_string(content);file.close()
		g.pawn.position=g.START
		g.restore(f)
		var q=g.pawn.position
		print("LIFT ",pos-O," to ",q-O)
		t.check(FileAccess.get_file_as_string(f)==content,"do not rewrite original on read")
		if pos==swimmer:t.check(pos.distance_to(q)<.01 and g.Sea.swimming(g),"retain swimmer depth")
		else:t.check(q.y>old.y+10. and absf(q.y-g.region.ground_at(q.x,q.z))<.076,"migrate old hiker onto new ground")

func photos_on_trail():
	if not photos:return
	for row in [["start",0,2],["low",3,5],["first",8,10],["corner",10,12],["wall",13,16],["switch",18,20],["high",23,25],["path",26,29],["sill",31,33]]:
		var origin=land(ROUTE[row[1]])+U*1.62
		var target=land(ROUTE[row[2]])+U*1.31
		await show_at(row[0],origin,target,59.)
	await show_at("pool",land(ROUTE[0])+U*1.61,O+Vector3(0.,43.,10.),68.)
	await show_at("sign",land(ROUTE[0])+U*1.61,land(Vector3(52.,0.,85.))+U*1.37,62.)
	await show_at("over",O+Vector3(67.,129.,172.),O+Vector3(-12.,31.,0.),62.)
	await show_at("water",O+Vector3(9.,31.,107.),O+Vector3(0.,43.,12.),58.)
	await show_at("seat",land(ROUTE[32])+U*1.64,O+Vector3(22.,101.25,-4.53),64.)
	await show_at("reveal",land(ROUTE[11])+U*1.62,O+Vector3(0.,47.,14.),68.)
	await show_at("below",land(ROUTE[33])+U*1.65,O+Vector3(-4.,48.,37.),72.)
	await show_at("whole",O+Vector3(-73.,173.,195.),O+Vector3(62.,47.,43.),62.)

func run():
	await start("ascent","climb")
	g.running_tests=true
	await calendar(10,829.)
	air.set_weather(g,0,true)
	await warp(O+ROUTE[0]+U*.33)
	for i in 150:
		g.region.tick(g,.017)
		if g.region.queue.is_empty():break
		await process_frame
	await physics_frame
	measure()
	await bearing()
	await photos_on_trail()
	await journey()
	perch()
	await pending()
	await warp(g.START)
	t.check(not g.region.falls.root,"unload")
	end()
