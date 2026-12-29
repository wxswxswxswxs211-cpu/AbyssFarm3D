extends RefCounted
const MAP=preload("res://port_layout.gd")
const BLOCKS=preload("res://port_blocks.gd")
const ROOMS=preload("res://port_rooms.gd")
const SERVICES=preload("res://port_services.gd")
const FLAT=preload("res://port_flat.gd")
const STREET=preload("res://port_street.gd")
const QUAY=preload("res://quay_lane.gd")
const RECORD=preload("res://service_records.gd")
const HOSPITAL=preload("res://port_hospital.gd")
const OPEN=1.54
var dock=preload("res://dock_district.gd").new()
var dispatch=preload("res://med_dispatch.gd").new()
var root:Node3D
var leaves=[]
var bodies=[]
var opened=[false,false,false,false,false,false]
var angles=[0.,0.,0.,0.,0.,0.]
var cabinets=preload("res://port_cabinets.gd").new()
var square=preload("res://town_light.gd").new()
var market=preload("res://market_row.gd").new()
var arcade=preload("res://quay_arcade.gd").new()
var shutters=preload("res://quay_shutters.gd").new()
var gate:StaticBody3D
var gate_open=false
var gate_height=0.
var goods={}
var road:Node3D
var freight=preload("res://freight.gd").new()
var shrubs=[0.,0.,0.]

var apartments

func setup(g):
	dock.setup(g)
	QUAY.Shop.setup_stock(g)
	arcade.setup_stock(g)
	market.setup(g)
	freight.setup(g)
	for i in MAP.DOORS.size():
		for j in MAP.STOCK[i].size():
			var id=MAP.STOCK[i][j]
			var source=g.WORLD[MAP.MODELS[i][j]]
			if id==MAP.DISPATCH:
				goods[id]=MAP.ORIGIN+MAP.DOCK
				g.kit.add(id,"急诊医疗箱",source[1],.292,"world",goods[id])
				continue
			var point=cabinets.stock(j) if i==MAP.FLAT else HOSPITAL.SUPPLIES[j] if i==MAP.HOSPITAL else ROOMS.STOCK[j]
			var at=MAP.ORIGIN+MAP.local_to_port(i,point)
			goods[id]=at
			g.kit.add(id,source[0],source[1],source[3],"world",at,MAP.GEAR.get(id,""))
			if id in ["cloth_port1","cloth_wash0"]:g.kit.cloths.append(id)
			if id=="cloth_wash0":g.kit.wet[id]=54.
	g.opened.can_res=false
	g.opened.can_port=false
	g.loads.pet_port=true

func stream(g,p:Vector2):
	var q=p-MAP.CENTER
	var d=q.length()
	# Long quayside is independent of the high-detail city block.
	var along=q.distance_to(MAP.AVENUE.get_center())
	if along<1390. and not road:
		road=Node3D.new();road.name="QuayRoad"
		g.zone.add_child(road);road.position=MAP.ORIGIN
		STREET.build(g,road)
		flush_bodies(road)
	elif along>1510. and road:
		dock.stream(g,null,p)
		shutters.detach()
		arcade.detach()
		road.free();road=null
	dock.stream(g,road,p)
	if d<890. and not root:
		root=Node3D.new();root.name="Primorsk"
		g.zone.add_child(root);root.position=MAP.ORIGIN
		apartments=BLOCKS.build(g,root)
		market.attach(g,root)
		square.attach(g,root)
		for i in MAP.DOORS.size():
			var unit=Node3D.new()
			root.add_child(unit);unit.position=MAP.DOORS[i]
			if i in [MAP.POLICE,MAP.FIRE,MAP.FLAT]:unit.rotation.y=PI
			var leaf:Node3D
			match i:
				MAP.POLICE,MAP.FIRE:
					leaf=SERVICES.build(g,unit,i==MAP.POLICE)
					if i==MAP.FIRE:
						gate=unit.get_node("GarageGate")
						gate.position.y=gate_height
				MAP.HOSPITAL:
					leaf=HOSPITAL.construct(g,unit)
					dispatch.attach(g,unit,HOSPITAL.DELIVERY)
				MAP.FLAT:
					leaf=FLAT.build(g,unit)
					cabinets.attach(unit)
				_:leaf=ROOMS.build(g,unit,i==MAP.CLINIC)
			leaves.append(leaf)
			var body=leaf if leaf is StaticBody3D else leaf.find_children("*","StaticBody3D",true,false)[0]
			bodies.append(body)
			leaf.rotation.y=angles[i]
		flush_bodies(root)
	elif d>1020. and root:
		square.detach()
		market.doors.clear();leaves.clear();bodies.clear();gate=null;cabinets.leaves.clear()
		root.free();root=null;apartments=null

