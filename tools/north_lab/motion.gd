extends RefCounted
var g
const Tools=preload("res://hand_tools.gd")
var reverse_cut=false
var cut_window=.0
func sword():
	return Tools.model(g,g.active)==Tools.Sword.MODEL

func blade():
	return Tools.model(g,g.active) in Tools.BLADES
func club():
	return Tools.model(g,g.active) in Tools.CLUBS
func short_grip():
	return not g.active or blade()
func melee_reach(animals=false):
	if g.guns.mode=="bash":return g.guns.bash.reach
	var key=Tools.model(g,g.active)
	if key in Tools.TOOLS:return Tools.TOOLS[key][3]
	if g.active.begins_with("spear") or g.active.begins_with("pole"):return 2.25 if animals else 2.13
	if fire_axe() or g.active=="hatchet":return 1.59 if animals else 1.61
	return 1.43 if animals else 1.26
func melee_damage():
	if g.guns.mode=="bash":return g.guns.bash.damage
	var key=Tools.model(g,g.active)
	if key in Tools.TOOLS:return Tools.TOOLS[key][4]
	if fire_axe() or g.active=="hatchet":return 61
	if g.active.begins_with("spear"):return 40
	return 34 if blade() else 24 if g.active else 17
var stance=0
var guarding=false
var axe_guard=0.
var knife_guard=0.
var holding=""
var hold=0.
const HOLD_TIME=.52
var exhausted=false
const ENDURANCE=24.
const WALK_SPEED=1.45
const JOG_SPEED=2.85
const SPRINT_SPEED=5.35
const JUMP_SPEED=6.04
const GRAVITY=10.5
var landing_time=0.
var slow=false
var atlas=false
var struck=false
var base=Vector3.ZERO
var target=Vector3.ZERO
var approach=Vector3.ZERO
const CLIMB_REACH=1.22 # From the player's axis to the front face, in metres.
const CLIMB_MIN=.48
const CLIMB_MAX=1.58
const LIFT_MARGIN=.055
var defaults={}
var restored_legacy_stoves=false
func setup(game):
	g=game
	defaults=JSON.parse_string(JSON.stringify({"kit":g.kit.data(),"life":g.life.data(),"items":g.slots}))
func fire_axe():
	return g.active in ["axe","axe_fire"]
func long_item():
	return fire_axe() or club() or g.active.begins_with("pole") or g.active.begins_with("spear")
func can_drink():
	return (g.cooler.ready(g.active) or (g.active in g.WATER and g.loads.get(g.active,false))) and g.owns(g.active)
func consumable():
	return can_drink() or edible() or g.supplies.hand(g)
func use_label():
	if g.active in g.supplies.stock or g.active in g.supplies.raw:return g.supplies.command(g,g.active)
	if g.active in g.WATER and not g.loads[g.active]:return "取河水"
	if can_drink():return "饮用"+g.WORLD[g.active][0] if g.active in g.cooler.CANS else "饮水"
	return "开罐" if g.active.begins_with("can") and not g.opened[g.active] else "食用"
func edible():
	return g.active in g.wild.ages or g.active.begins_with("can") or g.active.begins_with("supper")
# Query the full volume above the feet, including the diagonal corners that
# discrete rays miss. Exclude the existing pawn and leave floor contact alone.
var headroom_shape=CapsuleShape3D.new()
func can_rise(h):
	var old=g.pawn.get_child(0).shape
	var feet:Vector3=g.pawn.global_position
	var radius:float=old.radius
	# Start at the old upper hemisphere, even for the 0.58 m prone capsule.
	var bottom=maxf(.002,old.height-2.*radius)
	headroom_shape.radius=radius
	headroom_shape.height=maxf(2.*radius,h-bottom)
	var q=PhysicsShapeQueryParameters3D.new()
	q.shape=headroom_shape
	q.transform=Transform3D(Basis.IDENTITY,feet+Vector3.UP*(h-headroom_shape.height*.5))
	var excluded:Array[RID]=[g.pawn.get_rid()]
	q.exclude=excluded
	q.collision_mask=g.pawn.collision_mask
	return g.get_world_3d().direct_space_state.intersect_shape(q,1).is_empty()

