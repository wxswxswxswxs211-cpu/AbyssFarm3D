extends RefCounted
# The crate lives in the continuous world, not the warehouse tile. Its two
# contents use ordinary WORLD slots. 'world' without a street drop means
# still packed, even while driving. There is no second loot list to refill.
const Map=preload("res://port_layout.gd")
const Art=preload("res://crate_art.gd")
const Records=preload("res://service_records.gd")
const HOME=Map.ORIGIN+Vector3(420.8,.018,-43.1)
const HOLD=Vector3(-.211,.874,1.735)
const STOCK=["gauze_freight","can_freight"]
const POINTS=[Vector3(-.124,.142,-.048),Vector3(.117,.142,-.052)]
const KEY="port:freight"
const SIZE=Vector3(.66,.39,.42)
var carry=preload("res://freight_carry.gd").new()
var box:Node3D
var body:StaticBody3D
var sound:AudioStreamPlayer3D
var at=HOME
var heading=0.
var hp=4
var opened=false
var lid=0.
var carrying=false
var loaded=false

func setup(g):
	for i in STOCK.size():
		var model=g.WORLD[["gauze0","can_a"][i]]
		g.WORLD[STOCK[i]]=[model[0],model[1],HOME+POINTS[i],model[3]]
		g.slots[STOCK[i]]="world"
	g.opened[STOCK[1]]=false
	box=Art.build(g,g.zone)
	body=g.zone.collide(g.zone,HOME+Vector3.UP*.195,SIZE)
	body.name="QuayCrate"
	body.set_meta("quay_crate",true)
	body.set_meta("surface","wood")
	sound=AudioStreamPlayer3D.new()
	sound.max_distance=42.
	g.zone.add_child(sound)
	sync(g)

func packed(g,id):
	return id in STOCK and g.slots[id]=="world" and id not in g.street.dropped

func reached(g):
	return hp>0 and not carrying and not loaded and g.motor.seat<0 and not g.rest_seat.sitting and g.eye().distance_squared_to(at+Vector3.UP*.28)<4.15 and g.cast(g.eye(),at+Vector3.UP*.29,[body]).is_empty()

func available(g,id):
	return opened and lid>.88 and reached(g) and g.cast(g.eye(),g.drops[id].position,[body]).is_empty()

func aimed(g):
	if not reached(g):return false
	var to=g.cam.position.direction_to(at+Vector3.UP*.245)
	return -g.cam.global_basis.z.dot(to)>(.891 if g.first else .973)

func by_hatch(g):
	var m=g.motor
	if not m.body or m.seat>=0 or not m.opened[1] or m.angles[1]<m.HATCH-.1:return false
	var local=m.body.to_local(g.eye())
	if local.z<1.92 or local.z>3.72 or absf(local.x)>1.2:return false
	var pt=m.body.to_global(Vector3(0,.96,1.96))
	return -g.cam.global_basis.z.dot(g.cam.position.direction_to(pt))>.65 and g.cast(g.eye(),pt,[m.body]).is_empty()

func destination(g):
	return hp>0 and not loaded and not carrying and g.region.port.dock.inside(at) and (packed(g,STOCK[0]) or packed(g,STOCK[1]))

func guide(g):
	if destination(g):return "补给已送到船厂食堂。\n开箱取用，柜台上有开罐器。"
	if not hp:return "木箱已破损。\n剩下的物资可以直接拾取。"
	if loaded:return "沿主路向东，过 11 号站到船厂食堂。\n打开尾门按 G 卸箱，送进食堂。"
	if carrying:return "将木箱送到船厂食堂。\n车尾按 F 开门，G 装箱。"
	if not packed(g,STOCK[0]) and not packed(g,STOCK[1]):return "箱内已无补给。\n东边船厂食堂的柜台上还有罐头。"
	return ""

func hint(g,target):
	if carrying:
		if target.begins_with("port:"):return g.region.port.hint(target)+"    ·    G    放下木箱"
		if by_hatch(g):return "G    将木箱装入后备箱"
		if target=="motor:1" and not g.motor.opened[1]:return "F    打开后备箱    ·    G    放下木箱"
		return "G    放下木箱"
	if target==KEY:return "F    合盖" if opened else "F    打开木箱    ·    G    搬起"
	if packed(g,target):return "F    拿取"+g.label(target)+"    ·    G    合盖"
	return ""

