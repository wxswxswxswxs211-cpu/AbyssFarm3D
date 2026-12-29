extends RefCounted
# The controller follows the seated player. World bodies stay in road space.
const PLAN=preload("res://coast_plan.gd")
const WAGON=preload("res://wagon_body.gd")
const FULL=1.28
# The sloped estate hatch has to clear eye height, not just swing like a side door.
const HATCH=2.018

func panel_limit(i:int):
	return (HATCH if i==1 else FULL) if opened[i] else 0.
const START_PARTS=[false,false,false,true,true,true]
const CLOSED=[false,false,false,false,false,false]
const SEATS=[Vector3(-.425,0,-.16),Vector3(.425,0,-.16),Vector3(-.425,0,.824),Vector3(.425,0,.824)]
var home
var site=-1
var position=Vector3.ZERO
var heading=PI
var slope=Vector2.ZERO
var seat=-1
var speed=0.
# Transient revs and automatic gearbox for the instruments. No change to
# traction, fuel or the parked-on-load save format.
var fleet=preload("res://parked_cars.gd").new()
var ride=preload("res://road_ride.gd").new()
var engine=preload("res://motor_audio.gd").new()
var contacts=preload("res://motor_contacts.gd").new()
var water=preload("res://motor_water.gd").new()
var garage=preload("res://garage_spares.gd").new()
var rpm=0.
var gear=0
var shift_remaining=0.
var fuel=0.
var distance=0.
var lamps=false
var parts=START_PARTS.duplicate()
var opened=CLOSED.duplicate()
var angles=[0.,0.,0.,0.,0.,0.]
var inspected=false
var driven=false
var body:StaticBody3D
var shell
var lights=[]
var rack=""
var reserve_mesh:Node3D
var steer=0.
var roll=0.
var sound_delay=0.
var warning=0.
var cabin=preload("res://cab_access.gd").new()
var rider=preload("res://wagon_pose.gd").new()
var driving_arms:MeshInstance3D
var old_layer=1
var old_mask=1
var yaw_offset=0.
var obstacle=BoxShape3D.new()
var passenger=CapsuleShape3D.new()

func parked(parent,pos,yaw,burnt):
	var root=StaticBody3D.new()
	root.name="BlackShell" if burnt else "HarborEstate"
	parent.add_child(root)
	root.position=pos;root.rotation.y=yaw
	var col=CollisionShape3D.new()
	var box=BoxShape3D.new()
	box.size=Vector3(1.85,1.22,4.51)
	col.shape=box;col.position.y=.788
	root.add_child(col)
	root.force_update_transform()
	return root

func wreck(g,parent):
	var black=parked(parent,Vector3(-14.,.012,4.),PI-.12,true)
	WAGON.new().build(g.zone,black,true)

func matrix():
	return Transform3D(Basis.from_euler(Vector3(slope.x,heading,slope.y)),position)

func estate():return home if site>=0 else self

func stream(g):
	estate().stream_wagon(g)
	fleet.road.stream(g,self)

func stream_wagon(g):
	var d=g.pawn.position.distance_to(position)
	if body and d>1030. and seat<0:
		body.free();body=null;shell=null;lights.clear()
	if not body and (d<880. or seat>=0):
		body=parked(g.zone,position,heading,false)
		obstacle.size=Vector3(1.86,1.17,4.55)
		passenger.height=1.9;passenger.radius=.345
		shell=WAGON.new()
		shell.build(g.zone,body,false)
		garage.redraw(self)
		for side in [-1.,1.]:
			var lamp=SpotLight3D.new()
			body.add_child(lamp)
			lamp.position=Vector3(.637*side,.722,-2.297)
			lamp.rotation.x=-.103
			lamp.light_color=Color("ffebbe")
			lamp.light_energy=5.6;lamp.spot_range=38.;lamp.spot_angle=32.
			lamp.spot_angle_attenuation=1.27
			lights.append(lamp)
		sync_body()
		load_rack(g)

func load_rack(g):
	g.region.port.dispatch.show_cargo(g)
	if is_instance_valid(reserve_mesh):reserve_mesh.free()
	reserve_mesh=null
	if not body or not rack:return
	reserve_mesh=g.region.stations.model(g,rack,body,Vector3(.226,.545,1.795),g.WORLD[rack][3])

func sync_body(braking=false):
	if not body:return
	body.transform=matrix()*ride.cradle
	body.force_update_transform()
	shell.pose(angles,parts,roll,steer)
	ride.pose(self)
	shell.detail.display(speed,rpm,lamps,braking)
	for light in lights:light.visible=lamps

