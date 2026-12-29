extends "res://verify_parked.gd"
const W=preload("res://west_layout.gd")
const P=preload("res://west_avenue.gd")
const U=Vector3.UP
var city

func light(hour,w=0):
	g.zone.shift.set_time(hour*60.);g.zone.shift.set_weather(g,w,true)
	g.zone.paint_sky();g.region.weather(g);g.region.tick(g,.4)
	for n in city.root.get_children():
		if n is W.FLATS and n.is_processing():n._process(.45)
		if n is P.Props:n.update_weather()

func view(tag,from,to):
	if DisplayServer.get_name()=="headless":return
	await snap("west_"+tag,W.A+from,W.A+to)

func road_sweep():
	var shape=BoxShape3D.new();shape.size=Vector3(2.34,1.57,4.62)
	var q=PhysicsShapeQueryParameters3D.new()
	q.shape=shape;q.exclude=[g.pawn.get_rid()];q.collision_mask=1
	var samples=0
	for r in W.roads:
		var v=r.size.x<r.size.y
		var axis=Vector3.BACK if v else Vector3.RIGHT
		var length=maxf(r.size.x,r.size.y)-7.5
		var at=Vector3(r.get_center().x,.0,r.get_center().y)-axis*length*.5
		var blocked=[]
		var n=ceili(length/2.)
		for i in n+1:
			var p=at+axis*(float(i)/n*length)
			p.y=W.elevation(Vector2(p.x,p.z))+.996
			var s=Vector2(p.x,p.z)
			var dx=(W.elevation(s+Vector2.RIGHT*1.71)-W.elevation(s-Vector2.RIGHT*1.71))/3.42
			var dz=(W.elevation(s+Vector2.DOWN*1.71)-W.elevation(s-Vector2.DOWN*1.71))/3.42
			var car=Basis(Quaternion(U,Vector3(-dx,1.,-dz).normalized()))*Basis(U,0. if v else PI*.5)
			q.transform=Transform3D(car,W.A+p)
			if g.get_world_3d().direct_space_state.intersect_shape(q,1):blocked.append(p)
			samples+=1
		t.check(not blocked,"clear route "+str(at)+" "+str(blocked.slice(0,3)))
	print("CLEARANCE ",samples)

func roof_sweep():
	var counts={}
	var fail=0
	for row in W.stack:
		counts[row[0]]=true
		var roof=W.A+Vector3(row[1],row[4]+W.FLATS.HEIGHTS[row[0]]-1.035,row[2])
		var hit=g.cast(roof+U*.636,roof-U*.699)
		if hit.is_empty() or absf(hit.position.y-roof.y)>.031:fail+=1
		var rect=W.FLATS.plates(row)
		for slab in rect:
			for p in [slab.position,slab.end]:
				var y=W.elevation(p)
				if y<row[4]-row[5]-.045 or y>row[4]+.113:fail+=1
	t.check(counts.size()==8 and W.stack.size()>=155,"all local URBAN meshes used")
	t.check(not fail,"foundation and roof clearance "+str(fail))
	for i in W.busy.size():
		var a=W.busy[i]
		for j in range(i):
			if a.intersects(W.busy[j]):t.check(false,"overlapping houses")
	t.check(city.tree_count==W.trees.size() and city.tree_count>200,"planted at grade")
	t.check(city.shells==W.stack.size() and city.mesh_count==city.shells,"all original buildings streamed")

func photos():
	light(14.86)
	await view("look",Vector3(238.,55.,92.),Vector3(48.,15.,-39.))
	await view("east",Vector3(309.,2.04,.71),Vector3(174.,6.,.3))
	await view("south",Vector3(120.89,2.,89.),Vector3(278.,5.,89.))
	await view("tower",Vector3(211.,34.,-149.),Vector3(36.,18.,-138.))
	await view("road",Vector3(-137.,2.27,1.),Vector3(0.,4.1,0.))
	await view("fountain",Vector3(84.22,2.043,-15.91),Vector3(90.176,2.301,-29.14))
	await view("notice",Vector3(50.73,1.734,-14.04),Vector3(48.,1.665,-17.646))
	await view("arc",Vector3(70.,2.11,12.749),Vector3(70.7,22.,-71.))
	await view("square",Vector3(49.29,2.49,-17.3),Vector3(72.,13.319,-67.11))
	await view("atrium",Vector3(70.34,2.619,-66.97),Vector3(69.65,3.049,-76.98))
	await view("bells",Vector3(135.45,32.42,-17.23),Vector3(70.54,25.99,-72.02))
	await view("gardens",Vector3(-90.,5.47,-178.),Vector3(-23.,9.,-179.))
	await view("rails",Vector3(99.,14.86,243.),Vector3(11.,11.,114.))
	light(18.36)
	await view("mist",Vector3(132.,11.99,135.),Vector3(128.,8.24,-223.))
	light(20.51)
	await view("dusk",Vector3(238.,2.,.79),Vector3(152.,5.,-.93))

