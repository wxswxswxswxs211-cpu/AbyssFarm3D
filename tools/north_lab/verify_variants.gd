extends "res://verify_field_route.gd"

const Fight=preload("res://fever_combat.gd")
const R=Fight.Role
const DT=1./60.
const P=Vector3(6.5,.026,14.45)
var e

func clean(point=P):
	e.reset()
	e.active=true
	g.hp=100
	g.play.stance=0
	g.motor.seat=-1
	g.pawn.position=point
	g.play.clear()
	g.run=false

func add(k,id,where,face=.0):
	var z=e.spawn(k,where)
	if id:e.register(z,id)
	z.rotation.y=face
	z.next_call=20.
	return z

func begin(k,id="",stance=0,mask=0,sprint=false):
	clean()
	var z=add(k,id,P+Vector3.BACK*.845)
	g.play.stance=stance
	if mask:z.set_cuts(z.cuts|mask)
	if sprint:z.dash=Vector3.FORWARD;z.windup=-.12
	z.enter("strike")
	return z

func advance(z,dt=DT):
	e.recovery=maxf(.0,e.recovery-dt)
	z.tick(dt)

func at_phase(z,value,dt=DT):
	for i in 360:
		if z.state!="strike" or z.phase>=value:return
		advance(z,dt)

func run():
	await start("variants","combat")
	e=g.encounter
	g.field_test=true
	await calendar(16,820.)
	g.zone.shift.fog=.0
	var totals=[]
	totals.resize(Fight.NAMES.size());totals.fill(0)
	for id in e.remains.places:
		var k=e.remains.places[id]
		var r=Fight.job(id,k)
		totals[r]+=1
		t.check(r==R.ORDINARY or (k in [0,3] and r==R.CALLER) or (k in [0,2] and r==R.BREAKER) or (k==2 and r==R.ANVIL and id in Fight.Anvil.POSTS) or (k==1 and r==R.RUSHER) or (k==4 and r==R.ANGLER) or (k==5 and (r==R.LEAPER or r==R.BRIDGE and id in Fight.Bridge.SITES or r==R.RAFTER and id in Fight.Span.POSTS)) or (k in [0,1] and r==R.MIRTH and id in Fight.Mirth.COSTUMES),"anatomy "+id)
	print("PATTERNS ",totals)
	for n in totals.size():t.check(totals[n]>0,"role "+str(n))
	for hz in [30.,60.,120.]:
		var z=begin(1,"port_police")
		var seconds=1./hz
		t.check(z.combat.combination and z.attack=="连挠" and z.model.attack==z.attack,"paired slashes "+str(hz))
		at_phase(z,.55,seconds)
		t.check(e.incoming==0,"wind-up has no damage")
		at_phase(z,.65,seconds)
		t.check(e.incoming==1 and g.hp==90,"first slash "+str(hz))
		at_phase(z,.99,seconds)
		t.check(e.incoming==2 and g.hp==79,"second slash once "+str(hz)+" "+str(g.hp))
		z=begin(1,"port_police")
		at_phase(z,.69,seconds)
		g.pawn.position=P+Vector3.LEFT*2.
		at_phase(z,.96,seconds)
		t.check(e.incoming==1,"side-step during recovery")
		z=begin(1,"port_police")
		at_phase(z,.68,seconds)
		z.damage("arm",10,false,1)
		for i in 18:advance(z,seconds)
		t.check(z.state=="stagger" and z.cuts==1 and e.incoming==1,"cut cancels return slash")
		z.enter("strike")
		t.check(z.combat.hand==1. and not z.combat.combination and z.attack=="抓挠","remaining hand only")
		z.set_cuts(3);z.enter("strike")
		t.check(z.attack=="撕咬" and z.reach()==z.REACH[0],"no arms left")
		z.set_cuts(7);z.enter("strike")
		t.check(z.low and z.attack=="咬踝" and z.combat.span==z.SWING[4],"no standing attacks after fall")
	for row in [[0,"",0,0,"撕咬"],[1,"port_police",2,0,"俯抓"],[2,"port_fire",0,0,"重击"],[2,"port_fire",2,0,"下砸"],[2,"port_fire",0,2,"侧抡"],[3,"stop",0,0,"抓挠"],[4,"lorry",0,0,"攫踝"],[5,"rail",0,0,"腾扑"],[5,"rail",0,3,"咬踝"]]:
		var z=begin(row[0],row[1],row[2],row[3])
		at_phase(z,.63)
		t.check(z.attack==row[4] and e.incoming==1 and g.hp<100,"contact "+row[4]+" got "+z.attack+" "+str(e.incoming))
		t.check(z.model.head_point().is_finite(),"valid pose "+row[4])
		if row[4] in ["侧抡","腾扑","攫踝","俯抓"]:
			await show_at("impact_"+str(row[0])+"_"+str(row[3]),P+Vector3(2.2,1.02,-1.42),z.position+Vector3(0.,.48 if row[0]>=4 else .91,-.18),46.)
	var rush=begin(1,"port_police",0,0,true)
	rush.position.z+=.32
	var a=rush.position
	at_phase(rush,.61)
	t.check(rush.attack=="冲抓" and rush.combat.forward>0. and rush.combat.forward<.43 and a.z>rush.position.z,"limited real lunge "+str(a-rush.position))
	var high=begin(3,"stop")
	g.play.stance=2;at_phase(high,.73)
	t.check(e.incoming==0,"duck a committed high attack")
	high=begin(2,"port_fire")
	high.phase=.574
	g.pawn.position=high.position+Vector3.BACK*.74
	at_phase(high,.65)
	t.check(e.incoming==0,"no auto turn")
	high=begin(4,"lorry")
	g.motor.seat=0
	at_phase(high,.69)
	t.check(e.incoming==0,"seat safe during contact")
	g.motor.seat=-1
	await alarm()
	await doors()
	clean()
	end()

