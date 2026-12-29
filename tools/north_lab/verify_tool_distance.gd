extends SceneTree
# Measure the primitives actually drawn at wall and shelf distances.
const Budget=preload("res://mesh_budget.gd")
const Bench=preload("res://district.gd")
const Studio=preload("res://verify_goods_studio.gd")
const ALL=Studio.BENCH
const SAMPLES=[.7,2.,4.,7.,12.,20.,48.,76.]

# A native Godot LOD is chosen for EACH surface. A lens can keep its
# curved rim one step longer than the mask. Check actual index buffers,
# including every legal sum of the independently drawn surfaces.
func fitted(id,model):
	var mesh=model.get_node("Body").mesh
	var counts=mesh.get_meta("lod_triangles",[])
	t.check(counts.size()==mesh.get_surface_count() and mesh.resource_name==id,"tailored product "+id)
	var allowed={0:true}
	var maps=[]
	var surfaces=[]
	var steps=1
	for i in mesh.get_surface_count():
		var a=mesh.surface_get_arrays(i)
		var idx=Budget.indices(mesh,i)
		var sizes=[]
		var before=2147483647
		var legal={}
		var valid=idx.size()>1
		for level in idx:
			if level.size()%3!=0 or level.size()>=before or level.size()<3:valid=false
			for k in level:
				if k<0 or k>=a[Mesh.ARRAY_VERTEX].size():valid=false;break
			before=level.size()
			var n=before/3
			sizes.append(n)
			for h in allowed:legal[h+n]=true
		t.check(valid and sizes.back()*2<sizes[0],"independent index chain "+id+" "+str(i))
		allowed=legal
		steps=maxi(steps,sizes.size())
		surfaces.append(sizes)
		var mat=mesh.surface_get_material(i)
		var textures={}
		if mat is StandardMaterial3D:
			textures["cloth"]=mat.albedo_texture
			textures["grain"]=mat.normal_texture
		else:
			var keys=[]
			match id:
				"watchcap":keys=["yarn","normal_gl","depth","nap"]
				"ruck":keys=["fiber","normal_gl"]
				"GasMask","mitts","mitt_linen":
					if i==0:keys=["colour","detail","response"]
					else:t.check(mat.resource_name=="SmokedGlass","clear curved lens")
			for key in keys:textures[key]=mat.get_shader_parameter(key)
		for slot in textures:
			var img=textures[slot]
			t.check(img and img.get_image().has_mipmaps() and img.get_width()>=256,"filtered texture "+id+" "+slot)
			if img:
				var pair=[slot,img.get_width(),img.get_height()]
				if not pair in maps:maps.append(pair)
	var budget=[]
	for k in steps:
		var sum_=0
		for row in surfaces:sum_+=row[mini(k,row.size()-1)]
		budget.append(sum_)
	return {"levels":budget,"maps":maps,"visible":budget,"options":allowed}
func limit_for(id):
	if id in Studio.SERVICE.DRIVES:return 18800
	if id=="motor_wheel":return 7300
	return 4300

func measure(id,model):
	if id in Studio.TAILORED:return fitted(id,model)
	var quota=[0,0,0,0,0]
	var lamps=[]
	var visible=[0,0,0,0,0]
	var legal=[0]
	var children=model.find_children("*","MeshInstance3D",true,false)
	var parts=["Body","Seal","Contents"] if id.begins_with("tin") else ["Body","Mouth","Tab"] if id.begins_with("soda") else []
	t.check(children.size()==maxi(1,parts.size()),"body count "+id)
	for part in parts:
		t.check(model.has_node(part) and model.get_node(part).visible==(part not in ["Contents","Mouth"]),"rest position "+id+" "+part)
	for m in children:
		var mesh=m.mesh
		var levels=Budget.indices(mesh)
		var a=mesh.surface_get_arrays(0)
		var v=a[Mesh.ARRAY_VERTEX]
		var maps=a[Mesh.ARRAY_CUSTOM0]
		var ok=maps!=null and maps.size()==2*v.size() and a[Mesh.ARRAY_TEX_UV2]!=null
		if ok:
			for j in v.size():
				if not v[j].is_finite() or not is_finite(maps[2*j+1]) or maps[2*j]<0. or maps[2*j]>1.:ok=false;break
		t.check(ok,"every corner has valid finish and light coordinates "+id)
		var near=Budget.extent(v,levels[0])
		var counts=mesh.get_meta(&"counts",[])
		var single=m.name=="Mouth" and levels[0].size()==72
		t.check(levels.size()==(1 if single else 5) and counts.size()==levels.size() and levels[0].size()/3<=limit_for(id),"distance ranges "+id+" "+m.name)
		var previous=levels[0].size()+1
		var ext=near.size
		var combined=[]
		for j in levels.size():
			var tris=levels[j]
			ok=tris.size()%3==0 and tris.size()<previous and j<counts.size() and counts[j]==tris.size()/3
			for k in tris:
				if k<0 or k>=v.size():ok=false;break
			if ok:
				var reduced=Budget.extent(v,tris).size
				for axis in 3:
					if ext[axis]>.00005 and reduced[axis]<ext[axis]*.889:ok=false
			t.check(ok,"valid buffer and retained outline "+id+" "+m.name+" L"+str(j))
			previous=tris.size()
			if m.visible:
				for sum_ in legal:combined.append(sum_+tris.size()/3)
		if m.visible:legal=combined
		for j in quota.size():
			var n=levels[mini(j,levels.size()-1)].size()/3
			quota[j]+=n
			if m.visible:visible[j]+=n
		var material=m.get_active_material(0)
		var slots=["field","honing","cavities"]
		if id in Studio.SERVICE.PARTS or id in Studio.OUTFIT or id in ALL or id in ["tin0","tin3","tin6","glass","soda","soda_pine","pet","flask"]:slots.append("dies")
		if id=="chart":slots.append("atlas")
		for slot in slots:
			var tex=material.get_shader_parameter(slot)
			t.check(tex!=null and tex.get_image().has_mipmaps(),"material "+id+" "+slot)
			if tex and not lamps.has([slot,tex.get_width(),tex.get_height()]):lamps.append([slot,tex.get_width(),tex.get_height()])
	return {"levels":quota,"maps":lamps,"visible":visible,"options":legal}
