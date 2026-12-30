extends RefCounted
# Player-created drops and house doors belong to this street only.
var g
var doors=[]
var hall={}
var flat={}
var upper={}
var boiler={}
var gates=[]
var aid=preload("res://first_aid_box.gd").new()
const MAINTENANCE=preload("res://service_records.gd")
var locker=preload("res://depot_locker.gd").new()
var dropped={}
var cabin_loot=[]
var last_weapon=""
var glance=0.
var tilt=0.
var lean=0.
var free_look=false

func setup(game):
	g=game

func build_panel(room,width=1.365,height=2.43):
	var door=StaticBody3D.new()
	door.set_meta("surface","wood")
	room.add_child(door)
	door.position=Vector3(-width*.5,0,3.5)
	var shape=CollisionShape3D.new()
	shape.shape=BoxShape3D.new()
	shape.shape.size=Vector3(width,height,.086)
	shape.position=Vector3(width*.5,height*.5+.005,0)
	door.add_child(shape)
	g.zone.box(shape.position,shape.shape.size,"36524d" if width>1.5 else "534a3c","wood",false,door)
	for y in [.18,1.01,2.25]:
		g.zone.box(Vector3(width*.5,y,0),Vector3(width-.045,.1,.119),"665648","wood",false,door)
	for x in [.105,width-.116]:
		g.zone.box(Vector3(x,1.22,0),Vector3(.094,2.38,.125),"453a31","wood",false,door)
	g.zone.box(Vector3(width-.185,1.11,0),Vector3(.18,.048,.22),"c5a46b","steel",false,door)
	return {"body":door,"open":false,"width":width}

func add_flat():
	boiler=preload("res://boiler_room.gd").entrance(g)
	for i in 2:gates.append(preload("res://service_yard.gd").gate(g.zone,i))
	var room=Node3D.new()
	g.zone.add_child(room)
	room.position=preload("res://housing_block.gd").ENTRY-Vector3.BACK*3.5
	flat=build_panel(room,1.77,2.38)
	# East apartment, right-handed leaf opening into the flat.
	var frame=Node3D.new()
	g.zone.add_child(frame)
	frame.rotation.y=PI*.5
	frame.position=preload("res://housing_block.gd").ENTRY+preload("res://landing.gd").GATE-frame.basis.z*3.5
	upper=build_panel(frame,1.68,2.38)
	upper.swing=-1.
	preload("res://housing_goods.gd").stock(g)

func add_hall():
	var jamb=Node3D.new()
	g.zone.add_child(jamb)
	jamb.position=Vector3(18.,0.,157.5)
	jamb.rotation.y=PI
	hall=build_panel(jamb)
	for side in [-1.,1.]:
		g.zone.box(Vector3(18.+side*.719,1.219,154.),Vector3(.067,2.439,.15),"604e40","wood",true)

func add_door(room):
	doors.append(build_panel(room))
	# Fixed IDs keep each house looted across a save. Use the same kit and meshes as the shop.
	var i=cabin_loot.size()
	var id=["can_house0","gauze_house1","log_house2","can_house3","log_house4","gauze_house5","can_house6","log_house7","gauze_house8"][i]
	cabin_loot.append(id)
	if id.begins_with("log"):
		g.kit.add(id,"木材","logpiece",.411,"world",room.to_global(Vector3(2.93,.022,-2.03)))
	elif id.begins_with("gauze"):
		g.kit.add(id,"白色绷带","gauze",.042,"world",room.to_global(Vector3(-2.09,.838,.22)))
	else:
		var tin=g.WORLD[["can_a","can_b","can_c"][int(i/3)]]
		g.kit.add(id,tin[0],tin[1],tin[3],"world",room.to_global(Vector3(-2.13,.838,.095)))
		g.opened[id]=false

func panel_for(index):
	if index<doors.size():return doors[index]
	if index==doors.size():return hall
	if index==doors.size()+1:return flat
	if index==doors.size()+2:return upper
	if index==doors.size()+3:return boiler
	return gates[index-doors.size()-4]

func door_target():
	for i in doors.size()+4+gates.size():
		var panel=panel_for(i)
		var door=panel.body
		if door.global_position.distance_squared_to(g.pawn.position)>13.:continue
		var point=door.to_global(Vector3(.58*panel.width,1.16,0))
		if g.eye().distance_to(point)>2.42:continue
		if -g.cam.global_basis.z.dot(g.cam.position.direction_to(point))<.46:continue
		if g.cast(g.eye(),point,[door]).is_empty():return "home:"+str(i)
	return ""