# Old saves can query clearance in the same frame as this block streams in.
func flush_bodies(branch):
	for body in branch.find_children("*","StaticBody3D",true,false):body.force_update_transform()

func roofs(bounds,p:Vector2):
	if road and arcade.FLOOR.grow(92.).has_point(p):
		bounds.append(arcade.FLOOR)
		bounds.append(arcade.CANOPY)
		bounds.append(arcade.BACK_EAVE)
	if road and arcade.COURT.FLOOR.grow(92.).has_point(p):
		bounds.append(arcade.COURT.FLOOR)
		bounds.append(arcade.COURT.CANOPY)
	if road and QUAY.Shop.FLOOR.grow(92.).has_point(p):bounds.append(QUAY.Shop.FLOOR)
	if dock.leaf and dock.FLOOR.grow(92.).has_point(p):
		bounds.append(dock.FLOOR)
		bounds.append(dock.AWNING)
	if not root:return
	market.roofs(bounds,p)
	square.roofs(bounds,p)
	for i in MAP.DOORS.size():
		var r=MAP.floor_plan(i)
		if r.grow(92.).has_point(p):
			bounds.append(r)
			bounds.append(MAP.porch(i))
	if p.distance_to(MAP.CENTER+MAP.STOP)<92.:
		bounds.append(Rect2(MAP.CENTER+MAP.STOP-Vector2(4.,1.48),Vector2(8.,2.96)))

func gate_target(g):
	if not gate:return false
	var unit=gate.get_parent()
	var at=unit.to_local(g.eye())
	if absf(at.z)>2.48 or absf(at.x-7.5)>4.75:return false
	var outside=at.z>0.
	var button=SERVICES.SWITCH_OUT if outside else SERVICES.SWITCH_IN
	# A raised door leaves no panel to aim at. Keep the controls on both jambs.
	var targets=[button]
	if gate_height<1.6:
		targets.append(Vector3(clampf(at.x,4.65,10.35),maxf(1.32,gate_height+.2),0.))
	for local in targets:
		var target=unit.to_global(local)
		if g.eye().distance_to(target)>2.6:continue
		if -g.cam.global_basis.z.dot(g.cam.position.direction_to(target))<.77:continue
		var probe=target.move_toward(g.eye(),.16 if local==button else .04)
		if g.cast(g.eye(),probe,[gate]).is_empty():return true
	return false

func concealed(g,id):
	if arcade.hidden(g,id):return true
	var i=cabinets.CONTENTS.find(id)
	return i>=0 and cabinets.angles[i]<1. and g.drops[id].position.is_equal_approx(goods[id])

# Hands occupied by freight can still use exterior supply doors. Exclude
# the sales drawers, apartments, stock and unrelated tasks.
func freight_gate(g):
	if dock.focused(g):return "port:canteen"
	var gate=arcade.focused(g)
	if gate==arcade.KEYS[0] or gate==arcade.KEYS[5]:return gate
	gate=market.focused(g)
	return gate if gate in [market.KEYS[0],market.KEYS[3],market.KEYS[4]] else ""

