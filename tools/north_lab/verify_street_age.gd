extends "res://verify_city_wear.gd"
# Reuse the full transfer route and its clean-slot restores on both rigs.
const Age=preload("res://wear_marks.gd")

func garment(part,which):
	super.garment(part,which)
	var slot=Age.SLOTS[part]
	var id=g.kit.equipped(slot)
	var row=closet.catalog[id]
	var prop=g.drops[id].get_child(0)
	var old=g.upkeep.value(id)
	var test_name=" #"+str(row.avenue)+"/"+slot+"/"+str(g.female)
	var before=Age.state(g,id)
	var loose=g.drops[id]
	var later=g.item(id,g.zone,Vector3.ZERO,g.WORLD[id][3])
	later.hide()
	var copy=later.get_child(0).material_override
	t.check(later.name!=loose.name and copy.get_shader_parameter("street_age")==before and copy!=prop.material_override,"second item despite renamed node"+test_name)
	later.free()
	t.check(prop.material_override.get_shader_parameter("street_age")==before,"loose wear follows restored item"+test_name)
	# Force a threshold crossing even for pieces found in rough condition.
	g.upkeep.set_value(id,85.)
	g.upkeep.damage(id,66.)
	var broken=Age.state(g,id)
	t.check(is_equal_approx(broken.x,.88) and prop.material_override.get_shader_parameter("street_age")==broken,"same loose fibres"+test_name)
	for i in g.skin.mesh.get_surface_count():
		if g.skin.mesh.surface_get_material(i).resource_name!=part:continue
		t.check(g.skin.get_active_material(i).get_shader_parameter("fray")==broken,"on person"+test_name)
	g.upkeep.set_value(id,old)
	g.refresh()
	t.check(prop.material_override.get_shader_parameter("street_age")==before,"own condition restored"+test_name)
	if part!="Shorts":return
	var feet=g.kit.equipped("feet")
	old=g.upkeep.value(feet)
	g.upkeep.set_value(feet,90.)
	g.upkeep.damage(feet,71.)
	for boot in g.kit.soles_on_rig.boots:
		var upper=boot.get_node("Body")
		t.check(upper.material_overlay is ShaderMaterial and upper.material_overlay.get_shader_parameter("stamp")==Age.state(g,feet),"work shoe without atlas edits"+test_name)
	g.upkeep.set_value(feet,old)
	g.refresh()