func turn_door(key):
	if key!=door_target():return
	var panel=panel_for(int(key.get_slice(":",1)))
	panel.open=not panel.open
	if panel in gates:
		var source=panel.body.to_global(Vector3(panel.width*.61,1.04,0))
		g.encounter.service_noise(source,9.5 if panel.open else 6.)

func tick_doors(dt):
	locker.tick(g,dt)
	aid.tick(g,dt)
	g.zone.loft.tick(g,dt)
	for i in doors.size()+4+gates.size():
		var panel=panel_for(i)
		var door=panel.body
		var goal=1.54*panel.get("swing",1.) if panel.open else 0.
		if is_equal_approx(door.rotation.y,goal):continue
		var a=door.get_parent().to_local(g.pawn.position)-door.position
		var q=Vector2(a.x,a.z)
		var current=door.rotation.y
		var end=move_toward(current,goal,dt*2.91)
		# Sweep the path in small steps, including after a long frame.
		while absf(current-end)>.0001:
			var angle=move_toward(current,end,.062)
			var edge=Vector2(cos(angle),-sin(angle))*panel.width
			if a.y> -1.8 and a.y<2.43 and q.distance_to(Geometry2D.get_closest_point_to_segment(q,Vector2.ZERO,edge))<.365:
				g.notify("门被挡住了，请后退",.32);break
			if panel in gates and occupied(door,edge):break
			current=angle
		door.rotation.y=current

func occupied(door,edge):
	for actor in g.encounter.mob:
		if actor.hp<=0 or actor.position.distance_squared_to(door.global_position)>6.25:continue
		var p=door.get_parent().to_local(actor.position)-door.position
		var q=Vector2(p.x,p.z)
		if q.distance_to(Geometry2D.get_closest_point_to_segment(q,Vector2.ZERO,edge))<actor.personal_space+.066:return true
	return false

func weapon(id):
	return g.guns.is_gun(id) or id in ["knife","axe","axe_fire"] or g.play.Tools.model(g,id) in g.play.Tools.TOOLS or id.begins_with("spear")

func select(id):
	if not g.owns(id) or g.lock!="":return
	g.play.clear()
	if g.active==id:
		if weapon(id):last_weapon=id
		g.active="";g.refresh()
	elif g.kit.select(id) and weapon(id):last_weapon=id

func wheel(step):
	if g.lock!="":return
	var i=g.quick.find(g.active) if g.active else -1
	if i<0 and step<0:i=0
	for offset in range(1,6):
		var id=g.quick[posmod(i+offset*step,5)]
		if id and g.owns(id):
			if id!=g.active:select(id)
			return

func stow():
	if weapon(g.active):select(g.active);return
	if weapon(last_weapon) and g.owns(last_weapon):select(last_weapon);return
	for place in ["back1","back2"]:
		var id=g.kit.equipped(place)
		if id:select(id);return
	g.notify("没有可拿出的武器")

const Support=preload("res://surface_space.gd")

# Keep G quick. Centre a small prop on the kerb, or settle a wider
# footprint on the closer side. The final rays still check that spot.
func snap_edge(point:Vector3,box:AABB):
	var center=point+box.get_center()
	var half=box.size*.5+Vector3(.004,0.,.004)
	for edge in g.zone.curbs:
		if absf(edge.end.y-point.y)>.24:continue
		if center.z+half.z<edge.position.z or center.z-half.z>edge.end.z:continue
		if center.x+half.x<edge.position.x or center.x-half.x>edge.end.x:continue
		if half.z*2.<edge.size.z and center.x-half.x>=edge.position.x and center.x+half.x<=edge.end.x:
			return point+Vector3.BACK*(clampf(center.z,edge.position.z+half.z,edge.end.z-half.z)-center.z)
		var north=edge.position.z-half.z
		var south=edge.end.z+half.z
		var before=center.z<edge.get_center().z
		var first=point+Vector3.BACK*((north if before else south)-center.z)
		# Wide tools can be pushed beyond arm's reach by the far lip.
		# Try the other side before committing to the floor raycasts.
		if (first-g.pawn.position).slide(Vector3.UP).length_squared()>.949*.949:
			var other=point+Vector3.BACK*((south if before else north)-center.z)
			var gap=(other-g.pawn.position).slide(Vector3.UP)
			if gap.length_squared()<.949*.949 and gap.dot(point-g.pawn.position)>.115:return other
		return first
	return point

