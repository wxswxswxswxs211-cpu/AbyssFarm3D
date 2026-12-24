extends Node3D

# Street encounters retain their original three save rows. Remote actors
# are loaded on approach, each with an independent optional record.
const ESTATE=preload("res://estate_patrol.gd")
const SITES=[Vector3(-14.,.03,14.),Vector3(16.,.03,13.),Vector3(0.,.03,-8.)]
const YARD=Vector3(-1.35,.03,127.35)
const YARD_KIND=1
const NEST=Vector3(-14.,3.6,6.4)
const RANGE=Vector3(6.5,.015,14.45)
const ROUTES=["滞行者","疾行者","蛮力者","敌对乌鸦","混合遭遇"]
var g
var fx=preload("res://fight_fx.gd").new()
var mob=[]
var yard
var estate
const FEEDER=preload("res://switch_post.gd").BASE
const WORKER=FEEDER+Vector3(8.1,.012,-2.97)
var worker
var pumping=false
var foot_beat=-1
var bird
var active=false
var practice=false
var course=0
var completed=false
var recovery=0.
var saved={}
var delay=0.
var breathing_room=0.
var incoming=0

func setup(game):
	g=game
	add_child(fx)
	fx.setup(g)

func reset():
	for z in mob:z.free()
	mob.clear()
	yard=null
	estate=null
	worker=null
	pumping=false
	foot_beat=g.gait.last_beat
	if is_instance_valid(bird):bird.free()
	bird=null
	fx.reset()
	active=false;practice=false;completed=false
	recovery=0.;delay=0.;incoming=0;breathing_room=0.
	g.pawn.set_collision_mask_value(2,false)

func spawn(index,at,actor=preload("res://infected.gd")):
	var z=actor.new()
	add_child(z)
	z.setup(self,index,at)
	mob.append(z)
	return z

func airborne(at):
	bird=preload("res://crow_raider.gd").new()
	add_child(bird);bird.setup(self,at,practice)

func valid_row(entry,kind):
	if not entry is Array or entry.size()!=3 or not entry[1] is bool or not entry[2] is bool:return false
	var hp=entry[0]
	return typeof(hp) in [TYPE_INT,TYPE_FLOAT] and is_finite(hp) and floor(hp)==hp and hp>=0 and hp<=preload("res://infected.gd").VITALS[kind]

func valid(d):
	if not d.has("infected"):return true
	var data=d.infected
	if not data is Dictionary or not data.get("crow") is bool or not data.get("street") is Array or data.street.size()!=SITES.size():return false
	for i in SITES.size():
		if not valid_row(data.street[i],i):return false
	if data.has("yard") and not valid_row(data.yard,YARD_KIND):return false
	if data.has("works") and not valid_row(data.works,0):return false
	return not data.has("estate") or valid_row(data.estate,ESTATE.KIND)

func save_into(d):
	if active and not practice and mob.size()>=SITES.size():
		var rows=[]
		for i in SITES.size():
			var z=mob[i]
			rows.append([z.hp,z.arm,z.leg])
		d.infected={"street":rows,"crow":bird.dead}
		# Keep the original three street rows even when the south actor is live.
		if yard:d.infected.yard=[yard.hp,yard.arm,yard.leg]
		elif saved.has("yard"):d.infected.yard=saved.yard.duplicate()
		if estate:d.infected.estate=[estate.hp,estate.arm,estate.leg]
		elif saved.has("estate"):d.infected.estate=saved.estate.duplicate()
		if worker:d.infected.works=[worker.hp,worker.arm,worker.leg]
		elif saved.has("works"):d.infected.works=saved.works.duplicate()
	elif not saved.is_empty():d.infected=saved.duplicate(true)

func restore(d):
	reset()
	saved=d.get("infected",{}).duplicate(true)

func restore_row(z,entry):
	z.hp=int(entry[0]);z.arm=entry[1];z.leg=entry[2]
	if z.hp==0:
		z.enter("dead");z.hide()

