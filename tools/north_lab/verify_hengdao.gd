extends "res://verify_ridge.gd"
const Cabin=preload("res://ridge_station.gd")
const Sword=preload("res://hengdao.gd")
const A=Cabin.A
const X=Vector3.RIGHT
const Z=Vector3.BACK
const KEY=Cabin.KEY
const L=Cabin.LOFT
const D=Cabin.BASE

func walking(x,y,z,label):
	var goal=A+Vector3(x,y,z)
	var last=INF
	var spot=g.pawn.position
	var stalled=0
	var highest=.0
	for i in 2288:
		spot=g.pawn.position
		var v=R.xz(goal-spot)
		if v.length()<.08:break
		if v.length()>=last-.0002:stalled+=1
		else:stalled=0
		if stalled>28:break
		last=v.length()
		g.travel(1./60.,v.normalized(),false,false)
		highest=maxf(highest,absf(g.pawn.position.y-spot.y))
		if i%21==0:g.region.tick(g,.016)
	var good=goal.distance_to(g.pawn.position)<.176
	if not good:
		for j in g.pawn.get_slide_collision_count():
			var c=g.pawn.get_slide_collision(j)
			print("CONTACT ",c.get_collider().get_path()," ",c.get_normal()," ",c.get_position()-A)
	t.check(good and highest<.208,label+" at "+str(g.pawn.position-A)+" highest "+str(highest))
	return good

func enter():
	g.yaw=.0;g.pitch=.0
	g.pawn.position=land(ROUTE[0]);g.pawn.velocity=Vector3.ZERO;g.kit.previous=g.pawn.position
	for i in 11:g.travel(1./60.,Vector2.ZERO,false,false)
	g.jumped=false
	for k in range(1,30):
		if not segment(k):return false
		if k%6==0:await physics_frame
	if not walking(.0,D,5.133,"walk from trail to porch"):return false
	t.check(g.region.covered(g.pawn.position) and not g.life.enclosed(),"dry open porch")
	if not walking(.0,D,3.11,"inside"):return false
	t.check(g.region.covered(g.pawn.position) and g.life.enclosed(),"warm room")
	if not walking(3.04,D,3.143,"base of stairs"):return false
	if not walking(3.04,L,-3.057,"attic landing"):return false
	t.check(g.region.covered(g.pawn.position) and g.life.enclosed(),"inside loft")
	if not walking(-.291,L,-3.03,"pass stairwell"):return false
	if not walking(-.318,L,2.533,"reach velvet stand"):return false
	return true

func descend():
	g.yaw=0.;g.pitch=0.
	if not walking(.0,L,-3.023,"leave stand"):return
	if not walking(3.043,L,-3.053,"turn landing"):return
	if not walking(3.043,D,3.224,"stairs down"):return
	if not walking(.036,D,3.275,"leave stairs"):return
	if not walking(.0,.0,7.33,"walk out"):return
	t.check(not g.life.enclosed() and not g.region.covered(g.pawn.position),"back in open rain")

func survey_hut():
	if not photos:return
	for row in [
		["hut",Vector3(-8.432,2.61,14.025),Vector3(.0,2.85,.0),38.],
		["trail",Vector3(15.221,1.561,8.91),Vector3(0.,2.4,.0),42.],
		["porch",Vector3(.67,1.621,8.431),Vector3(-.701,1.76,3.8),57.],
		["entry",Vector3(.0,1.714,3.415),Vector3(.531,1.37,-1.496),66.],
		["steps",Vector3(2.947,1.632,3.41),Vector3(3.055,3.4,-.65),61.],
		["table",Vector3(-1.329,1.636,-1.293),Vector3(-2.446,1.095,-3.14),52.],
		["loft",Vector3(.628,L+1.607,-2.982),Vector3(-.188,L+1.2,3.271),56.],
		["shelf",Vector3(-.31,L+1.581,2.294),Cabin.CASE+U*.068,41.],
		["blade",Vector3(.082,L+1.37,3.051),Cabin.CASE,48.],
		["valley",Vector3(2.298,L+1.521,3.204),Vector3(2.3,L+.96,7.028),55.]]:
		await show_at(row[0],A+row[1],A+row[2],row[3])
	await calendar(24,1068.)
	air.set_weather(g,1,true)
	await t.wait_frames(3)
	g.region.weather(g)
	await show_at("night",A+Vector3(-6.02,1.85,14.082),A+Vector3(0.,2.8,.0),43.)
	await show_at("nightcase",A+Vector3(-1.03,L+1.407,2.449),A+Cabin.CASE,43.)
	await calendar(10,824.)
	air.set_weather(g,0,true)

