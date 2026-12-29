extends RefCounted
# A loaded pistol keeps the actual magazine's item ID until it is removed.
# Only partial boxes need an entry in packs. Empty boxes become spent loot.
const Book=preload("res://arsenal_book.gd")
const Line=preload("res://fireline.gd")
const DEFAULT=[
	{"rounds":30,"mags":[30,30],"loaded":true},
	{"rounds":1,"reserve":12,"builtin":true,"kind":"buck12","choice":"buck12","loose":{}},
	{"rounds":0,"mag":"","packs":{},"duty":{"rounds":0,"mag":""}},
	{"rounds":0,"kind":"buck12","choice":"buck12","loose":{}}
]
# Model indices are shared by animation rigs only. Every extra physical
# gun keeps its own action, ammunition and detachable magazine.
const EXTRA={"pistol_home":2,"pistol_works":2,"pistol_angling":2,"sling2_hut":1,"double12_angling":3}

static func blank_units():
	var units={}
	for id in EXTRA:
		match EXTRA[id]:
			2:units[id]=DEFAULT[2].duty.duplicate()
			1:units[id]={"rounds":0,"reserve":0,"builtin":false,"kind":"bird12","choice":"bird12","loose":{}}
			3:units[id]=DEFAULT[3].duplicate(true)
	return units

const SIZE={"e_mag":7,"e_box":14,"a_mag":5,"a_box":15,"b_mag":10,"b_box":10,"mag9":15,"ammo9":24,"buck12":6,"slug12":6,"bird12":6}
const TITLES={"buck12":"鹿弹","slug12":"独头弹","bird12":"鸟弹"}
const SHELLS=["buck12","slug12","bird12"]
const SHOTS={
	"eagle":{"count":1,"damage":64,"cone":0.,"speed":153.,"power":3},
	"awm":{"count":1,"damage":109,"cone":0.,"speed":293.,"power":5},
	"barrett":{"count":1,"damage":168,"cone":0.,"speed":341.,"power":7},
	"rifle":{"count":1,"damage":39,"cone":0.,"speed":159.,"power":2},
	"pistol":{"count":1,"damage":28,"cone":0.,"speed":121.,"power":2},
	"buck12":{"count":6,"damage":15,"cone":.021,"speed":110.,"power":1},
	"slug12":{"count":1,"damage":86,"cone":0.,"speed":139.,"power":4},
	"bird12":{"count":14,"damage":6,"cone":.053,"speed":98.,"power":1}
}

static func next_kind(kind):
	return SHELLS[(SHELLS.find(kind)+1)%SHELLS.size()]

static func capacity(key):
	if key in SIZE:return SIZE[key]
	return Book.size_of(key)

static func is_clip(key):
	return key in Line.CLIPS or key.begins_with("m_") and Book.size_of(key)>0

func type_of(g,id):
	if not id is String or id not in g.WORLD:return ""
	var kind=g.WORLD[id][1]
	return kind if capacity(kind)>0 else ""

# Magazines and loose boxes are physical, shared inventory. A second pistol
# reuses the same viewmodel, never its namesake's chamber or seated magazine.
func state(g,ammo,i):
	return unit(ammo,i,g.active)

func unit(ammo,i,id):
	if id in Book.GUNS:return ammo[2].rack[id]
	if id in Line.RIG:return ammo[2].precision[id]
	if EXTRA.get(id,-1)==i and i>=0:
		return ammo[2].extra[id]
	return ammo[2].duty if i==2 and id=="pistol_duty" else ammo[i]

func seated(ammo,id):
	if not id:return null
	var p=ammo[2]
	if id==p.mag:return p
	if id==p.duty.mag:return p.duty
	for a in p.get("rack",{}).values():
		if a.mag==id:return a
	for a in p.get("precision",{}).values():
		if a.mag==id:return a
	for gun in p.get("extra",{}):
		if EXTRA[gun]==2 and p.extra[gun].mag==id:return p.extra[gun]
	return null

