extends RefCounted
# One ledger per play session. Products share one mesh, but do not share
# wear or moisture. All scores are gameplay values for the North Shore.
const Shelf=preload("res://guard_shelf.gd")
const Fit=preload("res://guard_fit.gd")
const PORT=preload("res://port_layout.gd")
const AIR=preload("res://wayside.gd")
const WEST=preload("res://west_layout.gd")
# caption, display height, dry kg, socket, warmth, contact, shot capacity, durability
const GUARDS={
	"ng_mich":["高切防弹头盔",.181,1.43,"head",.15,.69,61.,142.],
	"ng_steel":["军用钢盔",.186,1.31,"head",.08,.54,37.,108.],
	"ng_riot":["警用防暴盔",.275,1.74,"head",.16,.65,28.,117.],
	"ng_cross":["越野摩托头盔",.273,1.29,"head",.21,.54,14.,86.],
	"ng_fire":["消防救援盔",.322,1.39,"head",.18,.48,16.,94.],
	"ng_plate":["军用插板防弹衣",.478,7.32,"vest",.22,.74,93.,213.],
	"ng_police":["警用防弹衣",.511,3.64,"vest",.16,.56,49.,139.],
	"ng_press":["记者防弹背心",.504,4.19,"vest",.19,.52,55.,142.]
}
const SITES={
	"ng_patrol":["ng_police",PORT.ORIGIN+PORT.DOORS[PORT.POLICE]+Vector3(-3.29,.979,5.047)],
	"ng_riot_duty":["ng_riot",PORT.ORIGIN+PORT.DOORS[PORT.POLICE]+Vector3(-4.073,.979,5.077)],
	"ng_steel_duty":["ng_steel",PORT.ORIGIN+PORT.DOORS[PORT.POLICE]+Vector3(-6.117,.979,8.523)],
	"ng_fire_desk":["ng_fire",PORT.ORIGIN+PORT.DOORS[PORT.FIRE]+Vector3(-1.166,.979,10.946)],
	"ng_press_records":["ng_press",WEST.A+Vector3(68.528,2.151,-76.057)],
	"ng_mich_hangar":["ng_mich",AIR.Base.BASE+Vector3(-145.97,1.339,-.16)],
	"ng_plate_hangar":["ng_plate",AIR.Base.BASE+Vector3(-158.04,1.128,-.14)],
	"ng_cross_apron":["ng_cross",AIR.SHOP+Vector3(1.013,0.,-.214)],
	"ng_steel_apron":["ng_steel",AIR.SHOP+Vector3(-1.051,0.,-.155)],
	"ng_plate_lock":["ng_plate",PORT.ORIGIN+PORT.DOORS[PORT.POLICE]+Vector3(-7.538,.978,13.11)],
	"ng_mich_lock":["ng_mich",PORT.ORIGIN+PORT.DOORS[PORT.POLICE]+Vector3(-5.44,.978,13.11)],
	"ng_plate_camp":["ng_plate",Vector3(11.445,.518,-.986),0],
	"ng_mich_camp":["ng_mich",Vector3(17.195,.848,-4.216),0],
	"ng_steel_camp":["ng_steel",Vector3(22.555,.518,-4.02),0],
	"ng_steel_store":["ng_steel",Vector3(-3.665,.754,8.031),3],
	"ng_cross_shop":["ng_cross",Vector3(-130.63,.944,-198.477)]
}
const STRIKE={"arrow":14.,"signal":5.,"rim":17.,"bird":6.,"buck":15.,"side":35.,"wheel":41.,"short":32.,"heavy":61.,"slug":58.,"rifle":83.,"long":92.,"scope":119.,"heavy_scope":172.}
var stock={}
var condition={}
var prisms={}
var visor_up=false
var lift=.0
func setup(g):
	Shelf.new().build(g.zone)
	for id in SITES:
		var site=SITES[id]
		var key=site[0]
		var p=GUARDS[key]
		stock[id]=key
		condition[id]=100.
		var pos=site[1]
		if site.size()==3:pos+=g.guns.rack.anchors[site[2]]
		g.kit.add(id,p[0],key,p[1],"world",pos,p[3])