func aim_at(pos):
	var ray=g.eye().direction_to(pos)
	t.head(g.pawn.position,atan2(-ray.x,-ray.z),asin(ray.y))

func click(which,down):
	var event=InputEventMouseButton.new()
	event.button_index=which;event.pressed=down
	g.route_input(event)

func show_hand(id):
	g.camera_tick(.06)
	await t.wait_pose()
	if photos:await picture(id)

func capture():
	var where=A+Cabin.CASE
	t.check(g.slots[KEY]=="world" and g.drops[KEY].position.distance_to(where)<.01,"only one blade on stand")
	t.check(g.cast(where+U*.167,where-U*.02).get("position",Vector3.ZERO).distance_to(where)<.012,"physical support")
	aim_at(where+U*.041)
	t.check(g.near(KEY) and g.focused()==KEY,"visible pickup "+str(g.focused()))
	if g.focused()!=KEY:return false
	g.prompts=g.action_hint(KEY)
	t.press_key(KEY_F)
	g.timeline(1.3)
	t.check(g.owns(KEY) and not g.drops[KEY].visible,"retrieve through normal interaction")
	t.check(g.kit.select(KEY) and g.active==KEY,"held item")
	return g.active==KEY

func poses():
	g.pawn.show();g.first=true;g.cam.fov=73.
	t.head(g.pawn.position,.579,.13)
	var spec=Sword.TOOL
	var blade=g.drops[KEY].find_children("*","MeshInstance3D",true,false)[0].mesh
	var faces=blade.surface_get_array_index_len(0)/3
	print("STEEL ",faces," tris")
	# The loft now uses the detailed blade from the item pipeline. Keep
	# the original distant budget, and verify all five authored levels.
	var levels=blade.get_meta("counts",[])
	t.check(faces==3720 and blade.get_surface_count()==1,"single indexed material")
	t.check(levels==[faces,1841,829,375,171] and levels[-1]<625,"full steel through the two distant cuts")
	for item in [g.pov_prop,g.hand_prop]:
		t.check(blade==item.find_children("*","MeshInstance3D",true,false)[0].mesh,"same geometry on both rigs")
	t.check(g.play.sword() and g.play.blade() and g.street.weapon(KEY),"weapon registration")
	t.check(is_equal_approx(g.burden.weigh(g,KEY),spec[2]) and g.play.melee_reach()==spec[3] and g.play.melee_damage()==spec[4],"power and burden")
	await show_hand("ready")
	click(MOUSE_BUTTON_RIGHT,true)
	g.play.guard_tick(.27)
	await show_hand("guard")
	t.check(g.play.guarding and g.hand_view.visible,"block")
	click(MOUSE_BUTTON_RIGHT,false);g.play.guard_tick(.28)
	for i in 2:
		click(MOUSE_BUTTON_LEFT,true);click(MOUSE_BUTTON_LEFT,false)
		t.check(g.lock=="punch" and g.play.reverse_cut==(i==1),"alternate cut "+str(i))
		g.timeline(.079)
		await show_hand("wind"+str(i))
		g.timeline(.081)
		await show_hand("hit"+str(i))
		t.check(g.play.struck,"contact "+str(i))
		g.timeline(.073)
		await show_hand("pass"+str(i))
		g.timeline(.18);g.play.advance(.413)
		t.check(g.lock=="","recovered within .413 seconds")
	g.preview(KEY);g.timeline(.618)
	await show_hand("inspect")
	t.check(not g.held and g.pov_prop.visible and g.lock=="present","look down edge")
	g.timeline(2.)
	press(KEY_Y)
	await show_hand("left")
	t.check(g.left_hand,"mirrored")
	press(KEY_Y)
	g.first=false
	await show_hand("third")
	if photos:
		var center=g.pawn.position+U*1.224
		g.cam.fov=42.
		g.cam.look_at_from_position(center+Vector3(.557,.104,-2.416),center)
		await picture("stand")
		g.cam.fov=73.
	g.first=true

