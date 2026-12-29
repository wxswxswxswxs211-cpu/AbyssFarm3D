extends RefCounted
const Art=preload("res://quiet_parts.gd")
const PORT=preload("res://port_layout.gd")
const BAY=preload("res://service_plan.gd")
const PACK=Art.PACK
const PARTS=Art.PARTS
const FIELD="quiet_field"
const Book=preload("res://arsenal_book.gd")
const Line=preload("res://fireline.gd")
const MODELS={"quiet_e":["eagle"],"quiet_a":["awm"],"quiet_b":["barrett"],"quiet_patrol":["pistol"],"quiet_armory":["sling1"],FIELD:["sling1","pistol"]}
var mounts={}
var left={}
var reports={}
var places={}
var zone
var hosts=[]

func fresh():
	var counts={}
	for id in MODELS:counts[id]=PARTS[id][2]
	return {"left":counts,"mounts":{}}

func setup(g,f):
	zone=g.zone
	Art.new().build(zone)
	places={
		"quiet_patrol":PORT.ORIGIN+PORT.local_to_port(PORT.POLICE,Vector3(2.896,.979,-4.923)),
		"quiet_armory":PORT.ORIGIN+PORT.local_to_port(PORT.POLICE,Vector3(.491,.979,-11.122)),
		PACK:BAY.BENCH+Vector3(-1.105,.005,-.161)
	}
	for key in Line.RIG:places[Line.FIT[key]]=f.line.spots[Line.FIT[key]]
	for id in PARTS:
		g.kit.add(id,PARTS[id][0],id,PARTS[id][1],"world" if id in places else "used",places.get(id,Vector3.ZERO))
	restore({})
	# The improvised sleeve retains a rough low-pass signature. The
	# factory attachments have a separate set of close effects and returns in report_space.
	reports[FIELD]=mix_report(f.reports[0],.225)

func mix_report(source:AudioStreamWAV,amount:float):
	var pcm=source.data
	if source.stereo or source.format!=AudioStreamWAV.FORMAT_16_BITS:return source
	var out=AudioStreamWAV.new()
	out.format=source.format;out.mix_rate=source.mix_rate
	var a=0.
	var b=0.
	var n=mini(pcm.size()/2,int(source.mix_rate*.36))
	var data=PackedByteArray()
	data.resize(n*2)
	for i in n:
		var x=pcm.decode_s16(i*2)
		a=lerpf(a,x,amount);b=lerpf(b,a,amount)
		var tail=1.-smoothstep(n*.19,float(n-1),float(i))
		var y=b+(x-b)*(.13 if i<source.mix_rate*.033 else .025)
		data.encode_s16(i*2,clampi(roundi(y*tail),-32768,32767))
	out.data=data
	return out

func compatible(g,id,gun):
	if gun in Book.GUNS and id in MODELS:
		var fit=Book.mount(gun)
		return id==fit or id==FIELD and fit in ["quiet_patrol","quiet_armory"]
	return id in MODELS and gun in g.WORLD and g.WORLD[gun][1] in MODELS[id] and g.guns.is_gun(gun)

func mass(id):
	return PARTS[id][4] if id in PARTS else PARTS[mounts[id]][4] if id in mounts else 0.

func extension(gun):
	return PARTS[mounts[gun]][1]-.006 if gun in mounts else 0.

func label(id):
	if id in mounts:return " · "+PARTS[mounts[id]][5]+" "+str(left[mounts[id]])
	if id in MODELS:return " · %d/%d"%[left[id],PARTS[id][2]]
	return ""

func hint(id):
	if id in mounts:return "手持此枪时按 U 卸下附件，需要一个空格。"
	if id==PACK:return "在汽修台找拆轮扳手。两件收入背包后双击改装包。"
	if id in MODELS:
		var fit={"quiet_armory":"卡宾枪、制式步枪","quiet_patrol":"制式手枪","quiet_a":"长弹步枪","quiet_e":"沙鹰系列","quiet_b":"巴雷特",FIELD:"手枪、轻型步枪"}[id]
		return fit+"  ·  拖到枪上，或手持枪时双击装上。"
	return ""

func combine(g,tool,target):
	if not g.owns(tool) or not g.owns(target) or tool==target:return false
	if target==PACK and g.play.Tools.model(g,tool)=="lug":return craft(g)
	if tool in MODELS and g.guns.is_gun(target):return install(g,tool,target)
	return false

func craft(g):
	if not g.owns(PACK) or g.lock!="" or g.motor.seat>=0:return false
	if not g.motor.garage.WRENCHES.any(func(id):return g.owns(id)):
		g.kit.info("需要拆轮扳手，留意汽修厂的工具台")
		return true
	if not g.kit.replace_one(PACK,FIELD):return false
	g.refresh();g.kit.info("已改装   自制降噪器   /   适用 M4、K9")
	return true

func use(g,id):
	if id==PACK:return craft(g)
	if id not in MODELS:return false
	if not g.guns.is_gun(g.active):
		g.kit.info(hint(id));return true
	return install(g,id,g.active)

func install(g,id,gun):
	if g.upkeep.refused(gun):return true
	if g.lock!="" or g.motor.seat>=0 or not g.owns(id) or not g.owns(gun):return false
	if not compatible(g,id,gun):
		g.kit.info("型号不合   "+hint(id));return true
	if gun in mounts:
		g.kit.info("这把枪已有附件，手持后按 U 卸下");return true
	if g.guns.mode not in ["","draw"]:
		g.kit.info("请先等手中动作结束");return true
	g.guns.stop()
	mounts[gun]=id
	g.consume(id)
	g.kit.info("装上  "+PARTS[id][0]+"   /   剩余 %d 次"%left[id])
	return true

