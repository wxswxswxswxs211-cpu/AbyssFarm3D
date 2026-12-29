extends RefCounted
const PLAN=preload("res://coast_plan.gd")
const TARGET=Vector3(0,1.39,5.049)
var store=preload("res://forecourt_stock.gd").new()
var limits={}
var litres={}
var reserves={}
var defaults={}

func setup(g):
	store.setup(g)
	for index in PLAN.SITES.size():
		var row=PLAN.SITES[index]
		if row[1]!="fuel":continue
		var id="petrol_"+str(index)
		var cap=1 if index%2 else 2
		var base=Vector3(row[2],PLAN.height(row[2],row[3]),row[3])
		var p=base+Vector3(.087,.213,5.448)
		g.kit.add(id,str(cap)+" L 汽油壶","jug_"+str(cap),.245 if cap==1 else .317,"world",p)
		limits[id]=cap;litres[id]=0;defaults[id]=p
		reserves[str(index)]=3+index*7%5

func model(g,id,parent,p,h):
	var key="jug_"+str(limits[id])
	var model_=preload("res://service_stock.gd").sample(g.zone,key)
	parent.add_child(model_)
	model_.position=p
	model_.scale=Vector3.ONE*(h/(.245 if limits[id]==1 else .317))
	return model_

func focus(g):
	for idx in g.region.landmarks:
		if not reserves.has(str(idx)):continue
		var target=g.region.landmarks[idx].position+TARGET
		if g.eye().distance_squared_to(target)>4.:continue
		if -g.cam.global_basis.z.dot(g.cam.position.direction_to(target))<.868:continue
		if g.cast(g.eye(),target).is_empty():return "pump:"+str(idx)
	return ""

# Remember both the measure and the particular vessel until hand contact.
# This is never saved. Interrupting or moving the vessel cancels the pour.
var portion=false
var vessel=""

func begin(id,half):
	vessel=id
	portion=half

func end():
	portion=false
	vessel=""

func chosen(g):
	if g.active in litres and g.owns(g.active):return g.active
	for id in litres:
		if g.owns(id) and litres[id]<limits[id]:return id
	return ""

static func volume(v):
	if v>0. and v<.001:return "<0.001 L"
	return String.num(v,3)+" L"

static func measure(stock,space,half):
	return maxf(0.,minf(minf(stock,space),.5 if half else 2.))

func hint(g,token):
	var left=reserves[token.get_slice(":",1)]
	if left<=0:return "加油机已空"
	var id=chosen(g)
	if not id:return "从泵座拾取油壶    余油 "+volume(left)
	if litres[id]>=limits[id]:return "油壶已满    余油 "+volume(left)
	var full=measure(left,limits[id]-litres[id],false)
	return "F  加注 "+volume(full)+("    Ctrl+F  半升" if full>.5 else "")+"    泵内 "+volume(left)

func fill(g,token):
	if token!=focus(g):return
	var key=token.get_slice(":",1)
	var id=chosen(g)
	if g.lock=="reach" and id!=vessel:return
	if not id or reserves[key]<=0. or litres[id]>=limits[id]:
		g.notify(hint(g,token))
		return
	var qty=measure(reserves[key],limits[id]-litres[id],portion)
	reserves[key]-=qty;litres[id]+=qty
	g.burden.update(g)
	g.notify("壶内 "+volume(litres[id])+"    站内剩余 "+volume(reserves[key]))

func record():
	# Keep whole-litre v4 records readable by the older checks.
	var data={"reserves":{},"litres":{}}
	for key in ["reserves","litres"]:
		var values=reserves if key=="reserves" else litres
		for id in values:
			var q=values[id]
			if floorf(q)==q:data[key][id]=int(q)
			else:
				data[key][id]=q
				data.meter=2
	return data

func valid(d):
	if d.version==3:return not d.has("fuel")
	if not d.get("scene") is Dictionary or not d.scene.get("drops") is Dictionary:return false
	var drops=d.scene.drops
	if not d.has("fuel"):
		for id in litres:
			if id in d.items or id in drops:return false
		for id in litres:
			var p=defaults[id]
			d.items[id]="world";drops[id]=[p.x,p.y,p.z]
		return true
	var f=d.fuel
	if not f is Dictionary or not f.get("reserves") is Dictionary or not f.get("litres") is Dictionary:return false
	if f.has("meter") and (not amount(f.meter,2) or f.meter!=2):return false
	if f.litres.size()!=litres.size() or f.reserves.size()!=reserves.size():return false
	for id in litres:
		if not amount(f.litres.get(id),limits[id],f.has("meter")) or not d.items.has(id):return false
		if (d.items[id]=="world")!=drops.has(id):return false
	for k in reserves:
		if not amount(f.reserves.get(k),3+int(k)*7%5,f.has("meter")):return false
	return true

static func amount(v,bound,metered=false):
	return typeof(v) in [TYPE_INT,TYPE_FLOAT] and is_finite(v) and v>=0 and v<=bound and (metered or floorf(v)==v)

func restore(d):
	end()
	for k in reserves:reserves[k]=d.fuel.reserves[k] if d.has("fuel") and d.version==4 else 3+int(k)*7%5
	for id in litres:litres[id]=d.fuel.litres[id] if d.has("fuel") and d.version==4 else 0
