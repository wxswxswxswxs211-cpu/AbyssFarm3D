extends RefCounted
# One identity per permanent patrol post. The inventory already understands
# unused objects, a gun's physical magazine, loose ammunition, clothing,
# hands and car bins. Never copy a live instance or move a placed prop.
const Body=preload("res://fever_body.gd")
const Kind=preload("res://infected.gd")
const Work=Body.Work
const PREFIX="fallen:"
const Duty=Body.Duty
const TABLE=[
	["gauze0","opener","can_b","pills","folding","gauze0","can_c","bird12","cloth0","can_a","mitt0","paring"],
	["pills","gauze0","kit","gauze0"],
	["ammo9","mag9","ammo9","folding"],
	["mitt0","gauze0","folding","cloth1"],
	["folding","mitt0","cloth1","gauze0"],
	["opener","paring","can_a","can_c"],
	["kit","gauze0","pills"],
	["pills","gauze0","cloth0"]
]
const SECOND=[
	["opener","gauze0","pills"],
	["gauze0","pills"],
	["ammo9","mag9"],
	["gauze0","kit"],
	["gauze0","folding"],
	["paring","can_b"],
	["gauze0","pills"],
	["pills"]
]
var wardrobe=preload("res://recovered_clothes.gd").new()
var protection=preload("res://duty_protection.gd").new()
var places={}
var goods={}
var reserved={}
var marks={}
var exhibits={}
var selected=""
var sweep=0.
var game

const EDITION=6
static func first_edition(id:String):
	if id in preload("res://fever_anvil.gd").POSTS:return 6
	if id in preload("res://fever_span.gd").POSTS:return 5
	if id in preload("res://fever_bridge.gd").SITES:return 4
	if id in preload("res://fever_mirth.gd").COSTUMES:return 3
	return 2 if Duty.garrison(id) else 1

func stock(g):
	game=g
	var e=g.encounter
	for i in e.SITES.size():places[str(i)]=i
	places["estate"]=e.ESTATE.KIND
	places["yard"]=e.YARD_KIND
	places["works"]=0
	for group in [e.OUTPOSTS,e.PORT.WATCH,e.CEDAR.POSTS,e.DOCK.BEATS,e.QUAY.BEATS,e.Blocks.CITY,e.Blocks.DEPOT,e.Blocks.West.build(),e.DETAIL.POSTS,e.Rafter.Site.POSTS]:
		for id in group:places[id]=group[id][0]
	wardrobe.build(g,places)
	for id in places:
		# Preserve every pre-existing pocket ID, including civilians now in
		# travelling clothes. Only new posts draw a new supply table.
		var job=Work.PATROL if Duty.garrison(id) else Body.OUTFITS.get(id,Work.STREET)
		var roll=hash("north/pockets/1/"+id)
		roll=((roll^(roll>>16))*747796405)&0xffffffff
		var list=[]
		goods[id]=list
		# A clinic and a police station are deliberately more reliable
		# than a random coat. No reroll on opening or region re-entry.
		if job==Work.STREET and first_edition(id)==1 and roll%100<31 and id not in ["0","1","2"]:continue
		var first=TABLE[job][(roll>>9)%TABLE[job].size()]
		if id.begins_with("camp_"):first=["gauze0","ammo9","folding","pills","kit","mag9"][(roll>>9)%6]
		register(id,first)
		if (roll>>3)%100<(15 if job==Work.STREET else 55):
			var other=SECOND[job][(roll>>17)%SECOND[job].size()]
			if first==other and job==Work.PATROL:other="mag9" if first=="ammo9" else "ammo9"
			if other!=first:register(id,other)

func register(id,template):
	var row=game.WORLD[{"folding":"folding_home","paring":"paring_tea"}.get(template,template)]
	var prefix="can" if template.begins_with("can") else "cloth" if template.begins_with("cloth") else template.trim_suffix("0")
	var token=prefix+"_found_"+id+"_"+str(goods[id].size())
	assert(not game.WORLD.has(token))
	var slot=game.kit.home.get(template,"")
	game.kit.add(token,row[0],row[1],row[3],"used",Vector3.ZERO,slot)
	if slot=="top":game.kit.cloths.append(token)
	if prefix=="can":game.opened[token]=false
	reserved[token]=[id,1<<goods[id].size()]
	goods[id].append(token)

func rounds(token):
	match game.WORLD[token][1]:
		"ammo9":return 4+token.hash()%9
		"mag9":return 2+token.hash()%6
		"bird12":return 1+token.hash()%3
	return -1

func clear():
	selected=""
	for root in exhibits.values():root.free()
	exhibits.clear()
	marks.clear()
	protection.wear.clear()
	wardrobe.stripped.clear()
	sweep=0.

