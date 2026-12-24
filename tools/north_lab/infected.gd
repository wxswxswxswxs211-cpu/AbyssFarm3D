extends CharacterBody3D

const LABEL=["滞行者","疾行者","蛮力者"]
const SPEED=[1.38,2.62,1.14]
const REACH=[1.23,1.16,1.54]
const SWING=[1.12,.85,1.67]
const DAMAGE=[17,13,32]
const GUARD_COST=[19.,15.,42.]
const VITALS=[100,92,166]
const SIZE=[1.,.95,1.095]
const NOTICE=[9.,11.,8.5]
const TURN=[4.8,7.,3.7]
# Spring, summer, autumn, winter. Keep the original winter pavement pace.
const SEASON_PACE=[1.08,1.17,1.08,1.]
var arena
var g
var kind=0
var model
var home:Vector3
var state="idle"
var phase=0.
var hp=100
var leg=false
var arm=false
var cooldown=0.
var memory=0.
var tracking=false
var sight=0.
var search_path=[]
var last_seen:Vector3
var strike_dir=Vector3.FORWARD
var windup=0.
var dash=Vector3.ZERO
var stagger_lock=0.
var path_age=0.
var sidestep=0.
var step_length=0.
var next_foot=1.
var flank=1.
var pace=0.
var scale_factor=1.
var personal_space=.29

func setup(owner_fight,index,spawn_point):
	arena=owner_fight;g=arena.g;kind=index
	collision_layer=2;collision_mask=3
	home=spawn_point;position=home;last_seen=home
	hp=VITALS[kind]
	sight=NOTICE[kind]
	scale_factor=SIZE[kind]
	personal_space=[.28,.245,.345][kind]
	var c=CollisionShape3D.new()
	c.shape=CapsuleShape3D.new()
	c.shape.radius=personal_space
	c.shape.height=1.73*scale_factor
	c.position.y=c.shape.height*.5+.002
	add_child(c)
	model=preload("res://fever_body.gd").new()
	add_child(model);model.kind=index;model.setup(g)
	model.scale*=scale_factor
	var toward=g.pawn.position-position
	rotation.y=atan2(-toward.x,-toward.z)
	model.pose("idle",0.,0.,.01)
	floor_snap_length=.17
	flank=1. if position.x<0 else -1.

func notice(point):
	if state=="dead":return
	# A sightline above the low pallets isn't necessarily a passable
	# shortcut. Keep the bends until the whole body clears the route.
	if not search_path.is_empty():
		var gap=(point-position).slide(Vector3.UP)
		var from=global_transform
		from.origin.y+=.055
		if gap.length()<.84 or not test_move(from,gap.limit_length(gap.length()-.76)):
			search_path.clear()
	memory=maxf(5.,memory) if not search_path.is_empty() else 5.
	last_seen=point
	if state=="idle":state="chase"

func investigate(point:Vector3):
	if hp<=0:return
	notice(point)
	# A single sound must last long enough to reach its source, including
	# for a limping walker. It never grants a longer visual range.
	var speed=SPEED[kind]*travel_scale()*(.46 if leg else 1.)
	memory=maxf(memory,position.distance_to(point)/speed+1.)

func enter(next):
	state=next;phase=0.;pace=0.;dash=Vector3.ZERO
	if next=="dead" or next=="idle":
		search_path.clear()
		memory=0.;tracking=false
	if next=="dead":
		hp=0;collision_layer=0;collision_mask=0
		velocity=Vector3.ZERO
	if next=="strike":
		strike_dir=-basis.z
		cooldown=SWING[kind]+[.75,.62,1.25][kind]
	if next=="stagger":
		stagger_lock=.78
		cooldown=maxf(cooldown,.49)

func damage(zone:String,power:int,bullet:bool):
	if hp<=0:return
	# alert() already recorded the muzzle's location at firing time.
	# A later projectile impact cannot reveal the shooter's new position.
	if not bullet:notice(g.pawn.position)
	if bullet and zone=="head":
		hp=0
	else:
		if zone=="leg":leg=true
		if zone=="arm":arm=true
		hp-=maxi(1,roundi(power*float({"leg":.62,"arm":.68}.get(zone,1.))))
	if hp<=0:
		enter("dead")
	elif stagger_lock<=0. and (kind!=2 or power>=45 or zone=="leg"):
		enter("stagger")

func steer(toward,dt):
	# The body sweep covers shoulder height. A step, car or wall is never a ramp.
	path_age-=dt
	if path_age<=0.:
		path_age=.14
		sidestep=0.
		var t=global_transform
		t.origin.y+=.055
		if test_move(t,toward*.71):
			for angle in [.62,-.62,1.13,-1.13,1.55,-1.55]:
				if not test_move(t,toward.rotated(Vector3.UP,angle*flank)*.74):
					sidestep=angle*flank
					break
	return toward.rotated(Vector3.UP,sidestep)

func idle_step(_dt:float)->Vector3:
	return Vector3.ZERO

func can_follow(_point:Vector3)->bool:
	return true

