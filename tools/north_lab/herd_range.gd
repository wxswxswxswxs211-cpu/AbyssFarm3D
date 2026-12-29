extends RefCounted
# Herds are keyed by their home pastures, independent of terrain ownership.
# Only injuries and replacement timers need to survive a terrain unload.
const LAND=preload("res://coast_plan.gd")
const Animal=preload("res://game_animal.gd")
const U=Vector3.UP
const HOME=[
	["stag",219.,49.],["boar",-364.,-51.],["cow",368.,80.],["stag",-1212.,-85.],
	["bear",-4620.,-3795.],["boar",-6627.,-1809.],["stag",-4932.,-3757.],
	["cow",-3896.,4079.],["cow",-4484.,4127.],["cow",-6190.,2738.],["cow",-1351.,3497.],
	["stag",3716.,-2387.],["boar",2915.,3654.],["boar",436.,-3066.],["bear",958.,-3405.],
	["stag",360.,-419.],["stag",5371.,4890.],["cow",3128.,3870.],["bear",-908.,-1439.]]
const GROUP={"stag":["stag","hind","hind"],"boar":["boar","boar"],"cow":["cow","cow","cow"],"bear":["bear"]}
const NAMES={"stag":"麋鹿","boar":"野猪","bear":"棕熊","cow":"牛"}
const RESTORE=1240.
const LIMIT=22
const SPAN=176.
const CUTS=18
var book=preload("res://large_game.gd").new()
var rng=RandomNumberGenerator.new()
var range_root:Node3D
var active={}
var losses={}
var next_update=.0
var stamp=Vector3.INF
var time=.0
var cache={}
var state_updates=0

func setup(parent):
	range_root=Node3D.new()
	range_root.name="Grazing"
	parent.add_child(range_root)
	rng.seed=8912354

func record():
	return losses.duplicate(true)

static func valid(d):
	var data=d.get("herds",{})
	if not data is Dictionary or data.size()>4096:return false
	for k in data:
		if not k is String or k.length()>42:return false
		var id=k.split(".")
		if id.size()!=4 or not id[0] in GROUP or not id[1].is_valid_int() or not id[2].is_valid_int() or not id[3].is_valid_int():return false
		if absf(float(id[1]))>8050. or absf(float(id[2]))>7150. or int(id[3])<0 or int(id[3])>=GROUP[id[0]].size():return false
		var v=data[k]
		if not v is Array or v.size()!=2:return false
		for n in v:
			if typeof(n) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(n) or n<0.:return false
		if v[1]>RESTORE or floorf(v[0])!=v[0] or v[0]>Animal.BEHAVIOR[GROUP[id[0]][int(id[3])]][0]:return false
	return true

func restore(d):
	for a in active.values():a.model.free()
	active.clear()
	losses=d.get("herds",{}).duplicate(true)
	stamp=Vector3.INF;next_update=.0
	time=0.;cache.clear()

static func patch(v:Vector2i):
	var seed_=RandomNumberGenerator.new()
	seed_.seed=hash(Vector3i(v.x,v.y,71463))
	if seed_.randf()>.432:return []
	var p=(Vector2(v)+Vector2(seed_.randf_range(.21,.79),seed_.randf_range(.21,.79)))*SPAN
	p=p.round()
	if not LAND.REGION.grow(-64.).has_point(p) or LAND.clear_land(p.x,p.y):return []
	var height=LAND.height(p.x,p.y)
	if height<LAND.SEA+2.5 or height>394.:return []
	for site in HOME:
		if p.distance_squared_to(Vector2(site[1],site[2]))<20164.:return []
	var h=seed_.randf()
	var species="boar" if h<.36 else "stag"
	if height>62. and h>.878:species="bear"
	if height<58. and h>.761:
		for j in [14,23,25,27,28,29]:
			if p.distance_squared_to(Vector2(LAND.SITES[j][2],LAND.SITES[j][3]))<1090000.:species="cow";break
	return [species,p.x,p.y]