func posture(value,force=false):
	if not force and (g.jumped or g.guns.mode=="bash"):return
	var next=0 if stance==value and not force else value
	var h=maxf(.58,[1.795,1.32,.612][next]*g.identity.factor())
	var cs=g.pawn.get_child(0)
	if next<stance and not force and not can_rise(h):
		g.notify("头顶空间不足")
		return
	stance=next
	landing_time=0.
	cs.shape.height=h;cs.position.y=h*.5
	g.portrait=false
	clear()
func clear():
	cut_window=.0;reverse_cut=false
	holding="";hold=0.;guarding=false;axe_guard=0.;knife_guard=0.;g.focus=false
func guard_tick(dt):
	var target=1. if guarding else 0.
	axe_guard=move_toward(axe_guard,target,dt*6.6) if (fire_axe() or club()) and not g.lock else 0.
	knife_guard=move_toward(knife_guard,target,dt*7.6) if short_grip() and not g.lock else 0.
func body_clip(action):
	# Keep the attack clock, but leave the pelvis and legs on the low clip.
	if stance and (action in ["punch","swing"] or (action=="present" and blade())):
		return "stride/prone" if stance==2 else "stride/low"
	return action
func weapon_view():
	if not short_grip() or g.lock not in ["","punch","present"] or g.held:return
	var arms=g.hand_view.get_child(0)
	# The ready, guard and strike poses share a single camera-space origin.
	arms.position=Vector3(0.,-1.566,-.281)
	if not guarding and not g.lock:arms.position+=g.gait.sway
func map_toggle():
	if g.lock!="" or g.inspection or g.frozen:return
	if not g.owns("paper") and not atlas:g.notify("还没找到地图，去店内桌上看看");return
	clear();atlas=not atlas
	g.ui.atlas.region_page=false
	g.ui.atlas.visible=atlas
	g.ui.status()
	if atlas:g.ui.atlas.queue_redraw()
func click(left,down):
	if not down:
		if left:holding="";hold=0.
		else:guarding=false;g.focus=false
		return
	if g.lock!="" or atlas or g.frozen or g.inspection:return
	if left and g.pocket.toggle(g):return
	var melee=short_grip() or long_item()
	if not left:
		guarding=melee;g.focus=not melee or g.active==""
	elif consumable():
		holding=g.active;hold=0.
	elif melee and not guarding:
		if sword():
			reverse_cut=not reverse_cut if cut_window>.0 else false
			cut_window=.963
		else:cut_window=.0
		struck=false;g.sequence("swing" if long_item() else "punch")
func advance(dt):
	cut_window=maxf(.0,cut_window-dt) if sword() else .0
	if holding:
		if holding!=g.active or g.lock!="" or not g.owns(holding) or not consumable() or g.motor.seat>=0:
			holding="";hold=0.;return
		hold+=dt
		if hold>=HOLD_TIME:
			var id=holding
			holding="";hold=0.
			g.use(id)
func clip(moving):
	if g.jumped:return "stride/air"
	if landing_time>0. and not moving:return "stride/land"
	if stance==2:return "stride/crawl" if moving else "stride/prone"
	if stance==1:return "stride/crouch" if moving else "stride/low"
	if guarding:return "brace" if long_item() else "guard"
	if moving:return "stride/sprint" if g.run else "stride/walk" if slow else "stride/jog"
	if long_item():return "carry_long"
	return "present" if g.active else "idle"
func pace(moving,sprint,dt,walking=false):
	if g.energy<.001:exhausted=true
	if g.energy>=19.:exhausted=false
	slow=walking
	g.run=g.lock=="" and moving and sprint and not walking and stance==0 and not guarding and not exhausted and not g.guns.ads and g.guns.mode!="bash"
	var base_speed=0. if g.lock else .66 if stance==2 else 1.2 if stance==1 or guarding or g.guns.mode=="bash" else WALK_SPEED if walking else SPRINT_SPEED if g.run else JOG_SPEED
	return g.burden.pace(g,walking,dt,base_speed)
func _path_blocked(start:Vector3,finish:Vector3):
	var pose=g.pawn.global_transform
	pose.origin=start
	return g.pawn.test_move(pose,finish-start,null,.0001)