func click(g):
	if not aimed(g):return
	opened=not opened
	knock(g,at,4.,.87 if opened else .71)
	if opened and not packed(g,STOCK[0]) and not packed(g,STOCK[1]):g.notify("木箱是空的")

func lift(g):
	if g.play.stance!=0 or g.jumped or g.lock!="":
		g.notify("请站稳再搬运");return
	g.play.clear()
	g.active="";g.chosen="";g.portrait=false;g.focus=false
	g.life.roast_id="";g.life.cooking=0.
	g.street.reset_view()
	loaded=false;carrying=true
	g.refresh()
	sync(g)

func grab(g):
	if carrying:
		if by_hatch(g):
			carrying=false;loaded=true
			sync(g);knock(g,box.position,6.,.68)
			g.notify("木箱已固定    过 11 号站向东到船厂食堂" if g.quay_test else "木箱已固定在行李舱",4.);return true
		if not lower(g):g.notify("前方放不下木箱，换一块平地")
		return true
	if loaded and by_hatch(g):lift(g);return true
	if not aimed(g):return false
	if opened:click(g)
	elif lid==0.:lift(g)
	return true

func lower(g,forced=false):
	var yaw=g.yaw
	var foot=g.pawn.position
	var forward=Vector3.FORWARD.rotated(Vector3.UP,yaw)
	var found=false
	for delta in ([0.,PI*.5,-PI*.5,PI] if forced else [0.]):
		var dest=foot+forward.rotated(Vector3.UP,delta)*.94
		var up=dest+Vector3.UP*.72
		var floor_hit=g.cast(up,dest-Vector3.UP*.48)
		if floor_hit.is_empty() or floor_hit.normal.y<.96 or floor_hit.collider==g.motor.body:continue
		var base=floor_hit.position+Vector3.UP*.016
		if not g.cast(foot+Vector3.UP*.42,base+Vector3.UP*.23).is_empty():continue
		var spin=Basis(Vector3.UP,yaw)
		var q=PhysicsShapeQueryParameters3D.new()
		var shape=BoxShape3D.new()
		shape.size=Vector3(.75,.87,.59)
		q.shape=shape;q.collision_mask=3
		q.transform=Transform3D(spin,base+Vector3.UP*.46)
		if not g.get_world_3d().direct_space_state.intersect_shape(q,1).is_empty():continue
		found=true
		for x in [-.292,.292]:
			for z in [-.165,.165]:
				var corner=base+spin*Vector3(x,0,z)
				var below=g.cast(corner+Vector3.UP*.08,corner-Vector3.UP*.09)
				if below.is_empty() or absf(below.position.y-base.y)>.05:found=false
		if found:
			at=base;heading=yaw;break
	if not found:
		if not forced:return false
		at=foot+Vector3.UP*.02;heading=yaw
	carrying=false;sync(g)
	knock(g,at,6.,.65)
	if not forced and destination(g):g.notify("补给送达船厂食堂    柜台上有开罐器",4.)
	return true

func knock(g,origin,metres,pitch):
	g.encounter.service_noise(origin,metres,"splinter" if metres>20. else "crate")
	if g.running_tests:return
	var clip=g.zone.audio.get("Wood4.ogg" if metres>10. else "Wood2.ogg")
	if clip:
		sound.position=origin;sound.stream=clip;sound.pitch_scale=pitch
		sound.play()

func spill(g,x):
	# Land in front of the fractured side. A wall or a ledge must not
	# swallow a drop. Use the back edge, then the clear part of the deck.
	var rot=Basis(Vector3.UP,heading)
	for z in [.335,-.336]:
		var point=at+rot*Vector3(x,.243,z)
		if g.cast(at+Vector3.UP*.22,point,[body]):continue
		var ground=g.cast(point,point-Vector3.UP*.42,[body])
		if ground and ground.normal.y>.8:return ground.position+Vector3.UP*.013
	return at+rot*Vector3(x,.144,.101)