func focused(g):
	var square_key=square.focus(g)
	if square_key:return square_key
	var face=market.focused(g)
	if face:return face
	var store=arcade.focused(g)
	if store:return store
	var roller=shutters.focused(g)
	if roller:return roller
	if dock.focused(g):return "port:canteen"
	if root and dispatch.target(g):return "port:delivery"
	var cupboard=cabinets.focused(g)
	if cupboard:return cupboard
	if gate_target(g):return "port:garage"
	for i in leaves.size():
		var target=leaves[i].to_global(Vector3(1.04,1.16,0.))
		if g.eye().distance_squared_to(target)>5.76:continue
		if -g.cam.global_basis.z.dot(g.cam.position.direction_to(target))<.58:continue
		if g.cast(g.eye(),target,[bodies[i]]).is_empty():return "port:"+str(i)
	if root and absf(g.pawn.position.z-MAP.ORIGIN.z-MAP.PLANTER_Z)<2.1:
		for i in MAP.PLANTERS.size():
			if shrubs[i]>0.:continue
			var pt=MAP.ORIGIN+Vector3(MAP.PLANTERS[i],1.22,MAP.PLANTER_Z)
			pt.x+=clampf(g.eye().x-pt.x,-1.,1.)
			if g.eye().distance_to(pt)<2.01 and -g.cam.global_basis.z.dot(g.cam.position.direction_to(pt))>.82 and g.cast(g.eye(),pt).is_empty():
				return "port:shrub"+str(i)
	return ""

func toggle(i):
	if i>=0 and i<leaves.size():opened[i]=not opened[i]

func operate(g,key):
	if key==freight.KEY:freight.click(g);return
	if focused(g)!=key:return
	if key in [square.KEY,square.POST]:square.use(g,key);return
	if key in market.KEYS:market.operate(g,key);return
	if key in arcade.KEYS:
		arcade.operate(g,key)
		return
	if key.begins_with(shutters.FACE):
		shutters.operate(g,int(key.right(1)))
		return
	if key=="port:canteen":
		dock.opened=not dock.opened
		g.encounter.service_noise(dock.DOOR,7.)
		return
	if key=="port:delivery":dispatch.deliver(g);return
	if key.begins_with("port:shrub"):
		if g.wild.take_branch():shrubs[int(key.right(1))]=80.
		return
	if key.begins_with("port:cup") or key=="port:washer":
		var n=cabinets.WASHER if key=="port:washer" else int(key.right(1))
		cabinets.opened[n]=not cabinets.opened[n]
		g.encounter.service_noise(g.pawn.position,4.)
		return
	if key=="port:garage":
		gate_open=not gate_open
		g.encounter.service_noise(gate.get_parent().to_global(Vector3(MAP.GARAGE_X,0.,0.)),24.)
		return
	var i=int(key.get_slice(":",1))
	toggle(i)
	g.encounter.service_noise(leaves[i].global_position,7.)

func hint(key):
	if key in [square.KEY,square.POST]:return square.notice(key)
	if key in market.KEYS:return market.hint(key)
	if key in arcade.KEYS:return arcade.hint(key)
	if key.begins_with(shutters.FACE):return shutters.hint(int(key.right(1)))
	if key=="port:canteen":return "F    "+("关门" if dock.opened else "开门")+"    船厂食堂"
	if key=="port:delivery":return "F    交付急诊医疗箱"
	if key.begins_with("port:shrub"):return "F    取长树枝"
	if key=="port:washer":return "F    "+("关闭" if cabinets.opened[cabinets.WASHER] else "打开")+"洗衣机门"
	if key.begins_with("port:cup"):
		var n=int(key.right(1))
		return "F    "+("关闭" if cabinets.opened[n] else "打开")+"厨房吊柜 "+str(n+1)
	if key=="port:garage":return "F    "+("降下" if gate_open else "升起")+"消防车库门"
	var i=int(key.get_slice(":",1))
	return "F    "+("关门" if opened[i] else "开门")+"    "+MAP.NAMES[i]

func gate_blocked(actor,lower:float):
	var local=gate.get_parent().to_local(actor.position)
	return absf(local.x-MAP.GARAGE_X)<3.41 and absf(local.z)<.54 and local.y+2.04>lower and local.y<gate_height+4.

