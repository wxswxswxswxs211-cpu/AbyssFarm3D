extends "res://verify_field_route.gd"
# Check live item IDs after the initial load, including empty slots,
# mounted parts, inherited inventory and the task-specific dispatch box.
const Rack=preload("res://luggage_rack.gd")
const Studio=preload("res://verify_goods_studio.gd")
func run():
	await start("lite","stock")
	# P4G05 keeps the product photo at native resolution on disk, but
	# all inventory icons must resolve to the same 72 px size.
	var path=ProjectSettings.globalize_path("res://finishes/item_"+Rack.KEY+".png")
	var photo=Image.load_from_file(path)
	t.check(photo!=null and photo.get_size()==Vector2i(256,256),"native rack product photo")
	var register={}
	var shapes={}
	var counts={}
	var goods=[Rack.KEY]+Studio.BENCH+Studio.OUTFIT+Studio.LARDER+Studio.PARTS+preload("res://polar_goods.gd").KEY+preload("res://guard_shelf.gd").KEY+preload("res://needle_cases.gd").KEY+preload("res://riding_kit.gd").KEY
	for id in g.WORLD:
		var info=g.WORLD[id]
		var key=id if id==preload("res://port_layout.gd").DISPATCH else Studio.Tailor.artwork(id,info[1])
		var icon=g.ui.icon_for(id)
		var good=(key==Rack.KEY)==Rack.known(id) and icon!=null and icon==g.ui.tex("item_"+key) and icon.get_size()==Vector2(72,72)
		t.check(good,"independent inventory reference "+id+" "+key)
		if not key in shapes:
			shapes[key]=0
			if key in goods:counts[key]=measure(id)
		shapes[key]+=1
		register[id]=[info[0],key,info[1],"supply" if key in goods else "armory",g.drops.has(id)]
		if key not in Studio.PARTS:continue
		var sample=g.item(id,g.pawn,Vector3.ZERO,info[3])
		var pieces=sample.find_children("*","MeshInstance3D",true,false)
		var test=Studio.SERVICE.unit(g.zone,key)
		t.check(pieces.size()==1 and pieces[0].mesh==test.mesh,"correct hand asset "+id)
		if g.drops.has(id):
			var drop=g.drops[id].find_children("*","MeshInstance3D",true,false)
			t.check(drop.size()==1 and drop[0].mesh==test.mesh,"same art on ground "+id)
		test.free()
		sample.free()
	t.check(register.size()>=667 and shapes.size()>=220,"base register represented")
	for key in goods:t.check(key in shapes,"live model "+key)
	var folder=OS.get_environment("NORTH_QA_PROOF")
	if folder:
		var out=FileAccess.open(folder+"/inventory.json",FileAccess.WRITE)
		out.store_line(JSON.stringify(register))
		out.close()
		var sidecar=FileAccess.open(folder+"/goods_cost.json",FileAccess.WRITE)
		sidecar.store_line(JSON.stringify(counts))
		sidecar.close()
	print("ITEMS ",register.size()," MESHES ",shapes.size())
	end()

func measure(id):
	var definition=g.WORLD[id]
	var object=g.drops.get(id)
	var temp=object==null
	if temp:object=g.item(id,g.pawn,Vector3.ZERO,definition[3])
	var pieces=[]
	for inst in object.find_children("*","MeshInstance3D",true,false):
		var mesh=inst.mesh
		if not mesh:continue
		for i in mesh.get_surface_count():
			if mesh is ArrayMesh and mesh.surface_get_primitive_type(i)!=Mesh.PRIMITIVE_TRIANGLES:continue
			var a=mesh.surface_get_arrays(i)
			var idx=a[Mesh.ARRAY_INDEX]
			var row=[(idx.size() if idx!=null and idx.size()>0 else a[Mesh.ARRAY_VERTEX].size())/3]
			if mesh is ArrayMesh:
				var shape=mesh._get_surfaces()[i]
				var raw=shape.get("lods",[])
				for j in range(1,raw.size(),2):
					row.append(raw[j].size()/(6 if shape.vertex_count<=65536 else 12))
			pieces.append(row)
	var cost=[]
	for part in pieces:
		while cost.size()<part.size():cost.append(cost.back() if cost else 0)
		for i in cost.size():cost[i]+=part[mini(i,part.size()-1)]
	var info={"item":id,"tiers":cost,"surfaces":pieces.size(),"bounds":g.zone.bounds(object).size,"kg":g.burden.weigh(g,id)}
	if temp:object.free()
	return info