func drop_active():
	var id=g.active
	if not g.owns(id) or g.lock!="":return false
	if g.slots[id] in g.kit.WORN and g.slots[id] not in ["back1","back2"]:return false
	var ahead=Vector3.FORWARD.rotated(Vector3.UP,g.yaw)
	var drop=g.drops[id]
	var box=Transform3D(drop.basis,Vector3.ZERO)*Support.Poses.raw(g,drop)
	var point=snap_edge(g.pawn.position+.77*ahead,box)
	var shoulder=g.eye()
	var above=Vector3(point.x,shoulder.y,point.z)
	var floor_hit=g.cast(above,point-Vector3.UP*.46,[],Support.SUPPORT)
	if floor_hit.is_empty() or floor_hit.normal.y<.8 or not g.cast(shoulder,above).is_empty():
		g.notify("前方没有可放置的位置");return false
	var lift=.003 if floor_hit.normal.y>.9999 else .032
	var bottom=floor_hit.position+Vector3.UP*lift
	if not g.cast(shoulder,bottom,[],Support.SUPPORT).is_empty() or not g.cast(bottom,bottom+Vector3.UP*g.drop_height(id)).is_empty():g.notify("前方有障碍");return false
	if drop.has_meta("pickup_size"):
		var size=drop.get_meta("pickup_size")
		for side in [-1.,1.]:
			var extension=g.guns.quiet.extension(id) if side<0. else 0.
			var tip=bottom+drop.basis.x*side*(size.x*.46+extension)
			if not g.cast(bottom,tip,[],Support.SUPPORT).is_empty() or g.cast(tip,tip-Vector3.UP*.17,[],Support.SUPPORT).is_empty():
				g.notify("需要一块更宽的平面");return false
	release(id,bottom-Vector3.UP*box.position.y)
	return true

# Both G and directed placement move the original item and clear aliases.
func detach(id):
	g.play.clear()
	g.active=""
	for i in g.quick.size():
		if g.quick[i]==id:g.quick[i]=""
	if id==last_weapon:last_weapon=""
	if g.chosen==id:g.chosen=""
	if g.life.roast_id==id:g.life.roast_id="";g.life.cooking=0.
	if id=="torch":g.lit=false;g.flash.visible=false

func land(id,p):
	if id not in g.kit.storage:dropped[id]=[p.x,p.y,p.z]
	g.life.drop(id,p)
	g.wild.long_wood=g.kit.count("pole")

func release(id,p,support=null):
	detach(id)
	land(id,p)
	g.encounter.noise.contact(g,id,p if support==null else support,support!=null)
	g.refresh();g.notify("放下了 "+g.label(id))
	return true

func reset_view():
	lean=0.;glance=0.;tilt=0.;free_look=false

func view(dt):
	free_look=Input.is_key_pressed(KEY_ALT) and not g.portrait and not g.lock
	if not free_look:
		glance=move_toward(glance,0.,dt*7.5)
		tilt=move_toward(tilt,0.,dt*5.)
	var key=float(Input.is_key_pressed(KEY_E))-float(Input.is_key_pressed(KEY_Q))
	var demand=0. if g.portrait or g.lock or g.play.stance==2 else key
	lean=move_toward(lean,demand,dt*6.)

func leaning_eye():
	var eye=g.eye()
	if is_zero_approx(lean):return eye
	var delta=Vector3.RIGHT.rotated(Vector3.UP,g.yaw)*lean*.285
	var wall=g.cast(eye,eye+delta)
	if not wall.is_empty():return eye+delta.normalized()*maxf(0.,eye.distance_to(wall.position)-.085)
	return eye+delta

func save_data():
	var states=[]
	for panel in doors:states.append([panel.open,panel.body.rotation.y])
	return {"doors":states,"hall":[hall.open,hall.body.rotation.y],"flat":[flat.open,flat.body.rotation.y],
		"boiler":[boiler.open,boiler.body.rotation.y],
		"upper":[upper.open,-upper.body.rotation.y],
		"guide_power":g.zone.beacons.powered,
		"locker":locker.opened,"loft":[g.zone.loft.opened,g.zone.loft.door.rotation.y],
		"placed":g.placing.placed.record(g),"dropped":dropped,"weapon":last_weapon if g.owns(last_weapon) else ""}

