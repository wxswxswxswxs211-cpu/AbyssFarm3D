extends CharacterBody3D

const LABEL=["滞行者","疾行者","蛮力者","独臂者","匍行者","伏奔者"]
const SPEED=[1.38,2.62,1.14,1.73,.86,3.36]
const REACH=[1.04,1.16,1.54,1.33,1.01,1.39]
const SWING=[1.12,.85,1.67,.96,1.21,.92]
const DAMAGE=[17,13,32,15,11,19]
const GUARD_COST=[19.,15.,42.,17.,12.,24.]
const VITALS=[100,92,166,93,79,96]
const SIZE=[1.,.95,1.095,1.01,.99,.92]
const NOTICE=[7.8,9.1,7.5,8.,6.4,9.6]
const TURN=[4.8,7.,3.7,5.4,3.6,6.8]
const ATTACK=["撕咬","抓挠","重击","抓挠","咬踝","扑咬"]
const INNATE=[0,0,0,1,12,0]
const CONE_COS=cos(deg_to_rad(80.))
# Spring, summer, autumn, winter. Keep the original winter pavement pace.
const SEASON_PACE=[1.08,1.17,1.08,1.]
var arena
var g
var kind=0
var model
var resident_id=""
var home:Vector3
var state="idle"
var phase=0.
var hp=100
var leg=false
var arm=false
var cuts=0
var capsule=CollisionShape3D.new()
var voice=preload("res://fever_voice.gd").new()
var next_call=0.
var stagger_time=.38
var attack=""
var low=false
var cooldown=0.
var memory=0.
var tracking=false
var pose_time=0.
var sight=0.
var search_path=[]
var route_code=-1
var route_clock=0.
var route_target=Vector3.ZERO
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
var combat=preload("res://fever_combat.gd").new()
var traffic=preload("res://traffic_fall.gd").new()

func setup(owner_fight,index,spawn_point):
	arena=owner_fight;g=arena.g;kind=index
	collision_layer=2;collision_mask=3
	home=spawn_point;position=home;last_seen=home
	hp=VITALS[kind]
	sight=NOTICE[kind]
	scale_factor=SIZE[kind]
	personal_space=[.28,.245,.345,.265,.27,.315][kind]
	capsule.shape=CapsuleShape3D.new()
	capsule.shape.radius=personal_space
	add_child(capsule)
	add_child(voice);voice.bind(home)
	next_call=1.5+fposmod(position.x*1.61+position.z*.73,5.)
	model=preload("res://fever_body.gd").new()
	add_child(model);model.kind=index;model.combat=combat;model.setup(g)
	model.scale*=scale_factor
	var toward=g.pawn.position-position
	rotation.y=atan2(-toward.x,-toward.z)
	set_cuts(INNATE[kind])
	floor_snap_length=.17
	flank=1. if position.x<0 else -1.

func set_cuts(mask:int):
	# Right and left arms use bits 0 and 1, legs use bits 2 and 3.
	# A lost leg forces a crawl. A wounded leg alone only slows the gait.
	cuts=mask|INNATE[kind]
	low=bool(cuts&12) or (kind==5 and bool(cuts&3))
	attack=combat.base(self)
	capsule.shape.height=(.61 if low else .98 if kind==5 else 1.73)*scale_factor
	capsule.position.y=capsule.shape.height*.5+.002
	voice.position.y=capsule.shape.height*.83
	model.set_cuts(cuts,low,attack)
	model.pose(state,phase,0.,0.)

func call_out(cue:String):
	var audible_range=39. if cue in voice.SPECIFIC else 26.
	if not g.frozen and position.distance_squared_to(g.pawn.position)<=audible_range*audible_range:
		var mix=arena.voice_level(self,cue)
		if mix>-60.:
			voice.update_mix(g.motor.seat>=0,1.)
			voice.play(kind,cue,mix)
	next_call=5.+fposmod(position.x+position.z*1.4,4.)

func remains_at():
	return position

