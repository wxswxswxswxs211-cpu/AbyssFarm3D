extends RefCounted
# Per physical item. Back slots, vehicle bins, floor positions, and actions
# can move the item but never create a second copy of its wear.
const Book=preload("res://arsenal_book.gd")
const Cases=preload("res://mending_stock.gd")
const GRADE=["全新","损坏","严重损坏","损毁"]
const DYE=["b7c4cd","c5ac83","b86549","8f4540"]
const FABRIC=["feet","top","legs","hands","head"]
const WORN_OUT=3
const SERIOUS=2
var g
var kits=Cases.new()
var bench=preload("res://repair_foley.gd").new()
var fabric={}
var weapons={}
var health={}
var initial={}
var tears=0

func setup(game):
	g=game
	kits.setup(g)
	for id in g.WORLD:
		# Rigid helmets and carriers own their protection record. A sewing
		# kit must never recreate a broken ballistic plate or face shield.
		if id in g.outfitter.stock:continue
		var where=g.kit.home.get(id,"")
		if where in FABRIC:fabric[id]=where
		elif g.guns.is_gun(id):weapons[id]=true
		else:continue
		# Soles are already part of the clothes save. Never mirror a second
		# health value over distance wear, which may be sub-percent.
		if where!="feet":health[id]=100.
	initial=health.duplicate()
	# Found pieces have a history. New player clothes and the range stay
	# pristine. A pre-maintenance save keeps every owned piece intact.
	for id in ["cloth8","cloth_court2","cloth_stock1","sling2_hut","pistol_duty","double12_angling"]:
		if id in health and g.slots.get(id,"world")=="world":
			health[id]=26. if id in ["cloth_court2","sling2_hut"] else 58.

# F6/F7 starts a fresh equipment set in the isolated training course.
# Rewinding the inventory alone could equip the previous run's torn shirt.
func reset_drill():
	bench.stop()
	health=initial.duplicate()
	kits.charges=kits.capacity.duplicate()
	g.kit.soles=g.play.defaults.kit.soles.duplicate()
	tears=0
	g.FinishAge.reset(g)

# Clothes left on a casualty are still part of its wardrobe. Allocate
# wear only on transfer and retire it when a different save is loaded.
# Rigid protection shares the resident's existing shield/plate ledger.
static func transferable(row):
	return row.shell<0 and row.slot in FABRIC

func acquire(id,row):
	if not transferable(row):return
	fabric[id]=row.slot
	if row.slot!="feet":
		# Consistent for the same original owner, including after travel.
		health[id]=float(38+posmod(hash("seams/"+id),48))

func retire(id):
	fabric.erase(id)
	health.erase(id)

func tracked(id):
	return id in fabric or id in weapons

func value(id):
	return g.kit.soles.get(id,health.get(id,100.))

func set_value(id,n):
	var previous=grade(id)
	if id in g.kit.soles:g.kit.soles[id]=clampf(n,0.,100.)
	elif id in health:health[id]=clampf(n,0.,100.)
	if previous!=grade(id):g.FinishAge.recoat(g,id)

static func index(percent):
	if percent<=0.:return WORN_OUT
	if percent<=30.:return SERIOUS
	return 0 if percent>=80. else 1

func grade(id):
	return index(value(id))

func dead(id):
	return tracked(id) and value(id)<=0.

func quality(id):
	return GRADE[grade(id)]

func caption(id):
	if not tracked(id):return ""
	return "%s  %d%%"%[quality(id),maxi(1,floori(value(id))) if value(id)>0. else 0]

func hint(id):
	if id in kits.items:
		var target=preferred(id) if g.owns(id) else ""
		if target:return "双击修补"+g.WORLD[target][0]+"至 %d%%。拖放可另选。"%int(restored(target))
		return kits.hint(id)
	if not tracked(id):return ""
	if dead(id):
		var part=recoverable(id)
		if part:return "已损毁。U 取下"+g.WORLD[part][0]+"，G 放下残件。"
		return "无法使用或修复。指向残件按 G 放下。"
	var tool=Cases.label(id in weapons)
	if grade(id)==0:return "损坏后可拖入"+tool+"修复。"
	return "拖入"+tool+"。"+("修理两次恢复全新。" if grade(id)==SERIOUS else "修理一次恢复全新。")

