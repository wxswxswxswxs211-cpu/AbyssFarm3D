extends RefCounted
# A covey flushed by a feral dog. Both actors share a tested stretch of
# ground, but the chase distance and escape depend on their separation.
const UP=Vector3.UP
var hen:Node3D
var dog:Node3D
var stride:AnimationPlayer
var offset=.0
var lane=[]
var state="away"
var spent=0.
var alerted=false
var startled=false
var left=.0
var mark=.0
var speed=.0
var run=0.
var origin=Vector3.ZERO
var forward=Vector3.RIGHT
var wing=.0
var legs=0.
var pause=0.
var last=Vector3.INF
var seen=0
const RUNWAY=28.

func setup(g,zoo):
	hen=zoo.book.model("pheasant")
	zoo.host.add_child(hen)
	hen.scale=Vector3.ONE*1.075
	dog=g.zone.fit("Animal_Dog",zoo.host,Vector3.ZERO,.747)
	stride=dog.find_children("*","AnimationPlayer",true,false)[0]
	remove()

func remove():
	wing=.0;run=0.;legs=0.
	dog.hide()
	hen.hide()
	stride.stop()
	stride.active=false
	state="away"

func pose(key):
	state=key
	spent=0.

func sample(x):
	var k=clampi(floori(x),0,27)
	return lane[k].lerp(lane[k+1],clampf(x-k,0.,1.))

func clear(g,a,d):
	lane.clear()
	var v=a
	for i in 29:
		v=a+d*float(i)
		v.y=g.region.ground_at(v.x,v.z)
		if v.y<g.region.plan.SEA+.32 or v.y>360.:return false
		if i and absf(v.y-lane[-1].y)>.29:return false
		lane.append(v+UP*.016)
	# Use the three lines of the paws and belly, plus a downcast at the
	# centre. Direct_space_state is queried only when a new lane is used.
	for j in range(1,29,4):
		var first=lane[j-1]+UP*.375
		var end=lane[mini(j+3,28)]+UP*.375
		var margin=d.cross(UP)*.36
		for delta in [margin,Vector3.ZERO,-margin]:
			if not g.cast(first+delta,end+delta).is_empty():return false
		if not g.cast(lane[j]+UP*1.15,lane[j]+UP*.1).is_empty():return false
	return true

func at(g,a,d):
	if not clear(g,a,d):return false
	forward=d
	origin=lane[0]
	mark=8.8
	left=.0
	speed=.0
	offset=.0
	dog.position=sample(left)
	hen.position=sample(mark)
	dog.rotation=Vector3(0,atan2(-d.x,-d.z),0)
	hen.rotation=dog.rotation
	alerted=false;startled=false
	pose("graze")
	return true

func relocate(g):
	var p:Vector3=g.pawn.position
	if last.distance_to(p)<52.:return
	last=p
	if state!="away" and (dog.position.distance_to(p)<78. or hen.position.distance_to(p)<85.):return
	remove()
	if p.distance_to(Vector3(0.,0.,-8.))<62.:
		if at(g,Vector3(-15.,.0,-6.6),Vector3.RIGHT):return
		if at(g,Vector3(-13.,.0,-6.92),Vector3.RIGHT):return
	if p.y>350. or p.y<g.region.plan.SEA-.25:return
	var dice=RandomNumberGenerator.new()
	dice.seed=hash(Vector3i((p/128.).floor()))
	if dice.randf()>.46:return
	for i in 5:
		var d=Vector3.FORWARD.rotated(UP,dice.randf_range(-PI,PI))
		var a=p+d.rotated(UP,PI*.5)*dice.randf_range(27.,49.)-d*13.
		if g.region.plan.clear_land(a.x,a.z) or g.region.plan.clear_land(a.x+d.x*27.,a.z+d.z*27.):continue
		if at(g,a,d):return

func alarm(p,reach):
	if state=="away":return
	if p.distance_to(dog.position)<reach:alerted=true
	if p.distance_to(hen.position)<reach:startled=true

