extends RefCounted
# Keep the original car0..car17 keys on the repairable wagon. A street
# compartment has its own canonical location "boot<site>_<cell>". A player
# can reach only one compartment at a time, even with two lids open.
const Fleet=preload("res://parked_cars.gd")
const COUNT=18
const WAGON=-1
const NONE=-2

static func capacity(site):
	if site==WAGON:return COUNT
	if not Fleet.Sites.known(site):return 0
	if Fleet.Sites.Extra.STOPS.has(site):return Fleet.Sites.Extra.SERIES[Fleet.Sites.Extra.model(site)][2]
	if site in [19,27,41,45]:return 6
	if site in [16,18,21,23,24,26,28,42,44,46]:return 12
	return COUNT

static func cell(site,index):
	if index<0 or index>=capacity(site):return ""
	return "car"+str(index) if site==WAGON else "boot%d_%d"%[site,index]

static func is_wagon(key):
	if not key is String or not key.begins_with("car") or key.length()<4 or key.length()>5:return false
	var n=key.substr(3)
	return n.is_valid_int() and int(n)>=0 and int(n)<COUNT and str(int(n))==n

static func owner_of(key):
	if not key is String:return NONE
	if key.begins_with("car"):return WAGON if is_wagon(key) else NONE
	if not key.begins_with("boot") or key.length()<7 or key.length()>10:return NONE
	var pair=key.substr(4).split("_")
	if pair.size()!=2 or not pair[0].is_valid_int() or not pair[1].is_valid_int():return NONE
	var site=int(pair[0])
	if site<0 or cell(site,int(pair[1]))!=key:return NONE
	return site

static func is_bin(key):
	return owner_of(key)!=NONE

static func pocket(key):
	return key.begins_with("p") and key.substr(1).is_valid_int()

func hold(g):
	var m=g.motor
	if m.seat>=0:return m.site if is_instance_valid(m.body) and m.garage.yard.cases.attached(m.site) else NONE
	if g.region.port.freight.carrying or g.rest_seat.sitting:return NONE
	var selection=NONE
	var best=INF
	var eye=g.eye()
	if is_instance_valid(m.body) and m.opened[1] and m.angles[1]>=m.HATCH-.1:
		var local=m.body.to_local(eye)
		if local.z>=1.93 and local.z<=3.91 and absf(local.x)<=1.47:
			var rim=m.body.to_global(Vector3(0,.87,2.05))
			if eye.distance_squared_to(rim)<5.54 and g.cast(eye,rim,[m.body]).is_empty():
				selection=WAGON
				best=cost(g,rim)
	# Only opened street cars enter the selection. The practical reach
	# point stays at the latch, not on the moving over-head panel.
	for index in m.fleet.state:
		if not m.fleet.live.has(index) or not m.garage.yard.cases.attached(index):continue
		var car=m.fleet.live[index]
		if not is_instance_valid(car.rig) or not car.node.is_visible_in_tree():continue
		var end=1-car.engine_end
		if not m.fleet.opened(car,end) or car.angles[end]<m.fleet.target(car,end)-.068:continue
		var tr=m.fleet.matrix(car)
		if tr.origin.distance_squared_to(eye)>81.:continue
		var s=Fleet.SKIN.sign_at(end)
		var local=tr.affine_inverse()*eye
		var reach=absf(car.layout.back.z) if car.has("layout") else 2.015
		if s*local.z<reach-.22 or s*local.z>reach+1.925 or absf(local.x)>(2.08 if car.model=="tender" else 1.485) or local.y>2.68 or local.y<.08:continue
		var rim=tr*(car.layout.back if car.has("layout") else Vector3(0.,.81,2.015*s))
		if eye.distance_squared_to(rim)>5.54 or not g.cast(eye,rim,[car.body]).is_empty():continue
		var dist=cost(g,rim)
		if dist<best:
			selection=index;best=dist
	return selection

func cost(g,rim):
	return g.eye().distance_to(rim)+.53*(1.+g.cam.global_basis.z.dot(g.cam.position.direction_to(rim)))

func access(g):
	return hold(g)!=NONE

func description(g,site):
	if site==WAGON:return "旅行车"
	if not g.motor.fleet.live.has(site):return ""
	var entry=g.motor.fleet.live[site]
	return Fleet.label(entry.model)+"  %02d"%(site+1)

func permits(g,id,to):
	if not g.slots.has(id) or g.lock!="" or not to is String:return false
	var old=g.slots[id]
	if old==to:return false
	var site=hold(g)
	if site==NONE:return false
	if is_bin(old) and owner_of(old)!=site:return false
	if is_bin(to) and owner_of(to)!=site:return false
	if not is_bin(old) and not is_bin(to):return false
	if to.begins_with("boot") and not is_bin(to):return false
	if to in g.slots.values():return is_bin(old) and is_bin(to)
	if is_bin(old):
		return is_bin(to) or (g.kit.allowed(id,to) and not (to in g.kit.WORN and g.upkeep.dead(id)))
	if not is_bin(to) or not g.owns(id):return false
	if old in g.kit.GROUPS:
		for pocket_key in g.kit.bins(g.kit.GROUPS.find(old)):
			if pocket_key in g.slots.values():return false
	return pocket(old) or old in g.kit.WORN

func move(g,id,to):
	if not permits(g,id,to):
		g.kit.info("先清空衣物或背包，再拖到空格" if g.slots.get(id) in g.kit.GROUPS else "请选择空位或对应的装备栏")
		return false
	if is_bin(to):
		var other=g.slots.find_key(to)
		if other!=null:g.slots[other]=g.slots[id]
		for i in g.quick.size():
			if g.quick[i]==id:g.quick[i]=""
		if g.active==id:g.play.clear();g.active=""
		if g.street.last_weapon==id:g.street.last_weapon=""
		if g.chosen==id:g.chosen=""
		if g.life.roast_id==id:g.life.roast_id="";g.life.cooking=0.
		if id=="torch":g.lit=false;g.flash.hide()
	g.slots[id]=to
	g.wild.long_wood=g.kit.count("pole")
	g.burden.update(g)
	g.refresh()
	return true

func take(g,id):
	if not is_bin(g.slots.get(id)) or owner_of(g.slots[id])!=hold(g):return false
	var dest=g.bag_slot()
	if not dest:
		for key in g.kit.WORN:
			if g.kit.allowed(id,key) and not g.kit.equipped(key):
				dest=key;break
	if not dest:
		g.kit.info("背包已满，物品仍在车内")
		return false
	return move(g,id,dest)

static func record(items):
	var manifest={}
	for id in items:
		var key=items[id]
		if is_bin(key):manifest[key]=id
	return manifest

static func valid(d):
	var manifest=d.get("motor",{}).get("storage",{})
	if not manifest is Dictionary or manifest.size()>d.items.size():return false
	for key in manifest:
		if not is_bin(key) or not manifest[key] is String or d.items.get(manifest[key])!=key:return false
	var n=0
	for id in d.items:
		var key=d.items[id]
		if not is_bin(key):
			if key is String and (key.begins_with("boot") or key.begins_with("car") and key!="cargo"):return false
			continue
		if d.version!=4 or manifest.get(key)!=id or id==d.get("active") or id in d.get("quick",[]):return false
		if id==d.get("street",{}).get("weapon") or id in d.scene.drops:return false
		n+=1
	return n==manifest.size()
