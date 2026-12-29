extends RefCounted
# Clothing is part of the resident until a successful transfer. A catalog
# entry has no Node, physics, save row, wetness tick or inventory slot.
const Gear=preload("res://issued_kit.gd")
const Fit=preload("res://fever_fit.gd")
const Body=preload("res://fever_body.gd")
const Kind=preload("res://infected.gd")
const W=Gear.W
const Street=preload("res://city_thread.gd")
const HATS={W.PATROL:"警用大檐帽",W.SOLDIER:"军用头盔",W.CHEF:"厨师高帽",W.TOURIST:"徒步遮阳帽"}
const TOPS=["市民外套","诊所上衣","巡警夹克","消防服","检修外套","餐厅制服","急救夹克","病号服","林地作战服","徒步夹克","厨师服与围裙"]
const BOTTOMS=["旧牛仔裤","医护长裤","警用长裤","消防长裤","工装长裤","餐厅长裤","急救长裤","病号裤","林地作战裤","徒步长裤","厨师长裤"]
const PREFIX="wear_"
var sets={}
var catalog={}
# Shared physical profiles, independent wear. Keys appear only after transfer.
const SHELLS={"patrol":"ng_police","plates":"ng_plate","kevlar":"ng_mich"}
var shells={}
var stripped={}
var issued={}
var game

func register(id,bit,name_,slot,form,h,mass,unit="",shell=-1):
	var token=PREFIX+id+"_"+str(bit)
	var row=sets[id]
	row.keys_by_bit[bit]=token
	row.available|=bit
	catalog[token]={"id":id,"bit":bit,"name":name_,"slot":slot,"form":form,"height":h,"weight":mass,
		"job":row.job,"avenue":row.avenue,"hue":row.hue,"dye":row.dye,"unit":unit,"shell":shell}
	return token

func build(g,places):
	game=g
	for id in places:
		var k=places[id]
		var job=Gear.Duty.job(id,Body.OUTFITS.get(id,W.STREET))
		var suit=Fit.cut_for(id,k,job)
		var outer=suit!="summer"
		var uniform=job in [W.PATROL,W.SOLDIER]
		var military=job==W.SOLDIER
		var hue=float((hash("saltmarsh/"+id+str(k))>>10)%1024)/1024.
		var avenue=Street.style(id,k,job)
		sets[id]={"job":job,"avenue":avenue,"hue":hue,"dye":Body.tint(id,k,job),"available":0,"keys_by_bit":{}}
		if uniform:
			register(id,Gear.PLATE,"军用防弹衣" if military else "警用防弹衣","vest","ruck",.423,7.8 if military else 3.6,Gear.LOAD[job],0)
		if job in HATS:
			register(id,Gear.HEAD,HATS[job],"head","watchcap",.191 if military else .217 if job==W.CHEF else .112,1.37 if military else .16,Gear.HEADGEAR[job],1 if military else -1)
		if job==W.TOURIST:
			register(id,Gear.PACK,"徒步背包","pack","ruck",.492,.94,"daypack")
		var top="棉布短衫" if job==W.STREET and not outer else TOPS[job]
		var bottom=BOTTOMS[job]
		if avenue>=0:
			top=Street.LOOKS[avenue][0]
			bottom=Street.LOOKS[avenue][1]
		register(id,Gear.COAT,top,"top","fold_green" if outer else "fold_blue",.108,.96 if outer else .32,"bib" if job==W.CHEF else "")
		register(id,Gear.LEGS,bottom,"legs","fold_pants",.112,.42 if avenue>=0 else .68)
		var boots=avenue>=0 or uniform or job in [W.RESCUE,W.SHOP,W.CHEF]
		register(id,Gear.SHOES,"作战靴" if military else "巡警皮靴" if uniform else "系带短靴" if avenue>=0 else "工作靴" if boots else "运动鞋","feet","boots" if boots else "sneakers",.171 if boots else .126,1.5 if boots else .68)
		if outer and (uniform or job in [W.RESCUE,W.SHOP]):
			register(id,Gear.HANDS,"战术手套" if military else "防护手套","hands","mitts",.095,.16)

static func wear_mask(cuts):
	# A matching pair needs both limbs. Trousers remain as a salvageable
	# garment even if a shin has been lost.
	return (Gear.HANDS if cuts&3 else 0)|(Gear.SHOES if cuts&12 else 0)