func stock(g,ammo,id):
	var kind=type_of(g,id)
	if kind=="":return -1
	var handgun=ammo[2]
	if is_clip(kind):
		var inserted=seated(ammo,id)
		if inserted:return inserted.rounds
	if g.slots.get(id)=="used":return 0
	return handgun.packs.get(id,0 if is_clip(kind) else capacity(kind))

func available(g,ammo,kind):
	var count=0
	for id in g.slots:
		if g.owns(id) and type_of(g,id)==kind:count+=stock(g,ammo,id)
	return count

func ready_mag(g,ammo,kind="mag9"):
	var best=""
	var n=-1
	for id in g.slots:
		if not g.owns(id) or type_of(g,id)!=kind:continue
		if stock(g,ammo,id)>n:
			best=id;n=stock(g,ammo,id)
	return best

func shells(g,ammo,i):
	var a=state(g,ammo,i)
	var count=available(g,ammo,a.choice)+a.loose.get(a.choice,0)
	if i==1 and a.choice=="buck12":count+=a.reserve
	return count

func hud(g,ammo,i):
	var a=state(g,ammo,i)
	if g.active in Book.GUNS:
		var id=g.active
		var clip=Book.mag(id)
		if clip and not a.mag and not ready_mag(g,ammo,clip):return "缺弹匣"
		if id in Book.MIXED:
			var tally=TITLES[a.choice]+" "+str(shells(g,ammo,i))
			if a.rounds and a.kind!=a.choice:tally=TITLES[a.kind]+" → "+tally
			return tally
		var n=available(g,ammo,Book.box(id))
		n+=available(g,ammo,clip) if clip else a.reserve
		return "%d  %s"%[n,Book.AMMO[Book.caliber(id)][0]]
	if g.active in Line.RIG:
		var mag=Line.MAG[g.active]
		if not a.mag and not ready_mag(g,ammo,mag):return "缺弹匣"
		return "%d  %s"%[available(g,ammo,Line.CASE[g.active])+available(g,ammo,mag),Line.SHORT[g.active]]
	if i==0:return " · ".join(a.mags.map(func(n):return str(n)))
	if i==2:
		if not a.mag and not ready_mag(g,ammo):return "缺弹匣"
		return str(available(g,ammo,"ammo9")+available(g,ammo,"mag9"))+"  9mm"
	var text=TITLES[a.choice]+" "+str(shells(g,ammo,i))
	if a.rounds and a.kind!=a.choice:text=TITLES[a.kind]+"  >  "+text
	return text

func check(g,ammo,i,remove):
	var a=state(g,ammo,i)
	var id=g.active
	var catalog=id in Book.GUNS
	if catalog and id in Book.MIXED:
		if Book.mag(id):
			if remove and a.mag and not g.bag_slot():return "请留一格收回弹鼓"
			if remove:return "已卸空" if not a.mag else ""
			var drum=ready_mag(g,ammo,Book.mag(id))
			if not a.mag and not drum:return "需要弹鼓"
			if drum and stock(g,ammo,drum)>0:return ""
		elif remove:return "" if a.rounds else "已卸空"
		if a.kind==a.choice and a.rounds>=Book.feed(id)[1]:return "已装满   /   B 切换弹种"
		if not shells(g,ammo,i):return "缺少"+TITLES[a.choice]+"   /   B 切换弹种"
		return ""
	if catalog and not Book.mag(id):
		if remove:return "" if a.rounds else "已卸空"
		if a.rounds>=Book.feed(id)[1]:return "已装满"
		if not a.reserve and not available(g,ammo,Book.box(id)):return "需要 "+Book.AMMO[Book.caliber(id)][0]
		return ""
	if catalog or id in Line.RIG or i==2:
		var mag=Book.mag(id) if catalog else Line.MAG.get(id,"mag9")
		var rounds=Book.box(id) if catalog else Line.CASE.get(id,"ammo9")
		var title=g.WORLD[id][0] if catalog else Line.TITLES.get(id,"9mm 手枪")
		if remove:
			if not a.mag:return "已卸空"
			if not g.bag_slot():return "请留一格收回弹匣"
		else:
			var best=ready_mag(g,ammo,mag)
			if not best and not a.mag:return "需要 "+title+"弹匣"
			if a.rounds>=capacity(mag):return title+"弹匣已满"
			if (not best or stock(g,ammo,best)<=a.rounds) and not available(g,ammo,rounds):return "需要 "+title+"弹药"
		return ""
	if remove:
		if i==0 and not a.loaded or i in [1,3] and not a.rounds:return "已卸空"
	elif i==0:
		if a.rounds>=30 or a.mags.is_empty() or a.mags.max()<=0:return "没有可更换的弹匣，或当前已满"
	else:
		if a.kind==a.choice and a.rounds>=(1 if i==1 else 2):return "已装满   /   B 切换弹种"
		if not shells(g,ammo,i):return "缺少"+TITLES[a.choice]+"   /   B 切换弹种"
	return ""

