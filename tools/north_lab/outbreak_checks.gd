extends RefCounted
const DT=1./60.
var g
var t
var e

func run(suite):
	t=suite;g=t.g;e=g.encounter
	g.field_test=true
	g.play.clear()
	g.identity.locked=true
	var original=FileAccess.get_file_as_bytes(g.auto_path())
	var waits=[]
	for k in 3:
		e.drill(k)
		var z=e.mob[0]
		await t.wait_frames(2)
		t.check(z.kind==k and z.state=="idle" and z.model.head_point().y>1.44,"standing hostile "+str(k))
		var n=0
		while n<810 and not e.incoming:
			e.tick(DT);n+=1
		waits.append(n)
		t.check(g.hp==100-z.DAMAGE[k] and e.incoming==1 and e.fx.pulse>0.,"pursuit and one contact "+str(k)+" frame "+str(n))
		for i in 15:e.tick(DT)
		t.check(e.incoming==1,"no multi hit on follow-through "+str(k))
	t.check(waits[1]<waits[0] and waits[0]<waits[2],"distinct chase tempos")
	await defense()
	await projectiles()
	await wings()
	await continuity()
	t.check(original==FileAccess.get_file_as_bytes(g.auto_path()),"drills and switches never alter autosave")
	e.reset()
	g.guns.sound.stop()
	g.guns.sound.stream=null

func defense():
	e.drill(0)
	await t.wait_frames(2)
	t.press_key(KEY_3)
	g.play.click(false,true)
	var here=g.pawn.position
	e.hurt(here+Vector3.LEFT,20,17.,"test")
	t.check(g.play.guarding and g.hp==97 and g.energy==83,"axe blocks a frontal hit at stamina cost")
	e.recovery=0.
	e.hurt(here+Vector3.RIGHT,20,17.,"test")
	t.check(g.hp==77 and g.energy==83,"cannot guard a rear strike")
	e.recovery=0.;g.energy=8.
	e.hurt(here+Vector3.LEFT,20,17.,"test")
	t.check(g.hp==57 and g.energy==0 and not g.play.guarding,"exhausted guard breaks")
	var z=e.mob[0]
	z.position=here+Vector3.LEFT*1.16
	# Aim at the jacket. A level blow at this range now reaches the head.
	g.pitch=-.24
	g.play.click(true,true)
	var contact=g.anim.get_animation("swing").length*preload("res://axe_form.gd").CONTACT
	g.timeline(contact-.02)
	t.check(z.hp==100,"windup does not inflict damage")
	g.timeline(.03);g.timeline(.01)
	t.check(z.hp==39 and z.state=="stagger","only one axe contact")
	g.cancel()
	z.position=here+Vector3.LEFT*1.04
	var wall=g.zone.collide(g.zone,here+Vector3(-.56,1.,0.),Vector3(.12,2.,2.))
	await t.wait_frames(2)
	t.check(not e.melee(INF),"axe cannot penetrate a barrier")
	z.enter("strike");z.phase=.59;z.tick(.04)
	t.check(g.hp==57,"barrier stops a committed strike")
	z.enter("strike");z.phase=.59
	wall.free()
	await t.wait_frames(2)
	g.pawn.position.z+=1.1
	z.tick(.04)
	t.check(g.hp==57,"moving away before contact evades the swing")
	e.drill(1)
	g.hp=1;e.hurt(g.pawn.position+Vector3.LEFT,20,20.,"test")
	e.delay=0.;e.tick(DT)
	t.check(e.course==1 and g.hp==100 and g.active=="sling1","training death resets current opponent and kit")