func panel_sound(index,opening):
	if not body:return
	var tip=Vector3(0.,.89,-2.14 if index==0 else 2.12)
	if index>=2:tip=Vector3(-.87 if index%2==0 else .87,.93,-.19 if index<4 else .96)
	fleet.sound(body.to_global(tip),opening,.94 if index<2 else 1.085)

func tick(dt):
	fleet.tick(dt)
	if site>=0:home.animate_panels(dt)
	ride.marks.tick(dt)
	warning=maxf(0.,warning-dt)
	animate_panels(dt)
	cabin.tick(self,dt)

func animate_panels(dt):
	if not body:return
	var changed=false
	for i in 6:
		var goal=panel_limit(i)
		if angles[i]!=goal:
			angles[i]=move_toward(angles[i],goal,dt*2.74)
			if not angles[i]:panel_sound(i,false)
			changed=true
	if changed:shell.pose(angles,parts,roll,steer)

func blocked(g,shape,tr):
	var q=PhysicsShapeQueryParameters3D.new()
	q.shape=shape;q.transform=tr
	q.collision_mask=3
	q.exclude=[body.get_rid(),g.pawn.get_rid()]
	return not g.get_world_3d().direct_space_state.intersect_shape(q,1).is_empty()

func open_craft():
	return site>=0 and fleet.road.Sites.Extra.STOPS.has(site) and fleet.road.Sites.Extra.layout(site).doors.is_empty()

func sheltered_cabin():return seat>=0 and not open_craft()

func seating():return seat_offset(seat)

func seat_offset(index):
	# Restoring a seat from a distant valley may precede the wagon mesh.
	# Read the fixed estate profile directly until its visual is streamed.
	if site<0:
		return SEATS[index]-Vector3.UP*preload("res://coach_detail.gd").SPECS["quay_estate"][4]
	if shell.entry.has("layout"):return fleet.road.Sites.Extra.seat(shell.entry.layout,index,SEATS)
	var factor=shell.entry.frame.basis.get_scale().x
	var p=SEATS[index]*factor
	# Keep the palms at the rim and the crown clear in a lower street estate.
	p.y=(.865-shell.detail.drop)*factor-.865+minf(.0,factor-1.)*.45
	if index==0:p.z+=.375*(1.-factor)
	return p

func attach(g,index):
	ride.axles.fit(self)
	ride.supports.resize(ride.axles.foot.size())
	reset_tach()
	water.sample(self)
	old_layer=g.pawn.collision_layer;old_mask=g.pawn.collision_mask
	g.pawn.collision_layer=0;g.pawn.collision_mask=0
	g.pawn.velocity=Vector3.ZERO;g.jumped=false;g.run=false
	g.zone.steps.silence();g.gait.last_beat=-1
	g.portrait=false;g.focus=false;g.play.clear();g.guns.stop();g.street.reset_view()
	g.play.posture(0,true)
	seat=index
	ride.rest()
	if seat==0:ride.weigh(g,self)
	engine.mounted(self)
	g.lit=false;g.flash.hide()
	g.pawn.transform=matrix().translated_local(seating())
	g.kit.previous=g.pawn.position

func sit(g,index):
	opened[index+2]=false
	g.active="";g.refresh()
	attach(g,index)
	if seat==0:driven=true
	g.first=false;g.yaw=heading;g.pitch=-.16;yaw_offset=0.
	g.notify("驾驶位    I 点火 / 熄火    H / V 视角    L 车灯    J 鸣笛" if seat==0 else "乘客座    F 下车    左前门通往驾驶座")

func release(g):
	cabin.clear(g)
	engine.dismount()
	ride.rest()
	contacts.reset()
	reset_tach()
	if seat<0:return
	seat=-1;speed=0.;steer=0.
	sync_body()
	g.pawn.collision_layer=old_layer;g.pawn.collision_mask=old_mask
	if is_instance_valid(driving_arms):
		driving_arms.free();driving_arms=null
	g.pawn.show()
	g.pawn.rotation=Vector3(0,g.yaw,0)
	rider.release(g)
	g.orbit.reset()
	if site>=0:fleet.road.park(self)
	ride.axles.fit(self)
	ride.supports.resize(ride.axles.foot.size())

func exit_at(g,index):
	if index!=4 and index>=cabin.count(self):return null
	passenger.height=maxf(1.83,1.795*g.identity.factor()+.045)
	return water.exit_point(g,self,-1. if index%2==0 else 1.,index,passenger.height)

