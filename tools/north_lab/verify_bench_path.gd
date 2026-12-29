extends "res://verify_field_route.gd"
const Wards=preload("res://borough_plan.gd")
const Seats=preload("res://seat_map.gd")
const HOLD="user://seat_round.json"
var seen={}
var used={}
var failures={}
var guard
var save_checked=false
var was_hit=false
var last_row
var all_poses=false
var edges_checked=false
var tried=0
var sight=INF
var measure={}
var sex=0
var alternate=false
var sampled={}
func occupant(index):
	g.identity.use_style(g.identity.choose(index))
	g.actor_change()
	g.pawn.show()
	sex=index
	g.play.posture(0,true)
	g.active=""
	g.refresh()
	await t.wait_frames(2)

func log_bones():
	var sk=g.rig
	for bone in ["pelvis","spine_03","head","thigh_l","calf_l","foot_l","ball_l","upperarm_l","lowerarm_l","hand_l","middle_01_l"]:
		var id=sk.find_bone(bone)
		if id>=0:
			var pos=g.actor.to_local(sk.to_global(sk.get_bone_global_pose(id).origin))
			measure[bone]=pos.snapped(Vector3.ONE*.001)


func land(q):
	var floor_=g.cast(q+U*.181,q-U*.867)
	if not floor_ or floor_.normal.y<.853:return null
	if absf(q.y-floor_.position.y-.49)>.225:return null
	var p=floor_.position+U*.008
	guard.transform=Transform3D(Basis.IDENTITY,p+U*(.019+guard.shape.height*.5))
	if not g.get_world_3d().direct_space_state.intersect_shape(guard,1).is_empty():return null
	return p

func align(spot):
	var points=[.0,.31,-.31,.63,-.63,1.042,-1.042,1.339,-1.339]
	if spot.side:points=[1.384,-1.384,1.561,-1.561,1.841,-1.841,2.136,-2.136,.0,.415,-.415,1.072,-1.072]
	var reason="blocked"
	for gap in [1.022,.843,1.26,1.501,.721]:
		for tilt in points:
			var p=land(spot.point+spot.face.rotated(U,tilt)*gap)
			if p==null:continue
			g.pawn.position=p
			g.pawn.velocity=Vector3.ZERO
			g.kit.previous=p
			g.first=true
			g.cam.look_at_from_position(g.eye(),spot.point+U*.131)
			if not g.rest_seat.target(g) or spot!=g.rest_seat.borough:
				reason="other";continue
			if Seats.exit_point(g,spot)==null:
				reason="feet";continue
			var hit=g.focused()
			if hit!="bench":reason=hit;continue
			return ""
	return reason if reason else "miss"

func boundaries(spot):
	var r=g.rest_seat
	var home=g.pawn.position
	var cam=g.cam.global_transform
	g.jumped=true
	t.check(not r.target(g),"jumping cannot reach a seat")
	g.jumped=false
	g.play.posture(2,true)
	t.check(not r.target(g),"no prone snap")
	g.play.posture(0,true)
	g.pawn.position=home+U*3.
	t.check(not r.target(g),"not through a floor")
	g.pawn.position=home+(home-spot.point).slide(U).normalized()*2.13
	t.check(not r.target(g),"not at a distance")
	g.pawn.position=home
	g.cam.look_at(g.eye()+(home-spot.point).slide(U))
	t.check(not r.target(g),"facing away")
	g.cam.global_transform=cam
	var screen=g.zone.collide(g,home.lerp(spot.point,.5)+U*.633,Vector3(.345,2.4,.345))
	await t.wait_frames(2)
	var blocked=g.cast(g.eye(),spot.point+U*.612)
	t.check(not blocked.is_empty() and blocked.collider==screen,"sight line actually hits the divider")
	t.check(not r.target(g),"a divider blocks sitting")
	screen.free()
	await t.wait_frames(2)
	var name_=g.active
	var previous=g.slots.pet
	g.slots.pet="grip"
	g.active="pet"
	r.enter(g)
	t.check(not r.sitting and g.slots.pet=="grip","holding an item cannot duplicate or lose it")
	g.slots.pet=previous
	g.active=name_
	t.check(align(spot)=="","the same seat works after the obstruction is gone")