func helmet(g):
	var id=g.kit.equipped("head")
	return id if stock.get(id,"") in Shelf.Helmet.MODELS else ""
func vest(g):
	var id=g.kit.equipped("vest")
	return id if stock.get(id,"") in Shelf.Carrier.MODELS else ""
func mass(g,id):
	var data=GUARDS[stock[id]]
	var cloth=.142 if data[3]=="vest" else .063
	return data[2]*(1.+cloth*g.kit.wet[id]*.01)
func model(g,id,parent,p,h):
	var node=g.zone.fit(stock[id],parent,p,h)
	patina(g,id,node)
	return node
func patina(g,id,holder):
	if not is_instance_valid(holder):return
	for piece in holder.find_children("*","MeshInstance3D",true,false):
		if piece.name=="Vizor":continue
		piece.set_instance_shader_parameter(&"scuff",1.-condition[id]*.01)
		piece.set_instance_shader_parameter(&"damp",g.kit.wet[id]*.01)
func dress(g):
	var h=helmet(g)
	var v=vest(g)
	Fit.head(g,stock.get(h,""),condition.get(h,100.),g.kit.wet.get(h,.0)*.01,lift)
	Fit.vest(g,stock.get(v,""),condition.get(v,100.),g.kit.wet.get(v,.0)*.01)
func toggle(g):
	if g.motor.seat>=0 or stock.get(helmet(g))!="ng_riot":return
	visor_up=not visor_up
	g.notify("掀起面罩" if visor_up else "放下面罩",1.)
func tick(g,dt):
	var target=1. if visor_up else .0
	if lift==target:return
	lift=move_toward(lift,target,dt*3.82)
	var socket=g.looks.head.get_node_or_null("ProtectiveHeadgear")
	if socket:Fit.shield(socket,lift)

func label(g,id):
	return g.WORLD[id][0]+(" · 破损" if condition[id]<=0. else " %d%%"%ceili(condition[id]))
# A recovered plate shares the contact and projectile rules of a loose
# plate, without depositing a second copy in the shop's persistent stock.
func profile(g,id):
	return stock[id] if id in stock else g.encounter.remains.wardrobe.shells.get(id,"")
func strength(g,id):
	if id in condition:return condition[id]
	var wardrobe=g.encounter.remains.wardrobe
	return float(wardrobe.condition(wardrobe.catalog[id]))
func hint(g,id):
	var key=profile(g,id)
	if strength(g,id)<=0.:return "防护层已破损，当前无法减伤。"
	var desc={
		"ng_mich":"弹道复合壳，保护头顶和后脑。高切侧面不护脸。",
		"ng_steel":"老式钢盔，防抓挠和钝击，面部外露。",
		"ng_riot":"I 掀起或放下面罩，放下时可挡面部抓挠。",
		"ng_cross":"覆盖下颌，减轻头面部冲击。防弹能力很弱。",
		"ng_fire":"遮护颈后和头顶，不能代替防弹头盔。",
		"ng_plate":"前后插板防护最高，负重会缩短冲刺时间。",
		"ng_police":"轻型护甲，保护躯干，穿在上衣外面。",
		"ng_press":"覆盖胸背，反光条便于识别。四肢仍会受伤。"
	}
	return desc[key]
func wear(g,id,points):
	var key=profile(g,id)
	var left=strength(g,id)
	var remaining=maxf(.0,left-100.*points/GUARDS[key][7])
	if id not in stock:
		g.encounter.remains.wardrobe.scuff(id,remaining)
		if left>0. and strength(g,id)<=0. and g.slots[id] in ["head","vest"]:return g.WORLD[id][0]+"破损"
		return ""
	condition[id]=remaining
	if g.slots.get(id)=="world":patina(g,id,g.drops[id])
	elif g.slots.get(id) in ["head","vest"]:dress(g)
	if left>0. and condition[id]<=0. and g.slots[id] in ["head","vest"]:
		return g.WORLD[id][0]+"破损"
	return ""
