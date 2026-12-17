extends RefCounted
var g
var stance=0
var guarding=false
var holding=""
var hold=0.
var exhausted=false
var atlas=false
var struck=false
var base=Vector3.ZERO
var target=Vector3.ZERO
var defaults={}
var restored_legacy_stoves=false
func setup(game):
	g=game
	defaults=JSON.parse_string(JSON.stringify({"kit":g.kit.data(),"life":g.life.data(),"items":g.slots}))
func long_item():
	return g.active=="axe" or g.active.begins_with("pole") or g.active.begins_with("spear")
func edible():
	return g.active in g.wild.ages or g.active.begins_with("can") or g.active.begins_with("supper")
func posture(value,force=false):
	var next=0 if stance==value and not force else value
	var h=[1.795,1.32,.612][next]
	var cs=g.pawn.get_child(0)
	if next<stance and not force:
		for d in [Vector3.ZERO,Vector3.LEFT*.23,Vector3.RIGHT*.23,Vector3.BACK*.23,Vector3.FORWARD*.23]:
			if not g.cast(g.eye()+d,g.pawn.position+Vector3.UP*h+d).is_empty():g.notify("头顶空间不足");return
	stance=next
	cs.shape.height=h;cs.position.y=h*.5
	g.portrait=false
	clear()
func clear():
	holding="";hold=0.;guarding=false;g.focus=false
func map_toggle():
	if g.lock!="" or g.inspection or g.frozen:return
	if not g.owns("paper") and not atlas:g.notify("还没找到地图，去店内桌上看看");return
	clear();atlas=not atlas
	g.ui.atlas.visible=atlas
	if atlas:g.ui.atlas.queue_redraw()
func click(left,down):
	if not down:
		if left:holding="";hold=0.
		else:guarding=false;g.focus=false
		return
	if g.lock!="" or atlas or g.frozen or g.inspection:return
	var melee=g.active in ["","knife"] or long_item()
	if not left:
		guarding=melee and stance==0;g.focus=not melee
	elif edible():
		holding=g.active;hold=0.
	elif melee and not guarding and stance==0:
		struck=false;g.sequence("swing" if long_item() else "punch")
func advance(dt):
	if holding:
		if holding!=g.active or g.lock!="":holding="";hold=0.;return
		hold+=dt
		if hold>=.52:
			var id=holding
			holding="";hold=0.
			g.use(id)
func clip(moving):
	if g.jumped:return "jump"
	if stance==2:return "crawl" if moving else "prone"
	if stance==1:return "duck" if moving else "low"
	if guarding:return "brace" if long_item() else "guard"
	if moving:return "run" if g.run else "walk"
	if long_item():return "carry_long"
	return "present" if g.active else "idle"
func pace(moving,sprint,dt):
	if g.energy<1.:exhausted=true
	if g.energy>=19.:exhausted=false
	g.run=g.lock=="" and moving and sprint and stance==0 and not guarding and not exhausted
	g.energy=clampf(g.energy+(-3. if g.run else 8.)*dt,0,100)
	return 0. if g.lock else .66 if stance==2 else 1.25 if stance==1 or guarding else 4.85 if g.run else 2.18
func mount():
	if stance!=0 or not g.pawn.is_on_floor() or g.pawn.position.distance_to(g.zone.WRECK)>2.99:return
	base=g.pawn.position;target=g.zone.WRECK+Vector3.UP*1.498
	if not g.cast(g.eye(),target+Vector3.UP*.65).is_empty() or not g.cast(target,target+Vector3.UP*1.8).is_empty():return
	g.pawn.velocity=Vector3.ZERO
	clear();g.sequence("climb")
func timed():
	if g.lock=="climb":
		var a=g.elapsed/1.42
		g.pawn.position=base.lerp(target,smoothstep(.49,.99,a))
		g.pawn.position.y=lerpf(base.y,target.y,smoothstep(.09,.59,a))+.079*sin(PI*clampf(a,0.,1.))
	elif g.lock in ["punch","swing"] and not struck and g.elapsed>=(.373 if g.lock=="swing" else .232):
		struck=true;g.life.hit()
func load_state(d):
	restored_legacy_stoves=false
	if d.version==3:
		for id in g.kit.storage:d.items[id]=defaults.items[id]
		var held=d.items.find_key("grip")
		d.active="" if held==null else held
		if held!=null:
			var available=""
			for slot in g.BINS:
				if slot not in d.items.values():available=slot;break
			if available=="":return false
			d.items[held]=available
		d.clothes=defaults.kit.duplicate(true);d.scene=defaults.life.duplicate(true);d.stance=0
	if not d.has_all(["clothes","scene","stance","active"]) or not (d.stance==0 or d.stance==1 or d.stance==2) or not d.items.has_all(g.WORLD.keys()):return false
	if not d.clothes is Dictionary or not d.scene is Dictionary or not d.clothes.has_all(defaults.kit.keys()) or not d.scene.has_all(defaults.life.keys()):return false
	if not d.clothes.wet is Dictionary or not d.clothes.soles is Dictionary or not d.clothes.wet.has_all(g.kit.wet.keys()) or not d.clothes.soles.has_all(g.kit.soles.keys()):return false
	for k in ["dead","timers","fires"]:
		if not d.scene[k] is Array or d.scene[k].size()!=defaults.life[k].size():return false
	var canonical_fires=g.life.normalize_stoves(d.scene.fires,defaults.life.fires.size())
	if canonical_fires==null:return false
	if not d.scene.drops is Dictionary:return false
	for id in d.scene.drops:
		if id not in g.kit.storage or not d.scene.drops[id] is Array or d.scene.drops[id].size()!=3:return false
	var taken=[]
	for id in d.items:
		var at=d.items[id]
		if not id in g.WORLD or not at is String:return false
		if at in ["used","world"]:continue
		if at in taken:return false
		taken.append(at)
		if at in g.kit.WORN:
			if not g.kit.allowed(id,at):return false
		else:
			if not at.begins_with("p") or not at.substr(1).is_valid_int():return false
			var n=int(at.substr(1))
			if n<0 or n>41 or g.kit.GROUPS[mini(n/12,2)] not in d.items.values():return false
	for id in d.quick+[d.active]:
		if id!="" and d.items.get(id,"used") in ["used","world"]:return false
	restored_legacy_stoves=not d.scene.fires.is_empty() and d.scene.fires[0].size()==3
	d.scene.fires=canonical_fires
	return true