func remaining(id):
	var loot=game.encounter.remains
	if id not in sets or id not in loot.marks:return []
	var actor=loot.subject(id)
	if actor==null:return []
	var absent=stripped.get(id,0)|wear_mask(actor.cuts)
	var found=[]
	for bit in sets[id].keys_by_bit:
		if not absent&bit:found.append(sets[id].keys_by_bit[bit])
	return found

func condition(row):
	if row.shell<0:return -1
	return game.encounter.remains.protection.pair(row.id,row.job)[row.shell]

func label(key):
	var row=catalog[key]
	var n=condition(row)
	if n<0:return row.name+(" · 损毁" if game.upkeep.dead(key) else "")
	return row.name+"  "+(str(n)+"%" if n else "已损坏")

func accepts(key,destination):
	var row=catalog[key]
	if key in issued:return false
	if destination=="":return game.bag_slot()!=""
	if destination in game.slots.values():return false
	if destination in game.kit.WORN:return row.slot==destination
	return game.kit.allowed(key,destination)

func materialize(key):
	if key in issued:return
	var row=catalog[key]
	var g=game
	g.kit.add(key,row.name,row.form,row.height,"used",Vector3.ZERO,row.slot)
	g.upkeep.acquire(key,row)
	if row.slot in ["top","legs"]:g.kit.cloths.append(key)
	var prop=g.item(key,g.zone,Vector3.ZERO,row.height)
	prop.hide()
	g.drops[key]=prop
	issued[key]=true
	if row.shell>=0:shells[key]=SHELLS[row.unit]

func claim(key,destination):
	if not accepts(key,destination):return false
	var row=catalog[key]
	var loot=game.encounter.remains
	if loot.selected!=row.id or key not in remaining(row.id):return false
	var actor=loot.subject(row.id)
	if not destination:destination=game.bag_slot()
	materialize(key)
	stripped[row.id]=stripped.get(row.id,0)|row.bit
	game.slots[key]=destination
	actor.fit.gear.apply(actor.fit,stripped[row.id])
	game.goals[1]=true
	game.refresh()
	game.notify(("换上了 " if destination==row.slot else "收起了 ")+label(key))
	return true

# Save only the transfers. No copy of the original object is made when it
# is equipped, left in a car, dropped, or cut up into strips.
func save_into(data):
	if not stripped.is_empty():data.stripped=stripped.duplicate()

func valid(data,places):
	var taken=data.get("stripped",{})
	if not taken is Dictionary or taken.size()>places.size():return false
	for id in taken:
		if id not in sets or id not in data.get("fallen",{}):return false
		var n=taken[id]
		if typeof(n) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(n) or floor(n)!=n or n<1 or n>127:return false
		var cuts=int(data.get("cuts",{}).get(id,0))|Kind.INNATE[places[id]]
		if int(n)&(~int(sets[id].available)|wear_mask(cuts)):return false
	return true

func consistent(d):
	var drops=d.scene.drops
	var wet=d.clothes.get("wet",{})
	var soles=d.clothes.get("soles",{})
	if not wet is Dictionary or not soles is Dictionary:return false
	var taken=d.get("infected",{}).get("stripped",{})
	if not taken is Dictionary:return false
	var expected={}
	for id in taken:
		if id not in sets:return false
		for bit in sets[id].keys_by_bit:
			if not int(taken[id])&bit:continue
			var key=sets[id].keys_by_bit[bit]
			expected[key]=true
			var slot=catalog[key].slot
			if key not in d.items or (d.items[key]=="world")!=(key in drops):return false
			if (slot!="pack")!=(key in wet) or (slot=="feet")!=(key in soles):return false
			if d.items[key]=="used" and slot not in ["top","legs","feet"]:return false
	for group in [d.items,drops,wet,soles]:
		for key in group:
			if key is String and key.begins_with(PREFIX) and not expected.has(key):return false
	return true

func sync_items(items):
	# Only run after the whole save passes validation. Switching to a save
	# without these clothes must not leave ghost slots in the live scene.
	var g=game
	for key in issued.keys():
		if key in items:continue
		g.drops[key].free()
		g.drops.erase(key);g.WORLD.erase(key);g.kit.storage.erase(key)
		g.kit.home.erase(key);g.kit.cloths.erase(key);g.kit.wet.erase(key);g.kit.soles.erase(key)
		g.upkeep.retire(key)
		issued.erase(key);shells.erase(key)
	for key in items:
		if key in catalog:materialize(key)