func defend(g,zone,amount):
	var slot="vest" if zone in ["chest","torso"] else "head" if zone in ["head","face"] else ""
	if not slot:return [amount,""]
	var id=g.kit.equipped(slot)
	var key=profile(g,id)
	if not key:return [amount,""]
	var integrity=strength(g,id)
	if integrity<=0.:return [amount,""]
	if zone=="face" and not (key=="ng_cross" or (key=="ng_riot" and lift<.42)):return [amount,""]
	var fraction=GUARDS[key][5]*minf(1.,.31+integrity*.01)
	if zone=="face":fraction*=.78
	var saved=clampi(roundi(amount*fraction),0,mini(floori(integrity*.01*GUARDS[key][7]),amount-1))
	if saved<1:return [amount,""]
	var broken=wear(g,id,saved*1.17)
	return [amount-saved,"  "+(broken if broken else "防护 −"+str(saved))]

# Broad phase only rejects far objects. Test the real, transformed shell
# and shield meshes so an open neck hole cannot stop a projectile.
func first(g,from,end,skip={}):
	if from.distance_squared_to(end)<.0000001:return {}
	var found={}
	for id in condition.keys()+g.encounter.remains.wardrobe.shells.keys():
		if g.slots[id]!="world" or id in skip:continue
		var drop=g.drops[id]
		if not drop.is_visible_in_tree():continue
		var anchor=drop.global_position
		if Geometry3D.get_closest_point_to_segment(anchor,from,end).distance_squared_to(anchor)>.81:continue
		for part in drop.find_children("*","MeshInstance3D",true,false):
			if not part.is_visible_in_tree() or part.name=="Lining":continue
			var pose=part.global_transform
			var inverse=pose.affine_inverse()
			var local_a=inverse*from
			var local_b=inverse*end
			if part.get_aabb().intersects_segment(local_a,local_b)==null:continue
			if part.mesh not in prisms:prisms[part.mesh]=part.mesh.generate_triangle_mesh()
			var hit=prisms[part.mesh].intersect_segment(local_a,local_b)
			if not hit:continue
			end=pose*hit.position
			found={"item":id,"point":end,"normal":(pose.basis*hit.normal).normalized(),"glass":part.name=="Vizor"}
	return found
func hit(g,shot,touch,family):
	var id=touch.item
	var key=profile(g,id)
	var integrity=strength(g,id)
	var stress=STRIKE.get(family,42.)*clampf(shot.get("guard_power",1.),.03,1.)
	var block=GUARDS[key][6]*(.38 if touch.glass else 1.)*minf(1.,.22+integrity*.01)
	block=minf(block,integrity*.01*GUARDS[key][7])
	if not shot.has("guards"):shot.guards={}
	shot.guards[id]=true
	if block<=.0:return true
	wear(g,id,minf(stress,block)*.87+stress*.12)
	if stress<=block:return false
	var left=clampf(1.-block/stress,.038,1.)
	shot.damage=maxi(1,roundi(shot.get("damage",39)*left))
	shot.guard_power=shot.get("guard_power",1.)*left
	if shot.has("barrier"):shot.barrier*=left
	if left<.41:shot.bodies=0
	return true

func record():
	return {"condition":condition.duplicate(),"shield":visor_up}
func adapt(g,d):
	if d.version==3:
		d.guard={"condition":{},"shield":false}
		for id in condition:d.guard.condition[id]=100.
		return true
	if not d.get("clothes") is Dictionary or not d.clothes.get("wet") is Dictionary:return false
	var wet=d.clothes.wet
	if not d.has("guard"):
		for id in condition:
			if id in d.items or id in d.scene.drops or id in wet:return false
		d.guard={"condition":{},"shield":false}
		for id in condition:
			var p=g.WORLD[id][2]
			d.items[id]="world"
			d.scene.drops[id]=[p.x,p.y,p.z]
			wet[id]=.0
			d.guard.condition[id]=100.
	var section=d.guard
	if not section is Dictionary or not section.get("shield") is bool or not section.get("condition") is Dictionary:return false
	if section.condition.size()!=condition.size():return false
	for id in condition:
		if not (id in d.items and id in wet):return false
		if (d.items[id]=="world")!=(id in d.scene.drops):return false
		if not preload("res://polar_stock.gd").bounded(section.condition.get(id),100.):return false
	return true
func restore(g,d):
	condition=d.guard.condition.duplicate()
	visor_up=d.guard.shield
	lift=1. if visor_up else .0
	for id in condition:patina(g,id,g.drops[id])