func spend(g,ammo,id):
	g.slots[id]="used"
	ammo[2].packs.erase(id)
	var q=g.quick.find(id)
	if q!=-1:g.quick[q]=""

func take_rounds(g,ammo,kind,wanted):
	var taken=0
	for id in g.slots:
		if taken==wanted:break
		if not g.owns(id) or type_of(g,id)!=kind:continue
		var before=stock(g,ammo,id)
		var used=mini(wanted-taken,before)
		taken+=used
		if used==before:spend(g,ammo,id)
		else:ammo[2].packs[id]=before-used
	return taken

func pistol(g,ammo,remove):
	var p=state(g,ammo,2)
	var kind=Book.mag(g.active) if g.active in Book.GUNS else Line.MAG.get(g.active,"mag9")
	var next="" if remove else ready_mag(g,ammo,kind)
	# Top up the seated magazine unless a better one is available.
	if not remove and p.mag and (not next or stock(g,ammo,next)<=p.rounds):next=p.mag
	if next!=p.mag:
		var loaded=stock(g,ammo,next) if next else 0
		if p.mag:
			g.slots[p.mag]=g.slots[next] if next else g.bag_slot()
			if p.rounds:ammo[2].packs[p.mag]=p.rounds
		if next:spend(g,ammo,next)
		p.mag=next;p.rounds=loaded
	if not remove:
		var box=Book.box(g.active) if g.active in Book.GUNS else Line.CASE.get(g.active,"ammo9")
		p.rounds+=take_rounds(g,ammo,box,capacity(kind)-p.rounds)

func shotgun(g,ammo,i,remove):
	var a=state(g,ammo,i)
	# Return real, unfired shells to this gun's loops, never recreate a box.
	# The legacy Romero's original 13 cartridges remain a separate pool.
	if a.rounds and (remove or a.kind!=a.choice):
		if i==1 and a.builtin:a.reserve+=1
		else:a.loose[a.kind]=a.loose.get(a.kind,0)+a.rounds
		a.rounds=0
	if i==1:a.builtin=false
	if remove:return
	a.kind=a.choice
	if i==1 and a.kind=="buck12" and a.reserve:
		a.reserve-=1;a.builtin=true;a.rounds=1
		return
	var cap=Book.feed(g.active)[1] if g.active in Book.MIXED else 1 if i==1 else 2
	var from_loops=mini(cap-a.rounds,a.loose.get(a.kind,0))
	if from_loops:
		a.loose[a.kind]-=from_loops
		a.rounds+=from_loops
	a.rounds+=take_rounds(g,ammo,a.kind,cap-a.rounds)

func commit(g,ammo,i,remove):
	# Revalidate at animation end before mutating any slots or counters.
	var reason=check(g,ammo,i,remove)
	if reason:g.notify(reason);return false
	var a=state(g,ammo,i)
	if g.active in Book.MIXED:
		# This single removable drum retains its actual shell type when out.
		if Book.mag(g.active):
			if remove:
				pistol(g,ammo,true)
				return true
			if not a.mag:
				var drum=ready_mag(g,ammo,Book.mag(g.active))
				a.rounds=stock(g,ammo,drum)
				a.mag=drum
				spend(g,ammo,drum)
				if a.rounds and a.kind!=a.choice and not shells(g,ammo,i):return true
		shotgun(g,ammo,i,remove)
	elif g.active in Book.GUNS and not Book.mag(g.active):
		# Integral actions keep withdrawn rounds with the weapon.
		if remove:
			a.reserve+=a.rounds
			a.rounds=0
		else:
			a.rounds+=a.reserve
			a.reserve=0
			a.rounds+=take_rounds(g,ammo,Book.box(g.active),Book.feed(g.active)[1]-a.rounds)
	elif g.active in Book.GUNS or g.active in Line.RIG or i==2:pistol(g,ammo,remove)
	elif i==0:
		var next=-1 if remove else a.mags.find(a.mags.max())
		if a.loaded:a.mags.append(a.rounds)
		a.loaded=next>=0
		a.rounds=a.mags.pop_at(next) if a.loaded else 0
	else:shotgun(g,ammo,i,remove)
	return true