func roll(g,dt):
	var target=MAP.GATE_LIFT if gate_open else 0.
	if is_equal_approx(gate_height,target):return
	var next=move_toward(gate_height,target,dt*1.92)
	if not gate_open:
		var blocked=gate_blocked(g.pawn,next)
		for z in g.encounter.mob:
			if z.hp>0 and gate_blocked(z,next):blocked=true;break
		if blocked:
			gate_open=true
			g.notify("门下有人，车库门回升",1.4)
			return
	gate_height=next
	gate.position.y=next
	gate.force_update_transform()

func tick(g,dt):
	for n in shrubs.size():shrubs[n]=maxf(0.,shrubs[n]-dt)
	if gate:roll(g,dt)
	market.tick(g,dt)
	square.tick(g,dt)
	cabinets.tick(g,dt)
	for i in leaves.size():
		var goal=OPEN if opened[i] else 0.
		angles[i]=swing(g,leaves[i],angles[i],goal,dt)

func swing(g,leaf,current,goal,dt):
	if is_equal_approx(current,goal):return current
	var local_pos=leaf.get_parent().to_local(g.pawn.position)-leaf.position
	var p=Vector2(local_pos.x,local_pos.z)
	var end=move_toward(current,goal,dt*2.54)
	var width=leaf.get_meta("swing_width",1.65)
	while absf(end-current)>.0001:
		var trial=move_toward(current,end,.055)
		var edge=Vector2(cos(trial),-sin(trial))*width
		if local_pos.y> -1.8 and local_pos.y<2.35 and p.distance_to(Geometry2D.get_closest_point_to_segment(p,Vector2.ZERO,edge))<.37:
			g.notify("门被挡住了，后退一步",.36);break
		if g.street.occupied(leaf,edge):break
		current=trial
	# The last sub-step can leave a small residual even after a complete
	# swing. Snap to this frame's endpoint once the clearance loop is done.
	if absf(end-current)<=.0001:current=end
	leaf.rotation.y=current
	leaf.force_update_transform()
	return current

# This is a live packing list for the port tour. Never overwrite story goals.
const CHECKLIST=["带上警局的 K9","给警用手枪装弹","带上消防斧","穿上消防站的靴子","背好客厅的背包","穿上床上的外套","吃掉吊柜里的罐头"]

func supplies(g):
	var pistol=g.owns("pistol_duty")
	return [pistol,pistol and g.guns.ammo[2].duty.rounds>0,g.owns("axe_fire"),
		g.slots.boots_fire=="feet",g.slots.ruck_port=="pack",g.slots.cloth_port1=="top",g.slots.can_res=="used"]

func directions(done):
	if not done[0] or not done[1]:return "警局柜台有枪、弹匣和子弹。\n拿齐后手持 K9，按 R 装弹。"
	if not done[2] or not done[3]:return "公交站另一侧是消防站。\n车库门旁的开关可以升降卷帘门。"
	if not done[4] or not done[5]:return "诊所对街，港湾路 18 号。\n客厅和卧室在走廊同一侧。"
	if not done[6]:return "厨房水槽上方有四扇柜门。\n找到开罐器，拿出罐头再开盖。"
	return "物资已备齐。沿港湾路向东，\n经过 11 号加油站可到南岸船厂。"

func state():
	return {"layout":2,"tree_lights":square.mode,"shutters":shutters.record(),"open":opened.duplicate(),"angles":angles.duplicate(),"garage":[gate_open,gate_height],"cabinets":cabinets.record(),"shrubs":shrubs.duplicate()}

