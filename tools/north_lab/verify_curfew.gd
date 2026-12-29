extends "res://verify_city_wear.gd"

const Cast=Street.Mirth
const S=preload("res://shore_watch.gd")

func migration(version=2,actor_id="mirth_bandstand"):
	var data=save_state()
	var prior=data.duplicate(true)
	prior.pockets=version
	for key in loot.reserved:
		if loot.first_edition(loot.reserved[key][0])<=version:continue
		for bucket in [prior.items,prior.guns[2].packs,prior.clothes.wet,prior.opened]:
			bucket.erase(key)
	var seed=loot.goods[actor_id][0]
	var old=prior.duplicate(true)
	t.check(g.street.valid(old) and old.items.get(seed)=="used" and data.items.size()==old.items.size(),"upgrade without creating accessible goods")
	for bad in [null,0.5,3.14,"3",true,loot.EDITION+1,-2]:
		var wrong=prior.duplicate(true)
		wrong.pockets=bad
		t.check(not loot.adapt(wrong),"invalid edition "+str(bad))
	var injected=prior.duplicate(true)
	injected.items[seed]="p0"
	t.check(not loot.adapt(injected),"no early equipment")
	for key in ["roam","cuts","stripped","fallen"]:
		injected=prior.duplicate(true)
		injected.infected[key]={actor_id:[0,false,false]}
		t.check(not loot.adapt(injected),"no early data "+key)
	prior.infected=false
	t.check(not loot.adapt(prior),"malformed roster")

func walk_track(id,row):
	var a=S.point(row,1)
	e.blocks.last=Vector3.INF
	await warp(a+Vector3.BACK*12.)
	for j in 28:e.near_outposts()
	t.check(id in e.residents and id in e.blocks.live,"streamed "+id+" "+str(a))
	if id not in e.residents:return null
	var z=e.residents[id]
	var start=z.position
	var end_point=z.limits[z.corner]
	var turn=z.corner
	var wait=0
	z.pause=.0;z.next_call=120.;z.sight=.0
	while wait<1680 and z.corner==turn:
		z.tick(1./60.)
		wait+=1
	t.check(wait<1680 and z.position.distance_to(end_point)<1.6,"walk "+id+" from "+str(start)+" to "+str(end_point)+" at "+str(z.position))
	wait=0
	while wait<1680 and z.corner!=turn:
		z.tick(1./60.)
		wait+=1
	t.check(z.corner==turn and z.position.distance_to(start)<1.6,"return "+id+" "+str(z.position))
	return z

func streets():
	var roster=S.CITY.duplicate()
	roster.merge(S.DEPOT);roster.merge(S.West.build())
	for id in Cast.COSTUMES:
		var row=roster[id]
		var k=Cast.COSTUMES[id]-Cast.BANDLEADER
		t.check(loot.places[id]==k and closet.sets[id].avenue==Cast.COSTUMES[id] and loot.title(id).ends_with(Cast.STYLE[k]),"wardrobe label "+id+" "+loot.title(id))
		var z=await walk_track(id,row)
		if not z:continue
		t.check(z.combat.laughing() and z.kind==k,"distinct role "+id)
		if id in ["mirth_bandstand","mirth_balcony"]:
			z.rotation.y=.0;z.model.approach(3.)
			z.model.fit.show_level(0)
			z.model.pose("howl",.239,.0,.06)
			await show_at("block"+str(k),z.position+Vector3(.93,1.21,-3.29),z.position+Vector3.UP*.97,34.)

func run():
	await wardrobe_test("curfew",{"mirth_bandstand":8,"mirth_balcony":9},5)
	migration()
	await streets()
	end()