func natural(n,limit):
	return typeof(n) in [TYPE_INT,TYPE_FLOAT] and is_finite(n) and n>=0 and n<=limit and floor(n)==n

func valid_extras(g,data,p,slots):
	if not p.has("extra"):return not data.has("shelves")
	if not p.extra is Dictionary or p.extra.size()!=EXTRA.size():return false
	var taken=[p.mag,p.get("duty",{}).get("mag","")]
	for id in EXTRA:
		var a=p.extra.get(id)
		var kind=EXTRA[id]
		if not a is Dictionary or not natural(a.get("rounds"),[30,1,15,2][kind]):return false
		if kind==2:
			if not a.get("mag") is String:return false
			if not a.mag:
				if a.rounds:return false
			else:
				if a.mag in taken or type_of(g,a.mag)!="mag9" or slots.get(a.mag)!="used":return false
				taken.append(a.mag)
			continue
		if a.get("kind") not in SHELLS or a.get("choice") not in SHELLS or not a.get("loose") is Dictionary:return false
		# A physical reserve exists only on the original single-shot.
		if kind==1 and (not natural(a.get("reserve"),0) or not a.get("builtin") is bool or a.builtin):return false
		var cap=1 if kind==1 else 2
		for key in a.loose:
			if key not in SHELLS or not natural(a.loose[key],cap):return false
			if key==a.kind and a.loose[key]+a.rounds>cap:return false
	return true

func valid_rack(g,p,slots):
	var taken={}
	for cells in [[p,p.get("duty",{})],p.get("precision",{}).values(),p.get("extra",{}).values()]:
		for a in cells:
			if not a.get("mag",""):continue
			if a.mag in taken:return false
			taken[a.mag]=true
	if p.has("rack"):
		if not p.rack is Dictionary or p.rack.size()!=Book.GUNS.size():return false
		for id in Book.GUNS:
			var a=p.rack.get(id)
			var cap=Book.feed(id)[1]
			var clip=Book.mag(id)
			if not a is Dictionary or not natural(a.get("rounds"),cap) or not a.get("mag") is String:return false
			if clip:
				if a.mag:
					if a.mag in taken or slots.get(a.mag)!="used" or type_of(g,a.mag)!=clip:return false
					taken[a.mag]=true
				elif a.rounds:return false
			elif a.mag or not natural(a.get("reserve"),0 if id in Book.MIXED else cap-a.rounds):return false
			if id in Book.MIXED:
				if a.get("kind") not in SHELLS or a.get("choice") not in SHELLS or not a.get("loose") is Dictionary:return false
				for k in a.loose:
					if k not in SHELLS or not natural(a.loose[k],cap):return false
					var count=a.rounds+p.packs.get(id+"_clip",0)
					if k==a.kind and a.loose[k]+count>cap:return false
		for id in slots:
			if slots[id]=="used" and is_clip(type_of(g,id)) and id not in taken and id.begins_with("ns_"):return false
	for id in Line.MAG.values():
		if slots.get(id)=="used" and id not in taken and p.has("precision"):return false
	return true

