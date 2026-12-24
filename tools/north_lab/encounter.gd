extends Node3D

# Street encounters retain their original three save rows. Remote actors
# are loaded on approach, each with an independent optional record.
const ESTATE=preload("res://estate_patrol.gd")
const SITES=[Vector3(-14.,.03,14.),Vector3(16.,.03,13.),Vector3(0.,.03,-8.)]
const YARD=Vector3(-1.35,.03,127.35)
const YARD_KIND=1
const NEST=Vector3(-14.,3.6,6.4)
const RANGE=Vector3(6.5,.015,14.45)
const ROUTES=["滞行者","疾行者","蛮力者","敌对乌鸦","混合遭遇","独臂者","匍行者","伏奔者"]
const INFECTED=preload("res://infected.gd")
# Stable IDs, independent of the legacy three street rows.
const OUTPOSTS={
	"stop":[3,Vector3(-8.1,.03,15.),1.35],
	"lorry":[4,Vector3(12.4,.03,8.9),-.5],
	"crossing":[5,Vector3(5.5,.03,24.5),-.41],
	"fence":[3,Vector3(7.6,.03,-17.3),2.3],
	"south":[4,Vector3(4.2,.03,45.8),-1.2],
	"post":[3,Vector3(8.6,.03,68.2),2.2],
	"rail":[5,Vector3(4.4,.03,85.4),-1.5],
	"platform":[4,Vector3(8.8,.03,157.6),1.2],
	"pines":[4,Vector3(8.9,.03,-44.5),1.68],
	"fork":[5,Vector3(4.2,.03,-85.5),-1.24],
	"north":[3,Vector3(8.7,.03,-113.4),2.26],
	"fir":[4,Vector3(4.1,.03,-148.9),-.4],
	"bend":[5,Vector3(7.7,.03,-200.3),1.5],
	"west":[3,Vector3(-38.,.03,-218.),-.45],
	"boiler":[3,Vector3(-91.95,.03,-210.45),PI],
	"flats":[4,Vector3(-132.,.03,-221.),2.8],
}
var outposts={}
var residents={}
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
	outposts.clear();residents.clear()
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
	if not data.get("roam",{}) is Dictionary or not data.get("cuts",{}) is Dictionary:return false
	for id in data.get("roam",{}):
		if not OUTPOSTS.has(id) or not valid_row(data.roam[id],OUTPOSTS[id][0]):return false
	for id in data.get("cuts",{}):
		if not OUTPOSTS.has(id) and id not in ["0","1","2","works","yard","estate"]:return false
		var mask=data.cuts[id]
		if typeof(mask) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(mask) or floor(mask)!=mask or mask<1 or mask>15:return false
	return not data.has("estate") or valid_row(data.estate,ESTATE.KIND)

func save_into(d):
	if active and not practice and mob.size()>=SITES.size():
		var rows=[]
		for i in SITES.size():
			var z=mob[i]
			rows.append([z.hp,z.arm,z.leg])
		d.infected={"street":rows,"crow":bird.dead}
		var roam=saved.get("roam",{}).duplicate(true)
		var cuts=saved.get("cuts",{}).duplicate()
		for id in residents:
			var z=residents[id]
			if z.cuts!=INFECTED.INNATE[z.kind]:cuts[id]=z.cuts
			if id in OUTPOSTS and (z.hp<INFECTED.VITALS[z.kind] or z.arm or z.leg):
				roam[id]=[z.hp,z.arm,z.leg]
		if not roam.is_empty():d.infected.roam=roam
		if not cuts.is_empty():d.infected.cuts=cuts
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

func register(z,id:String):
	residents[id]=z
	if saved.get("cuts",{}).has(id):z.set_cuts(int(saved.cuts[id]))

func near_outposts():
	if practice or g.field_test or g.night_walk:return
	for id in OUTPOSTS:
		if id in outposts:continue
		var site=OUTPOSTS[id]
		var dist=g.pawn.position.distance_squared_to(site[1])
		# A load on top of a spawn must not trap the player.
		if dist>32.*32. or dist<4.*4.:continue
		var z=spawn(site[0],site[1])
		z.rotation.y=site[2]
		outposts[id]=z
		register(z,id)
		if saved.get("roam",{}).has(id):restore_row(z,saved.roam[id])