func populate():
	active=true
	foot_beat=g.gait.last_beat
	g.pawn.set_collision_mask_value(2,true)
	for i in SITES.size():
		var z=spawn(i,SITES[i])
		if not saved.is_empty():restore_row(z,saved.street[i])
	airborne(NEST)
	if saved.get("crow",false):
		bird.dead=true;bird.state="down";bird.hide()
	near_yard()
	near_estate()
	near_works()
	breathing_room=2.

func near_works():
	if worker or not active or practice or g.field_test:return
	if g.pawn.position.distance_squared_to(FEEDER)>45.*45.:return
	post_worker()

func post_worker():
	# When loading near the default position use the opposite shoulder.
	var origin=WORKER
	if g.pawn.position.distance_squared_to(origin)<25.:
		origin.z-=6.3
		if g.pawn.position.distance_squared_to(origin)<25.:
			origin.x+=5.2 if g.pawn.position.x<=origin.x else -5.2
	worker=spawn(0,origin)
	worker.sight=6.3
	if saved.has("works"):restore_row(worker,saved.works)

func preview_works():
	# Deliberately omit the street, crow and other territories during the
	# guided run. F4 takes the player back to the peaceful seasonal tour.
	restore({})
	active=true
	g.pawn.set_collision_mask_value(2,true)
	post_worker()

func switch_noise():
	near_works()
	if worker and worker.hp>0 and worker.position.distance_squared_to(FEEDER)<196.:
		worker.investigate(FEEDER+Vector3.FORWARD*1.58)
		return true
	return false

func near_estate():
	if estate or not active or practice or g.field_test:return
	if g.pawn.position.distance_squared_to(ESTATE.LOOP[0])>10000.:return
	var start=0 if g.pawn.position.distance_squared_to(ESTATE.LOOP[0])>16. else 2
	estate=spawn(ESTATE.KIND,ESTATE.LOOP[start],ESTATE)
	estate.corner=(start+1)%ESTATE.LOOP.size()
	estate.sight=5.6
	if saved.has("estate"):restore_row(estate,saved.estate)

func listen_for_pump():
	# Reaching for a bottle is silent. Only the first press attracts the
	# patrol, and cancelling cannot revoke a noise that already happened.
	var stroke=g.lock=="fill" and g.elapsed>=.62
	if stroke and not pumping and estate and estate.hp>0 and estate.position.distance_to(g.zone.fill_spot)<=14.:
		estate.investigate(g.zone.fill_spot)
	pumping=stroke

func foot_radius()->float:
	var metres=1. if g.play.stance==2 else 1.75 if g.play.stance else 2.7 if g.play.slow else 9. if g.run else 5.
	return metres*lerpf(1.,1.32,g.burden.factor)

func listen_for_steps():
	# Consume the same grounded foot contacts as stride.drive(). Button
	# presses, airborne movement and standing still produce no new beat.
	var beat=g.gait.last_beat
	if beat==foot_beat:return
	foot_beat=beat
	if beat<0 or practice or breathing_room>0. or g.jumped or not g.pawn.is_on_floor():return
	var source:Vector3=g.pawn.position
	var radius=foot_radius()
	for z in mob:
		if z.hp<=0:continue
		var distance=z.position.distance_to(source)
		if distance>radius:continue
		if distance>radius*.38 and g.cast(z.position+Vector3.UP*1.24,source+Vector3.UP*.38):continue
		z.investigate(source)

func near_yard():
	if yard or not active or practice or g.night_walk or g.pawn.position.distance_squared_to(YARD)>10000.:return
	yard=spawn(YARD_KIND,YARD)
	# Quiet road users are 7.85 m away. Running, firing or rummaging is risky.
	yard.sight=7.1
	if g.pawn.position.distance_squared_to(YARD)<1.44:yard.position.z-=2.5
	if saved.has("yard"):restore_row(yard,saved.yard)

func yard_noise():
	near_yard()
	if not yard or yard.hp<=0 or yard.position.distance_to(g.pawn.position)>22.:return
	var path=[]
	# Go around the container to its east, then between the pallets and the
	# warehouse facade. Only a clear sightline lets it track the moving player.
	if yard.position.z>115.2:path.append(Vector3(YARD.x,0.,114.85))
	if yard.position.z>114.:path.append(Vector3(-6.5,0.,114.85))
	yard.notice(g.pawn.position)
	yard.search_path=path
	yard.memory=12. if not yard.leg else 22.