func valid(g,data):
	if data.has("fireline") and not is_same(data.fireline,true):return false
	if not data.has("guns"):return not data.has("shelves") and not data.has("fireline")
	var row=data.guns
	if not row is Array or row.size() not in [2,4]:return false
	for i in row.size():
		if not row[i] is Dictionary or not natural(row[i].get("rounds"),[30,1,15,2][i]):return false
	var m=row[0];var s=row[1]
	if not m.get("loaded") is bool or not m.get("mags") is Array or m.mags.size()!=(2 if m.loaded else 3):return false
	for n in m.mags:
		if not natural(n,30):return false
	if not m.loaded and m.rounds or not natural(s.get("reserve"),13):return false
	if row.size()==2:return not data.has("fireline") and not data.has("stockroom") and s.reserve+s.rounds<=13
	if not s.get("builtin") is bool or s.reserve+int(s.builtin)>13:return false
	if s.builtin and (not s.rounds or s.get("kind")!="buck12"):return false
	for i in [1,3]:
		var a=row[i]
		if a.get("kind") not in SHELLS or a.get("choice") not in SHELLS or not a.get("loose") is Dictionary:return false
		for key in a.loose:
			var cap=1 if i==1 else 2
			if key not in SHELLS or not natural(a.loose[key],cap):return false
			if key==a.kind and a.loose[key]+a.rounds>cap:return false
	var p=row[2]
	if not p.get("mag") is String or not p.get("packs") is Dictionary:return false
	if not p.mag and p.rounds:return false
	var slots=data.get("items",g.slots)
	if not slots is Dictionary:return false
	if p.mag and (type_of(g,p.mag)!="mag9" or slots.get(p.mag)!="used"):return false
	if p.has("duty"):
		var second=p.duty
		if not second is Dictionary or not second.get("mag") is String or not natural(second.get("rounds"),15):return false
		if not second.mag and second.rounds:return false
		if second.mag and (second.mag==p.mag or type_of(g,second.mag)!="mag9" or slots.get(second.mag)!="used"):return false
	elif data.get("port") is Dictionary and data.port.has("garage"):return false
	if not valid_extras(g,data,p,slots):return false
	if p.has("precision")!=data.has("fireline"):return false
	if p.has("precision"):
		if not p.precision is Dictionary or p.precision.size()!=Line.RIG.size():return false
		for key in Line.RIG:
			var a=p.precision.get(key)
			var kind=Line.MAG[key]
			if not a is Dictionary or not natural(a.get("rounds"),SIZE[kind]) or not a.get("mag") is String:return false
			if a.mag:
				if type_of(g,a.mag)!=kind or slots.get(a.mag)!="used":return false
			elif a.rounds:return false
	for id in p.packs:
		var kind=type_of(g,id)
		if not kind or slots.get(id,"used")=="used" or not natural(p.packs[id],capacity(kind)) or p.packs[id]==0:return false
	return valid_rack(g,p,slots)

func restore(d):
	var row=d.get("guns",DEFAULT).duplicate(true)
	if row.size()==2:
		var old=row[1]
		row[1]=DEFAULT[1].duplicate(true)
		row[1].rounds=old.rounds;row[1].reserve=old.reserve;row[1].builtin=old.rounds>0
		row.append(DEFAULT[2].duplicate(true));row.append(DEFAULT[3].duplicate(true))
	if not row[2].has("duty"):row[2].duty=DEFAULT[2].duty.duplicate()
	row[2].duty.rounds=int(row[2].duty.rounds)
	if not row[2].has("extra"):row[2].extra=blank_units()
	if not row[2].has("precision"):row[2].precision=Line.clear_chambers()
	if not row[2].has("rack"):row[2].rack=Book.new_chambers()
	for a in row[2].rack.values():
		a.rounds=int(a.rounds)
		if a.has("reserve"):a.reserve=int(a.reserve)
		for k in a.get("loose",{}):a.loose[k]=int(a.loose[k])
	for a in row[2].precision.values():a.rounds=int(a.rounds)
	for a in row[2].extra.values():
		a.rounds=int(a.rounds)
		if a.has("reserve"):a.reserve=int(a.reserve)
		for k in a.get("loose",{}):a.loose[k]=int(a.loose[k])
	for a in row:a.rounds=int(a.rounds)
	row[1].reserve=int(row[1].reserve)
	row[0].mags=row[0].mags.map(func(n):return int(n))
	for table in [row[2].packs,row[1].loose,row[3].loose]:
		for id in table:table[id]=int(table[id])
	return row
