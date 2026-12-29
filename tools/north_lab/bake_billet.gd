extends SceneTree
# Bake the in-project, unlit source arrays without reading an older cache.
const Maker=preload("res://armorer_mesh.gd")
const Cast=preload("res://case_billet.gd")
func _initialize():call_deferred("run")
func run():
	var z=preload("res://district.gd").new()
	root.add_child(z)
	var kit=Maker.new()
	var ids=kit.list_all()+Maker.Hush.PARTS.keys()
	var start=Time.get_ticks_msec()
	kit.build(z,ids,false)
	var items={}
	for id in ids:
		var section=Cast.key(id)
		if not items.has(section):items[section]={}
		var ob=z.make_asset(id)
		items[section][id]=Cast.describe(ob,id)
		ob.free()
	print("PRESS ",Time.get_ticks_msec()-start)
	var ok=Cast.store(items)
	z.free()
	quit(0 if ok else 2)
