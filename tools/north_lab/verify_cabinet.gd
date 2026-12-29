extends "res://verify_field_route.gd"
# Validate the live assemblies against a separate, unaccelerated workshop.
# No atlas, mesh or save is written by this check.
const Art=preload("res://armorer_mesh.gd")
const Cast=preload("res://case_horizon.gd")
const Billet=preload("res://case_billet.gd")
const Bow=preload("res://bow_line.gd")
var sheets={}
var reused={}
var count=0
var total=0
var distant=0

func part_ok(m,id):
	var mat=m.get_active_material(0)
	if not mat is ShaderMaterial or mat.shader!=preload("res://burnished.gdshader"):return false
	var map=mat.get_shader_parameter("cavities")
	if map==null or map.resource_name!="Cabinet_"+id or not map.get_image().has_mipmaps():return false
	if map.get_width()<64 or map.get_height()<64:return false
	for field in ["field","honing","insignia","cartons","stamps"]:
		var layer=mat.get_shader_parameter(field)
		if not layer or (field in sheets and sheets[field]!=layer):return false
		sheets[field]=layer
	var mesh=m.mesh
	if not mesh.has_meta(&"counts") or mesh.get_surface_count()!=1:return false
	var a=mesh.surface_get_arrays(0)
	var order=mesh.get_meta(&"counts")
	if order[0]!=a[Mesh.ARRAY_INDEX].size()/3 or order.size()>5:return false
	for i in range(1,order.size()):
		if order[i]<6 or order[i]>=order[i-1]:return false
	for channel in [Mesh.ARRAY_NORMAL,Mesh.ARRAY_COLOR,Mesh.ARRAY_TEX_UV,Mesh.ARRAY_TEX_UV2]:
		if a[channel]==null or a[channel].size()!=a[0].size():return false
	if a[Mesh.ARRAY_CUSTOM0]==null or a[Mesh.ARRAY_CUSTOM0].size()!=a[0].size()*2:return false
	total+=order[0]
	distant+=order[-1]
	count+=1
	return true

func check_one(id,z):
	var actual=g.zone.make_asset(id)
	var example=z.make_asset(id)
	var reference=example.get_children()
	var sealed=Cast.apply(id,example)
	t.check(sealed,"bind baked surfaces "+id)
	var good=true
	var equal=actual.get_child_count()==reference.size()
	var start=total
	var end_faces=distant
	for m in actual.get_children():
		var other=example.get_node_or_null(NodePath(String(m.name)))
		good=part_ok(m,id) and good
		if not other or m.transform!=other.transform or m.get_active_material(0).resource_name!=other.get_active_material(0).resource_name:
			equal=false
			continue
		# All typed channels and their order must match. A bounding box alone
		# can't detect a missing tangential seam or a different UV plate.
		if m.mesh.surface_get_arrays(0)!=other.mesh.surface_get_arrays(0):equal=false
	t.check(good,"material, seams, and levels "+id)
	t.check(equal,"array and joint identity "+id)
	t.check(total-start>distant-end_faces and distant>end_faces,"simplification "+id)
	var card=g.ui.tex("item_"+id)
	t.check(card!=null and card.get_size()==Vector2(72,72) and card.get_image().get_used_rect().size.x>=10,"card "+id)
	if id in ["ns_cross","ns_recurve"]:
		for label in Bow.NAMES:
			var pin=Bow.peg(id,-1. if label=="CordL" else 1.)
			var matched=actual.has_node(label)
			for i in 31:
				var u=i/30.
				var pose=Bow.pose(id,label,u)
				matched=matched and (pose*pin).distance_to(pin)<.000002 and (pose*Bow.NOCK).distance_to(Bow.nock_at(id,u))<.000002
			t.check(matched,"fixed and travelling ends "+id+" "+label)
	if id=="sling1":
		var was_active=g.active
		g.active=id;g.refresh()
		for m in actual.get_children():
			var active=g.pov_prop.find_child(m.name,true,false)
			t.check(active and m.mesh==active.mesh and m.material_override==active.material_override,"rest and animation "+str(m.name))
		var swap=g.hand_prop.find_child("Mag1",true,false)
		t.check(swap and swap!=g.pov_prop.find_child("Mag1",true,false) and swap.mesh==actual.get_node("Mag1").mesh,"shared magazine mesh with independent poses")
		g.active=was_active;g.refresh()
	example.free()
	actual.free()

func run():
	await start("armory","seal")
	g.running_tests=true
	g.field_test=false
	var z=preload("res://district.gd").new()
	root.add_child(z)
	var maker=Art.new()
	var models=maker.list_all()+Art.Hush.PARTS.keys()
	var ids=models+Art.Imported.IDS
	t.check(ids.size()==147 and Art.Book.GUNS.size()==78,"complete set")
	var ready=true
	var pack=Billet.new()
	for id in models:
		var key=pack.key(id)
		if not key in reused:reused[key]=pack.open(key)
		if not id in reused[key]:ready=false
	t.check(ready and pack.enabled,"all workshop caches match source")
	reused.clear()
	maker.build(z,ids,false)
	for id in ids:check_one(id,z)
	t.check(sheets.size()==5 and distant*8<total,"five shared sheets and distant budget")
	var handled={}
	for id in g.WORLD:
		var key=g.WORLD[id][1]
		if key in ids:
			var wanted=g.ui.tex("item_"+key)
			t.check(wanted!=null and g.ui.icon_for(id)==wanted,"routed card "+id)
			handled[key]=true
	for key in ids:t.check(handled.has(key),"registered "+key)
	print("ART ",count," parts, ",total," near, ",distant," far, ",handled.size()," cards")
	z.free()
	end()