func populate():
	active=true
	foot_beat=g.gait.last_beat
	g.pawn.set_collision_mask_value(2,true)
	for i in SITES.size():
		var z=spawn(i,SITES[i])
		register(z,str(i))
		if not saved.is_empty():restore_row(z,saved.street[i])
	airborne(NEST)
	if saved.get("crow",false):
		bird.dead=true;bird.state="down";bird.hide()
	near_yard()
	near_estate()
	near_works()
	near_outposts()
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
	register(worker,"works")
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
	register(estate,"estate")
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
	return metres*lerpf(1.,1.32,g.burden.factor)*hearing()

func hearing()->float:
	return lerpf(1.32,1.,g.zone.shift.daylight)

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
		if distance>radius*.38 and g.cast(z.position+Vector3.UP*z.voice.position.y,source+Vector3.UP*.38):continue
		z.investigate(source)

func near_yard():
	if yard or not active or practice or g.night_walk or g.pawn.position.distance_squared_to(YARD)>10000.:return
	yard=spawn(YARD_KIND,YARD)
	register(yard,"yard")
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
	if OS.get_cmdline_user_args().has("--arsenal"):
		g.slots.merge({"pistol":"p2","mag9":"p3","ammo9":"p4","double12":"p5","buck12":"p6","slug12":"p7","bird12":"p8","mag9_far":"p9"},true)
		g.quick=["sling1","double12","axe","knife","pistol"]
	g.pawn.position=RANGE;g.kit.previous=RANGE
	g.pawn.rotation.y=PI*.5;g.yaw=PI*.5;g.pitch=-.15 if course==6 else -.1 if course==7 else -.045
	g.pawn.set_collision_mask_value(2,true)
	g.refresh();g.orbit.reset();g.camera_tick(.5)
	if course<3:spawn(course,RANGE+Vector3.LEFT*9.7)
	if course==4:
		spawn(0,RANGE+Vector3(-9.,0.,1.))
		spawn(1,RANGE+Vector3(-13.,0.,-.7))
		spawn(2,RANGE+Vector3(-17.,0.,.15))
	if course in [3,4]:airborne(RANGE+Vector3(-4.,3.6,0.))
	if course>=5:spawn(course-2,RANGE+Vector3.LEFT*7.6)
	delay=2.2
	g.notify(ROUTES[course]+"     F6  换对手     F7  重试     3  消防斧",4.)
	if OS.get_cmdline_user_args().has("--arsenal"):
		g.notify(ROUTES[course]+"   F6 换敌   2 双管   5 手枪   R 装填   B 切弹",5.)
	g.ui.status()

func tick(dt):
	if not active:
		if g.running_tests or g.field_test or not g.identity.locked:return
		populate()
	near_yard()
	near_estate()
	near_works()
	near_outposts()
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
	near_outposts()
	for z in mob:
		var audible=(30. if z==estate else 22.)*hearing()
		if z.position.distance_to(g.pawn.position)<audible:z.investigate(g.pawn.position)