func adapt(d):
	if d.version==3:
		if d.has("port"):return false
		d.opened.can_res=false;d.opened.can_port=false;d.loads.pet_port=true
		return true
	var drops=d.scene.drops
	var record=d.get("port",{})
	if not record is Dictionary:return false
	if record.has("tree_lights") and (typeof(record.tree_lights) not in [TYPE_FLOAT,TYPE_INT] or record.tree_lights not in [-1.,.0,1.]):return false
	if record.has("layout") and (typeof(record.layout) not in [TYPE_INT,TYPE_FLOAT] or (record.layout!=1 and record.layout!=2) or not d.has("arcade")):return false
	if record.has("shutters") and not shutters.valid(record.shutters):return false
	var count=0
	if d.has("port"):
		if not record.get("open") is Array or not record.get("angles") is Array:return false
		count=record.open.size()
		if count not in [2,5,MAP.DOORS.size()] or record.angles.size()!=count:return false
		for i in count:
			var a=record.angles[i]
			if not record.open[i] is bool or typeof(a) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(a) or a<0. or a>OPEN+.0001:return false
	elif d.opened.has("can_port") or d.loads.has("pet_port"):return false
	else:
		d.opened.can_port=false;d.loads.pet_port=true
	if count==MAP.DOORS.size():
		if not dispatch.valid(d):return false
	elif record.has("dispatch"):return false
	if count>=5:
		if not cabinets.valid(record.get("cabinets")):return false
		if not record.get("shrubs") is Array or record.shrubs.size()!=MAP.PLANTERS.size():return false
		for cd in record.shrubs:
			if typeof(cd) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(cd) or cd<0. or cd>80.:return false
		var row=record.get("garage")
		if not row is Array or row.size()!=2 or not row[0] is bool:return false
		if typeof(row[1]) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(row[1]) or row[1]<0. or row[1]>MAP.GATE_LIFT+.0001:return false
	else:
		if record.has("garage") or record.has("shrubs") or record.has("cabinets") or d.opened.has("can_res"):return false
		d.opened.can_res=false
		if not d.get("clothes") is Dictionary or not d.clothes.get("wet") is Dictionary or not d.clothes.get("soles") is Dictionary:return false
		d.clothes.wet.boots_fire=0.;d.clothes.soles.boots_fire=100.;d.clothes.wet.cloth_port1=0.;d.clothes.wet.cloth_wash0=54.
	for i in MAP.DOORS.size():
		for id in MAP.STOCK[i]:
			if i>=count:
				if d.items.has(id) or drops.has(id):return false
				var p=goods[id]
				d.items[id]="world";drops[id]=[p.x,p.y,p.z]
			elif not d.items.has(id) or (d.items[id]=="world")!=drops.has(id):return false
			if drops.has(id) and not RECORD.finite_vector(drops[id]):return false
	if count<MAP.DOORS.size():dispatch.legacy_vehicle(d)
	return true

# P3Q used an empty reservation. Check old positions only after loading the
# neighborhood. Leave unobstructed positions and the original file intact.
func safe_point(g,at:Vector3,radius:float):
	var q=Vector2(at.x,at.z)-MAP.CENTER
	if not Rect2(-290.,-215.,1310.,430.).has_point(q):return at
	# Old station forecourts already have elevated surfaces and collision.
	if q.x>340. and absf(q.y)>85.:return at
	if absf(q.x-620.)<33. and q.y< -8. and q.y> -62.:
		if not dispatch.new_footprint(at):return at
		# A distant save might restore a drop before the station streams.
		# Clear the stand and the workshop bench even without their bodies.
		if absf(q.x-MAP.DOCK.x)<.64+radius and absf(q.y-MAP.DOCK.z)<.44+radius:
			return MAP.ORIGIN+Vector3(q.x,.036,MAP.DOCK.z+1.12)
		return at
	# A dropped item can be in town even if the player saved back at home.
	if not road or (q.x<390. and not root):stream(g,MAP.CENTER)
	var floor_y=g.region.ground_at(at.x,at.z)
	var target=Vector3(at.x,floor_y+.036,at.z)
	var shape=PhysicsShapeQueryParameters3D.new()
	shape.collision_mask=1
	shape.shape=CapsuleShape3D.new()
	shape.shape.radius=radius
	shape.shape.height=maxf(2.*radius,1.77 if radius>.3 else .46)
	var space=g.get_world_3d().direct_space_state
	for i in 49:
		for j in (16 if i else 1):
			var delta=Vector2.from_angle(TAU*j/16.)*(i*.62)
			var pt=target+Vector3(delta.x,0.,delta.y)
			pt.y=g.region.ground_at(pt.x,pt.z)+.036
			shape.transform=Transform3D(Basis.IDENTITY,pt+Vector3.UP*shape.shape.height*.5)
			if space.intersect_shape(shape,1).is_empty():
				if i==0 and absf(at.y-pt.y)<.11:return at
				return pt
	return MAP.ORIGIN+Vector3(66.,.04,-12.)