func thermal(id):
	return [1.,.83,.52,.0][grade(id)]

func spread(id):
	return [1.,1.065,1.19,1.][grade(id)]

func tell(message):
	g.notify(message,2.6)
	if g.inspection:g.ui.tips.text=message

func refused(id):
	if not dead(id):return false
	tell(g.WORLD[id][0]+"已损毁，无法使用或修理")
	return true

func release_aliases(id):
	if g.active==id:
		g.active=""
		g.play.clear()
	for i in g.quick.size():
		if g.quick[i]==id:g.quick[i]=""
	if g.street.last_weapon==id:g.street.last_weapon=""
	if g.chosen==id:g.chosen=""
	if g.life.roast_id==id:g.life.roast_id="";g.life.cooking=0.
	if id=="torch":g.lit=false;g.flash.visible=false

func put_down(id,i):
	release_aliases(id)
	var p=g.pawn.position
	var a=posmod(i*5,13)*TAU/13.+g.yaw
	var q=p+Vector3(cos(a),0.,sin(a))*(.27+.084*sqrt(i))
	var over=q+Vector3.UP*.49
	if g.cast(g.eye(),over).is_empty():
		var floor_hit=g.cast(over,q-Vector3.UP*.43)
		if floor_hit and floor_hit.normal.y>.7:q=floor_hit.position
		else:q=p
	else:q=p
	g.placing.placed.reset(g,id)
	g.street.land(id,q+Vector3.UP*.028)

# A broken receiver cannot be equipped, so the held-weapon shortcut
# cannot return its detachable parts. Move one existing part per press.
func recoverable(id):
	if id not in weapons or not dead(id):return ""
	var f=g.guns
	var unit=f.supply.unit(f.ammo,f.category(id),id)
	return unit.get("mag","") if unit.get("mag","") else f.quiet.mounts.get(id,"")

func salvage(id):
	var part=recoverable(id)
	if not part or not g.owns(id) or g.slots.get(part)!="used":return false
	var f=g.guns
	if g.hp<=0. or g.motor.seat>=0 or g.lock!="" or f.mode not in ["","draw"]:return false
	var slot=g.bag_slot()
	if not slot:
		tell("需腾出一个背包格收回"+g.WORLD[part][0])
		return true
	var unit=f.supply.unit(f.ammo,f.category(id),id)
	if unit.get("mag","")==part:
		if unit.rounds:f.ammo[2].packs[part]=unit.rounds
		else:f.ammo[2].packs.erase(part)
		unit.mag="";unit.rounds=0
	else:
		f.quiet.mounts.erase(id)
	g.slots[part]=slot
	g.refresh()
	if g.inspection:g.ui.redraw_bag()
	var next=recoverable(id)
	tell("已收回 "+g.label(part)+("   U 取下"+g.WORLD[next][0] if next else ""))
	return true

func discard(id):
	if not dead(id) or not g.owns(id) or g.motor.seat>=0 or g.lock!="" or g.hp<=0:return false
	put_down(id,0)
	g.refresh()
	g.ui.redraw_bag()
	tell("已放下"+g.WORLD[id][0]+"残件")
	return true

func evacuate(id):
	release_aliases(id)
	var place=g.slots[id]
	if place not in g.kit.WORN:return 0
	# Remove the failed container first. space() must no longer see its
	# capacity. Contents have priority over the damaged shell.
	var group=g.kit.GROUPS.find(place)
	g.slots[id]="used"
	var floor_count=0
	if group>=0:
		for i in (18 if group==2 else 12):
			var other=g.slots.find_key("p"+str(group*12+i))
			if other==null:continue
			var next=g.kit.space()
			if next:g.slots[other]=next
			else:
				put_down(other,floor_count)
				floor_count+=1
	var spare=g.kit.space()
	if spare:g.slots[id]=spare
	else:
		put_down(id,floor_count)
		floor_count+=1
	return floor_count