func harvest_ground(g,x,z):
	var h=g.region.ground_at(x,z)
	return Vector3(x,h+.018,z)

func spawn_point(g,p,used,dice):
	for i in 11:
		var r=0. if not i else (1.49+float(i)*.98)
		var q=p+Vector3.FORWARD.rotated(U,dice.randf_range(-PI,PI))*r
		if not LAND.REGION.grow(-3.).has_point(Vector2(q.x,q.z)) or LAND.clear_land(q.x,q.z):continue
		q=harvest_ground(g,q.x,q.z)
		if q.y<LAND.SEA+1.18 or q.y>433.:continue
		if maxf(absf(g.region.ground_at(q.x+1.,q.z)-q.y),absf(g.region.ground_at(q.x,q.z+1.)-q.y))>.312:continue
		var free=true
		for point in used:
			if point.distance_to(q)<3.13:free=false;break
		if not free:continue
		if not g.cast(q+U*2.48,q+U*.072).is_empty():continue
		for d in [Vector3.RIGHT,Vector3.FORWARD,Vector3(.707,0.,.707),Vector3(-.707,0.,.707)]:
			if not g.cast(q+U*.64-d*1.37,q+U*.64+d*1.37).is_empty():free=false;break
		if free:return q
	return null

func place(g,site,p):
	var species=site[0]
	var origin=Vector3(site[1],0.,site[2])
	if p.slide(U).distance_to(origin)>174.:return
	var key=species+"."+str(int(site[1]))+"."+str(int(site[2]))
	var dice=RandomNumberGenerator.new()
	dice.seed=hash(key)
	var used=[]
	var heading=dice.randf_range(-PI,PI)
	for j in GROUP[species].size():
		var id=key+"."+str(j)
		var kind=GROUP[species][j]
		# Separate seeds so a missing herd member never shifts its neighbours.
		dice.seed=hash(id)*3691
		if active.has(id):
			used.append(active[id].home)
			continue
		if losses.has(id) and losses[id][0]<=0.:continue
		if active.size()>=LIMIT:return
		var size=dice.randf_range(.937,1.065)*(1. if j==0 else .75 if j==2 or kind=="boar" else .916)
		var q=origin+Vector3(3.4*j,0.,2.15*j*signf(sin(heading)))
		var b=spawn_point(g,q,used,dice)
		if b==null or absf(b.y-p.y)>126.:continue
		used.append(b)
		var a=Animal.new()
		a.setup(range_root,book,id,kind,heading+dice.randf_range(-.784,.784),b,size)
		a.key=key
		if losses.has(id):a.health=int(losses[id][0])
		active[id]=a

func stream(g):
	var p:Vector3=g.pawn.position
	stamp=p
	for a in active.values():
		var distance=p.distance_to(a.model.position)
		if distance<211. and (p.distance_to(a.home)<265. or distance<106.):continue
		active.erase(a.id)
		a.model.free()
	if p.y>539. or p.y<LAND.SEA-.3:return
	for site in HOME:place(g,site,p)
	var here=Vector2i(floori(p.x/SPAN),floori(p.z/SPAN))
	for key in cache.keys():
		if here.distance_squared_to(key)>24:cache.erase(key)
	for i in range(-1,2):
		for j in range(-1,2):
			var key=here+Vector2i(j,i)
			if not cache.has(key):cache[key]=patch(key)
			if not cache[key].is_empty():place(g,cache[key],p)

func panic(where,scale):
	for a in active.values():
		if a.health<=0 or a.model.position.distance_to(where)>clampf(scale,.1,1.76)*132.:continue
		if a.mode in ["hunt","maul"]:continue
		startle(a,where,a.species=="bear" and where.distance_to(a.model.position)<27.)