func inspect_pose(spot):
	# Sample the world rig during modification, before Godot restores its
	# authored animation. Check actual contact points on both avatars.
	var r=g.rest_seat
	measure={}
	r.pose.seated.modification_processed.connect(log_bones,CONNECT_ONE_SHOT)
	await t.wait_frames(3)
	var label=spot.tag+" "+str(sex)
	if not measure.has("foot_l"):
		t.check(false,"animated ankle "+label)
		return
	var sk=g.rig
	var pad=measure.thigh_l.lerp(measure.calf_l,.712)
	var delta=measure.hand_l-pad
	var sole=measure.foot_l.y-sk.get_bone_global_rest(sk.find_bone("foot_l")).origin.y
	var gap=sole-r.pose.seated.soles[1.]
	var knee=g.actor.to_global(measure.calf_l)
	var depth=(knee-spot.point).dot(spot.face)
	var enough=depth>.425
	if spot.tag in ["sofa","armchair"]:
		var offset=.142 if spot.tag=="armchair" else .139
		enough=depth+offset>.565
	t.check(absf(measure.pelvis.y-.57)<.008 and absf(gap)<.011 and enough,"seat, knee and sole "+label)
	t.check(delta.y>.08 and delta.y<.169 and absf(delta.x)<.086 and absf(delta.z)<.049,"wrist over thigh "+label)

func picture_rest(spot):
	if not photos or used.get(spot.tag,0)>0:return
	var flag=spot.tag
	g.ui.hide()
	g.first=false
	g.pawn.show()
	g.camera_tick(.01)
	await t.wait_frames(5)
	await picture("from_"+flag)
	var mid=spot.point
	var toward=spot.face
	var side=U.cross(toward)
	var delta=(g.pawn.position-mid).slide(U).normalized()
	var aim=mid+U*.326
	var view=aim+delta*2.814+U*.336
	if not spot.side:view=aim+toward*2.847+side*1.531+U*.562
	if g.cast(aim+U*.402,view):view=aim+delta*1.889+U*.523
	if g.cast(aim+U*.402,view) or flag=="armchair":view=g.cam.position
	g.actor.show()
	g.body_shadow.sync(g)
	g.cam.fov=49.
	g.cam.look_at_from_position(view,aim)
	await picture("external_"+flag)
	g.first=true;g.camera_tick(.1)
	await picture("eyes_"+flag)

func exercise(spot):
	var r=g.rest_seat
	if not edges_checked and spot.tag=="shelter":
		await boundaries(spot)
		edges_checked=true
	g.energy=23.
	press(KEY_F)
	if not r.sitting:return "entry"
	var foot=g.pawn.position
	r.tick(g,.795)
	if not r.sitting:return "cancelled"
	g.camera_tick(.02)
	if g.energy<=23.:return "fatigue"
	var dot=-g.pawn.global_basis.z.dot(spot.face)
	if dot<.999 or g.actor.global_position.distance_to(spot.point+spot.face*.092-U*(.49+.57*(g.identity.factor()-1.)))>.012:return "pose"
	if g.focused()!="resting":return "rest"
	press(KEY_V)
	g.camera_tick(.016)
	sight=minf(sight,r.sight)
	if g.first or r.sight<.689:return "camera"
	var sample=spot.tag+str(sex)
	if not sampled.has(sample):
		sampled[sample]=true
		await inspect_pose(spot)
	press(KEY_V);g.camera_tick(.016)
	if not g.first or g.cam.position.distance_to(spot.point+U*.755)>.427:return "eyes"
	tried+=1
	if not save_checked and spot.tag=="chair":
		save_checked=true
		t.check(g.store_game(HOLD),"save from the chair")
		var d=JSON.parse_string(FileAccess.get_file_as_string(HOLD))
		t.check(Vector3(d.p[0],d.p[1],d.p[2]).distance_to(foot)<.013,"save at a reachable standing point")
	await picture_rest(spot)
	if not was_hit:
		was_hit=true
		var hp=g.hp
		g.hp-=1.
		r.tick(g,.1)
		g.hp=hp
	else:
		press(KEY_F if seen[spot.tag]%2 else KEY_W)
	if r.sitting or g.actor.position.length()>.01 or g.pawn.position.distance_to(foot)>.023:return "leave"
	if g.play.stance!=0:return "crouched"
	return ""