func pace_limit()->float:
	if low:return (.42 if (cuts&3)==3 else .7 if cuts&3 else .86)
	if combat.bridging():return combat.Bridge.CRUISE*(.48 if leg else .78 if arm else 1.)
	if combat.anvil():return combat.Anvil.PACE*(.59 if leg else 1.)
	return SPEED[kind]*(.46 if leg else 1.)

func reach()->float:
	if combat.bridging() and not low:return 1.18
	if combat.anvil() and not low:
		if not combat.Anvil.armed(self):return 1.04
		return 1.185 if g.play.stance==2 else 1.325
	return REACH[4] if low else REACH[0] if attack=="撕咬" else REACH[kind]

func visual_range()->float:
	var stance=.34 if g.play.stance==2 else .56 if g.play.stance else .79 if g.play.slow else 1.22 if g.run else 1.
	return sight*stance*lerpf(.54,1.,g.zone.shift.daylight)*lerpf(1.,.48,g.zone.shift.fog)

func can_shortcut(point):
	var gap=(point-position).slide(Vector3.UP)
	var from=global_transform
	from.origin.y+=.055
	return gap.length()<.84 or not test_move(from,gap.limit_length(gap.length()-.76))

func notice(point):
	if state=="dead":return
	# A sightline above the low pallets isn't necessarily a passable
	# shortcut. Keep the bends until the whole body clears the route.
	if not search_path.is_empty() and can_shortcut(point):search_path.clear()
	memory=maxf(5.,memory) if not search_path.is_empty() else 5.
	last_seen=point
	combat.trail=point
	if state=="idle":
		state="chase"
		if combat.answer==.0:call_out("alert")

func investigate(point:Vector3):
	if hp<=0:return
	notice(point)
	# A single sound must last long enough to reach its source, including
	# for a limping walker. It never grants a longer visual range.
	var speed=pace_limit()*travel_scale()
	memory=maxf(memory,position.distance_to(point)/speed+1.)

func enter(next):
	var down=state=="down"
	var sprinted=dash.length_squared()>.01 and windup<.0
	if state=="strike":combat.restore(self)
	if next!="chase":combat.answer=.0
	var previous=phase
	if down and next not in ["down","dead"]:traffic.interrupt(self)
	state=next;phase=0.;pace=0.;dash=Vector3.ZERO
	if next=="dead" or next=="idle":
		search_path.clear()
		route_clock=0.;route_code=-1
		memory=0.;tracking=false
		combat.trail=Vector3.INF;combat.shoulder.reset()
		combat.turn=0
	if next=="dead":
		if down:phase=previous
		hp=0;collision_layer=0;collision_mask=0
		if visible and resident_id:arena.remains.record(self)
		velocity=Vector3.ZERO
	if next=="strike":
		strike_dir=-basis.z
		combat.prepare(self,sprinted)
		call_out("hammer" if combat.anvil() and combat.Anvil.heavy(attack) else "strike")
	if next=="howl":
		combat.silence=6.
		cooldown=combat.call_time(self)+.29
	if next=="batter":
		strike_dir=-basis.z
		memory=maxf(memory,2.74)
		cooldown=combat.BASH+.39
	if next=="stagger":
		stagger_lock=.78
		cooldown=maxf(cooldown,.49)

func damage(zone:String,power:int,bullet:bool,cut:int=0,thrown:=false,point:=Vector3.INF,family:="")->Dictionary:
	if hp<=0:return {}
	var stopped={}
	if resident_id and zone in ["torso","head"]:
		stopped=arena.remains.protection.strike(self,zone,power,bullet,point,family)
		if stopped:power=stopped.harm
	# alert() already recorded the muzzle's location at firing time.
	# A later projectile impact cannot reveal the shooter's new position.
	if not bullet and not thrown:notice(g.pawn.position)
	cut&=~cuts
	var wound=zone=="arm" and (not combat.anvil() or combat.Anvil.hurt_left(self,cut,point))
	if cut:
		if combat.bridging() and (cuts&12)!=12 and ((cuts|cut)&12)==12:model.fold=combat.Bridge.Curl.new(model)
		model.shed(cut,g)
		set_cuts(cuts|cut)
	if bullet and zone=="head" and (not stopped or not stopped.blocked):
		hp=0
	else:
		if zone=="leg":leg=true
		if wound:arm=true
		hp-=maxi(1,roundi(power*float({"head":2.,"leg":.62,"arm":.68}.get(zone,1.))))
	if state=="howl" and combat.laughing():voice.stop()
	if hp<=0:
		call_out("dead")
		enter("dead")
	else:
		call_out("hurt")
		if state=="down":return stopped
		if cut or (combat.anvil() and state=="strike" and wound and power>=21 and phase<.6) or state=="howl" or (state=="batter" and zone=="leg") or (stagger_lock<=0. and (kind!=2 or power>=45 or zone=="leg")):
			stagger_time=.88 if cut else .38
			enter("stagger")
	return stopped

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

