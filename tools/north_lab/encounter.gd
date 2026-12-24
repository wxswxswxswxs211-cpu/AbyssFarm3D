extends Node3D

# Only the street and the dedicated encounter route use these spawn points.
const SITES=[Vector3(-14.,.03,14.),Vector3(16.,.03,13.),Vector3(0.,.03,-8.)]
const NEST=Vector3(-14.,3.6,6.4)
const RANGE=Vector3(6.5,.015,14.45)
const ROUTES=["滞行者","疾行者","蛮力者","敌对乌鸦","混合遭遇"]
var g
var fx=preload("res://fight_fx.gd").new()
var mob=[]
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
	if is_instance_valid(bird):bird.free()
	bird=null
	fx.reset()
	active=false;practice=false;completed=false
	recovery=0.;delay=0.;incoming=0;breathing_room=0.
	g.pawn.set_collision_mask_value(2,false)

func spawn(index,at):
	var z=preload("res://infected.gd").new()
	add_child(z)
	z.setup(self,index,at)
	mob.append(z)
	return z

func airborne(at):
	bird=preload("res://crow_raider.gd").new()
	add_child(bird);bird.setup(self,at,practice)

func valid(d):
	if not d.has("infected"):return true
	var data=d.infected
	if not data is Dictionary or not data.get("crow") is bool or not data.get("street") is Array or data.street.size()!=3:return false
	for i in 3:
		var entry=data.street[i]
		if not entry is Array or entry.size()!=3 or not entry[1] is bool or not entry[2] is bool:return false
		var hp=entry[0]
		if typeof(hp) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(hp) or floor(hp)!=hp or hp<0 or hp>preload("res://infected.gd").VITALS[i]:return false
	return true

func save_into(d):
	if active and not practice and mob.size()==3:
		var rows=[]
		for z in mob:rows.append([z.hp,z.arm,z.leg])
		d.infected={"street":rows,"crow":bird.dead}
	elif not saved.is_empty():d.infected=saved.duplicate(true)

func restore(d):
	reset()
	saved=d.get("infected",{}).duplicate(true)

func populate():
	active=true
	g.pawn.set_collision_mask_value(2,true)
	for i in 3:
		var z=spawn(i,SITES[i])
		if not saved.is_empty():
			var entry=saved.street[i]
			z.hp=int(entry[0]);z.arm=entry[1];z.leg=entry[2]
			if z.hp==0:
				z.enter("dead");z.hide()
	airborne(NEST)
	if saved.get("crow",false):
		bird.dead=true;bird.state="down";bird.hide()
	breathing_room=2.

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
	fx.tick(dt)
	recovery=maxf(0.,recovery-dt)
	if breathing_room>0.:
		breathing_room-=dt
		return
	if delay>0.:
		delay-=dt
		if delay>0.:return
		for z in mob:z.notice(g.pawn.position)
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
	elif g.hp<=0:
		# Respawn is handled by survivor.tick after this call. Surviving
		# infected go back to their own territories, not to the spawn point.
		for z in mob:
			if z.hp<=0:continue
			z.position=z.home;z.velocity=Vector3.ZERO;z.memory=0.;z.enter("idle")
		breathing_room=4.

func alert():
	# Firing ends the initial grace period. A hit must animate immediately.
	delay=0.;breathing_room=0.
	for z in mob:
		if z.position.distance_to(g.pawn.position)<22.:z.notice(g.pawn.position)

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
		if g.lock in ["climb","eat","drink","snack","fill","open_can","present"]:g.cancel()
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
