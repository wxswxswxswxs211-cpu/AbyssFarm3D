extends RefCounted
# Keep both active views available for material validation. There is no
# shader or texture copy here: Survivor.paint owns the live skin layers.
var materials=[]
var sleeves=[]

func setup(_g):
	materials.clear()
	sleeves.clear()

func update(g):
	setup(g)
	if not is_instance_valid(g.skin) or not g.hand_view.get_child_count():return
	var near=g.hand_view.get_child(0).find_children("*","MeshInstance3D",true,false)[0]
	for node in [g.skin,near]:
		for k in node.mesh.get_surface_count():
			var name_=node.mesh.surface_get_material(k).resource_name
			if name_=="Gloves":materials.append(node.get_active_material(k))
			elif name_=="Forearm":sleeves.append(node.get_active_material(k))