func _climb_path():
	if stance!=0 or g.lock!="" or g.jumped or not g.pawn.is_on_floor():return {}
	var feet:Vector3=g.pawn.position
	# After resizing a standing capsule its origin may still be below the
	# road on the first landing tick. Start the clearance sweep on the
	# supporting surface, not inside the floor. Keep all overhead sweeps.
	var floor_hit=g.cast(feet+Vector3.UP*.105,feet-Vector3.UP*.025)
	if floor_hit and floor_hit.normal.y>.95:feet.y=maxf(feet.y,floor_hit.position.y)
	var front=Vector3.FORWARD.rotated(Vector3.UP,g.yaw)
	var probe=feet+Vector3.UP*(CLIMB_MIN-.08)
	var face=g.cast(probe,probe+front*CLIMB_REACH)
	if face.is_empty() or not face.collider is StaticBody3D:return {}
	var normal:Vector3=face.normal
	if absf(normal.y)>.1 or -normal.dot(front)<.65:return {}
	normal=normal.slide(Vector3.UP).normalized()
	var radius:float=g.pawn.get_child(0).shape.radius
	# Find a standing spot just behind the lip, not the centre of a long vehicle.
	var lip:Vector3=face.position
	lip.y=feet.y
	var spot=lip-normal*(radius+.09)
	var top=g.cast(spot+Vector3.UP*(CLIMB_MAX+.05),spot+Vector3.UP*(CLIMB_MIN-.05))
	if top.is_empty() or top.rid!=face.rid or top.normal.y<.95:return {}
	var height:float=top.position.y-feet.y
	if height<CLIMB_MIN or height>CLIMB_MAX:return {}
	# A fence, a narrow post or the corner of a prop cannot support both feet.
	var side=normal.cross(Vector3.UP)
	for axis in [side,-side,-normal,normal]:
		var p=top.position+axis*radius*.9
		var support=g.cast(p+Vector3.UP*.05,p-Vector3.UP*.05)
		if support.is_empty() or support.rid!=face.rid or support.normal.y<.95:return {}
	# Sweep the actual standing capsule through each phase, including headroom.
	var step=lip+normal*(radius+.035)+Vector3.UP*.012
	var end=top.position+Vector3.UP*.012
	var high=end+Vector3.UP*LIFT_MARGIN
	var lift=Vector3(step.x,high.y,step.z)
	if _path_blocked(feet+Vector3.UP*.012,step) or _path_blocked(step,lift):return {}
	if _path_blocked(lift,high) or _path_blocked(high,end):return {}
	return {"step":step,"end":end}
func landing():
	return _climb_path().get("end")
func mount():
	var path=_climb_path()
	if path.is_empty():return false
	base=g.pawn.position;approach=path.step;target=path.end
	g.pawn.velocity=Vector3.ZERO
	clear()
	return g.sequence("climb")
func jump_or_climb():
	if stance!=0 or g.lock!="" or g.jumped or not g.pawn.is_on_floor():return
	if not mount():
		landing_time=0.
		g.pawn.velocity.y=JUMP_SPEED
		g.jumped=true
func timed():
	if g.lock=="climb":
		var a=g.elapsed/g.anim.get_animation("climb").length
		var high=target+Vector3.UP*LIFT_MARGIN
		var lift=Vector3(approach.x,high.y,approach.z)
		var pos=base.lerp(approach,smoothstep(0.,.19,a))
		pos=pos.lerp(lift,smoothstep(.19,.56,a))
		pos=pos.lerp(high,smoothstep(.56,.87,a))
		g.pawn.position=pos.lerp(target,smoothstep(.87,.98,a))
	elif g.lock in ["punch","swing"] and not struck and g.elapsed>=(preload("res://axe_form.gd").CONTACT*g.anim.get_animation("swing").length if g.lock=="swing" else preload("res://knife_form.gd").CONTACT):
		struck=true;g.life.hit()