func detach(g):
	var f=g.guns
	var gun=g.active
	if not gun in mounts or f.mode or g.lock!="" or g.motor.seat>=0 or not g.owns(gun):return false
	var dest=g.bag_slot()
	if not dest:
		g.kit.info("请先腾出一个背包格");return false
	f.stop()
	var id=mounts[gun]
	mounts.erase(gun)
	g.slots[id]=dest
	g.refresh();g.kit.info("已收回  "+g.label(id))
	return true

func fired(g,gun):
	# Only called after a round leaves the chamber. The last shot still
	# benefits from the old part, even if the next shot is in this burst.
	var id=mounts.get(gun,"")
	if id:
		left[id]-=1
		if not left[id]:
			mounts.erase(gun)
			refresh(g)
			g.body_shadow.invalidate()
			g.notify(PARTS[id][0]+"耗尽    下次开火恢复原声",1.95)
	return id

func socket(prop,gun):
	if not is_instance_valid(prop):return
	var wanted=mounts.get(gun,"")
	# No search through a skinned tree when no part has ever been fitted.
	if not wanted and not prop.has_meta("quiet_piece"):return
	var active=prop.get_meta("quiet_piece","")
	if wanted==active:return
	var rifle=gun=="sling1"
	var mesh=prop.find_child("Main" if rifle or gun in Line.RIG or gun in Book.GUNS else "Slide",true,false)
	if not mesh:return
	var prev=mesh.get_node_or_null("QuietPart")
	if prev:prev.free()
	if not wanted:
		prop.remove_meta("quiet_piece");return
	var fitting=zone.make_asset(wanted)
	fitting.name="QuietPart"
	mesh.add_child(fitting)
	# Main uses the source asset's centimetre coordinates, even in the
	# posed first-person rig. Slide is authored in native game units.
	fitting.position=Vector3(-5.6797,62.6047,-146.4067) if rifle else Vector3(0,.208,-.055)
	if rifle:fitting.scale=Vector3.ONE*100.
	elif gun in Book.GUNS:fitting.position=Book.muzzle(gun)
	elif gun in Line.RIG:fitting.position=Line.SOCKET[gun]
	prop.set_meta("quiet_piece",wanted)

func refresh(g):
	if g.guns.views.is_empty():return
	if g.active in mounts or g.guns.is_gun(g.active):
		socket(g.hand_prop,g.active);socket(g.pov_prop,g.active)
	for i in g.kit.back.size():
		var key=g.kit.BACK_ITEMS[i]
		if key=="sling1" or key in Line.RIG or key in Book.GUNS:socket(g.kit.back[i],key)
	if hosts.is_empty():
		for gun in g.drops:
			if g.guns.is_gun(gun) and (gun in Book.GUNS or gun in Line.RIG or g.WORLD[gun][1] in ["sling1","pistol"]):hosts.append(gun)
	for gun in hosts:socket(g.drops[gun],gun)

func record():
	return {"left":left.duplicate(),"mounts":mounts.duplicate()}

func adapt(g,d):
	if d.version==3:
		d.quiet=fresh();return true
	if not d.get("scene") is Dictionary or not d.scene.get("drops") is Dictionary:return false
	if not d.has("quiet"):
		# Accept a complete pre-extension save, never silently repair half
		# of a modern attachment record or overwrite the existing file.
		for id in PARTS:
			if id in d.items or id in d.scene.drops:return false
		for id in PARTS:
			d.items[id]="world" if id in places else "used"
			if id in places:
				var p=places[id];d.scene.drops[id]=[p.x,p.y,p.z]
		d.quiet=fresh()
	var q=d.quiet
	if not q is Dictionary or not q.get("mounts") is Dictionary or not q.get("left") is Dictionary:return false
	if not d.has("fireline") and q.left.size()==3:
		for k in Line.FIT.values():
			if k in d.items or k in d.scene.drops or k in q.left:return false
			q.left[k]=PARTS[k][2]
			d.items[k]="world"
			var p=places[k]
			d.scene.drops[k]=[p.x,p.y,p.z]
	if q.left.size()!=MODELS.size() or q.mounts.size()>MODELS.size():return false
	var seen={}
	for gun in q.mounts:
		var id=q.mounts[gun]
		if not id is String or not compatible(g,id,gun) or seen.has(id):return false
		if d.items.get(gun,"used")=="used" or d.items.get(id)!="used":return false
		seen[id]=true
	for id in PARTS:
		if not d.items.get(id) is String or ((d.items[id]=="world")!=d.scene.drops.has(id)):return false
		if id==PACK:continue
		var n=q.left.get(id)
		if typeof(n) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(n) or n<0 or n>PARTS[id][2] or floorf(n)!=n:return false
		var waiting=id==FIELD and d.items[PACK]!="used"
		if waiting and (n!=PARTS[id][2] or id in seen):return false
		if (d.items[id]=="used")!=(n==0 or id in seen or waiting):return false
		if n==0 and id in seen:return false
	return true

func restore(d):
	var q=d.get("quiet",fresh())
	mounts=q.mounts.duplicate()
	for id in MODELS:left[id]=int(q.left[id])