func restore(data):
	stripped.clear()
	for key in data.get("stripped",{}):stripped[key]=int(data.stripped[key])
	for token in issued:
		if catalog[token].shell>=0:update_finish(game.drops[token],catalog[token])

# Issued and loose armour both point at the original resident's record.
# Player and pickup also receive the same visual state on a reload.
func scuff(key,remaining:float):
	var row=catalog[key]
	var armor=game.encounter.remains.protection
	var pair=armor.pair(row.id,row.job)
	pair[row.shell]=clampi(roundi(remaining),0,100)
	armor.wear[row.id]=pair
	for item in [game.drops.get(key),game.rig.get_node_or_null("Salvage_"+row.slot) if game.slots[key]==row.slot else null]:
		if is_instance_valid(item):update_finish(item,row)

func rethread(key):
	var row=catalog[key]
	if row.shell>=0 or not row.unit:return
	var g=game
	for item in [g.drops.get(key),g.rig.get_node_or_null("Salvage_"+row.slot) if g.slots.get(key)==row.slot else null,g.pov_prop if g.active==key else null,g.hand_prop if g.active==key else null]:
		if is_instance_valid(item):update_finish(item,row)

func update_finish(item,row):
	var mat=item.material_override if item is MeshInstance3D else item.get_child(0).material_override
	var n=1.
	if row.shell>=0:n=clampf(condition(row)*.01,.0,1.)
	else:n=1.-game.FinishAge.state(game,sets[row.id].keys_by_bit[row.bit]).x
	mat.set_shader_parameter("integrity",n)

func fit_layer(piece,row):
	Gear.tune(piece.material_override,row.job,row.dye,row.hue,game.female)
	piece.material_override.set_shader_parameter("scavenged",true)
	piece.material_override.set_shader_parameter("weathering",.18+row.hue*.31)
	update_finish(piece,row)

func dress():
	var g=game
	if is_instance_valid(g.legs):
		var item=catalog.get(g.kit.equipped("legs"))
		g.legs.skirt=item.avenue if item else -1
	for slot in ["head","vest","pack","top"]:
		var key=g.kit.equipped(slot)
		var layer=g.rig.get_node_or_null("Salvage_"+slot)
		if key not in catalog or not catalog[key].unit:
			if layer:layer.free()
			continue
		var row=catalog[key]
		var memo=g.encounter.fabrics
		Fit.library(memo,g.female)
		var bank=Gear.shapes(memo,g.female)
		if not layer:layer=Gear.piece(g.rig,g.skin.skin,memo.tailoring[3],"Salvage_"+slot)
		var name_=row.unit+"0"
		layer.mesh=bank.parts[name_]
		fit_layer(layer,row)

# Static view for the ground, hands and inspect mode. Remove the bind arrays,
# center the geometry on the tabletop, and share the immutable result.
func object(key,parent,p,h):
	var row=catalog[key]
	var cache=game.encounter.fabrics
	Fit.library(cache,false)
	if row.avenue>=0:
		var street=preload("res://street_rack.gd").make(cache,row,parent,p,h)
		# Siblings sharing the same slot get engine-generated names.
		street.set_meta(&"laid_out_civilian",true)
		return street
	var unit=row.unit
	var name_="prop_"+unit
	if not cache.has(name_):
		var a=Gear.shapes(cache,false).parts[unit+"0"].surface_get_arrays(0)
		a[Mesh.ARRAY_BONES]=null
		a[Mesh.ARRAY_WEIGHTS]=null
		var mesh=ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
		cache[name_]=mesh
	var root=Node3D.new()
	root.name="Recovered_"+unit
	parent.add_child(root)
	root.position=p
	var m=MeshInstance3D.new()
	root.add_child(m)
	m.mesh=cache[name_]
	m.material_override=ShaderMaterial.new()
	m.material_override.shader=cache.tailoring[3]
	fit_layer(m,row)
	var box=m.mesh.get_aabb()
	var factor=h/box.size.y
	m.scale=Vector3.ONE*factor
	m.position=-(box.get_center()-Vector3.UP*box.size.y*.5)*factor
	return root