func valid(d):
	if not d.opened is Dictionary or not d.loads is Dictionary:return false
	if not d.get("street",{}) is Dictionary or not locker.adapt(d):return false
	if not g.region.works.incident.valid(d) or not g.region.works.dust.valid(d):return false
	if not g.zone.beacons.adapt(d):return false
	if not g.zone.loft.adapt_save(d):return false
	if not preload("res://south_line.gd").adapt(d):return false
	if not preload("res://housing_goods.gd").adapt(d):return false
	# Keep the exact P3K inventory count for the ten-fire migration above.
	for i in range(6,preload("res://herd_range.gd").CUTS):
		var id="meat"+str(i)
		if not d.items.has(id):
			if d.has("herds"):return false
			d.items[id]="used"
	if not g.stockroom.adapt(d):return false
	if not MAINTENANCE.adapt(g,d):return false
	if not g.motor.adapt(d) or not g.motor.storage.valid(d):return false
	if not g.region.stations.valid(d) or not g.region.port.adapt(d):return false
	if not g.region.stations.store.adapt(d):return false
	if not g.region.cedar.adapt(d):return false
	if not g.region.cedar.home.adapt(d):return false
	if not g.region.port.dock.adapt(d):return false
	if not g.region.port.QUAY.adapt(d):return false
	if not g.region.port.freight.adapt(d):return false
	if not g.region.port.arcade.adapt(d):return false
	if not g.region.port.market.adapt(d):return false
	if not preload("res://kitchen_stock.gd").adapt(d):return false
	if not preload("res://wayside.gd").adapt(d):return false
	if not g.guns.rack.adapt(d):return false
	if not g.guns.line.adapt(d) or not g.guns.quiet.adapt(g,d):return false
	if not g.cooler.adapt(d) or not g.supplies.adapt(g,d) or not g.outfitter.adapt(g,d):return false
	if not g.riding.adapt(g,d) or not g.placing.placed.valid(g,d):return false
	# Prior versions didn't contain the nine new items. Only patch the parsed copy.
	if not d.has("street"):
		for id in cabin_loot:
			if not d.items.has(id):d.items[id]="world"
			if id.begins_with("can") and not d.opened.has(id):d.opened[id]=false
	if not g.encounter.remains.adapt(d):return false
	for id in g.opened:
		if not d.opened.get(id) is bool:return false
	for id in g.WATER:
		if not d.loads.get(id) is bool:return false
	if not d.has("street"):return true
	var street=d.street
	if not street is Dictionary or not street.has_all(["doors","dropped","weapon"]):return false
	if not street.doors is Array or street.doors.size()!=doors.size() or not street.dropped is Dictionary:return false
	if not street.weapon is String or (street.weapon!="" and (not weapon(street.weapon) or d.items.get(street.weapon,"world") in ["used","world"])):return false
	for row in street.doors:
		if not row is Array or row.size()!=2 or not row[0] is bool:return false
		if typeof(row[1]) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(row[1]) or row[1]<-.001 or row[1]>1.541:return false
	for id in street.dropped:
		if id in g.kit.storage or not g.WORLD.has(id) or d.items.get(id)!="world":return false
		var v=street.dropped[id]
		if not v is Array or v.size()!=3:return false
		for n in v:
			if typeof(n) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(n) or absf(n)>10000.:return false
	return true

func restore(d):
	reset_view()
	# Never carry a dropped cupboard item across two different saves.
	for id in dropped:
		g.drops[id].position=g.WORLD[id][2]
	var street=d.get("street",{})
	locker.restore(street)
	MAINTENANCE.restore(g,d)
	g.zone.beacons.set_power(street.get("guide_power",false),g.zone.shift)
	var entrance=street.get("hall",[false,0.])
	hall.open=entrance[0]
	hall.body.rotation.y=entrance[1]
	var house=street.get("flat",[false,0.])
	flat.open=house[0]
	flat.body.rotation.y=house[1]
	var east=street.get("upper",[false,0.])
	upper.open=east[0]
	upper.body.rotation.y=-east[1]
	var heat=street.get("boiler",[false,0.])
	boiler.open=heat[0]
	boiler.body.rotation.y=heat[1]
	var loft=street.get("loft",[false,0.])
	g.zone.loft.opened=loft[0]
	g.zone.loft.door.rotation.y=loft[1]
	dropped=street.get("dropped",{})
	last_weapon=street.get("weapon","")
	for id in dropped:
		var pos=dropped[id]
		g.drops[id].position=Vector3(pos[0],pos[1],pos[2])
	for i in doors.size():
		var row=street.doors[i] if street.has("doors") else [true,1.54]
		doors[i].open=row[0]
		doors[i].body.rotation.y=row[1]