func walk_to(x,y,z):
	var goal=W.A+Vector3(x,y,z)
	var last=INF
	var stall=0
	var step=.0
	for i in 2355:
		var prior=g.pawn.position
		var offset=Vector2(goal.x-prior.x,goal.z-prior.z)
		if offset.length()<=.071:break
		if offset.length()>=last-.00018:stall+=1
		else:stall=0
		if stall>28:break
		last=offset.length()
		g.travel(1./60.,offset.normalized(),false,false)
		step=maxf(step,absf(g.pawn.position.y-prior.y))
		if i%25==0:g.region.tick(g,.01667)
	var spot=g.pawn.position
	if goal.distance_to(spot)>.206:
		for i in g.pawn.get_slide_collision_count():
			var c=g.pawn.get_slide_collision(i)
			print("STUCK ",c.get_collider().get_path()," ",c.get_position()-W.A," ",c.get_normal())
	t.check(goal.distance_to(spot)<.206 and step<.234,"walk to "+str(goal-W.A)+" from "+str(spot-W.A)+" step "+str(step))

func reception():
	var S=city.Council
	var pos=W.A+Vector3(70.5,.095,0.)
	await relocate(pos)
	g.pawn.velocity=Vector3.ZERO;g.jumped=false
	for i in 7:g.travel(.01667,Vector2.ZERO,false,false)
	light(9.5,2)
	t.check(not g.region.covered(pos),"square exposed before entry")
	await walk_to(70.5,S.FLOOR,-72.)
	t.check(g.region.covered(g.pawn.position) and g.life.enclosed() and g.kit.covered_pixel(g.pawn.position),"rain stops under council roof")
	t.check(is_equal_approx(city.hall.long_hand.rotation.z,-PI) or absf(city.hall.long_hand.basis.y.y+1.)<.001,"clock reads current minute")
	await walk_to(70.5+3.248,S.FLOOR,-76.5)
	await walk_to(70.5+3.248,S.FLOOR,-72.)
	await walk_to(70.5,S.FLOOR,-72.)
	await walk_to(70.5,.0,-54.)
	t.check(not g.region.covered(g.pawn.position),"rain returns at steps")
	for item in city.hall.seats:
		var seat=item[0]
		var front=seat+Vector3(0.,-.479,.943*item[1])
		look_at_(front,seat+U*.15)
		g.energy=44.
		t.check(g.focused()=="bench","bench prompt "+str(seat-W.A))
		t.press_key(KEY_F)
		g.rest_seat.tick(g,.79)
		t.check(g.rest_seat.sitting and g.energy>44. and g.rest_seat.point.distance_to(seat)<.47,"rest "+str(seat-W.A))
		if g.rest_seat.sitting:t.press_key(KEY_F)
	const MOVE=preload("res://town_clearance.gd")
	for pos_ in [W.A+S.M,W.A+Vector3(-61.,.01,-62.),W.A+Vector3(W.stack[0][1],W.stack[0][4],W.stack[0][2])]:
		var safe=MOVE.safe(g,1,pos_,true,[pos_])
		t.check(not W.blocks(W.here(safe),2.46) and pos_.distance_to(safe)<68. and W.gap(W.here(safe))<1.,"old footprint clears "+str(safe-W.A))
		t.check(MOVE.safe(g,MOVE.STAGE,pos_,true,[pos_])==pos_,"current save stable")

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
	await relocate(W.A+Vector3(70.,.105,0.))
	for i in 3:await physics_frame
	print("BUILT ",city.shells," ",city.mesh_count," ",city.tree_count," ",city.cost,"us. ",W.pads.size()," plates ",W.poles.size(),"lamps")
	road_sweep();roof_sweep()
	await photos()
	await reception()
	var old=weakref(city.root)
	await relocate(m.base)
	t.check(not old.get_ref() and not city.root and not city.towns,"west unloaded")
	print("RESULT %d checks, %d failures"%[t.count,t.errors])
	await t.finish()
