extends RefCounted

const ROAD=Vector3(-181.5,.004,-219.85)
const DT=1./60.

# Deliver the same event as a real contact. The fog fixture runs without
# the locomotion player and holds the dry road constant across postures.
func contact(g,beat):
	g.gait.last_beat=beat
	g.zone.steps.contact("Concrete",g.play.clip(true),beat,g.burden.factor,0.)

func run(t):
	var g=t.g
	var e=g.encounter
	var clock=g.zone.shift
	var original=FileAccess.get_file_as_bytes(g.auto_path())
	var climate=[clock.fog,clock.snow_depth,clock.ice,clock.minute]
	var old=[g.field_test,g.run,g.play.slow,g.burden.factor,g.gait.last_beat,g.play.stance,g.pawn.position,g.pawn.velocity,g.yaw,g.pitch]
	g.cancel();g.play.posture(0,true);g.field_test=false
	g.run=false;g.play.slow=false;g.gait.last_beat=-1
	clock.set_time(840.);clock.fog=1.;clock.snow_depth=0.;clock.ice=0.
	await t.floor_start(ROAD)
	# Settle any residual capsule offset after a height or stance change.
	for i in 4:
		if g.pawn.is_on_floor():break
		g.pawn.velocity=Vector3.DOWN;g.pawn.move_and_slide()
	t.check(g.pawn.is_on_floor(),"grounded for the fog footfall fixture")
	var origin:Vector3=g.pawn.position
	e.restore({});e.populate();e.breathing_room=0.
	var z=e.estate
	z.position=origin+Vector3.RIGHT*6.5
	g.burden.factor=0.
	e.tick(DT)
	t.check(z.state=="idle" and not z.tracking,"fog hides a silent target on the open north road")
	g.run=true
	e.tick(DT)
	t.check(z.memory==0.,"a sprint key without a footfall makes no noise")
	contact(g,0)
	e.tick(DT)
	t.check(z.state=="chase" and not z.tracking and z.last_seen==origin,"running contact draws a search beyond fog sight")
	g.pawn.position.x-=.4
	e.tick(DT)
	t.check(z.last_seen==origin,"no between-step tracking in fog")
	contact(g,1)
	e.tick(DT)
	t.check(z.last_seen==g.pawn.position and not z.tracking,"the next audible footfall retargets the search")
	g.run=false;g.gait.last_beat=-1
	g.pawn.position=origin
	e.alert()
	g.pawn.position.x-=.8
	z.damage("arm",4,true)
	z.tick(DT)
	t.check(z.last_seen==origin and not z.tracking,"neither gunfire nor a later impact reveals the moving shooter")
	g.pawn.position=origin+Vector3.LEFT*9.
	for i in 480:
		z.tick(DT)
		if z.state=="idle":break
	t.check(z.state=="idle" and z.position.distance_to(origin)<1. and z.memory==0.,"search ends at the sound and patrol resumes")
	g.pawn.position=origin
	z.position=origin+Vector3.RIGHT*4.
	clock.fog=0.;z.tick(DT)
	t.check(z.tracking,"walker acquires the same road target after fog clears")
	clock.fog=1.;g.pawn.position.x-=.4
	z.tick(DT)
	t.check(not z.tracking and z.last_seen==origin and z.memory>0.,"descending fog breaks pursuit without erasing its destination")
	g.pawn.position=origin
	z.enter("idle");z.position=origin+Vector3.RIGHT*10.
	g.run=true;contact(g,0)
	e.listen_for_steps()
	t.check(z.memory==0.,"a light sprint is inaudible at ten metres")
	g.burden.factor=1.;contact(g,1)
	e.listen_for_steps()
	t.check(z.memory>0. and z.last_seen==origin,"a heavy sprint carries ten metres")
	z.enter("idle");z.position=origin+Vector3.RIGHT*4.
	g.run=false;g.play.slow=true;contact(g,0)
	e.listen_for_steps()
	t.check(z.memory==0.,"loaded slow walk stays quiet four metres away")
	g.play.slow=false;contact(g,1)
	e.listen_for_steps()
	t.check(z.memory>0.,"a normal jog at that distance is audible")
	z.enter("idle");z.position=origin+Vector3.RIGHT*2.5
	for stance in [1,2]:
		g.play.posture(stance,true);contact(g,stance-1)
		e.listen_for_steps()
		t.check(z.memory==0.,"loaded low stance slips past at 2.5 m, stance "+str(stance))
	g.play.posture(0,true)
	var wall=g.zone.collide(g.zone,origin+Vector3(1.,1.,0.),Vector3(.16,2.,3.))
	await t.wait_frames(2)
	z.position=origin+Vector3.RIGHT*6.
	g.run=true;contact(g,0)
	e.tick(DT)
	t.check(not z.tracking and z.memory==0.,"wall muffles a heavy sprint six metres away")
	z.position=origin+Vector3.RIGHT*3.
	contact(g,1)
	e.tick(DT)
	g.pawn.position.z+=.5
	e.tick(DT)
	t.check(z.memory>0. and not z.tracking and z.last_seen==origin,"close wall transmits a footfall without a live target")
	wall.free();e.restore({})
	clock.set_time(climate[3]);clock.fog=climate[0];clock.snow_depth=climate[1];clock.ice=climate[2]
	g.field_test=old[0];g.run=old[1];g.play.slow=old[2];g.burden.factor=old[3];g.gait.last_beat=old[4]
	g.play.posture(old[5],true);g.pawn.velocity=old[7];t.head(old[6],old[8],old[9])
	t.check(original==FileAccess.get_file_as_bytes(g.auto_path()),"fog search leaves autosave untouched")