func projectiles():
	for k in 3:
		e.drill(k)
		await t.wait_frames(2)
		var z=e.mob[0]
		var p=z.position
		var h=z.model.head_point()
		var ray=e.trace(h+Vector3.RIGHT,h+Vector3.LEFT)
		t.check(ray.get("zone")=="head","head follows animated skeleton "+str(k))
		var center=p+Vector3.UP*1.14*z.scale_factor
		var torso=e.trace(center+Vector3.RIGHT,center+Vector3.LEFT)
		t.check(torso.get("zone")=="torso","chest stays separate from head "+str(k))
		for i in 6:z.damage("torso",15,true)
		t.check(z.hp>0,"a full pellet group to a healthy torso is not an instant kill "+str(k))
		z.damage("head",15,true)
		t.check(z.hp==0 and z.collision_layer==0 and not e.trace(h+Vector3.RIGHT,h+Vector3.LEFT),"death disables hit volume "+str(k))
	e.drill(0)
	await t.wait_frames(2)
	var z=e.mob[0]
	var pt=z.model.head_point()
	var dir=g.eye().direction_to(pt)
	g.first=true;g.pitch=asin(dir.y);g.yaw=atan2(-dir.x,-dir.z);g.camera_tick(.1)
	g.guns.ads=true;g.camera_tick(.1)
	var n=g.guns.ammo[0].rounds
	g.guns.fire()
	for i in 9:g.guns.flight(DT)
	t.check(z.hp==0 and g.guns.ammo[0].rounds==n-1 and not e.fx.drops.is_empty(),"live M4 head hit with blood and round consumption")
	# A rifle can now leave a victim. Any surviving shot must exclude that
	# same actor and expire before the next exercise.
	var queue=g.guns.live
	t.check(queue.is_empty() or (queue.size()==1 and queue[0].seen.has(z.get_instance_id()) and queue[0].bodies==0 and queue[0].damage<39),"rifle exit has reduced energy and remembers its target")
	for frame in 95:
		if not queue:break
		g.guns.flight(DT)
	t.check(queue.is_empty(),"no projectile crosses the next exercise")
	for i in 80:e.tick(DT)
	t.check(z.phase==1. and e.completed,"death settles before a retry")
	e.drill(0)
	z=e.mob[0]
	z.position=g.pawn.position+Vector3.LEFT*3.
	var wall=g.zone.collide(g.zone,g.pawn.position+Vector3(-1.5,1.,0.),Vector3(.16,2.,2.))
	await t.wait_frames(2)
	g.guns.live.append({"p":g.eye(),"v":Vector3.LEFT*155.,"life":1.,"power":2})
	g.guns.flight(.042)
	t.check(z.hp==100 and g.guns.live.is_empty() and g.guns.impacts.count==1,"wall wins over head hit in the same frame")
	g.guns.impacts.clear();wall.free()
	var leg=z.to_global(Vector3(.117,.49,0))
	var hand=z.to_global(Vector3(-.264,1.18,-.085))
	var limb=e.trace(leg+Vector3.RIGHT,leg+Vector3.LEFT)
	var arm=e.trace(hand+Vector3.RIGHT,hand+Vector3.LEFT)
	t.check(limb.get("zone")=="leg" and arm.get("zone")=="arm","distinct limb hits")
	z.damage("leg",39,true);z.damage("arm",39,true)
	t.check(z.hp>0 and z.arm and z.leg,"limb wounds persist independently")
	for i in 12:e.fx.hit(hand,Vector3.LEFT,"torso",false)
	t.check(e.fx.drops.size()<=32,"limited pool during repeated hits")
	t.press_key(KEY_F6)
	t.check(e.course==1 and e.fx.drops.is_empty() and g.guns.live.is_empty(),"next opponent clears blood and ammo in flight")
	t.press_key(KEY_F7)
	t.check(e.course==1 and g.guns.ammo[0].rounds==30,"retry remains on current drill")

func wings():
	e.drill(3)
	await t.wait_frames(2)
	e.delay=0.
	var bird=e.bird
	var phases=[]
	for i in 215:
		e.tick(DT)
		if not bird.state in phases:phases.append(bird.state)
	t.check(phases.has("warn") and phases.has("dive") and phases.has("climb") and g.hp==91 and e.incoming==1,"crow telegraphs, dives, then breaks off")
	t.check(g.zone.crow.visible and g.zone.crow!=bird,"ordinary crow remains independent")
	e.drill(3)
	e.delay=0.
	for i in 150:
		e.tick(DT)
		if e.bird.state=="dive":break
	g.pawn.position.z+=2.
	for i in 85:e.tick(DT)
	t.check(g.hp==100,"late sidestep evades locked crow path")
	var at=e.bird.position
	var target=e.trace(at+Vector3.RIGHT,at+Vector3.LEFT)
	t.check(target.get("target")==e.bird,"bird has a hittable volume")
	e.apply_hit(e.bird,at,Vector3.RIGHT,"torso",39,true)
	for i in 160:e.tick(DT)
	t.check(e.bird.dead and e.bird.state=="down" and g.hp==100,"downed bird stops attacking")

func continuity():
	e.restore({});g.pawn.position=g.START
	e.populate()
	await t.wait_frames(2)
	t.check(e.mob.size()==3 and e.bird and not e.practice,"old save populates all territories")
	for i in 160:e.tick(DT)
	t.check(e.incoming==0 and e.mob.all(func(z):return z.state=="idle"),"shop entrance is safe at spawn")
	e.mob[1].damage("head",39,true)
	e.mob[2].damage("leg",39,true)
	e.bird.fall()
	var d={}
	e.save_into(d)
	t.check(e.valid(d),"survival snapshot valid")
	var corrupt=d.duplicate(true)
	corrupt.infected.street[0][0]=-1
	t.check(not e.valid(corrupt),"bad enemy health rejected")
	e.restore(d);e.populate()
	t.check(e.mob[1].hp==0 and e.mob[2].leg and e.bird.dead,"reload preserves kills, wounded leg and downed crow")
	e.alert()
	t.check(e.mob[0].memory>0. and e.mob[1].state=="dead","gun noise alerts living enemies only")
