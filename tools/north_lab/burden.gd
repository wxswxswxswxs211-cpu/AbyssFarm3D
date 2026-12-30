extends RefCounted
# Kilograms are gameplay tuning values. The hands and hotbar point to the
# inventory, never extra items. No mass field is stored in save data.
const Book=preload("res://arsenal_book.gd")
const LIGHT=12.
const FULL=28.
const BASE_SECONDS=preload("res://motion.gd").ENDURANCE
const MASS={
	"dispatch_11":6.8,"motor_block":39.,"motor_rad":5.6,"motor_wheel":12.5,
	"kit":.58,"pills":.064,"scissors":.11,"lighter":.02,"flip":.07,"opener":.091,
	"pet":.04,"glass":.38,"flask":.25,"cap":.13,"mask":.83,"glove":.21,"torch":.29,
	"paper":.07,"shirt":.2,"trousers":.31,"shoes":.59,"boots":1.42,"ruck":1.16,
	"pistol_duty":.83,"axe_fire":1.95,"pistol":.83,"double12":3.12,"sling1":3.28,"sling2":3.45,"knife":.21,"axe":1.95,"winter_pants":.79
}
const PREFIX={
	"scissors_":.11,"lighter_":.02,
	"mask_":.83,"kit_":.58,"opener_":.091,"boots_":1.42,"ruck_":1.16,"pet_":.04,
	"trousers_":.31,"cloth":.54,"gauze":.04,"mitt":.09,"wrap":.16,"pole":.54,"spear":.5,
	"meat":.56,"spit":1.06,"supper":.92,"log":2.65,"can":.44,"fruit":.147,"meds":.064
}
const LIQUID={"pet":.65,"glass":.5,"flask":1.}
var mass=0.
var factor=0.
var kg={}
var pace_ratio=1.

func dry_mass(id):
	if id in Book.GUNS:return Book.GUNS[id][Book.KG]
	if id.begins_with("ns_"):
		var parent=id.trim_suffix("_clip").trim_suffix("_box")
		if parent in Book.GUNS:
			var model=Book.mag(parent) if id.ends_with("_clip") else Book.box(parent)
			if model in preload("res://fireline.gd").WEIGHT:return preload("res://fireline.gd").WEIGHT[model]
			if id.ends_with("_box"):return .054
			return .18 if model=="mag9" else .11+.004*Book.feed(parent)[1]
	if id.begins_with("petrol_"):return .22 if int(id.get_slice("_",1))%2 else .34
	if id in preload("res://fireline.gd").WEIGHT:return preload("res://fireline.gd").WEIGHT[id]
	if id in MASS:return MASS[id]
	for prefix in PREFIX:
		if id.begins_with(prefix):return PREFIX[prefix]
	return .18

func contents(g,id):
	var w=0.
	if id.begins_with("petrol_"):w+=g.region.stations.litres[id]*.745
	# Count the contents by vessel, including new shop / cafe instances.
	if g.loads.get(id,false):w+=LIQUID.get(g.WORLD[id][1],0.)
	if id in g.kit.wet:w+=kg[id]*.52*clampf(float(g.kit.wet[id])/100.,0.,1.)
	var rounds=g.guns.stock(id)
	if rounds>=0 and id.begins_with("ns_"):
		w+=rounds*Book.AMMO[Book.caliber(id.trim_suffix("_clip").trim_suffix("_box"))][2]
	elif rounds>=0:w+=rounds*g.guns.Line.MASS.get(id,.011 if g.WORLD[id][1] in ["ammo9","mag9"] else .043)
	var model=g.WORLD[id][1]
	if model in Book.GUNS:
		var st=g.guns.ammo[2].rack[model]
		var count=st.rounds+st.get("reserve",0)
		for n in st.get("loose",{}).values():count+=n
		w+=count*Book.AMMO[Book.caliber(model)][2]
		if st.mag:w+=dry_mass(st.mag)
	if model in g.guns.Line.RIG:
		var st=g.guns.ammo[2].precision[model]
		if st.mag:w+=dry_mass(st.mag)+st.rounds*g.guns.Line.MASS[g.WORLD[st.mag][1]]
	if model=="pistol":
		var state=g.guns.supply.unit(g.guns.ammo,2,id)
		if state.mag:w+=.18+state.rounds*.011
	if model in ["double12","sling2"]:
		var gun=g.guns.supply.unit(g.guns.ammo,3 if model=="double12" else 1,id)
		w+=.043*(gun.rounds+gun.get("reserve",0))
		for loose in gun.loose.values():w+=loose*.043
	if id=="sling1":
		var mag=g.guns.ammo[0]
		var total=int(mag.rounds)
		for count in mag.mags:total+=int(count)
		w+=.012*total+.12*(mag.mags.size()+int(mag.loaded))
	return w

func weigh(g,id):
	if id in g.encounter.remains.wardrobe.catalog:
		var row=g.encounter.remains.wardrobe.catalog[id]
		var absorb=.142 if row.slot=="vest" else .063 if row.slot=="head" else .275
		return row.weight*(1.+absorb*g.kit.wet.get(id,.0)*.01)
	if id in g.riding.stock:return g.riding.mass(g,id)
	if id in g.outfitter.stock:return g.outfitter.mass(g,id)
	if id in g.upkeep.kits.items:return .63 if g.upkeep.kits.compatible(id,true) else .154
	if id in g.supplies.stock:return g.supplies.mass(g,id)
	if g.motor.garage.is_part(id):return g.motor.garage.mass(id)
	if id in g.cooler.CANS:return g.cooler.mass(id)
	if id in g.cooler.GLASS:return g.cooler.mass(id)+(.5 if g.loads.get(id,false) else 0.)
	if id in g.guns.quiet.PARTS:return g.guns.quiet.mass(id)
	if not kg.has(id):
		var key=g.play.Tools.model(g,id)
		kg[id]=g.play.Tools.TOOLS[key][2] if key in g.play.Tools.TOOLS else dry_mass(key if g.guns.is_gun(id) else id)
	return kg[id]+contents(g,id)+g.guns.quiet.mass(id)

func update(g):
	mass=.135*g.wild.twigs+.055*g.wild.bark
	for id in g.slots:
		if g.owns(id):mass+=weigh(g,id)
	factor=clampf((mass-LIGHT)/(FULL-LIGHT),0.,1.)
	return mass

func pace(g,walking,dt,base):
	update(g)
	var change=-100./budget() if g.run else 8.*(1.-.24*factor)*g.nutrition.recovery(g)
	g.energy=clampf(g.energy+change*dt*g.supplies.pace(g.run),0.,100.)
	pace_ratio=1.-factor*(.145 if g.run else .06 if walking or g.play.stance or g.play.guarding else .105)
	return base*pace_ratio

func caption():
	return "轻装" if factor<=0. else "负重" if factor<.75 else "重装"

func budget():
	return BASE_SECONDS/(1.+.38*factor)