func move_dog(g,dt,goal,cap):
	var sign_=signf(goal-left)
	var gap=absf(goal-left)
	var target=minf(cap,sqrt(gap*14.))
	speed=move_toward(speed,target,dt*8.1)
	left+=minf(gap,speed*dt)*sign_
	var center=sample(left)
	var target_side=.0
	if speed>.2:
		for body in g.encounter.mob+[g.pawn]:
			if not body.is_visible_in_tree():continue
			var diff=body.position-center
			if diff.length_squared()>6.25:continue
			var dist=diff.dot(forward.cross(UP))
			if absf(dist)>.86:continue
			target_side=(1.-smoothstep(.4,2.43,diff.length()))*(-.81 if dist>=0. else .81)
			break
	offset=move_toward(offset,target_side,dt*4.9)
	var guess=center+forward.cross(UP)*offset
	if absf(offset)>.07:
		if g.cast(center+UP*.28,guess+UP*.28).is_empty():guess.y=g.region.ground_at(guess.x,guess.z)+.016
		else:guess=center
	dog.position=guess
	if gap>.06:
		var d=forward*sign_
		dog.rotation.y=lerp_angle(dog.rotation.y,atan2(-d.x,-d.z),1.-exp(-10.*dt))
	var front=sample(minf(left+.55,RUNWAY))
	var hind=sample(maxf(.0,left-.55))
	dog.rotation.x=lerpf(dog.rotation.x,(front.y-hind.y)*sign_*.72,1.-exp(-7.*dt))
	stride.speed_scale=clampf(speed/(4.65 if speed>3. else 2.25 if speed>1.32 else .95),.84,1.42) if speed>.2 else 1.
	if not stride.is_playing():stride.play("Idle" if stride.has_animation("Idle") else stride.get_animation_list()[0])
	g.zone.act(stride,"Run" if speed>3. else "Trot" if speed>1.32 else "Walk" if speed>.2 else "Alert" if state!="graze" else "Idle")

func update(g,zoo,dt):
	if state=="away":return
	var calls=zoo.calls
	var p:Vector3=g.pawn.position
	var shift=g.zone.shift
	var near=origin.distance_to(p)
	var day=shift.daylight>.14
	dog.visible=day and near<89.
	hen.visible=dog.visible
	stride.active=dog.visible
	if not dog.visible:return
	spent+=dt
	var d=p.distance_to(hen.position)
	if state=="graze" and (d<12. or alerted or spent>24. and near<46.):
		pose("stalk")
	if state=="stalk" and (spent>2.75 or alerted or d<6.):
		if not alerted:calls.call_at("distant_dog",dog.position,-11.,12.,true)
		pose("run")
	if state in ["graze","stalk","run"]:
		move_dog(g,dt,mark if state!="graze" else 0.,.0 if state=="graze" else 1.52 if state=="stalk" else 5.84)
		var rate=2.29 if mark-left<5.6 or state=="run" else .0
		run=move_toward(run,rate,dt*6.5)
		legs+=dt*run*7.5
		mark=minf(mark+dt*run,16.)
		hen.position=sample(mark)
		if d<3.6 or mark-left<2.15 or startled or mark>=16.:
			pose("flush")
			seen+=1
			if not startled:calls.call_at("pheasant",hen.position,-11.,10.,true)
	elif state=="flush":
		move_dog(g,dt,mark+4.3,5.9 if spent<.88 else 2.18)
		var u=clampf(spent/3.5,0.,1.)
		var f=lerpf(mark,27.,u)
		hen.position=sample(f)+UP*(sin(u*PI)*3.85+.23*sin(u*TAU))
		hen.rotation.x=atan2(cos(u*PI)*10.,27.-mark)*.71
		hen.rotation.z=.19*sin(u*TAU)
		if u>=1.:
			pose("watch")
			hen.rotation.x=.0
	elif state=="watch":
		move_dog(g,dt,mark+4.3,.5)
		if spent>3.9:pose("retire")
	elif state=="retire":
		move_dog(g,dt,0.,1.86)
		if left<.01:
			pause=calls.rng.randf_range(41.,98.)
			pose("return")
	elif state=="return":
		move_dog(g,dt,0.,0.)
		if spent>pause and d>7. and near>8.:
			# Walk back, never pop the birds into view at the starting mark.
			mark=27.
			pose("walk")
	elif state=="walk":
		var yaw=atan2(forward.x,forward.z)
		hen.rotation.y=lerp_angle(hen.rotation.y,yaw,1.-exp(-7.*dt))
		if spent>.55 and d>4.:
			mark=maxf(8.8,mark-dt*1.48)
			legs+=dt*15.
		hen.position=sample(mark)
		if mark<=8.8:
			alerted=false;startled=false
			pose("graze")
	if state=="graze":hen.rotation.y=lerp_angle(hen.rotation.y,atan2(-forward.x,-forward.z),1.-exp(-4.*dt))
	wing=move_toward(wing,1. if state=="flush" else 0.,dt*7.)
	var trot=state in ["run","walk"] or (state=="stalk" and run>.2)
	zoo.bird_pose(hen,calls.age,wing,legs if trot else .0,1. if state=="graze" or state=="return" else .0,d)