func load_state(d):
	restored_legacy_stoves=false
	if d.version==3:
		for id in g.kit.storage:
			if id in defaults.items:d.items[id]=defaults.items[id]
		var held=d.items.find_key("grip")
		d.active="" if held==null else held
		if held!=null:
			var available=""
			for slot in g.BINS:
				if slot not in d.items.values():available=slot;break
			if available=="":return false
			d.items[held]=available
		d.clothes=defaults.kit.duplicate(true);d.scene=defaults.life.duplicate(true);d.stance=0
	if not d.has_all(["clothes","scene","stance","active"]) or not (d.stance==0 or d.stance==1 or d.stance==2):return false
	if not d.clothes is Dictionary or not d.scene is Dictionary or not d.clothes.has_all(defaults.kit.keys()) or not d.scene.has_all(defaults.life.keys()):return false
	if not d.clothes.wet is Dictionary or not d.clothes.soles is Dictionary or not d.clothes.wet.has_all(defaults.kit.wet.keys()) or not d.clothes.soles.has_all(defaults.kit.soles.keys()):return false
	if not g.kit.valid_condition(d.clothes):return false
	if defaults.life.fires.size()>=11:
		if not d.scene.fires is Array or not d.scene.timers is Array or not d.get("wild") is Dictionary or not d.wild.get("timers") is Array:return false
		var legacy=d.version==3 or d.scene.fires.size()<11
		if legacy and d.scene.timers.size()==4:d.scene.timers.append(0.)
		if legacy and d.wild.timers.size()==6:d.wild.timers.append_array([0.,0.])
		if d.wild.timers.size()!=g.wild.BUSHES.size():return false
		for timer in d.scene.timers+d.wild.timers:
			if typeof(timer) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(timer) or timer<0.:return false
	for k in ["dead","timers"]:
		if not d.scene[k] is Array or d.scene[k].size()!=defaults.life[k].size():return false
	if not d.scene.fires is Array or not d.scene.drops is Dictionary:return false
	var count=defaults.life.fires.size()
	var saved_count=d.scene.fires.size()
	if count>=11:
		if not preload("res://housing_goods.gd").adapt_hut(d):return false
	elif saved_count!=count:return false
	if not g.upkeep.adapt(d):return false
	var patterns=g.encounter.remains.wardrobe.catalog
	if not d.items.has_all(defaults.items.keys()):return false
	if d.scene.has("warmth"):
		if not d.scene.warmth is Array or d.scene.warmth.size()!=saved_count:return false
		for value in d.scene.warmth:
			if typeof(value) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(value) or value<0. or value>1.:return false
	elif saved_count>=10 and d.version!=3:return false
	# Validate the original rows as a unit before appending cold hearths.
	var canonical_fires=g.life.normalize_stoves(d.scene.fires,saved_count)
	if canonical_fires==null:return false
	for id in d.scene.drops:
		if (id not in g.kit.storage and id not in patterns) or not d.scene.drops[id] is Array or d.scene.drops[id].size()!=3:return false
		for n in d.scene.drops[id]:
			if typeof(n) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(n) or absf(n)>10000.:return false
	var taken=[]
	for id in d.items:
		var at=d.items[id]
		if (not id in g.WORLD and not id in patterns) or not at is String:return false
		if at in ["used","world"]:continue
		if at=="cargo" and id==g.region.port.MAP.DISPATCH and d.get("port",{}).get("dispatch")=="cargo" and d.has("motor"):continue
		if at=="rack" and id in g.region.stations.litres and d.get("motor",{}).get("rack")==id:continue
		if at in taken:return false
		taken.append(at)
		if g.motor.storage.is_bin(at):
			if d.get("motor",{}).get("storage",{}).get(at)!=id:return false
			continue
		if at in g.kit.WORN:
			if id in patterns:
				if at!=patterns[id].slot:return false
			elif not g.kit.allowed(id,at):return false
		else:
			if not at.begins_with("p") or not at.substr(1).is_valid_int():return false
			var n=int(at.substr(1))
			if n<0 or n>41 or g.kit.GROUPS[mini(n/12,2)] not in d.items.values():return false
	for id in d.quick+[d.active]:
		if not id is String:return false
		if id!="" and (d.items.get(id,"used") in ["used","world","rack","cargo"] or g.motor.storage.is_bin(d.items.get(id))):return false
	restored_legacy_stoves=not d.scene.fires.is_empty() and d.scene.fires[0].size()==3
	for i in range(saved_count,count):
		canonical_fires.append([0.,false,false,false])
		if d.scene.has("warmth"):d.scene.warmth.append(0.)
	d.scene.fires=canonical_fires
	return g.upkeep.valid(d)