func drill(index):
	reset();active=true;practice=true;course=index
	g.cancel();g.portrait=false;g.play.clear()
	g.street.reset_view();g.street.restore({})
	g.slots=g.play.defaults.items.duplicate()
	g.guns.restore({});g.slots.knife="p1"
	g.active="";g.play.exhausted=false;g.jumped=false
	g.hp=100;g.energy=100.;g.hydration=80;g.food=80
	g.identity.last_death="";g.kit.temperature=36.8
	preload("res://field_test.gd").start(g)
	g.quick[3]="knife"
	g.pawn.position=RANGE;g.kit.previous=RANGE
	g.pawn.rotation.y=PI*.5;g.yaw=PI*.5;g.pitch=-.045
	g.pawn.set_collision_mask_value(2,true)
	g.refresh();g.orbit.reset();g.camera_tick(.5)
	if course<3:spawn(course,RANGE+Vector3.LEFT*9.7)
	if course==4:
		spawn(0,RANGE+Vector3(-9.,0.,1.))
		spawn(1,RANGE+Vector3(-13.,0.,-.7))
		spawn(2,RANGE+Vector3(-17.,0.,.15))
	if course>=3:airborne(RANGE+Vector3(-4.,3.6,0.))
	delay=2.2
	g.notify(ROUTES[course]+"     F6  换对手     F7  重试     3  消防斧",4.)
	g.ui.status()

func tick(dt):
	if not active:
		if g.running_tests or g.field_test or not g.identity.locked:return
		populate()
	near_yard()
	near_estate()
	near_works()
	listen_for_pump()
	listen_for_steps()
	fx.tick(dt)
	recovery=maxf(0.,recovery-dt)
	if breathing_room>0.:
		breathing_room-=dt
		return
	if delay>0.:
		delay-=dt
		if delay>0.:return
		# The farthest mixed-drill walker starts 17 m away. Give it
		# time to approach the initial mark even in winter fog.
		for z in mob:z.investigate(g.pawn.position)
	var alive=false
	for z in mob:
		z.tick(dt)
		alive=alive or z.hp>0
	if bird:
		bird.tick(dt)
		alive=alive or not bird.dead
	if practice and not alive and not completed:
		completed=true
		g.notify("本轮清场    F6  换对手    F7  重试",5.)
	if practice and g.hp<=0:
		drill(course)
		g.notify("受伤倒地    已重新开始    F6  换对手",3.)

func after_death():
	# Includes exposure and thirst, which can kill after the combat tick.
	for z in mob:
		if z.hp<=0:continue
		z.position=z.home;z.velocity=Vector3.ZERO;z.enter("idle")
	breathing_room=4.

func alert():
	# Firing ends the initial grace period. A hit must animate immediately.
	delay=0.;breathing_room=0.
	near_yard()
	near_estate()
	near_works()
	for z in mob:
		if z==estate:
			if z.position.distance_to(g.pawn.position)<30.:z.investigate(g.pawn.position)
		elif z.position.distance_to(g.pawn.position)<22.:z.investigate(g.pawn.position)

func hurt(source:Vector3,amount:int,cost:float,reason:String):
	if g.hp<=0 or recovery>0. or breathing_room>0. or g.frozen or g.play.atlas or g.inspection or g.creator.visible:return
	var incoming_dir=(source-g.pawn.position).slide(Vector3.UP).normalized()
	var front=Vector3.FORWARD.rotated(Vector3.UP,g.yaw)
	var braced=g.play.guarding and not g.lock and not g.jumped and g.play.stance==0 and (g.active in ["","knife"] or g.play.long_item()) and front.dot(incoming_dir)>.48
	var blocked=braced and g.energy>=cost
	if braced:g.energy=maxf(0.,g.energy-cost)
	if blocked:
		amount=ceili(amount*(.12 if g.play.long_item() else .29 if g.active=="knife" else .44))
	else:
		if braced:g.play.clear()
		if g.lock in ["climb","eat","drink","snack","fill","open_can","present"] or (g.lock=="reach" and g.event=="feeder"):g.cancel()
		if g.guns.mode in ["reload","unload","inspect"]:g.guns.stop()
	incoming+=1
	g.hp=maxi(0,g.hp-amount);g.portrait=false
	if g.hp==0:g.identity.last_death=reason
	fx.hurt(front.cross(Vector3.UP).dot(incoming_dir),blocked)
	recovery=.32
	g.notify(("格挡" if blocked else "体力不足" if braced else reason)+"   −"+str(amount)+"   /   生命 "+str(g.hp),.85)