func damage(id,amount):
	if not tracked(id) or dead(id) or not is_finite(amount) or amount<=0.:return ""
	var old=grade(id)
	set_value(id,value(id)-amount)
	if old==grade(id):return ""
	var note=g.WORLD[id][0]+" · "+quality(id)
	if dead(id):
		var count=evacuate(id)
		g.refresh()
		if count:note+="，脚边有 %d 件物品"%count
	elif id in fabric:
		g.kit.garments()
		g.identity.update()
	if g.inspection:g.ui.redraw_bag()
	return note

func footfall(id,metres):
	var span=2500. if id.begins_with("wrap") else 40000. if g.WORLD[id][1]=="boots" else 25000.
	var result=damage(id,metres*100./span)
	if result:tell(result)

func fired(id):
	# Count a committed discharge, never a trigger press or each pellet.
	if not id in weapons:return
	var cost=.19
	if id=="sling1" or Book.automatic(id):cost=.125
	elif id in ["barrett","eagle","ns_gold","ns_silver","awm"]:cost=.38
	elif g.WORLD[id][1] in ["sling2","double12"] or id in Book.MIXED:cost=.27
	var result=damage(id,cost)
	if result:tell(result)

func strike(attack,amount,blocked,zone="chest"):
	if blocked or amount<=0 or attack.is_empty():return ""
	tears+=1
	var low=zone=="leg"
	var ankle=attack in ["攫踝","咬踝"]
	var slot="top"
	if low:slot="feet" if ankle else "legs"
	elif zone=="head":
		if g.outfitter.profile(g,g.kit.equipped("head")):return ""
		slot="head"
	elif zone=="chest" and attack not in ["撕咬","扑咬"] and tears%3==2:
		slot="hands"
	var id=g.kit.equipped(slot)
	if not id:
		for adjacent in (["legs","feet"] if low else ["top","hands"]):
			id=g.kit.equipped(adjacent)
			if id:break
	if not tracked(id):return ""
	# The impact passed here already reflects a vest or shield's saving.
	# Never roll a second hit just because a single attack was guarded.
	var cost=clampf(5.+1.05*amount,6.,29.)
	if attack in ["撕咬","扑咬"] or ankle:cost*=1.18
	if g.WORLD[id][1] in ["boots","fold_green"]:cost*=.78
	return damage(id,cost)

func combine(a,b):
	if not a or not b or a==b:return false
	var tool=a if a in kits.items else b if b in kits.items else ""
	if not tool:return false
	var target=b if tool==a else a
	if not tracked(target):return false
	service(tool,target)
	return true

func pair(tool,id):
	if tool not in kits.items or not tracked(id):return false
	return refusal(tool,id).is_empty()

func preferred(tool):
	# Preview and double click resolve the very same physical item.
	if pair(tool,g.active):return g.active
	var target=""
	for where in g.kit.WORN:
		var id=g.kit.equipped(where)
		if pair(tool,id) and (not target or value(id)<value(target)):target=id
	return target

func use_case(tool):
	if tool not in kits.items:return false
	var target=preferred(tool)
	if not target:
		tell("在背包中将"+g.WORLD[tool][0]+"拖到需要修复的装备上")
		return true
	service(tool,target)
	return true

func refusal(tool,id):
	if tool not in kits.items or not tracked(id) or not g.owns(tool) or not g.owns(id):
		return "请先把工具和装备收进背包"
	if g.lock!="" or g.motor.seat>=0 or g.guns.mode not in ["","draw"] or g.guns.ads or g.toss.bearing() or g.placing.pending() or g.hp<=0:
		return "请先下车并结束手中动作"
	if not kits.compatible(tool,id in weapons):
		return g.WORLD[id][0]+"需要"+Cases.label(id in weapons)
	if dead(id):return g.WORLD[id][0]+"已损毁，无法使用或修理"
	if grade(id)==0:return "装备仍是全新状态，无需修理"
	if kits.charges[tool]<=0:return "工具已用尽"
	return ""

func restored(id):
	return 60. if grade(id)==SERIOUS else 100.