var cam
var view
var t=preload("res://checks.gd").new()
func _initialize():call_deferred("run")
func seen(distance):
	cam.position=Vector3(.0,.0,distance)
	for i in 3:await process_frame
	await RenderingServer.frame_post_draw
	return view.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)
func run():
	if DisplayServer.get_name()=="headless":quit(2);return
	var z=Bench.new()
	root.add_child(z)
	preload("res://pantry.gd").new().build(z)
	preload("res://field_kit.gd").new().build(z)
	preload("res://hand_tools.gd").new().build(z)
	preload("res://drink_art.gd").new().build(z)
	view=SubViewport.new()
	view.size=Vector2i(1366,768)
	view.own_world_3d=true
	view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	cam=Camera3D.new()
	view.add_child(cam)
	cam.fov=72.
	cam.near=.01
	cam.far=160.
	var table=Node3D.new()
	view.add_child(table)
	var ids=OS.get_cmdline_user_args()
	var output="draw_tools"
	if "--motor" in ids:
		output="draw_motor"
		ids.erase("--motor")
		if ids.is_empty():ids=Studio.SERVICE.PARTS
	elif "--outfit" in ids:
		preload("res://tailor_mesh.gd").new().build(z)
		output="draw_outfit"
		ids.erase("--outfit")
		if ids.is_empty():ids=Studio.OUTFIT
	elif "--larder" in ids:
		output="draw_larder"
		ids.erase("--larder")
		if ids.is_empty():ids=Studio.LARDER
	elif ids.is_empty():ids=ALL
	var base=await seen(1.)
	var record={}
	for key in ids:
		var id=key.trim_prefix("--")
		var model=Studio.SERVICE.sample(z,id) if id in Studio.SERVICE.PARTS else z.make_asset(id)
		table.add_child(model)
		model.position-=z.bounds(table).get_center()
		var proof_row=measure(id,model)
		var readings=[]
		for d in SAMPLES:
			readings.append((await seen(d))-base)
		var prev=proof_row.visible[0]
		t.check(readings.front()==prev,"full shape at arm length "+id)
		for reading in readings:
			t.check(reading>0 and reading<=prev and reading in proof_row.options,"drawn "+id+" "+str(reading))
			prev=reading
		if id in Studio.TAILORED:
			t.check(readings[5]<=readings[0]*.51 and readings.back()<=readings[0]*.25,"visible cost across street "+id)
		else:
			t.check(readings[5]<=proof_row.visible[2] and readings.back()==proof_row.visible.back(),"street and horizon costs "+id)
		proof_row.erase("options")
		proof_row.draw=readings
		record[id]=proof_row
		print("DRAW ",id," ",readings)
		model.free()
	var proof=OS.get_environment("NORTH_QA_PROOF")
	if not proof.is_empty():
		var out=FileAccess.open(proof+"/"+output+".json",FileAccess.WRITE)
		out.store_line(JSON.stringify(record))
		out.close()
	view.free();z.free()
	print("RESULT ",t.count," checks, ",t.errors," failures")
	quit(1 if t.errors else 0)