# The optional rows augment the original hit point rows. A legacy death
# has no coordinates and cannot produce a second set of pockets.
func valid(data):
	if not protection.valid(data,places,Body.OUTFITS):return false
	var rows=data.get("fallen",{})
	if not rows is Dictionary or rows.size()>places.size():return false
	for id in rows:
		if id not in places:return false
		var hp=data.street[int(id)] if id in ["0","1","2"] else data.get(id) if id in ["yard","works","estate"] else data.get("roam",{}).get(id)
		if not hp or hp[0]!=0:return false
		var r=rows[id]
		if not r is Array or r.size()!=5:return false
		for v in r:
			if typeof(v) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(v) or absf(v)>10000.:return false
		if absf(r[1])>1500. or absf(r[3])>PI+.001 or r[4]<0. or floor(r[4])!=r[4] or r[4]>=(1<<goods[id].size()):return false
	return wardrobe.valid(data,places)

# Called on the parsed copy, after the legacy fixed-size inventory migration.
func adapt(d):
	var old=not d.has("pockets")
	var n=d.get("pockets",.0)
	if typeof(n) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(n) or n!=floor(n) or (not old and n<1) or n>EDITION:return false
	var infection=d.get("infected",{})
	if not infection is Dictionary:return false
	var rows=infection.get("fallen",{})
	if not rows is Dictionary or old and not rows.is_empty():return false
	if not old and n<EDITION:
		for bucket in ["fallen","roam","cuts","stripped","released"]:
			var roster=infection.get(bucket,{})
			if not roster is Dictionary:return false
			for key in roster:
				if not key is String or first_edition(key)>n:return false
	var wet=d.get("clothes",{}).get("wet",{}) if d.get("clothes",{}) is Dictionary else null
	var dropped=d.get("scene",{}).get("drops",{}) if d.get("scene",{}) is Dictionary else null
	if not wet is Dictionary or not dropped is Dictionary:return false
	if not wardrobe.consistent(d):return false
	for key in reserved:
		if old or n<first_edition(reserved[key][0]):
			if key in d.items or key in dropped or key in wet or key in d.opened:return false
			d.items[key]="used"
			if key in game.kit.wet:wet[key]=0.
			if key in game.opened:d.opened[key]=false
			continue
		if key not in d.items or (d.items[key]=="world")!=(key in dropped):return false
		var info=reserved[key]
		var taken=info[0] in rows and (int(rows[info[0]][4])&info[1])!=0
		if not taken:
			if d.items[key]!="used" or d.opened.get(key,false) or wet.get(key,0.)!=0.:return false
			if game.WORLD[key][1]=="mag9" and d.has("guns") and d.guns.size()>2:
				# A seated magazine is also represented as used.
				var pistol=d.guns[2]
				if pistol.mag==key or pistol.get("duty",{}).get("mag")==key:return false
				for row in pistol.get("extra",{}).values():
					if row.get("mag")==key:return false
	return true

func record(z):
	if not z.resident_id or z.arena.practice or z.hp>0:return
	var id=z.resident_id
	if not marks.has(id):marks[id]=[0.,0.,0.,0.,0]
	var row=marks[id]
	var at=z.remains_at()
	row[0]=at.x;row[1]=at.y;row[2]=at.z
	row[3]=wrapf(z.rotation.y,-PI,PI)

func save_into(data):
	wardrobe.save_into(data)
	protection.save_into(data)
	if not marks.is_empty():data.fallen=marks.duplicate(true)

func restore(data):
	protection.restore(data)
	wardrobe.restore(data)
	marks=data.get("fallen",{}).duplicate(true)
	for row in marks.values():row[4]=int(row[4])

func place(id):
	var r=marks[id]
	return Vector3(r[0],r[1],r[2])

# Dead actors are allowed to unload. If the player returns to a death
# site before the original patrol can spawn, render only a resting body.
# It has no AI, collision, loot of its own or hit points.
func exhibit(e,id):
	var root=Node3D.new()
	var body=Body.new()
	e.add_child(root)
	root.position=place(id)
	root.rotation.y=marks[id][3]
	root.add_child(body)
	body.kind=places[id]
	# A streamed exhibit has no live CharacterBody or AI. Recreate the
	# presentation role before dressing it so the same back stays down.
	body.combat=preload("res://fever_combat.gd").new()
	body.combat.role=body.combat.job(id,body.kind)
	body.setup(e.g)
	body.scale*=Kind.SIZE[body.kind]
	body.outfit(id)
	body.fit.gear.apply(body.fit,wardrobe.stripped.get(id,0))
	protection.show(id,body)
	var cuts=int(e.saved.get("cuts",{}).get(id,0))|Kind.INNATE[body.kind]
	var low=bool(cuts&12) or (body.kind==5 and bool(cuts&3))
	body.set_cuts(cuts,low,"")
	body.pose("dead",1.,0.,0.)
	exhibits[id]=root