func startle(a,threat,aggressive):
	a.focus=threat
	a.alarm=rng.randf_range(7.5,14.)
	a.voice=0.
	a.state("threat" if aggressive else "flee",rng.randf_range(.39,.81) if aggressive else a.alarm*.725)

func disturb(a,threat,hunter):
	for b in active.values():
		if b==a or b.health<=0 or b.mode in ["hunt","maul"]:continue
		if b.model.position.distance_to(a.model.position)>(31. if b.key==a.key else 12.):continue
		startle(b,threat,hunter and b.kind=="boar" and b.key==a.key)

func reactive(g,a,p):
	var v=a.model.position
	var r=v.distance_to(p)
	var safe=g.motor.seat>=0 or g.hp<=0 or g.Sea.swimming(g)
	if safe and a.mode in ["hunt","maul","threat"]:
		startle(a,p,false)
		return
	if a.mode in ["threat","hunt","maul"]:
		if r>55. or v.distance_to(a.home)>61. or a.alarm<=0.:
			a.alarm=.0;a.state("home",16.)
		elif not g.cast(v+U*.6,g.eye()).is_empty():
			a.state("watch",1.34)
		return
	if a.mode=="flee" or a.alarm>0.:return
	if r<49.:
		var moving=g.pawn.velocity.slide(U).length()
		var loud=clampf(moving*.25,.0,1.)
		var visible=(.31+.69*g.zone.shift.daylight)*(1.-.57*g.zone.shift.fog)
		var awareness=2.3 if safe else [.92,.55,.29][g.play.stance]
		var detect=(8.5 if a.kind=="cow" else 15.3 if a.kind=="bear" else 11. if a.kind=="boar" else 24.)*awareness
		var eyes=visible*(1. if a.direction().dot(v.direction_to(p))>-.275 else .57)
		var noticed=r<maxf(3.36,detect*maxf(.32+1.04*loud,eyes))
		if noticed and not g.cast(v+U*.71,g.eye()).is_empty():noticed=false
		if noticed:
			var hostile=not safe and (a.kind=="bear" or a.kind=="boar" and r<6.8)
			startle(a,p,hostile)
			disturb(a,p,false)
			return
		if r<detect*1.36 and a.mode=="browse" and rng.randf()<.086:a.state("watch",2.4)
	if a.kind=="bear":
		for b in active.values():
			if b==a or b.alarm>0. or b.health<1 or b.species=="bear":continue
			if b.model.position.distance_to(v)<21.:
				startle(b,v,false)
				disturb(b,v,false)

func decide(_g,a):
	if a.mode=="threat":
		a.state("hunt",a.alarm)
	elif a.mode=="maul":
		a.state("hunt",a.alarm)
	elif a.mode=="hunt":
		a.state("home",17.)
	elif a.mode=="flee":
		a.state("watch",3.)
	elif a.home.distance_to(a.model.position)>23.:
		a.state("home",13.)
	elif a.mode=="watch":
		a.state("browse",rng.randf_range(5.3,13.5))
	elif rng.randf()<.55:
		a.state("browse" if a.mode!="browse" else "rest",rng.randf_range(3.,9.))
	else:
		a.state("move",rng.randf_range(4.,8.))
		a.goal=a.model.position+Vector3.FORWARD.rotated(U,rng.randf_range(-PI,PI))*rng.randf_range(3.,9.5)

func clear(g,a,p,q,step):
	if not LAND.REGION.grow(-3.).has_point(Vector2(q.x,q.z)):return false
	if q.y<LAND.waterline(q.x,q.z)+.77 or absf(q.y-p.y)>step*.68+.012:return false
	var dir=(q-p).slide(U).normalized()
	var edge=q+dir*(.863 if a.kind=="bear" else .634)
	if edge.y<LAND.waterline(edge.x,edge.z)+.12:return false
	if not g.cast(p+U*.42,edge+U*.44).is_empty():return false
	for other in active.values():
		if other==a or other.health<1:continue
		var delta=q-other.model.position
		if delta.length_squared()<2.13 and dir.dot(delta)<0.:return false
	return true

