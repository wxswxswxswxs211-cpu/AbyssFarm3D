extends RefCounted

const AXE=preload("res://axe_form.gd")

func run(suite,arms,world):
	var g=suite.g
	var life=g.life
	var old=[g.pawn.position,g.yaw,g.pitch,g.first]
	var state=[]
	for i in life.hounds.size():
		state.append([life.hounds[i][0].position,life.hounds[i][2],life.dead[i]])
		life.dead[i]=i>1
		life.hounds[i][2]=10
	g.yaw=0.;g.pitch=-.11;g.first=true
	g.play.click(false,true)
	g.camera_tick(.064)
	suite.check(g.play.axe_guard>0. and g.play.axe_guard<1.,"axe guard interpolates")
	g.camera_tick(.2);await suite.wait_frames(3)
	for rig in [arms,world]:
		suite.check(rig.last_left.distance_to(rig.last_right)>.39 and rig.last_model.basis.y.x>.94 and maxf(rig.primary_error,rig.support_error)<.035,"axe raised across both hands, fp="+str(rig==arms))
	g.play.click(true,true)
	suite.check(not g.lock,"cannot swing through an active block")
	g.play.click(false,false);g.camera_tick(.3)
	suite.check(is_zero_approx(g.play.axe_guard),"axe guard released")
	var continuous=true
	for fp in [true,false]:
		var previous=[]
		for n in 101:
			var frame=AXE.pose(n*.01,fp,0.,true,-.11)
			var blade=frame[1].slide(frame[0])
			continuous=continuous and frame[0].is_normalized() and blade.length()>.5 and frame[3]>=.17
			if previous:
				continuous=continuous and previous[2].distance_to(frame[2])<.035 and previous[0].angle_to(frame[0])<.14
			previous=frame
	suite.check(continuous,"axe sweep and hand spacing across 202 samples")
	# Put the two test targets well clear of level geometry and isolate the
	# angular/range test from the wall fixture below. Never kill or drop loot.
	g.pawn.position=Vector3(0,42,0);g.pitch=-.89
	var far=life.hounds[0][0]
	var near=life.hounds[1][0]
	far.position=g.pawn.position+Vector3.FORWARD*1.43
	near.position=g.pawn.position+Vector3.FORWARD*1.06
	g.first=false;g.camera_tick(.2)
	suite.check(life.melee_target()==1,"axe selects nearest target in third person")
	g.first=true;g.camera_tick(.2)
	suite.check(life.melee_target()==1,"axe target agrees in first person")
	g.play.click(true,true)
	var length=g.anim.get_animation("swing").length
	g.timeline(length*(AXE.CONTACT-.006))
	suite.check(life.hounds[1][2]==10,"wind-up cannot damage a target")
	g.timeline(length*.012);g.timeline(length*.16)
	suite.check(life.hounds[1][2]==8 and life.hounds[0][2]==10,"axe strikes only once across contact")
	g.timeline(length*.54)
	near.position=g.pawn.position+Vector3.BACK*.84
	far.position=g.pawn.position+Vector3.FORWARD*1.9
	suite.check(life.melee_target()==-1,"axe rejects rear and distant targets")
	near.position=g.pawn.position+Vector3(.98,0,-.34)
	suite.check(life.melee_target()==-1,"axe rejects side target")
	near.position=g.pawn.position+Vector3.FORWARD
	g.pitch=.5
	suite.check(life.melee_target()==-1,"looking up cannot hit the ground")
	g.pawn.position=Vector3(3.21,0,4.79);g.pitch=-.86
	near.position=Vector3(3.21,0,3.47)
	suite.check(not g.cast(g.eye(),near.position+Vector3.UP*.25).is_empty() and life.melee_target()==-1,"shop wall blocks the axe")
	for i in state.size():
		life.hounds[i][0].position=state[i][0]
		life.hounds[i][2]=state[i][1]
		life.dead[i]=state[i][2]
	g.pawn.position=old[0];g.yaw=old[1];g.pitch=old[2];g.first=old[3]
	g.camera_tick(.2)