func hit(g,collider,power):
	if collider!=body or hp<=0 or carrying or loaded or power<=0:return false
	hp=maxi(0,hp-power)
	if hp>0:
		knock(g,at,15.,.51)
		g.notify("木板开裂    %d / 4"%hp,.7)
		return true
	opened=false;lid=0.
	for i in STOCK.size():
		var id=STOCK[i]
		if not packed(g,id):continue
		var p=spill(g,-.151 if i==0 else .151)
		g.street.dropped[id]=[p.x,p.y,p.z]
		g.life.drop(id,p)
	sync(g);g.refresh()
	knock(g,at,38.,.68)
	g.notify("木箱碎裂，响声传到了街上")
	return true

func sync(g):
	var solid=hp>0 and not carrying and not loaded
	body.collision_layer=1 if solid else 0
	body.collision_mask=1 if solid else 0
	body.transform=Transform3D(Basis(Vector3.UP,heading),at+Vector3.UP*.195)
	body.force_update_transform()
	if not carrying and not loaded:box.transform=Transform3D(Basis(Vector3.UP,heading),at)
	tick(g,0.)

func refresh(g):
	var mask=0
	for i in STOCK.size():
		var id=STOCK[i]
		if not packed(g,id):continue
		mask|=1<<i
		if id in g.drops:
			g.drops[id].hide()
			g.drops[id].position=box.transform*POINTS[i]
	Art.pose(box,lid,hp==0,mask)

func tick(g,dt):
	if loaded:box.transform=g.motor.estate().matrix()*Transform3D(Basis.IDENTITY,HOLD)
	box.visible=carrying or (g.pawn.position.distance_squared_to(box.position)<22500. and (not loaded or g.motor.estate().body!=null))
	var next=move_toward(lid,1. if opened else 0.,dt*3.2)
	if lid!=next or dt==0.:
		lid=next;refresh(g)

func record():
	return {"p":[at.x,at.y,at.z],"yaw":heading,"hp":hp,"open":opened,"lid":lid,"where":"hands" if carrying else "wagon" if loaded else "floor"}

static func adapt(d):
	var dropped=d.get("street",{}).get("dropped",{})
	if not dropped is Dictionary:return false
	if not d.has("freight"):
		if d.opened.has(STOCK[1]):return false
		for id in STOCK:
			if d.items.has(id) or dropped.has(id):return false
		for id in STOCK:d.items[id]="world"
		d.opened[STOCK[1]]=false
		return true
	var row=d.freight
	if not row is Dictionary or d.version!=4 or not Records.finite_vector(row.get("p")):return false
	for n in row.p:
		if absf(n)>10000.:return false
	for key in ["yaw","hp","lid"]:
		if typeof(row.get(key)) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(row[key]):return false
	if row.hp!=floor(row.hp) or row.hp<0 or row.hp>4 or not row.get("open") is bool or row.lid<0 or row.lid>1:return false
	if row.get("where") not in ["floor","hands","wagon"]:return false
	if (row.where!="floor" or row.hp==0) and (row.open or row.lid>0.):return false
	if row.where!="floor" and row.hp==0:return false
	if row.where=="wagon" and not d.has("motor"):return false
	if row.where=="hands" and (d.get("active")!="" or d.get("stance")!=0 or d.get("motor",{}).get("seat",-1)!=-1):return false
	for id in STOCK:
		if not d.items.has(id) or d.scene.drops.has(id):return false
		if d.items[id]=="world" and not dropped.has(id):
			if row.hp==0 or (id==STOCK[1] and d.opened.get(id)!=false):return false
	return true

func restore(g,d):
	var row=d.get("freight",{})
	var p=row.get("p",[HOME.x,HOME.y,HOME.z])
	at=Vector3(p[0],p[1],p[2]);heading=row.get("yaw",0.)
	hp=int(row.get("hp",4));opened=row.get("open",false);lid=row.get("lid",0.)
	carrying=row.get("where")=="hands";loaded=row.get("where")=="wagon"
	if row.is_empty() and (g.pawn.position.distance_to(at)<.87 or g.motor.position.distance_to(at)<2.78):
		at+=Vector3.LEFT*1.47
	sync(g)