func combat():
	await warp(g.START)
	t.check(g.kit.select(KEY) and g.play.sword(),"draw again after sitting")
	t.head(g.START,.0,-.076)
	g.encounter.breathing_room=0.
	for stance in [0,1,2]:
		g.play.posture(stance,true)
		var enemy=g.encounter.spawn(0,g.START+Vector3.FORWARD*1.58)
		await t.wait_frames(2)
		aim_at(enemy.position+U*1.132)
		var start_hp=enemy.hp
		click(MOUSE_BUTTON_LEFT,true);click(MOUSE_BUTTON_LEFT,false)
		g.timeline(.14)
		t.check(not g.play.struck and start_hp==enemy.hp,"wind-up "+str(stance))
		g.timeline(.025)
		var after=enemy.hp
		print("STRIKE ",stance," ",start_hp," to ",after," elapsed ",g.elapsed)
		t.check(g.play.struck and after<start_hp,"cut "+str(stance))
		g.timeline(.145);g.timeline(.115)
		t.check(after==enemy.hp and not g.lock,"one hit per action")
		g.encounter.mob.erase(enemy);enemy.free()
	g.play.posture(0,true)
	t.check(g.street.drop_active() and not g.owns(KEY),"can drop")
	aim_at(g.drops[KEY].position+U*.026)
	t.check(g.near(KEY) and g.take(KEY),"pick it up again")

func reload():
	var save="user://loft.json"
	var old="user://no_loft.json"
	t.check(g.store_game(save)==true,"store hilt")
	if not FileAccess.file_exists(save):return
	var d=JSON.parse_string(FileAccess.get_file_as_string(save))
	g.restore(save)
	t.check(g.owns(KEY) and not g.drops[KEY].visible,"reload does not duplicate")
	d.erase("ridge_watch");d.erase("watch_fire")
	var groups=preload("res://wayside.gd").POSTS
	d.wayside=groups.find(Cabin.STOCK)
	for group in groups.slice(d.wayside):
		for id in group:
			# Later village stores also track the age of their produce.
			# No part of those groups is present in a pre-loft save.
			for k in [d.items,d.scene.drops,d.opened,d.loads,d.wild.ages,d.wild.clocks]:k.erase(id)
	d.active=""
	d.quick=["","","","",""]
	d.p=[A.x+4.214,A.y+.024,A.z]
	var file=FileAccess.open(old,FileAccess.WRITE)
	var bytes=JSON.stringify(d)
	file.store_string(bytes);file.close()
	var partial=d.duplicate(true)
	partial.wild.ages["fruit0_ward_20_bakery"]=.0
	t.check(not preload("res://wayside.gd").adapt(partial),"no partial later shop record")
	t.check(g.restore(old),"pre-loft save accepted")
	t.check(g.region.ranger.heat==.0 and not g.region.ranger.stove.on,"cold stove in earlier save")
	t.check(not Cabin.BOUNDS.has_point(R.xz(g.pawn.position)) and A.distance_to(g.pawn.position)<19.,"old location not inside wall "+str(g.pawn.position-A))
	t.check(g.slots[KEY]=="world" and g.drops[KEY].position.distance_to(A+Cabin.CASE)<.01 and g.drops[KEY].visible,"legacy has one sword")
	t.check(FileAccess.get_file_as_string(old)==bytes,"unchanged original")

func arc_checks():
	for style in 4:
		var last=null
		var old=null
		var step=.0
		var peak=.0
		var speed_out=.0
		var speed_in=.0
		for i in 601:
			var s=.001*i
			var pose=Sword.pose(true,0,.0,(s/.6 if style==2 else .0),style<2,s,(s/.6 if style==3 else .0),style==1)
			var basis=Sword.frame(pose[1],pose[2])
			var tip=pose[0]+basis*(Sword.TIP-Sword.GRIP)
			if last!=null:
				step=maxf(step,rad_to_deg(last.get_rotation_quaternion().angle_to(basis.get_rotation_quaternion())))
				peak=maxf(peak,tip.distance_to(old))
				if i==232:speed_in=tip.distance_to(old)
				if i==233:speed_out=tip.distance_to(old)
			last=basis;old=tip
		print("ARC ",style," angle ",step," delta ",peak," thru ",speed_in," ",speed_out)
		t.check(step<3.5 and peak<.033,"no discontinuity "+str(style))
		if style<2:t.check(minf(speed_in,speed_out)>.005 and absf(speed_in-speed_out)<.002,"continuous velocity at contact")