func orient(a,dir,dt,turn):
	if dir.length_squared()<.01:return
	var yaw=atan2(-dir.x,-dir.z)
	var old=a.model.rotation.y
	a.model.rotation.y=rotate_toward(old,yaw,dt*turn)
	a.lean=lerpf(a.lean,clampf(angle_difference(old,yaw)*a.speed*.092,-.15,.15),minf(1.,6.*dt))

func move(g,a,dt,p):
	var v=a.model.position
	var dir=a.direction()
	var speed=.0
	var cap=a.pattern[1]
	var turn=2.4
	var flat=(p-v).slide(U)
	if a.mode in ["hunt","threat","maul","watch"]:
		dir=flat.normalized()
		turn=5.2
		if a.mode=="hunt":
			if flat.length()<(1.94 if a.kind=="bear" else 1.52):
				a.state("maul",1.31)
			else:speed=a.pattern[2]
		if a.mode=="maul" and a.spent>=.366 and not a.bite:
			a.bite=true
			var bear=a.kind=="bear"
			if flat.length()<(2.52 if bear else 1.98) and absf(p.y-v.y)<1.06 and dir.dot(a.direction())>.56 and g.cast(v+U*.616,g.eye()).is_empty():
				g.encounter.hurt(v,28 if bear else 16,29. if bear else 18.,"棕熊扑击" if bear else "野猪冲撞")
	elif a.mode=="flee":
		dir=(v-a.focus).slide(U).normalized()
		dir=dir.rotated(U,.28*sin(a.offset+a.age*.81))
		speed=a.pattern[2];turn=4.8
	elif a.mode in ["move","home"]:
		var path=((a.home if a.mode=="home" else a.goal)-v).slide(U)
		if path.length()<.72:a.state("browse",rng.randf_range(4.,8.))
		else:
			dir=path.normalized()
			speed=cap
	if a.stiff>0.:speed=0.
	orient(a,dir,dt,turn)
	var travel=a.direction()
	speed*=smoothstep(.03,.8,travel.dot(dir))*lerpf(1.,.814,g.zone.shift.snow_depth/.36)
	a.speed=move_toward(a.speed,speed,dt*(7.6 if speed>a.speed else 19.9))
	if a.speed<.047:return
	var gap=a.speed*dt
	for angle in [.0,.81*a.flank,-.94*a.flank,1.46*a.flank]:
		var step=travel.rotated(U,angle)
		var q=harvest_ground(g,v.x+step.x*gap,v.z+step.z*gap)
		if not clear(g,a,v,q,gap):continue
		if angle!=0.:a.model.rotation.y+=angle*.58
		a.model.rotation.x=lerpf(a.model.rotation.x,clampf(atan2(q.y-v.y,gap),-.46,.46),minf(1.,dt*6.))
		a.model.position=q
		return
	a.speed=0.;a.flank*=-1.
	if a.mode in ["move","home"]:a.state("watch",1.4)

