extends RefCounted

const DT=1./60.
const ROAD=Vector3(6.5,.004,127.35)
const LOCKER=Vector3(-6.5,.004,110.92)
const LEGACY={"infected":{"street":[[0.,true,false],[80.,false,true],[166.,false,false]],"crow":true}}
var t
var g
var e

func run(suite):
	t=suite;g=t.g;e=g.encounter
	var before=FileAccess.get_file_as_bytes(g.auto_path())
	g.play.clear()
	g.play.posture(0,true)
	g.field_test=true
	e.drill(4)
	g.pawn.position=LOCKER
	e.yard_noise()
	e.tick(DT)
	t.check(e.practice and not e.yard and e.mob.size()==3 and e.bird and e.mob.all(func(z):return z.memory==0.),"mixed drill unaffected by yard and locker")
	g.field_test=false
	t.check(e.valid(LEGACY),"legacy three-row infected snapshot accepted")
	# The automated scene suppresses auto-population. Explicitly start a
	# survival encounter, then let ordinary proximity drive the new actor.
	e.restore(LEGACY)
	g.pawn.position=g.START
	e.populate()
	t.check(not e.yard and e.mob.size()==3+e.outposts.size(),"original street and near reinforcements only")
	await bypass()
	for spot in [LOCKER,Vector3(-6.5,.004,111.49),Vector3(-6.1,.004,111.64),Vector3(-7.14,.004,111.24)]:
		await investigate(spot)
	await barrier()
	await continuity()
	e.restore({})
	g.pawn.position=g.START
	t.check(before==FileAccess.get_file_as_bytes(g.auto_path()),"yard regression leaves autosave untouched")

func bypass():
	g.run=false
	e.breathing_room=0.
	g.pawn.position=ROAD
	e.tick(DT)
	await t.wait_frames(2)
	var z=e.yard
	t.check(z!=null and z.kind==1 and e.mob.size()==4+e.outposts.size() and z in e.mob,"one runner added when approaching the yard")
	for x in [6.5,-21.]:
		for i in 81:
			g.pawn.position=Vector3(x,.004,107.35+.5*i)
			e.tick(DT)
		t.check(z.state=="idle" and z.memory==0. and e.yard==z and e.mob.size()==4+e.outposts.size(),"quiet bypass at x="+str(x))
	g.pawn.position=ROAD
	g.run=true
	e.tick(DT)
	t.check(z.state=="chase" and z.memory>0.,"sprinting past the open side alerts the runner")
	g.run=false
	z.enter("idle");z.memory=0.
	e.alert()
	t.check(z.state=="chase" and z.last_seen==ROAD and e.mob[1].memory==0.,"road gunshot attracts only the nearby runner")

func investigate(spot):
	e.restore(LEGACY)
	g.pawn.position=spot
	g.hp=100
	e.populate()
	e.breathing_room=0.
	await t.wait_frames(2)
	var z=e.yard
	e.tick(DT)
	t.check(z.state=="idle","warehouse search is quiet before locker opens")
	e.yard_noise()
	t.check(z.state=="chase" and z.last_seen==spot and not z.search_path.is_empty(),"metal locker sends runner to investigate "+str(spot))
	var frames=0
	var via_door=false
	while frames<780 and e.incoming==0:
		z.tick(DT)
		frames+=1
		if absf(z.position.z-114.)<.12 and absf(z.position.x+6.5)<1.05:via_door=true
	t.check(via_door,"runner rounds cargo and enters by the south doorway "+str(z.position))
	t.check(g.hp==100-z.DAMAGE[z.kind] and e.incoming==1,"runner can reach locker user, frame "+str(frames)+" at "+str(z.position))

func barrier():
	var z=e.yard
	g.hp=100
	e.recovery=0.
	g.pawn.position=Vector3(-3.54,.005,112.)
	z.position=Vector3(-2.51,.015,112.)
	z.rotation.y=PI*.5
	z.enter("strike")
	z.phase=.59
	await t.wait_frames(2)
	var wall=g.cast(z.position+Vector3.UP*1.2,g.pawn.position+Vector3.UP*1.2)
	z.tick(.04)
	t.check(not wall.is_empty() and g.hp==100 and z.phase>.6,"warehouse wall stops a committed strike")

func snapshot():
	var d={}
	e.save_into(d)
	return JSON.parse_string(JSON.stringify(d))

func continuity():
	var z=e.yard
	z.damage("arm",25,true);z.damage("leg",30,true)
	var hp=z.hp
	var wounded=snapshot()
	t.check(e.valid(wounded) and wounded.infected.street==LEGACY.infected.street and wounded.infected.crow and wounded.infected.yard==[float(hp),true,true],"yard wounds persist independently of street and crow")
	var rejected=true
	for bad in [null,{},[],[93,false,false],[-1,false,false],[1.25,false,false],[80,0,false],[80,false,1],[50,true]]:
		var corrupt=wounded.duplicate(true)
		corrupt.infected.yard=bad
		if e.valid(corrupt):rejected=false
	t.check(rejected,"unknown yard rows, bad health and non-boolean wounds refused")
	g.pawn.position=g.START
	e.restore(wounded);e.populate()
	t.check(not e.yard and snapshot()==wounded,"remote re-save retains unspawned yard wounds")
	g.pawn.position=ROAD
	e.tick(DT)
	await t.wait_frames(2)
	z=e.yard
	t.check(z.hp==hp and hp>0 and z.arm and z.leg and e.mob[0].hp==0 and e.mob[1].leg and e.bird.dead,"injuries restored after entering the yard again")
	var head=z.model.head_point()
	var hit=e.trace(head+Vector3.RIGHT,head+Vector3.LEFT)
	t.check(hit.get("target")==z and hit.get("zone")=="head","yard actor shares the normal animated head hit volume")
	e.apply_hit(z,head,Vector3.LEFT,"head",39,true)
	var dead=snapshot()
	e.restore(dead);e.populate()
	e.yard_noise()
	e.alert()
	t.check(e.valid(dead) and dead.infected.yard[0]==0 and e.yard.state=="dead" and not e.yard.visible and e.yard.collision_layer==0 and e.yard.memory==0.,"locker and gunshot never revive a dead yard actor")
