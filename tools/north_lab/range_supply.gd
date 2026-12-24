extends RefCounted
# A loaded pistol keeps the actual magazine's item ID until it is removed.
# Only partial boxes need an entry in packs. Empty boxes become spent loot.
const DEFAULT=[
	{"rounds":30,"mags":[30,30],"loaded":true},
	{"rounds":1,"reserve":12,"builtin":true,"kind":"buck12","choice":"buck12","loose":{}},
	{"rounds":0,"mag":"","packs":{}},
	{"rounds":0,"kind":"buck12","choice":"buck12","loose":{}}
]
const SIZE={"mag9":15,"ammo9":24,"buck12":6,"slug12":6,"bird12":6}
const TITLES={"buck12":"鹿弹","slug12":"独头弹","bird12":"鸟弹"}
const SHELLS=["buck12","slug12","bird12"]
const SHOTS={
	"rifle":{"count":1,"damage":39,"cone":0.,"speed":159.,"power":2},
	"pistol":{"count":1,"damage":28,"cone":0.,"speed":121.,"power":2},
	"buck12":{"count":6,"damage":15,"cone":.021,"speed":110.,"power":1},
	"slug12":{"count":1,"damage":86,"cone":0.,"speed":139.,"power":4},
	"bird12":{"count":14,"damage":6,"cone":.053,"speed":98.,"power":1}
}

static func next_kind(kind):
	return SHELLS[(SHELLS.find(kind)+1)%SHELLS.size()]

func type_of(g,id):
	if not id is String or id not in g.WORLD:return ""
	var kind=g.WORLD[id][1]
	return kind if kind in SIZE else ""

func stock(g,ammo,id):
	var kind=type_of(g,id)
	if kind=="":return -1
	var handgun=ammo[2]
	if id==handgun.mag:return handgun.rounds
	if g.slots.get(id)=="used":return 0
	return handgun.packs.get(id,0 if kind=="mag9" else SIZE[kind])

func available(g,ammo,kind):
	var count=0
	for id in g.slots:
		if g.owns(id) and type_of(g,id)==kind:count+=stock(g,ammo,id)
	return count

func ready_mag(g,ammo):
	var best=""
	var n=-1
	for id in g.slots:
		if not g.owns(id) or type_of(g,id)!="mag9":continue
		if stock(g,ammo,id)>n:
			best=id;n=stock(g,ammo,id)
	return best

func shells(g,ammo,i):
	var a=ammo[i]
	var count=available(g,ammo,a.choice)+a.loose.get(a.choice,0)
	if i==1 and a.choice=="buck12":count+=a.reserve
	return count

func hud(g,ammo,i):
	var a=ammo[i]
	if i==0:return " · ".join(a.mags.map(func(n):return str(n)))
	if i==2:
		if not a.mag and not ready_mag(g,ammo):return "缺弹匣"
		return str(available(g,ammo,"ammo9")+available(g,ammo,"mag9"))+"  9mm"
	var text=TITLES[a.choice]+" "+str(shells(g,ammo,i))
	if a.rounds and a.kind!=a.choice:text=TITLES[a.kind]+"  >  "+text
	return text

func check(g,ammo,i,remove):
	var a=ammo[i]
	if remove:
		if i==0 and not a.loaded or i==2 and not a.mag or i in [1,3] and not a.rounds:return "已卸空"
		if i==2 and not g.bag_slot():return "请留一格收回弹匣"
	elif i==0:
		if a.rounds>=30 or a.mags.is_empty() or a.mags.max()<=0:return "没有可更换的弹匣，或当前已满"
	elif i==2:
		var best=ready_mag(g,ammo)
		if not best and not a.mag:return "需要 9mm 手枪弹匣"
		if a.rounds>=SIZE.mag9:return "手枪弹匣已满"
		if (not best or stock(g,ammo,best)<=a.rounds) and not available(g,ammo,"ammo9"):return "需要 9mm 手枪弹"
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
	var p=ammo[2]
	var next="" if remove else ready_mag(g,ammo)
	# Top up the seated magazine unless a better one is available.
	if not remove and p.mag and (not next or stock(g,ammo,next)<=p.rounds):next=p.mag
	if next!=p.mag:
		var loaded=stock(g,ammo,next) if next else 0
		if p.mag:
			g.slots[p.mag]=g.slots[next] if next else g.bag_slot()
			if p.rounds:p.packs[p.mag]=p.rounds
		if next:spend(g,ammo,next)
		p.mag=next;p.rounds=loaded
	if not remove:p.rounds+=take_rounds(g,ammo,"ammo9",SIZE.mag9-p.rounds)

func shotgun(g,ammo,i,remove):
	var a=ammo[i]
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
	var cap=1 if i==1 else 2
	var from_loops=mini(cap-a.rounds,a.loose.get(a.kind,0))
	if from_loops:
		a.loose[a.kind]-=from_loops
		a.rounds+=from_loops
	a.rounds+=take_rounds(g,ammo,a.kind,cap-a.rounds)

func commit(g,ammo,i,remove):
	# Revalidate at animation end before mutating any slots or counters.
	var reason=check(g,ammo,i,remove)
	if reason:g.notify(reason);return false
	var a=ammo[i]
	if i==0:
		var next=-1 if remove else a.mags.find(a.mags.max())
		if a.loaded:a.mags.append(a.rounds)
		a.loaded=next>=0
		a.rounds=a.mags.pop_at(next) if a.loaded else 0
	elif i==2:pistol(g,ammo,remove)
	else:shotgun(g,ammo,i,remove)
	return true

func natural(n,limit):
	return typeof(n) in [TYPE_INT,TYPE_FLOAT] and is_finite(n) and n>=0 and n<=limit and floor(n)==n

func valid(g,data):
	if not data.has("guns"):return true
	var row=data.guns
	if not row is Array or row.size() not in [2,4]:return false
	for i in row.size():
		if not row[i] is Dictionary or not natural(row[i].get("rounds"),[30,1,15,2][i]):return false
	var m=row[0];var s=row[1]
	if not m.get("loaded") is bool or not m.get("mags") is Array or m.mags.size()!=(2 if m.loaded else 3):return false
	for n in m.mags:
		if not natural(n,30):return false
	if not m.loaded and m.rounds or not natural(s.get("reserve"),13):return false
	if row.size()==2:return s.reserve+s.rounds<=13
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
	for id in p.packs:
		var kind=type_of(g,id)
		if not kind or slots.get(id,"used")=="used" or not natural(p.packs[id],SIZE[kind]) or p.packs[id]==0:return false
	return true

func restore(d):
	var row=d.get("guns",DEFAULT).duplicate(true)
	if row.size()==2:
		var old=row[1]
		row[1]=DEFAULT[1].duplicate(true)
		row[1].rounds=old.rounds;row[1].reserve=old.reserve;row[1].builtin=old.rounds>0
		row.append(DEFAULT[2].duplicate(true));row.append(DEFAULT[3].duplicate(true))
	for a in row:a.rounds=int(a.rounds)
	row[1].reserve=int(row[1].reserve)
	row[0].mags=row[0].mags.map(func(n):return int(n))
	for table in [row[2].packs,row[1].loose,row[3].loose]:
		for id in table:table[id]=int(table[id])
	return row
