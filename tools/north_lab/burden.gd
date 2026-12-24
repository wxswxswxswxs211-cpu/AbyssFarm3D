extends RefCounted
# Kilograms are gameplay tuning values. The hands and hotbar point to the
# inventory, never extra items. No mass field is stored in save data.
const LIGHT=12.
const FULL=28.
const BASE_SECONDS=preload("res://motion.gd").ENDURANCE
const MASS={
	"kit":.58,"pills":.064,"scissors":.11,"lighter":.02,"flip":.07,"opener":.091,
	"pet":.04,"glass":.38,"flask":.25,"cap":.13,"mask":.83,"glove":.21,"torch":.29,
	"paper":.07,"shirt":.2,"trousers":.31,"shoes":.59,"boots":1.42,"ruck":1.16,
	"pistol":.83,"double12":3.12,"sling1":3.28,"sling2":3.45,"knife":.21,"axe":1.95,"winter_pants":.79
}
const PREFIX={
	"scissors_":.11,"lighter_":.02,
	"kit_":.58,"opener_":.091,"boots_":1.42,"ruck_":1.16,"pet_":.04,
	"cloth":.54,"gauze":.04,"mitt":.09,"wrap":.16,"pole":.54,"spear":.5,
	"meat":.56,"spit":1.06,"supper":.92,"log":2.65,"can":.44,"fruit":.147,"meds":.064
}
const LIQUID={"pet":.65,"pet_flat":.65,"glass":.5,"flask":1.}
var mass=0.
var factor=0.
var kg={}
var pace_ratio=1.

func dry_mass(id):
	if id in MASS:return MASS[id]
	for prefix in PREFIX:
		if id.begins_with(prefix):return PREFIX[prefix]
	return .18

func contents(g,id):
	var w=0.
	if id in LIQUID and g.loads.get(id,false):w+=LIQUID[id]
	if id in g.kit.wet:w+=kg[id]*.52*clampf(float(g.kit.wet[id])/100.,0.,1.)
	var rounds=g.guns.stock(id)
	if rounds>=0:w+=rounds*(.011 if g.WORLD[id][1] in ["ammo9","mag9"] else .043)
	if id=="pistol" and g.guns.ammo[2].mag:w+=.18+g.guns.ammo[2].rounds*.011
	if id=="double12":w+=g.guns.ammo[3].rounds*.043
	if id in ["double12","sling2"]:
		for loose in g.guns.ammo[3 if id=="double12" else 1].loose.values():w+=loose*.043
	if id=="sling1":
		var mag=g.guns.ammo[0]
		var total=int(mag.rounds)
		for count in mag.mags:total+=int(count)
		w+=.012*total+.12*(mag.mags.size()+int(mag.loaded))
	elif id=="sling2":
		w+=.043*(g.guns.ammo[1].rounds+g.guns.ammo[1].reserve)
	return w

func weigh(g,id):
	if not kg.has(id):kg[id]=dry_mass(id)
	return kg[id]+contents(g,id)

func update(g):
	mass=.135*g.wild.twigs+.055*g.wild.bark
	for id in g.slots:
		if g.owns(id):mass+=weigh(g,id)
	factor=clampf((mass-LIGHT)/(FULL-LIGHT),0.,1.)
	return mass

func pace(g,walking,dt,base):
	update(g)
	var change=-100./budget() if g.run else 8.*(1.-.24*factor)
	g.energy=clampf(g.energy+change*dt,0.,100.)
	pace_ratio=1.-factor*(.145 if g.run else .06 if walking or g.play.stance or g.play.guarding else .105)
	return base*pace_ratio

func caption():
	return "轻装" if factor<=0. else "负重" if factor<.75 else "重装"

func budget():
	return BASE_SECONDS/(1.+.38*factor)