func step_out(g,index,dest):
	var side=-1. if index%2==0 else 1.
	var exit_heading=heading;var remaining=fuel
	release(g)
	g.pawn.position=dest;g.kit.previous=dest
	g.yaw=exit_heading+(PI if index==4 else -PI*.5*side);g.pitch=-.17
	g.pawn.rotation.y=g.yaw
	g.camera_tick(.1)
	if dest.y<PLAN.waterline(dest.x,dest.z)-.05:g.notify("已脱离车厢    用方向键向岸边移动")
	else:g.notify("已停车    余油 %.2f L"%remaining)

func leave(g,animate=false):
	if absf(speed)>.08:
		g.notify("先按住空格停车");return
	if seat<0 or not body:return
	var doors=[seat,seat^2,seat^1,seat^3]
	if water.stopped:doors.append(4)
	for index in doors:
		var dest=exit_at(g,index)
		if dest==null:continue
		if animate:cabin.request_exit(g,self,index,dest)
		else:
			if index==4:opened[1]=true
			step_out(g,index,dest)
		return
	g.notify("车门和车尾都被挡住" if water.stopped else "两侧都没有安全落脚点，挪车后再下车")

func handle(g,e):
	if g.frozen or g.play.atlas:return false
	if cabin.busy():return not (e is InputEventKey and e.keycode==KEY_ESCAPE)
	if g.inspection:return not (e is InputEventKey and e.keycode in [KEY_TAB,KEY_ESCAPE])
	if e is InputEventMouseMotion:
		yaw_offset=clampf(yaw_offset-g.mouse_turn(e.relative.x),-2.92,2.92)
		g.pitch=clampf(g.pitch-g.mouse_turn(e.relative.y,true),-.84,.59)
	if e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_ESCAPE,KEY_F5,KEY_F9,KEY_M,KEY_F11:return false
			KEY_F6:
				if g.field_test and g.port_test:g.encounter.toggle_port_trial()
			KEY_F,KEY_E,KEY_I,KEY_C:cabin.control(g,self,e.keycode)
			KEY_J:
				if not g.lock:g.encounter.noise.horn(g.encounter,self)
			KEY_L:
				if water.failed:g.notify("车灯线路已损坏")
				else:lamps=not lamps;sync_body()
			KEY_H,KEY_V:
				g.first=not g.first;yaw_offset=0.;g.pitch=-.155 if g.first else -.16
			KEY_TAB:return false
	return true

# Share bone transforms with the seated avatar, but draw only the forearms,
# sleeves and gloves in the cabin. A separate near-camera copy of the avatar
# would clip the driver's face and no longer follow the steering wheel.
func arms_view(g):
	if is_instance_valid(driving_arms) and driving_arms.get_node_or_null(driving_arms.skeleton)!=g.rig:
		driving_arms.free();driving_arms=null
	if g.first and not is_instance_valid(driving_arms):
		driving_arms=MeshInstance3D.new()
		g.add_child(driving_arms)
		driving_arms.mesh=g.skin.mesh
		driving_arms.skin=g.skin.skin
		driving_arms.skeleton=driving_arms.get_path_to(g.rig)
		driving_arms.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var blank=StandardMaterial3D.new()
		blank.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		blank.albedo_color=Color.TRANSPARENT
		for i in g.skin.mesh.get_surface_count():
			var name_=g.skin.mesh.surface_get_material(i).resource_name
			driving_arms.set_surface_override_material(i,g.skin.get_active_material(i) if name_ in ["Sleeve","Forearm","Gloves"] else blank)
		for i in g.skin.get_blend_shape_count():driving_arms.set_blend_shape_value(i,g.skin.get_blend_shape_value(i))
	if is_instance_valid(driving_arms):
		driving_arms.visible=g.first
		driving_arms.global_transform=g.skin.global_transform

func camera(g):
	if not body:return
	if site>=0:shell.inside(g.first)
	# Driver and passenger now sit behind clear glass on every model.
	g.pawn.visible=not g.first
	g.hand_view.hide()
	g.actor.show()
	g.body_shadow.sync(g)
	rider.apply(g,seat,steer)
	cabin.pose(self)
	arms_view(g)
	g.cam.fov=75. if g.first else 66.
	g.yaw=heading+yaw_offset
	if g.first:
		g.cam.transform=(matrix()*ride.cradle).translated_local(seating()+Vector3(0,1.218,.02))*Transform3D(Basis.from_euler(Vector3(g.pitch,yaw_offset,0)),Vector3.ZERO)
	else:
		var pivot=position+Vector3.UP*(1.46+maxf(.0,seating().y)*.99)
		var tail=Vector3(0.,.52,maxf(4.45,ride.axles.half_length*1.92+1.995)).rotated(Vector3.RIGHT,g.pitch).rotated(Vector3.UP,g.yaw)
		var dest=pivot+tail
		var wall=g.cast(pivot,dest,[body])
		if wall:dest=wall.position-tail.normalized()*.18
		if pivot.distance_squared_to(dest)>.01:g.cam.look_at_from_position(dest,pivot)

	cabin.view(g,self)
	contacts.camera(g.cam,g.first)