func travel_scale()->float:
	var shift=g.zone.shift
	var snow=clampf(shift.snow_depth/.36,0.,1.)
	return SEASON_PACE[shift.season]*lerpf(1.,.94,snow)

func tick(dt:float):
	if state=="dead":
		if phase<1.:
			phase=minf(1.,phase+dt/1.04)
			model.pose(state,phase,0.,dt)
		return
	var victim:Vector3=g.pawn.position
	var d=(victim-position).slide(Vector3.UP)
	var dist=d.length()
	var chest=position+Vector3.UP*1.24*scale_factor
	var target=victim.lerp(g.eye(),.73)
	# Keep a small margin for a target already in view. Once the line is
	# broken, neither a remembered sighting nor a sound extends vision.
	var fog=clampf(g.zone.shift.fog,0.,1.)
	var detect=sight*(1.22 if g.run else .59 if g.play.stance else 1.)*lerpf(1.,.48,fog)
	var limit=lerpf(17.,detect*1.12,fog) if tracking else detect
	var clear=dist<maxf(limit,REACH[kind]) and g.cast(chest,target).is_empty()
	# A glance through a broken pane does not let the body lunge through
	# its masonry sill. Recheck both rays at the strike's contact frame.
	var in_reach=clear and dist<REACH[kind] and absf(victim.y-position.y)<.72 and g.cast(position+Vector3.UP*.74,victim+Vector3.UP*.74).is_empty()
	tracking=clear and dist<limit and can_follow(victim)
	if tracking:notice(victim)
	else:memory=maxf(0.,memory-dt)
	cooldown=maxf(0.,cooldown-dt)
	stagger_lock=maxf(0.,stagger_lock-dt)
	var move=Vector3.ZERO
	if state=="strike":
		var old=phase
		phase=minf(phase+dt/SWING[kind],1.)
		if old<.6 and phase>=.6 and in_reach and absf(d.normalized().dot(strike_dir)-1.)<.37:
			arena.hurt(position,roundi(DAMAGE[kind]*(.56 if arm else 1.)),GUARD_COST[kind],LABEL[kind])
		if phase>=1.:enter("chase")
	elif state=="stagger":
		phase=minf(1.,phase+dt/.38)
		if phase>=1.:enter("chase")
	elif state=="chase":
		# While investigating a sound, turn only after clearing each corner.
		while not search_path.is_empty() and (search_path[0]-position).slide(Vector3.UP).length()<.2:
			search_path.pop_front()
		var goal:Vector3=last_seen if search_path.is_empty() else search_path[0]
		var delta=(goal-position).slide(Vector3.UP)
		var dir=delta.normalized()
		if memory<=0. or (not tracking and search_path.is_empty() and delta.length()<=.79):
			enter("idle")
		else:
			if dash.length_squared()>0.:
				windup-=dt
				dir=dash
				if windup<0.:move=dash*4.65
				if windup<-.54 or leg:
					dash=Vector3.ZERO;cooldown=.8;move=Vector3.ZERO
			if in_reach and dist<REACH[kind]-.19 and cooldown<=0. and (-basis.z).dot(d.normalized())>.78:
				enter("strike");move=Vector3.ZERO
			elif not dash:
				if kind==1 and not leg and tracking and search_path.is_empty() and dist>2.75 and dist<4.6 and cooldown<=0.:
					dash=dir;windup=.34
				elif (not search_path.is_empty() or delta.length()>.79) and (not tracking or dist>REACH[kind]-.26):
					dir=steer(dir,dt)
					move=dir*SPEED[kind]*(.46 if leg else 1.)
			if dir.length_squared()>.01 and state=="chase":
				rotation.y=rotate_toward(rotation.y,atan2(-dir.x,-dir.z),dt*TURN[kind])
	if state=="idle":move=idle_step(dt)
	# Scale only horizontal motion. Turn rate, gravity, wind-up, wounds,
	# strike timing and damage remain tied to the actual actor type.
	if not move.is_zero_approx():move*=travel_scale()
	velocity.x=move.x;velocity.z=move.z
	velocity.y=maxf(-9.,velocity.y-16.*dt)
	var before=position
	move_and_slide()
	# Distant patrols are not painted into the player's local snow atlas.
	if g.zone.shift.snow_depth>=g.terrain.trail.DEPTH and is_on_floor() and dist<10. and position.y<.13 and not g.terrain.road(position):
		var stride=Vector2(position.x-before.x,position.z-before.z)
		var travel=stride.length()
		if travel>.0005 and travel<.42:
			step_length+=travel
			var span=(.34 if leg else .58)*scale_factor
			if step_length>=span:
				step_length-=span
				if not g.kit.covered_pixel(position):
					g.terrain.trail.stamp(Vector2(position.x,position.z),stride/travel,next_foot,true,leg)
					next_foot=-next_foot
	else:step_length=0.
	pace=get_real_velocity().slide(Vector3.UP).length()
	model.pose("chase" if state=="idle" and pace>.1 else state,phase,pace,dt)