func live_shell(e,id):
	var z=e.residents.get(id)
	return z!=null and z.visible and z.hp==0

func tick(e,dt):
	if marks.is_empty() or e.practice:return
	sweep-=dt
	if sweep>0.:return
	sweep=.2
	var eye=game.pawn.position
	var requested=[]
	for id in marks:
		if live_shell(e,id):continue
		var d=eye.distance_squared_to(place(id))
		if d<40.*40.:requested.append([d,id])
	requested.sort_custom(func(a,b):return a[0]<b[0])
	var visible={}
	for i in mini(16,requested.size()):visible[requested[i][1]]=true
	for id in exhibits.keys():
		if id not in visible:
			exhibits[id].free()
			exhibits.erase(id)
	for id in visible:
		if not exhibits.has(id):exhibit(e,id)
		var shell=exhibits[id].get_child(0)
		shell.fit.distance_tick(shell,.21)

func subject(id):
	if not id in marks:return null
	if exhibits.has(id):return exhibits[id].get_child(0)
	var z=game.encounter.residents.get(id)
	if z==null or z.hp>0 or z.state!="dead" or not z.visible or z.phase<.999:return null
	return z.model

func allowed():
	return game.hp>0 and game.motor.seat<0 and not game.rest_seat.sitting and not game.encounter.practice and not game.region.port.freight.carrying

func target(id):
	var body=subject(id)
	if body==null or not allowed():return Vector3.INF
	var point=body.joint("spine_02")+Vector3.UP*.063
	var feet=game.pawn.position
	if absf(point.y-feet.y)>.88 or feet.distance_squared_to(point)>1.93*1.93 or game.eye().distance_squared_to(point)>2.37*2.37:return Vector3.INF
	if not game.cast(game.eye(),point).is_empty():return Vector3.INF
	return point

func focus():
	if marks.is_empty() or not allowed():return ""
	var cam=game.cam
	var chosen=""
	var limit=.47
	for id in marks:
		if game.pawn.position.distance_squared_to(place(id))>3.25*3.25:continue
		var point=target(id)
		if not point.is_finite():continue
		var axis=-cam.global_basis.z
		var delta=point-cam.global_position
		var ahead=axis.dot(delta)
		if ahead<.06:continue
		var miss=(delta-axis*ahead).length()
		var score=miss+ahead*.014
		if score>=limit or miss>maxf(.21,ahead*.25):continue
		if not game.cast(cam.global_position,point).is_empty():continue
		chosen=id
		limit=score
	return PREFIX+chosen if chosen else ""

func open(key):
	if not key.begins_with(PREFIX):return false
	var id=key.trim_prefix(PREFIX)
	if not target(id).is_finite():return false
	selected=id
	return true

func title(id):
	return Duty.LABEL[Duty.job(id,Body.OUTFITS.get(id,Work.STREET))]+"  ·  "+preload("res://fever_combat.gd").caption(id,places[id],Kind.LABEL[places[id]])

func remaining(id):
	var out=[]
	if id in marks:
		for key in goods[id]:
			if not (int(marks[id][4])&reserved[key][1]):out.append(key)
	return out

func empty(id):
	return remaining(id).is_empty() and wardrobe.remaining(id).is_empty()

func contains(key):
	if key in wardrobe.catalog:return selected!="" and key in wardrobe.remaining(selected)
	return selected!="" and key in reserved and reserved[key][0]==selected and key in remaining(selected)

func accepts(key,destination):
	if not contains(key):return false
	if key in wardrobe.catalog:return wardrobe.accepts(key,destination)
	if destination=="":return game.bag_slot()!=""
	return game.kit.allowed(key,destination) and not destination in game.slots.values()

func take(key,destination=""):
	var g=game
	if not g.inspection or g.lock or not contains(key) or not target(selected).is_finite():return false
	if key in wardrobe.catalog:return wardrobe.claim(key,destination)
	if g.slots.get(key)!="used":return false
	if not destination:destination=g.bag_slot()
	if not destination or not accepts(key,destination):return false
	# Atomically move ownership. Reopening never regenerates consumed
	# medicine, partial boxes, car cargo or a seated pistol magazine.
	marks[selected][4]|=reserved[key][1]
	g.slots[key]=destination
	var amount=rounds(key)
	if amount>0:g.guns.ammo[2].packs[key]=amount
	g.goals[1]=true
	g.refresh()
	g.notify("收起了 "+g.label(key))
	return true