func hurt(source:Vector3,amount:int,cost:float,reason:String):
	if g.hp<=0 or recovery>0. or breathing_room>0. or g.frozen or g.play.atlas or g.inspection or g.creator.visible:return
	var incoming_dir=(source-g.pawn.position).slide(Vector3.UP).normalized()
	var front=Vector3.FORWARD.rotated(Vector3.UP,g.yaw)
	var braced=g.play.guarding and not g.lock and not g.jumped and (g.active in ["","knife"] or g.play.long_item()) and front.dot(incoming_dir)>.48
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
	var aim=forward*cos(g.pitch)+Vector3.UP*sin(g.pitch)
	var eye=g.eye()
	var source=feet.lerp(eye,.77)
	var best=null
	var point=Vector3.ZERO
	var zone="torso"
	var axe=g.active in ["axe","hatchet"]
	var reach=2.13 if g.active.begins_with("spear") or g.active.begins_with("pole") else 1.61 if axe else 1.26
	for z in mob+([bird] if bird else []):
		var flying=z==bird
		if (z.dead if flying else z.hp<=0):continue
		if not flying and absf(feet.y-z.position.y)>.78:continue
		var path=(z.position-feet).slide(Vector3.UP)
		var dist=path.length()
		if dist>=minf(limit,reach) or forward.dot(path.normalized())<.69:continue
		var regions=[["torso",z.position]] if flying else targets(z)
		var score=-1.
		for t in regions:
			var to:Vector3=t[1]
			var facing=eye.direction_to(to).dot(aim)
			if facing<=score or facing<(.69 if t[0]=="torso" else .968):continue
			if source.distance_to(to)>reach+.42 or g.cast(source,to) or g.cast(eye,to):continue
			score=facing;best=z;point=to;zone=t[0];limit=dist
	if not best:return false
	var power=61 if axe else 40 if g.active.begins_with("spear") else 34 if g.active=="knife" else 24 if g.active else 17
	apply_hit(best,point,aim,zone,power,false)
	return true

func apply_hit(z,point,dir,zone,power,bullet):
	if delay>0. or breathing_room>0.:alert()
	var lethal=z==bird
	if lethal:z.fall()
	else:
		var cut=0
		if not bullet and g.active in ["axe","hatchet"] and zone in ["arm","leg"]:
			var gap=INF
			for t in targets(z):
				if t[0]!=zone:continue
				var dist=point.distance_squared_to(t[1])
				if dist<gap:gap=dist;cut=t[3]
		z.damage(zone,power,bullet,cut)
		lethal=z.hp<=0
		if cut and not lethal:g.notify("断臂 · 僵直" if zone=="arm" else "断腿 · 匍行",.83)
		elif zone=="head" and not lethal:g.notify("头部命中",.76)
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

func targets(z)->Array:
	var m=z.model
	var f=z.scale_factor
	var flat=z.low or z.kind==5
	var torso=m.joint("pelvis").lerp(m.joint("neck_01"),.44)
	var size=Vector3(.214*m.WIDTH[z.kind],.193,.33) if flat else Vector3(.208*m.WIDTH[z.kind],.348,.186)
	var list=[["head",m.head_point(),Vector3(.122,.145,.126)*f,0],["torso",torso,size*f,0]]
	for side in 2:
		var s="_r" if side==0 else "_l"
		var bit=1<<side
		if not z.cuts&bit:
			var elbow=m.joint("lowerarm"+s)
			list.append(["arm",m.joint("upperarm"+s).lerp(elbow,.63),Vector3(.093,.156,.127)*f,bit])
			list.append(["arm",elbow.lerp(m.joint("hand"+s),.56),Vector3(.101,.142,.147)*f,bit])
		bit<<=2
		if not z.cuts&bit:
			var knee=m.joint("calf"+s)
			var r=(Vector3(.116,.138,.244) if flat else Vector3(.117,.25,.157))*f
			list.append(["leg",m.joint("thigh"+s).lerp(knee,.57),r,bit])
			list.append(["leg",knee.lerp(m.joint("foot"+s),.48),r,bit])
	return list

func trace(start:Vector3,end:Vector3):
	var near=INF
	var victim=null
	var region=""
	if bird and not bird.dead:
		near=entry(start,end,bird.position,Vector3(.23,.195,.23))
		if near!=INF:victim=bird;region="torso"
	for z in mob:
		if z.hp<=0:continue
		var center=z.position+Vector3.UP*.87
		if center.distance_squared_to(Geometry3D.get_closest_point_to_segment(center,start,end))>2.56:continue
		var a=z.to_local(start)
		var b=z.to_local(end)
		for t in targets(z):
			var time=entry(a,b,z.to_local(t[1]),t[2])
			if time<near:
				near=time;victim=z;region=t[0]
	return {"target":victim,"point":start.lerp(end,near),"zone":region} if victim else {}