func advance(g,step,slide=Vector3.ZERO):
	# Only actual support and obstacles limit movement. Water resistance
	# relies on this contact plane, so a raised deck stays dry.
	var ax=ride.axles
	if ax.type=="boat":return preload("res://launch_water.gd").advance(g,self,step)
	var turn=-step*ride.curve if not slide else 0.
	var old_y=position.y
	var next=wrapf(heading+turn,-PI,PI)
	var axes=Basis(Vector3.UP,next)
	var pos=position+slide if slide else position-Basis(Vector3.UP,heading+.5*turn+ride.slip*signf(step)).z*step
	if not slide:pos+=ax.axle_centre(heading,next,ride.curve,ride.slip)
	if not PLAN.REGION.grow(-maxf(2.6,ax.half_length+.3)).has_point(Vector2(pos.x,pos.z)):return false
	var ys=[]
	for i in ax.foot.size():
		var probe=pos+axes*ax.foot[i]
		var ground=g.cast(probe+Vector3.UP*.85,probe-Vector3.UP*1.03,[body])
		if not ground or ground.normal.y<.77:return false
		ys.append(ground.position.y)
	var front=(ys[0]+ys[1])*.5
	var back=(ys[2]+ys[3])*.5
	if ys.size()==6:back=(back+(ys[4]+ys[5])*.5)*.5
	var tilt=Vector2(atan2(front-back,ax.span),atan2((ys[1]+ys[3]-ys[0]-ys[2])*.5,ax.track*2.))
	if absf(tilt.x)>.44 or absf(tilt.y)>.36 or absf(ys[1]-ys[0]-ys[3]+ys[2])>.425:return false
	pos.y=lerpf(front,back,-ax.front/ax.span)+.008
	if absf(pos.y-position.y)>.22:return false
	var pose=Transform3D(Basis.from_euler(Vector3(tilt.x,next,tilt.y)),pos)
	var normal=contacts.static_hit(g,self,pose)
	if normal:
		# Try a single shorter step tangential to a glancing surface.
		# Re-probe all four supports and the chassis before accepting it.
		var motion=(pos-position).slide(Vector3.UP)
		if not slide and absf(speed)>1. and absf(normal.dot(motion.normalized()))<.52:
			var tangent=motion.slide(normal)
			if tangent.length()>.0001 and advance(g,signf(step)*tangent.length(),tangent):
				speed*=.974
				contacts.slides+=1
				return true
		return false
	if not contacts.contact(g,self,pose):return false
	var accepted=maxf(absf(step),Vector2(pos.x-position.x,pos.z-position.z).length())
	heading=next;slope=tilt;position=pos
	distance+=accepted;roll=wrapf(roll-step/ax.radius,-PI,PI)
	ax.rotate_wheels(step,ride.curve if not slide else 0.)
	if not water.stopped and not engine.cut:fuel=maxf(0.,fuel-accepted*garage.BURN[garage.tune(self)]*ax.fuel_factor)
	water.sample(self)
	ride.support(self,axes,ys,old_y)
	return true

func can_roll():
	if cabin.busy() or not cabin.ready(self):return false
	return seat==0 and parts.all(func(v):return v) and not opened.has(true) and angles.max()==0.

func ready_to_move():
	return fuel>0. and not water.stopped and not engine.cut and can_roll()

func reset_tach():
	rpm=0.
	gear=0
	shift_remaining=0.

func revs(dt,gas):
	if not ready_to_move():
		reset_tach()
		return
	var previous=gear
	var kph=absf(speed)*3.6
	if speed<-.02:gear=-1
	elif speed<=.02:gear=0
	else:
		gear=maxi(1,gear)
		while gear<4 and kph>float([0.,19.,35.,53.][gear]):gear+=1
		while gear>1 and kph<float([0.,0.,14.,29.,46.][gear]):gear-=1
	if gear>previous and previous>0:shift_remaining=.19
	var load=clampf(gas*signf(speed),0.,1.)
	var wheel_rpm=absf(speed)*60./(TAU*ride.axles.radius)
	var ratio=16. if gear<0 else float([0.,18.,10.7,7.3,5.4][gear])
	var model=garage.tune(self)
	var idle=garage.IDLE[model]
	var goal=maxf(idle,wheel_rpm*ratio*garage.DRIVE[model]*ride.axles.rpm_factor)+load*670.
	if shift_remaining>0.:
		goal=maxf(idle,goal-load*670.)
		shift_remaining=maxf(0.,shift_remaining-dt)
	rpm=move_toward(rpm,minf(goal,6400.),dt*(6900. if rpm>goal else 4700.))

