extends RefCounted

# The same physical footprint feeds the chassis sweep and individual tyre hits.
const KNOCK=3.25
const SHOVE=.94
const CLEAR=.18
var thuds=0
var wheels=0
var walls=0
var slides=0
var tire_hits=[0,0,0,0,0,0]
var pulse=0.
var shake=Vector2.ZERO
var sound_wait=0.
var wall_wait=0.
var rebound=0.
var last_normal=Vector3.ZERO
var last_speed=0.

func reset():
	pulse=0.;shake=Vector2.ZERO;rebound=0.
	sound_wait=0.;wall_wait=0.
	last_normal=Vector3.ZERO;last_speed=0.

func tick(dt):
	sound_wait=maxf(0.,sound_wait-dt)
	wall_wait=maxf(0.,wall_wait-dt)
	pulse=maxf(0.,pulse-dt)
	rebound=maxf(0.,rebound-dt)

func toss(side,speed,axis=1.):
	var gain=clampf(speed/19.,.055,1.)
	pulse=.24
	shake=Vector2(clampf(side,-1.,1.)*.036,axis*.058)*gain

func camera(camera_node,first):
	if pulse<=0.:return
	var k=pulse/.24
	var wave=sin((1.-k)*PI*2.19)*k
	camera_node.rotate_object_local(Vector3.RIGHT,shake.y*wave*(.58 if first else 1.))
	camera_node.rotate_object_local(Vector3.BACK,shake.x*wave)

func static_hit(g,car,pose):
	var q=PhysicsShapeQueryParameters3D.new()
	q.shape=car.obstacle
	q.transform=pose.translated_local(Vector3.UP*car.ride.axles.bumper_y)
	q.collision_mask=1
	q.exclude=[car.body.get_rid(),g.pawn.get_rid()]
	var space=g.get_world_3d().direct_space_state
	var strikes=space.intersect_shape(q,8)
	if strikes.is_empty():return Vector3.ZERO
	# Remove just the hit pane. A mullion or a second car in the same
	# sweep must still block the vehicle, even on a successful break.
	var broken=false
	for obj in strikes:
		if obj.collider.has_meta("showroom_pane") and g.motor.dealer.strike(g,obj.collider,car.speed):
			broken=true
			car.speed*=.88
			toss(1.,6.,-.45)
	if broken and space.intersect_shape(q,1).is_empty():return Vector3.ZERO
	var hit=space.get_rest_info(q)
	var fallback=pose.basis.z*signf(car.speed)
	var normal=hit.get("normal",fallback).slide(Vector3.UP).normalized()
	if normal.length_squared()<.5:normal=fallback
	var inward=-pose.basis.z*car.speed
	if normal.dot(inward)>0.:normal=-normal
	if wall_wait<=0.:
		wall_wait=.25;walls+=1
		last_speed=absf(inward.dot(normal))
		last_normal=normal
		toss(normal.dot(pose.basis.x),last_speed,signf(car.speed))
		if car.seat==0:g.encounter.noise.crash(g.encounter,car,signf(car.speed)*last_speed)
		if last_speed>3.:rebound=.14
	return normal

func sound(g,point,kph,rolling):
	if sound_wait>0.:return
	sound_wait=.12
	var e=g.encounter
	if e.active:e.breathing_room=0.
	e.noise.pulse(e,"bump",point,clampf((.78 if rolling else 1.17)-kph*.002,.63,1.2))

func shove(z,pose,bearing,dist):
	# A nudge displaces the capsule. A pinned capsule stops a slow car.
	var d=pose.basis*bearing*dist
	d.y=0.
	var test=z.g.cast(z.position+d+Vector3.UP*.26,z.position+d-Vector3.UP*.32,[z.g.motor.body])
	if not test or test.normal.y<.77:return false
	var moved=z.move_and_collide(d)
	if moved and moved.get_remainder().length()>.005:return false
	z.position.y=move_toward(z.position.y,test.position.y+.005,.07)
	return true

func contact(g,car,pose):
	var pace=absf(car.speed)
	if car.seat!=0 or pace<.001:return true
	var axles=car.ride.axles
	var edge=axles.half_width
	var reach=axles.half_length
	var local=pose.affine_inverse()
	for z in g.encounter.mob:
		if z.hp<=0:continue
		var hit=z.traffic
		if pose.origin.distance_squared_to(z.position)>maxf(14.,pow(reach+1.75,2.)):
			if hit.touching or hit.wheel_mask:hit.clear()
			continue
		var p=local*z.position
		if p.y>1.36 or p.y<-.55 or absf(p.z)>reach+z.personal_space+CLEAR or absf(p.x)>edge+z.personal_space+CLEAR:
			hit.clear()
			continue
		var r=z.personal_space
		var delta=Vector3(p.x-clampf(p.x,-edge,edge),0.,p.z-clampf(p.z,-reach,reach))
		if delta.length_squared()>r*r:continue
		var facing=Vector3.FORWARD*signf(car.speed)
		var bearing=delta.normalized() if delta.length_squared()>.00001 else facing
		var frontal=maxf(0.,bearing.dot(facing))
		var side=clampf((absf(p.x)-edge+.14)/.42,0.,1.)
		var energy=pace*maxf(.25,frontal)*(1.-side*.48)
		if z.state!="down":
			# Keep a nudge from disarming the next real hit. A fall itself
			# holds the latch until recovery or separation.
			var falling=energy>=KNOCK
			if not falling:
				if not shove(z,pose,bearing,maxf(.006,r-delta.length()+.004)):return false
				if hit.touching:continue
			hit.touching=true
			z.notice(car.position)
			if pace<SHOVE:continue
			if not falling and energy<1.8:continue
			thuds+=1;hit.impacts+=1
			sound(g,z.position+Vector3.UP*.62,pace*3.6,false)
			toss(p.x,energy*.77,signf(car.speed))
			var dmg=clampi(roundi((energy-1.65)*4.5),1,91)
			if falling:
				var force=(pose.basis*bearing).slide(Vector3.UP).normalized()
				hit.fall(z,force,energy)
			z.damage("body",dmg,false)
			car.speed*=.964 if falling else .99
			if not falling or z.hp<=0:continue
		# Body contact alone never implies a tyre hit. The central channel
		# between the tyres stays clear. Only a new rolling contact counts.
		if absf(p.y)>.37:continue
		var mask=0
		for i in axles.foot.size():
			if axles.type=="bike" and i%2:continue
			var lateral=axles.foot[i].x
			var fore=axles.foot[i].z
			if absf(p.x-lateral)>axles.patch+r or absf(p.z-fore)>axles.radius+.037:continue
			var bit=1<<i
			mask|=bit
			if (hit.wheel_mask&bit) or pace<1.25 or z.hp<=0:continue
			wheels+=1;hit.rolls+=1;tire_hits[i]+=1
			sound(g,z.position+Vector3.UP*.16,pace*3.6,true)
			toss(lateral,maxf(4.,pace*.7),-signf(car.speed))
			car.speed*=.946
			hit.standing=0.
			hit.hold=maxf(hit.hold,hit.elapsed+1.36)
			z.damage("body",clampi(roundi(6.4*pace+8.),12,128),false)
		hit.wheel_mask=mask
	return true