func amenities():
	var site=g.region.ranger
	g.yaw=.0;g.pitch=.0;g.first=true
	if not walking(-2.091,D,5.522,"beside porch seat"):return
	aim_at(A+Cabin.SEAT+U*.15)
	t.check(g.focused()=="bench","target porch bench "+str(g.focused()))
	g.energy=35.
	t.press_key(KEY_F)
	t.check(g.rest_seat.sitting and g.rest_seat.at_ridge,"sit")
	if g.rest_seat.sitting:
		for i in 90:g.rest_seat.tick(g,1./60.)
		t.check(g.energy>40. and g.region.covered(g.pawn.position) and not g.life.enclosed(),"outdoor rest under porch")
		t.press_key(KEY_F)
	g.yaw=.0;g.pitch=.0
	if not walking(.0,D,5.24,"leave bench"):return
	if not walking(.0,D,-1.702,"cross office"):return
	if not walking(-2.534,D,-2.014,"table access"):return
	for item in ["pet_ridge","can_a_ridge"]:
		aim_at(g.drops[item].position+U*.064)
		t.check(g.focused()==item,"supply "+item+" reachable, focus "+str(g.focused()))
		if g.focused()==item:
			t.press_key(KEY_F)
			g.timeline(1.3)
			t.check(g.owns(item),"take "+item)
	g.yaw=.0;g.pitch=.0
	if not walking(-1.765,D,-.218,"heater access"):return
	aim_at(A+Cabin.OVEN+U*.72)
	t.check(g.life.nearby()==g.life.stoves.size()+1,"independent hearth")
	g.wild.twigs=3;g.wild.bark=2
	for mode in ["tinder","bark","light"]:g.life.fire_action(mode)
	t.check(site.stove.on and site.stove.f==55. and site.stove.flame.visible and site.stove.smoke.emitting and g.life.warm(),"fire and sound range")
	g.life.tick(7.)
	t.check(site.stove.f==48. and g.life.room_heat()>4. and not g.region.cedar.stove.on,"office heats separately")
	await show_at("hearth",A+Vector3(-1.126,1.411,1.042),A+Cabin.OVEN+U*.66,48.)
	g.pawn.show()
	await warp(g.START)
	g.life.tick(3.)
	t.check(site.stove.f==45. and not site.stove.has("light") and g.life.nearby()!=g.life.stoves.size()+1,"fuel ticks away from region")
	await warp(A+Vector3(-1.774,D,-.22))
	t.check(site.stove.f==45. and g.life.warm() and site.stove.flame.visible and site.stove.smoke.emitting,"flame restored on stream")
	var save="user://lit_watch.json"
	t.check(g.store_game(save)==true,"save watch fire")
	g.life.fire_action("light")
	g.restore(save)
	t.check(site.stove.on and site.stove.f==45. and site.heat>.32,"restore warmth")
	for invalid in [null,[],{"fire":[0.,true,true,true],"heat":.5},{"fire":[24.,true,true,true],"heat":1.1}]:
		t.check(not site.valid({"ridge_watch":true,"watch_fire":invalid}),"reject corrupt stove")
	g.life.tick(50.)
	t.check(not site.stove.on and not g.life.warm() and site.stove.f==.0 and site.heat>.8,"embers cool after burnout")

func run():
	await start("ridge-blade","tang")
	g.running_tests=true
	await calendar(10,824.)
	air.set_weather(g,0,true)
	await warp(land(ROUTE[0]))
	for i in 140:
		g.region.tick(g,.016)
		if g.region.queue.is_empty():break
		await process_frame
	await physics_frame
	t.check(g.region.ranger.p!=null,"stream station from below")
	t.check(not g.region.covered(A+U*9.),"open above ridge")
	t.check(not g.near(KEY),"no reach through ridge")
	await survey_hut()
	g.cam.fov=73.;g.pawn.show()
	var arrived=await enter()
	t.check(arrived,"walk from the pool to the sword")
	if not arrived:
		await warp(A+Vector3(-.318,L+.026,2.522))
	if capture():
		descend()
		arc_checks()
		await poses()
		await amenities()
		await combat()
		reload()
	await warp(g.START)
	t.check(not g.region.ranger.p,"release station")
	end()