func stride_body(_dt):
	move_and_slide()

func idle_step(_dt:float)->Vector3:
	return Vector3.ZERO

func can_follow(_point:Vector3)->bool:
	return true

func guide(dt:float):
	arena.routes.guide(self,dt)

func travel_scale()->float:
	var shift=g.zone.shift
	var snow=clampf(shift.snow_depth/.36,0.,1.)
	return SEASON_PACE[shift.season]*lerpf(1.,.94,snow)

func tick(dt:float):
	model.fit.distance_tick(model,dt)
	if model.reveal<1.:model.approach(dt)
	if not model.pieces.is_empty():model.fall_pieces(dt)
	if state=="down":
		traffic.tick(self,dt)
		return
	if state=="dead":
		if traffic.fall_time>0. and traffic.elapsed<traffic.fall_time:
			traffic.tick(self,dt)
			if resident_id:arena.remains.record(self)
			return
		if phase<1.:
			phase=minf(1.,phase+dt/1.04)
			model.pose(state,phase,0.,dt)
		return
	traffic.clear_after_move(self)
	combat.tick(self,dt)
	var victim:Vector3=g.pawn.position
	var d=(victim-position).slide(Vector3.UP)
	var dist=d.length()
	if dist>36. and state=="idle" and self!=arena.estate:return
	next_call-=dt
	if next_call<=0. and state in ["idle","chase"]:call_out("idle")
	var chest=position+Vector3.UP*voice.position.y
	var target=victim.lerp(g.eye(),.73)
	# Keep a small margin for a target already in view. Once the line is
	# broken, neither a remembered sighting nor a sound extends vision.
	var limit=visual_range()*(1.14 if tracking else 1.)
	var arc=(-basis.z).dot(d.normalized())>=CONE_COS
	var range_m=reach()
	var clear=arc and dist<maxf(limit,range_m) and g.cast(chest,target).is_empty()
	# A glance through a broken pane does not let the body lunge through
	# its masonry sill. Recheck both rays at the strike's contact frame.
	var height=minf(.74,voice.position.y*.67)
	var in_reach=g.motor.seat<0 and clear and dist<range_m and absf(victim.y-position.y)<.72 and g.cast(position+Vector3.UP*height,victim+Vector3.UP*height).is_empty()
	tracking=clear and (dist<limit or in_reach) and can_follow(victim)
	if tracking:notice(victim)
	else:memory=maxf(0.,memory-dt)
	cooldown=maxf(0.,cooldown-dt)
	stagger_lock=maxf(0.,stagger_lock-dt)
	var move=Vector3.ZERO
	if state=="strike":
		move=combat.strike(self,dt,dist,d.normalized(),in_reach)
	elif state=="howl":
		combat.warning(self,dt)
	elif state=="batter":
		combat.batter(self,dt)
	elif state=="stagger":
		phase=minf(1.,phase+dt/stagger_time)
		if phase>=1.:enter("chase")
	elif state=="chase":
		if memory>0. and self!=arena.estate:guide(dt)
		# While investigating a sound, turn only after clearing each corner.
		while not search_path.is_empty() and (search_path[0]-position).slide(Vector3.UP).length()<.2:
			search_path.pop_front()
		var goal:Vector3=last_seen if search_path.is_empty() else search_path[0]
		var delta=(goal-position).slide(Vector3.UP)
		var dir=delta.normalized()
		# A shuffle within arm's reach may already be inside the arrival
		# tolerance. Turn toward the remembered sound before deciding the
		# search is over. The player may have moved since the last footstep.
		var local_sound=not tracking and search_path.is_empty() and not dash and delta.length_squared()<6.25
		var push=combat.shoulder.approach(self) if combat.role==combat.Role.BREAKER and not dash else Vector3.INF
		if push.is_finite():
			if not push.is_zero_approx():
				dir=push.normalized()
				rotation.y=rotate_toward(rotation.y,atan2(-dir.x,-dir.z),dt*TURN[kind])
				if push.length()>.86 and (-basis.z).dot(dir)>.57:move=dir*pace_limit()
		elif combat.opportunity(self,dist,d.normalized()):
			enter("howl")
		elif memory>0. and local_sound and delta.length_squared()>.001 and (-basis.z).dot(dir)<.32:
			rotation.y=rotate_toward(rotation.y,atan2(-dir.x,-dir.z),dt*TURN[kind])
		elif memory<=0. or (not tracking and search_path.is_empty() and delta.length()<=.79):
			enter("idle")
		else:
			if dash.length_squared()>0.:
				windup-=dt
				dir=dash
				if windup<0.:move=dash*(5.3 if combat.bridging() else 4.65)
				if windup<-.54 or leg:
					dash=Vector3.ZERO;cooldown=.8;move=Vector3.ZERO
			if in_reach and dist<range_m-.15 and cooldown<=0. and (-basis.z).dot(d.normalized())>.82:
				enter("strike");move=Vector3.ZERO
			elif not dash:
				if kind in [1,5] and not leg and not low and tracking and search_path.is_empty() and dist>2.75 and dist<4.6 and cooldown<=0.:
					dash=dir;windup=.19 if kind==5 else .34
				elif (not search_path.is_empty() or delta.length()>.68) and (not tracking or not search_path.is_empty() or dist>range_m-.23):
					dir=steer(dir,dt)
					move=dir*pace_limit()
			if dir.length_squared()>.01 and state=="chase":
				rotation.y=rotate_toward(rotation.y,atan2(-dir.x,-dir.z),dt*TURN[kind])
	if state=="idle":move=idle_step(dt)
	# Scale only horizontal motion. Turn rate, gravity, wind-up, wounds,
	# strike timing and damage remain tied to the actual actor type.
	if state!="strike" and not move.is_zero_approx():move*=travel_scale()
	velocity.x=move.x;velocity.z=move.z
	velocity.y=maxf(-9.,velocity.y-16.*dt)
	var before=position
	stride_body(dt)
	# Distant patrols are not painted into the player's local snow atlas.
	if g.zone.shift.snow_depth>=g.terrain.trail.DEPTH and is_on_floor() and dist<10. and position.y<.13 and not g.terrain.road(position):
		var stride=Vector2(position.x-before.x,position.z-before.z)
		var travel=stride.length()
		if travel>.0005 and travel<.42:
			step_length+=travel
			var span=(.34 if leg or low else .58)*scale_factor
			if step_length>=span:
				step_length-=span
				if not g.kit.covered_pixel(position):
					g.terrain.trail.stamp(Vector2(position.x,position.z),stride/travel,next_foot,true,leg or low)
					next_foot=-next_foot
	else:step_length=0.
	pace=get_real_velocity().slide(Vector3.UP).length()
	# Far idle patrols retain full collision, hearing and sight. Their
	# skeleton can advance at 20 Hz, accumulating the same elapsed time.
	pose_time+=dt
	if state=="idle" and dist>19. and pose_time<.049:return
	var previous_cycle=model.cycle
	model.pose("chase" if state=="idle" and pace>.1 else state,phase,pace,pose_time)
	if combat.bridging():combat.Bridge.ground_sound(self,previous_cycle,model.cycle)
	pose_time=0.