func preview(a,b):
	if a==b or not a or not b:return ""
	var tool=a if a in kits.items else b if b in kits.items else ""
	if not tool:return ""
	var id=b if tool==a else a
	if not tracked(id):return ""
	var why=refusal(tool,id)
	if why:return why+"\n工具不会消耗"
	var next=restored(id)
	var after=GRADE[1] if next<80. else GRADE[0]
	var left=int(kits.charges[tool])-1
	var cost=("用完" if not left else "剩 %d 次"%left)
	return "%s    %s  →  %s %d%%\n松开修补    %s%s"%[g.WORLD[id][0],caption(id),after,int(next),Cases.label(id in weapons),cost]

func service(tool,id):
	var why=refusal(tool,id)
	if why:
		tell(why)
		return false
	var before=quality(id)
	set_value(id,restored(id))
	kits.charges[tool]-=1
	if kits.charges[tool]==0:g.consume(tool)
	else:g.refresh()
	if g.inspection:g.ui.redraw_bag()
	bench.strike(g,id in weapons)
	tell("%s   %s → %s   ·   %s剩 %d 次"%[g.WORLD[id][0],before,quality(id),g.WORLD[tool][0],kits.charges[tool]])
	return true

func record():
	return {"points":health.duplicate(),"charges":kits.charges.duplicate(),"hits":tears}

static func bounded(x,limit):
	return typeof(x) in [TYPE_FLOAT,TYPE_INT] and is_finite(x) and x>=0. and x<=limit

func adapt(d):
	if not d.get("items") is Dictionary:return false
	if d.get("version")==3:
		d.upkeep={"points":initial.duplicate(),"charges":kits.capacity.duplicate(),"hits":0}
		return true
	if not d.get("scene") is Dictionary or not d.scene.get("drops") is Dictionary:return false
	if d.has("upkeep"):return true
	for id in kits.items:
		if id in d.items or id in d.scene.drops:return false
	for id in kits.items:
		var p=g.WORLD[id][2]
		d.items[id]="world"
		d.scene.drops[id]=[p.x,p.y,p.z]
	d.upkeep={"points":initial.duplicate(),"charges":kits.capacity.duplicate(),"hits":0}
	var found=g.encounter.remains.wardrobe.catalog
	for id in d.items:
		if id in found and transferable(found[id]) and found[id].slot!="feet":
			d.upkeep.points[id]=100.
	return true

func valid(d):
	var old=d.get("upkeep")
	if not old is Dictionary or not old.get("points") is Dictionary or not old.get("charges") is Dictionary:return false
	if not bounded(old.get("hits"),2147483647) or old.hits!=floor(old.hits):return false
	if old.charges.size()!=kits.items.size():return false
	for id in initial:
		if not bounded(old.points.get(id),100.):return false
	for id in kits.items:
		var n=old.charges.get(id)
		if not bounded(n,kits.capacity[id]) or floor(n)!=n:return false
		var where=d.items.get(id)
		if (where=="used")!=(n==0) or (where=="world")!=(id in d.scene.drops):return false
	# Validate against the incoming list, not the current live inventory.
	# This must work when changing saves in either direction.
	var catalog=g.encounter.remains.wardrobe.catalog
	var expected=initial.size()
	for id in d.items:
		var shoe=false
		if id in catalog:
			if not transferable(catalog[id]):continue
			shoe=catalog[id].slot=="feet"
			if not shoe:expected+=1
		elif tracked(id):shoe=id in g.kit.soles
		else:continue
		var v=d.clothes.soles.get(id) if shoe else old.points.get(id)
		if not bounded(v,100.):return false
		if v>0.:continue
		if d.items[id] in g.kit.WORN or d.active==id or id in d.quick:return false
		if d.get("street") is Dictionary and d.street.get("weapon","")==id:return false
	return old.points.size()==expected

func restore(d):
	bench.stop()
	health=d.upkeep.points.duplicate()
	for id in kits.capacity:kits.charges[id]=int(d.upkeep.charges[id])
	tears=int(d.upkeep.hits)
	g.FinishAge.reset(g)