# P4A players may have left a vehicle or a box in a former yard, or
# saved in what is now a shelf. Test the exact position before moving it.
func refit_point(g,at,radius,crate=false,market_only=false):
	if market_only:
		if not market.near_change(at,radius):return at
	elif MAP.indoor(at) not in [MAP.FLAT,MAP.CLINIC,MAP.SHOP,MAP.HOSPITAL] and not QUAY.renovated(at,radius):return at
	if not road or not root:stream(g,MAP.CENTER)
	var shape=PhysicsShapeQueryParameters3D.new()
	shape.collision_mask=1
	shape.shape=CapsuleShape3D.new()
	shape.shape.radius=radius
	shape.shape.height=maxf(2.*radius,1.76 if radius>.3 and not crate else .36)
	shape.transform=Transform3D(Basis.IDENTITY,at+Vector3.UP*(shape.shape.height*.5+.049))
	shape.exclude=[g.pawn.get_rid()]
	if crate:shape.exclude=[g.pawn.get_rid(),freight.body.get_rid()]
	if g.get_world_3d().direct_space_state.intersect_shape(shape,1).is_empty():
		if at.y-MAP.ORIGIN.y<.18 or g.cast(at+Vector3.UP*.039,at-Vector3.UP*.159,[freight.body]):return at
	return safe_point(g,at,radius)

func refit(g,market_only=false):
	if g.motor.seat<0:
		g.pawn.position=refit_point(g,g.pawn.position,.34,false,market_only)
		g.kit.previous=g.pawn.position
	if not freight.loaded and not freight.carrying and freight.hp>0:
		freight.at=refit_point(g,freight.at,.4,true,market_only)
		freight.sync(g)
	for id in g.drops:
		if g.slots[id]!="world" or freight.packed(g,id):continue
		var at=g.drops[id].position
		if at.is_equal_approx(g.WORLD[id][2]):continue
		var revised=refit_point(g,at,.145,false,market_only)
		if revised==at:continue
		g.drops[id].position=revised
		if id in g.street.dropped:g.street.dropped[id]=[revised.x,revised.y,revised.z]
	if root or road:stream(g,Vector2(g.pawn.position.x,g.pawn.position.z))

func restore(g,d):
	var data=d.get("port",{"open":[],"angles":[]})
	square.mode=int(data.get("tree_lights",0))
	square.tick(g,.0,true)
	var count=data.open.size()
	for i in MAP.DOORS.size():
		opened[i]=data.open[i] if i<count else false
		angles[i]=data.angles[i] if i<count else 0.
		if i<leaves.size():
			leaves[i].rotation.y=angles[i]
			leaves[i].force_update_transform()
	shrubs=data.get("shrubs",[0.,0.,0.]).duplicate()
	cabinets.restore(data.get("cabinets",[]))
	var row=data.get("garage",[false,0.])
	gate_open=row[0];gate_height=row[1]
	if gate:
		gate.position.y=gate_height
		gate.force_update_transform()
	dispatch.refresh(g)
	dock.restore(g,d)
	QUAY.restore(g,d)
	freight.restore(g,d)
	shutters.restore(g,data)
	arcade.restore(g,d)
	market.restore(d)
	if count==MAP.DOORS.size():
		if data.get("layout",0)<2:refit(g)
		return
	if g.motor.seat<0 and (count<5 or dispatch.new_footprint(g.pawn.position)):
		g.pawn.position=safe_point(g,g.pawn.position,.34)
	g.kit.previous=g.pawn.position
	for id in g.drops:
		if g.slots[id]!="world":continue
		var p=g.drops[id].position
		if p.is_equal_approx(g.WORLD[id][2]) or (count==5 and not dispatch.new_footprint(p)):continue
		var pt=safe_point(g,p,.16)
		if p==pt:continue
		g.drops[id].position=pt
		if id in g.street.dropped:g.street.dropped[id]=[pt.x,pt.y,pt.z]
	if root or road:stream(g,Vector2(g.pawn.position.x,g.pawn.position.z))