func tick(g,dt,calls):
	if not range_root:return
	time+=dt
	next_update-=dt
	var p:Vector3=g.pawn.position
	if next_update<=0.:
		var interval=.257-next_update
		next_update=.257
		for k in losses.keys():
			losses[k][1]-=interval
			if losses[k][1]<=.0:
				if active.has(k) and active[k].health<=0:
					active[k].model.free()
					active.erase(k)
				elif active.has(k):active[k].health=active[k].pattern[0]
				losses.erase(k)
				stamp=Vector3.INF
		if stamp.distance_to(p)>32.:stream(g)
		for a in active.values():
			if a.health<=0:continue
			reactive(g,a,p)
	if active.is_empty():return
	var stride=minf(.15,dt)
	for a in active.values():
		var v=a.model.position
		var d=p.distance_squared_to(v)
		a.spent+=dt
		if a.health<=0:
			if a.spent>44.:a.model.hide()
			elif a.spent<1.4:a.animate(stride)
			continue
		if d>171.*171.:continue
		# Far actors can accumulate a short, bounded time slice.
		a.shelf+=stride
		if d>6600. and a.shelf<.132 or d>2000. and a.shelf<.057:continue
		var delta=minf(.147,a.shelf)
		a.shelf=.0
		a.duration-=delta;a.alarm=maxf(.0,a.alarm-delta)
		a.stiff=maxf(.0,a.stiff-delta);a.voice-=delta
		if a.duration<=0.:decide(g,a)
		var urgent=a.mode=="threat" or a.mode=="flee"
		if a.voice<=0. and d<12544.:
			if calls.call_at(a.species,a.head.global_position,-9.5 if urgent else -12.,18. if a.kind=="bear" else 13.,urgent):
				a.voice=rng.randf_range(21.,53.)
			else:a.voice=rng.randf_range(1.37,5.5)
		move(g,a,delta,p)
		a.animate(delta)
		state_updates+=1

func target(g,start,end,ratio):
	var hit={}
	for a in active.values():
		if a.health<=0:continue
		var center=a.model.position+U*a.data.shoulder.y
		if center.distance_squared_to(Geometry3D.get_closest_point_to_segment(center,start,end))>3.84:continue
		var tr=a.model.global_transform.affine_inverse()
		for t in a.targets():
			var f=g.encounter.entry(tr*start,tr*end,tr*t[1],t[2])
			if f<ratio:
				ratio=f
				hit={"target":a.model,"point":start.lerp(end,ratio),"zone":t[0]}
	return hit

func melee(g,eye,source,aim,reach,limit):
	var hit={}
	for a in active.values():
		if a.health<=0 or a.model.position.distance_to(source)>reach+1.6:continue
		var best=-1.
		var boundary=limit
		for t in a.targets():
			var to=t[1]
			var edge=to+to.direction_to(source)*minf(.32,t[2].x*.81)
			var d=(edge-source).slide(U).length()
			var score=eye.direction_to(to).dot(aim)
			if d>=boundary or d>reach or edge.distance_to(source)>reach+.41:continue
			if score<=best or score<(.927 if t[0]=="head" else .754):continue
			if g.cast(eye,to) or g.cast(source,to):continue
			limit=d;best=score
			hit={"target":a.model,"point":edge,"zone":t[0],"distance":d}
	return hit

func hit(g,body,point,dir,part,power):
	var a=active.get(body.get_meta("large_animal"))
	if not a or a.health<=0:return
	var damage=power*(2.68 if part=="head" else 1.)
	a.health=maxi(0,a.health-roundi(damage))
	var finished=a.health<=0
	losses[a.id]=[a.health,RESTORE if finished else 309.]
	g.encounter.fx.hit(point,dir,part,finished)
	g.guns.feedback="×";g.guns.feedback_time=.17
	disturb(a,g.pawn.position,true)
	if not finished:
		startle(a,g.pawn.position,a.species in ["bear","boar"] and g.motor.seat<0)
		a.stiff=.13
		return
	a.state("down",RESTORE)
	var count=0
	var where=a.model.position
	var mark=where.direction_to(g.pawn.position).slide(U).normalized()
	if mark.length_squared()<.5:mark=Vector3.RIGHT
	for i in range(3,CUTS):
		var k="meat"+str(i)
		if g.slots[k]!="used":continue
		var pos=where+mark*(.53+count*.21)
		pos=harvest_ground(g,pos.x,pos.z)+U*.027
		if g.cast(where+U*.32,pos+U*.06):pos=where+U*.053
		g.life.drop(k,pos)
		count+=1
		if count>=(1 if a.kind=="boar" else 2):break
	g.notify(NAMES[a.species]+("    生肉 × "+str(count) if count else "    已倒下"),1.4)