func alarm():
	clean()
	var z=add(0,"watch_queue",P+Vector3.BACK*4.)
	var near=add(3,"watch_pharmacy",P+Vector3.RIGHT*5.)
	var far=add(1,"port_police",P+Vector3.RIGHT*51.)
	var occupied=add(5,"rail",P+Vector3.LEFT*4.)
	occupied.tracking=true
	var witness=add(0,"0",P+Vector3.LEFT*2.)
	z.investigate(P);advance(z)
	t.check(z.state=="howl","call after positive sight "+z.state)
	for i in 24:advance(z)
	t.check(e.noise.count==0 and near.memory==0.,"inhale is interruptible")
	await show_at("inhale",z.position+Vector3(1.67,1.13,-2.64),z.position+Vector3.UP*.95)
	for i in 19:advance(z)
	t.check(e.noise.latest=="howl" and e.noise.recipients==2 and e.noise.count==1,"one acoustic event "+str(e.noise.recipients))
	t.check(z.voice.last_clip=="fever.keening" and z.voice.audible(),"spatial warning")
	t.check(near.last_seen.distance_to(z.position)<.12 and near.combat.silence>=9. and witness.last_seen.distance_to(P)>2.,"investigate call without knowing victim")
	t.check(far.state=="idle" and occupied.state=="idle","range and active combat protected")
	await show_at("warning",z.position+Vector3(1.67,1.13,-2.64),z.position+Vector3.UP*.95)
	for i in 80:advance(z)
	t.check(e.noise.count==1 and z.state in ["chase","strike"] and z.combat.silence>19.,"alarm cooldown "+z.state+" "+str(z.combat.silence)+" / "+str(e.noise.count))
	clean()
	z=add(3,"watch_pharmacy",P+Vector3.BACK*4.)
	z.investigate(P);advance(z)
	z.damage("body",6,true)
	t.check(z.state=="stagger" and z.combat.silence>0.,"interrupt a caller")
	for i in 70:advance(z)
	t.check(e.noise.count==0 and z.state!="howl","stagger prevents alert")
	z.set_cuts(5);z.combat.silence=.0;advance(z)
	t.check(z.low and z.state!="howl","downed caller")

func doors():
	var zone=g.zone
	zone.door_goal=false;zone.slide(1.,Vector3.ZERO)
	await t.wait_frames(2)
	var c=zone.hinge.global_position+Vector3(.77,.02,0.)
	clean(c+Vector3.FORWARD*2.08)
	var z=add(2,"2",c+Vector3.BACK*.72)
	t.check(z.combat.role==R.BREAKER,"heavy breaker")
	z.investigate(g.pawn.position)
	advance(z)
	t.check(z.state=="batter","find a real shop door "+z.state)
	for j in 3:
		for i in 144:
			advance(z)
			if e.noise.count==j+1:break
		t.check(e.noise.count==j+1 and e.noise.latest=="batter" and g.hp==100,"impact on wood only "+str(j))
		t.check(zone.door_goal==(j==2),"three blows "+str(j))
		if j==0:await show_at("door",c+Vector3(-1.55,1.38,2.33),c+Vector3(0.,1.13,.58),56.)
	zone.slide(.7,g.pawn.position)
	t.check(zone.angle>1.45,"normal hinge opens")
	zone.door_goal=false;zone.slide(.8,g.pawn.position)
	clean(c+Vector3.FORWARD*2.)
	z=add(2,"2",c+Vector3.BACK*.72)
	z.investigate(g.pawn.position);advance(z)
	z.combat.shoulder.hits=2
	g.pawn.position=c+Vector3.FORWARD*.62
	for i in 57:advance(z)
	t.check(not zone.door_goal and e.incoming==0 and e.noise.count==1,"blocked hinge never crushes player")
	z.combat.shoulder.advance(5.)
	t.check(z.combat.shoulder.hits==0,"pressure expires")
	clean(c+Vector3.FORWARD*2.)
	z=add(2,"2",c+Vector3.BACK*.72)
	z.investigate(g.pawn.position);advance(z)
	zone.door_goal=true
	for i in 57:advance(z)
	t.check(e.noise.count==0 and zone.door_goal,"opening during wind-up cancels impulse")
	zone.door_goal=false
	z.set_cuts(4);z.enter("chase");z.investigate(g.pawn.position);z.cooldown=.0;advance(z)
	t.check(z.state!="batter","broken legs cannot breach")
	clean(c+Vector3.FORWARD*2.+Vector3.LEFT*1.4)
	z=add(2,"2",c+Vector3.BACK*.72+Vector3.LEFT*1.4)
	z.investigate(g.pawn.position);advance(z)
	t.check(z.state!="batter" and not zone.door_goal,"no breach through masonry")
	clean(c+Vector3.BACK*2.)
	z=add(2,"2",c+Vector3.FORWARD*.77,PI)
	z.investigate(g.pawn.position);advance(z)
	t.check(z.state!="batter","wrong side of door")