func melee(limit:float):
	var feet:Vector3=g.pawn.position
	var forward=Vector3.FORWARD.rotated(Vector3.UP,g.yaw)
	var source=feet.lerp(g.eye(),.77)
	var best=null
	var point=Vector3.ZERO
	var reach=2.13 if g.active.begins_with("spear") or g.active.begins_with("pole") else 1.61 if g.active=="axe" else 1.26
	for z in mob+([bird] if bird else []):
		var flying=z==bird
		if (z.dead if flying else z.hp<=0):continue
		var to=z.position if flying else z.position+Vector3.UP*1.21*z.scale_factor
		if not flying and absf(feet.y-z.position.y)>.78:continue
		var path=to-source
		var dist=path.length()
		if dist>=minf(limit,reach) or forward.dot(path.normalized())<.69:continue
		if g.cast(source,to) or g.cast(g.eye(),to):continue
		best=z;point=to;limit=dist
	if not best:return false
	var power=61 if g.active=="axe" else 40 if g.active.begins_with("spear") else 34 if g.active=="knife" else 24 if g.active else 17
	apply_hit(best,point,forward,"torso",power,false)
	return true

func apply_hit(z,point,dir,zone,power,bullet):
	if delay>0. or breathing_room>0.:alert()
	var lethal=z==bird
	if lethal:z.fall()
	else:
		z.damage(zone,power,bullet)
		lethal=z.hp<=0
	fx.hit(point,dir,zone,lethal)
	g.guns.feedback="×";g.guns.feedback_time=.17
	if lethal:g.notify("击落乌鸦" if z==bird else "头部命中" if zone=="head" else "感染者倒下",.9)

# Find the first segment entry in a scaled sphere, including the case in
# which this frame starts inside it. The caller clips the segment at walls.
func entry(a:Vector3,b:Vector3,center:Vector3,radii:Vector3):
	var v=(b-a)/radii
	var d=(a-center)/radii
	var c=d.length_squared()-1.
	if c<=0.:return 0.
	var dv=d.dot(v)
	var vv=v.length_squared()
	var root=dv*dv-vv*c
	if root<0. or vv<.0000001 or dv>=0.:return INF
	var fraction=(-dv-sqrt(root))/vv
	return fraction if fraction>=0. and fraction<=1. else INF

func trace(start:Vector3,end:Vector3):
	var near=INF
	var victim=null
	var region=""
	if bird and not bird.dead:
		near=entry(start,end,bird.position,Vector3(.23,.195,.23))
		if near!=INF:victim=bird;region="torso"
	for z in mob:
		if z.hp<=0:continue
		var a=z.to_local(start)/z.scale_factor
		var b=z.to_local(end)/z.scale_factor
		var head=z.to_local(z.model.head_point())/z.scale_factor
		var wide=[1.,.91,1.25][z.kind]
		var targets=[["head",head,Vector3(.122,.145,.126)],
			["torso",Vector3(0,1.14,head.z*.35),Vector3(.205*wide,.355,.17)]]
		for side in [-1.,1.]:
			targets.append(["arm",Vector3(side*.26*wide,1.177,-.085),Vector3(.082,.287,.17)])
			targets.append(["leg",Vector3(side*.117,.51,0),Vector3(.113,.49,.158)])
		for t in targets:
			var time=entry(a,b,t[1],t[2])
			if time<near:
				near=time;victim=z;region=t[0]
	return {"target":victim,"point":start.lerp(end,near),"zone":region} if victim else {}