func check_place(n):
	var stream=g.region.boroughs
	var v=stream.plan_for(n)
	var which=int(n in [20,24,25,26])^int(alternate)
	if sex!=which:await occupant(which)
	await warp(v.spot(Vector2.ZERO)+U*.037)
	var district=stream.places[n]
	var bank=district.seats
	var tracked=weakref(district.root)
	var errors=[]
	for spot in bank.points:
		if g.pawn.position.distance_to(spot.point)>154.:await warp(spot.point+spot.face*1.6)
		seen[spot.tag]=seen.get(spot.tag,0)+1
		var cause=align(spot)
		if not cause and (all_poses or not used.has(spot.tag)):
			cause=await exercise(spot)
			if g.rest_seat.sitting:g.rest_seat.leave(g)
		if cause:
			var q=v.here(spot.point)
			errors.append([spot.tag,q.snapped(Vector2.ONE*.01),cause])
			failures[spot.tag]=failures.get(spot.tag,0)+1
		else:
			used[spot.tag]=used.get(spot.tag,0)+1
			last_row=spot
	var count=bank.points.size()
	print("PLACES ",n," seats ",count," misses ",errors.size()," ",errors.slice(0,7))
	t.check(count>0 and errors.is_empty(),"all marked seats "+str(n))
	if last_row!=null and last_row.owner==district.root.get_instance_id() and align(last_row)=="":
		g.interact()
		var held=g.rest_seat.sitting
		stream.stream(g,Vector2(g.START.x,g.START.z))
		g.rest_seat.tick(g,.42)
		t.check(held and not g.rest_seat.sitting and not tracked.get_ref(),"district seat releases on unload "+str(n))
	await warp(g.START)

func run():
	await start("benches","seating")
	all_poses=OS.get_cmdline_user_args().has("--every")
	g.running_tests=true
	g.identity.fitted=true
	alternate=OS.get_cmdline_user_args().has("--reverse")
	if alternate:filter+="other_"
	await occupant(int(alternate))
	g.pawn.show();g.first=true
	g.active="";g.play.posture(0,true);g.jumped=false
	g.refresh()
	guard=PhysicsShapeQueryParameters3D.new()
	guard.shape=g.pawn.get_child(0).shape.duplicate()
	guard.shape.height=maxf(guard.shape.height,1.858*g.identity.factor())
	guard.exclude=[g.pawn.get_rid()];guard.collision_mask=g.pawn.collision_mask
	air.set_weather(g,0,true)
	await calendar(11,788.)
	for n in [21,20]+Wards.DISTRICTS:await check_place(n)
	print("VIEW CLEARANCE ",sight," ACTUAL ",tried," TYPES BY RIG ",sampled.keys())
	var total=0
	for count in seen.values():total+=count
	t.check(edges_checked and sampled.size()>=11 and (not all_poses or tried==total),"complete chair cycles")
	print("SEATING ",seen," used ",used," failed ",failures)
	t.check(seen.size()>=10 and failures.is_empty() and save_checked and was_hit,"whole service area and interruptions")
	if save_checked:
		g.hp=2.;g.restore(HOLD)
		t.check(g.hp>2. and not g.rest_seat.sitting and g.actor.position.length()<.02,"standing state restored")
		guard.transform=Transform3D(Basis.IDENTITY,g.pawn.position+U*(.016+guard.shape.height*.5))
		t.check(g.get_world_3d().direct_space_state.intersect_shape(guard,1).is_empty(),"restored capsule remains outside the chair")
	end()