func drive(g,dt,input,brake):
	if cabin.busy():return
	# Age last frame before resolving the next impulse, even after a long frame.
	contacts.tick(dt)
	water.sample(self)
	if not can_roll() or ((fuel<=0. or water.stopped or engine.cut) and (not body or absf(speed)<=.08)):
		reset_tach()
		speed=0.
		engine.tick(g,self,dt,-input.y,brake)
		if ride.cradle!=Transform3D.IDENTITY:
			ride.rest()
			sync_body()
		else:
			ride.sound.hush()
			ride.marks.detach()
		return
	var grip=ride.road(g,self)
	var snow=ride.depth
	if ride.axles.type=="boat":grip=1.;snow=0.
	var throttle=-input.y
	var reversing=speed*throttle<0.
	var stop=brake or reversing
	if fuel<=0. or water.stopped or engine.cut or (contacts.rebound>0. and not reversing):throttle=0.
	var model=garage.tune(self)
	var ax=ride.axles
	var burn=garage.BURN[model]*ax.fuel_factor
	var goal=0. if stop else throttle*(garage.LIMIT[model]*ax.top_speed if throttle>0. else 6.8*minf(1.,ax.top_speed))*(1.-snow*.55)
	var accel=12.8*ax.brakes if stop else 1.74+.0058*speed*speed if throttle==0. else ax.thrust(self,model,dt,grip)
	var resistance=water.resistance()
	goal*=1.-resistance*.87
	var mass_factor=sqrt(ride.mass_scale) if stop else ride.mass_scale
	var grade=sin(slope.x)*signf(speed if absf(speed)>.1 else throttle)
	if not stop and (throttle!=0. or absf(speed)>.1):
		accel=maxf(.92,accel-grade*(5.4 if throttle!=0. else -5.4))
	speed=move_toward(speed,goal,accel*grip*dt/mass_factor)
	if resistance>0.:
		speed=move_toward(speed,0.,dt*resistance*(1.45+.14*speed*speed+(6. if water.stopped else 0.)))
	ax.guide(self,input,dt,grip)
	ride.bend(self,brake,reversing,dt)
	var travel=speed*dt
	var checkpoint=site<0 and distance<100. and g.motor_test
	var n=maxi(1,ceili(absf(travel)/.16))
	if absf(travel)>.00001:
		for i in n:
			# Stop metering once ignition cuts. Keep existing momentum, never add torque.
			var powered=fuel>0. and not water.stopped and not engine.cut
			var step=speed*dt/n
			if powered and absf(speed)<.95:step=clampf(step,-fuel/burn,fuel/burn)
			var previous_hits=contacts.walls
			if not advance(g,step):
				if previous_hits!=contacts.walls and fleet.road.service.damage(self,contacts.last_speed):
					g.notify("碰撞熄火    停车后打开机盖检修",2.7)
					warning=1.4
				elif warning<=0.:
					g.notify("道路受阻    倒车或转向",1.25);warning=1.4
				speed=0.;break
			if powered and fuel<1.e-10:
				fuel=0.
				g.notify("汽油用尽，停车后到左后侧加油")
				if absf(speed)<.95:speed=0.;break
		if checkpoint and distance>=100.:g.notify("检修完成    西行至滨海市，东行至南岸船厂",3.5)
		sound_delay-=dt
		if fuel>0. and not water.stopped and not engine.cut and sound_delay<=0. and absf(speed)>.03:
			if g.encounter.active:g.encounter.service_noise(position,24.+absf(speed)*2.7,"motor")
			sound_delay=1.5
	# Hold the brake at rest to test the engine without moving the car.
	var neutral=brake and absf(speed)<.02 and throttle>0. and ready_to_move()
	if neutral:
		gear=0;shift_remaining=0.
		rpm=move_toward(rpm,garage.IDLE[model]+throttle*3460.,dt*3750.)
	else:revs(dt,0. if stop else throttle)
	engine.tick(g,self,dt,-input.y,stop and not neutral)
	ride.settle(g,self,dt)
	sync_body(brake)
	g.pawn.transform=(matrix()*ride.cradle).translated_local(seating())
	g.kit.previous=g.pawn.position
