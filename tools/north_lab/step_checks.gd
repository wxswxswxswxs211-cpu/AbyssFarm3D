extends SceneTree

# Standalone physics fixture which also runs in the packaged game checks.
class Rig:
	extends Node3D
	var pawn=CharacterBody3D.new()
	var jumped=false
	var lock=""
	var play={"stance":0,"landing_time":0.}
	var orbit=preload("res://shoulder.gd").new()
	var foot_step=preload("res://foot_step.gd").new()
	var identity
	func factor():return 1.
	func cast(a,b):
		var ray=PhysicsRayQueryParameters3D.create(a,b,1,[pawn.get_rid()])
		return get_world_3d().direct_space_state.intersect_ray(ray)
	func block(p,size):
		var obj=StaticBody3D.new()
		var cs=CollisionShape3D.new()
		cs.shape=BoxShape3D.new()
		cs.shape.size=size
		obj.add_child(cs);add_child(obj);obj.position=p
		return obj
	func build():
		identity=self
		var cs=CollisionShape3D.new()
		cs.shape=CapsuleShape3D.new();cs.shape.height=1.795;cs.shape.radius=.286
		cs.position.y=1.795*.5;pawn.add_child(cs);add_child(pawn)
		pawn.floor_snap_length=.178
		block(Vector3(0,-.25,0),Vector3(32.,.5,32.))
		for i in 12:
			var h=(i+1)*.215
			block(Vector3(0,h*.5,-(i+.5)*.306),Vector3(2.,h,.306)).set_meta("stairs",true)
		block(Vector3(0,1.29,-4.672),Vector3(2.,2.58,2.))
		block(Vector3(4.,.24,-.7),Vector3(2.,.48,1.4))
		block(Vector3(8.,.125,-.7),Vector3(2.,.25,1.4))
		block(Vector3(8.,1.9,0),Vector3(2.,.06,3.))
		block(Vector3(-4.,.095,-.8),Vector3(2.,.19,1.6))
		block(Vector3(-8.,.125,-.7),Vector3(2.,.25,1.4))
		block(Vector3(-8.+.18,1.884,.218),Vector3(.09,.04,.085))
		block(Vector3(12.,.1575,-.7),Vector3(2.,.315,1.4))
		block(Vector3(-12.,.145,-.7),Vector3(2.,.29,1.4))
	func walk(start,end,speed,yaw=0.):
		orbit.reset()
		pawn.rotation.y=yaw;pawn.position=start+Vector3.UP*.004
		pawn.velocity=Vector3.DOWN;pawn.move_and_slide()
		var v=(end-start).slide(Vector3.UP)
		var count=roundi(v.length()*60./speed)
		var dt=1./60.
		var airborne=0
		var stairs=0
		var jitter=0.
		var previous=pawn.position.y+1.62
		for tick in count:
			pawn.velocity=v.normalized()*speed-Vector3.UP*10.5*dt
			foot_step.move(self,dt)
			if not pawn.is_on_floor():airborne+=1
			if foot_step.on_stairs:stairs+=1
			var eye=orbit.height(self,pawn.global_position+Vector3.UP*1.62,dt)
			jitter=maxf(jitter,absf(eye.y-global_position.y-previous))
			previous=eye.y-global_position.y
		return {"position":pawn.position,"airborne":airborne,"stairs":stairs,"jitter":jitter}

static func run(t):
	var r=Rig.new()
	t.g.add_child(r)
	r.position=Vector3(70,25,70)
	r.build()
	await r.get_tree().physics_frame
	await r.get_tree().physics_frame
	for speed in [1.6,3.4,6.2]:
		var a=Vector3(0,0,.78)
		var b=Vector3(0,2.58,-4.62)
		var up=r.walk(a,b,speed,PI if speed==3.4 else 0.)
		t.check(up.position.distance_to(b)<.13 and not up.airborne and up.stairs>8,"stairs up "+str(speed)+" "+str(up))
		var down=r.walk(b,a,speed,PI*.5)
		t.check(down.position.distance_to(a)<.13 and not down.airborne and down.stairs>8,"stairs down "+str(speed)+" "+str(down))
		t.check(maxf(up.jitter,down.jitter)<.155,"stairs camera bounded "+str(speed))
	var turn=r.walk(Vector3(-.58,0,.8),Vector3(.58,2.58,-4.6),3.4)
	t.check(turn.position.distance_to(Vector3(.58,2.58,-4.6))<.13,"angled steps "+str(turn))
	for x in [4.,8.,-8.,12.]:
		var blocked=r.walk(Vector3(x,0,.78),Vector3(x,0,-.7),3.4)
		t.check(blocked.position.z>.14 and blocked.position.y<.05,"no climb over obstacle or under ceiling "+str(x)+" "+str(blocked))
	r.play.stance=2
	var low=r.walk(Vector3(-4,0,.72),Vector3(-4,0,-.78),.66)
	t.check(low.position.z>.13,"prone cannot auto vault "+str(low))
	r.play.stance=0
	var legal=r.walk(Vector3(-4,0,.72),Vector3(-4,0,-.78),1.2)
	t.check(absf(legal.position.y-.19)<.012 and not legal.airborne,"ordinary low curb "+str(legal))
	t.check(is_equal_approx(r.pawn.floor_snap_length,.178) and absf(r.pawn.floor_max_angle-PI*.25)<.001,"restore standard slope/snap")
	var high=r.walk(Vector3(-12,0,.72),Vector3(-12,0,-.78),1.2)
	t.check(absf(high.position.y-.29)<.012 and not high.airborne,"maximum curb "+str(high))
	r.walk(Vector3(0,0,.72),Vector3(0,0,.245),1.6)
	var paused=r.pawn.position
	var settled=true
	for frame in 20:
		r.pawn.velocity=Vector3.DOWN*.175
		r.foot_step.move(r,1./60.)
		settled=settled and r.pawn.is_on_floor()
	t.check(settled and paused.distance_to(r.pawn.position)<.018,"no slip on a stair lip "+str(paused)+" to "+str(r.pawn.position))
	r.pawn.velocity=Vector3.UP*5.8
	r.jumped=true
	var takeoff=r.pawn.position.y
	r.foot_step.move(r,1./60.)
	t.check(r.pawn.position.y>takeoff+.08 and not r.pawn.is_on_floor(),"jump leaves stairs immediately")
	r.free()

var g
var failed=0
func check(ok,label):
	if not ok:failed+=1
	print("PASS " if ok else "FAIL ",label)
func _initialize():
	call_deferred("verify")
func verify():
	g=root
	await run(self)
	quit(1 if failed else 0)
