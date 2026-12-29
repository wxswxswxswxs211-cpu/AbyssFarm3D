extends "res://verify_hand_room.gd"
# Exercise real equipment channels, including wet shoes, avatar swaps,
# the two carrier sockets and the common wardrobe used in play.
const SET=preload("res://tailor_mesh.gd")
const IDXS=preload("res://skin_checks.gd")
const SIZE={
	"fold_tee":Vector3(328,98,221),"fold_winter":Vector3(284,100,230),"mitt_linen":Vector3(207,63,245),
	"fold_blue":Vector3(351,105,237),"fold_red":Vector3(351,105,237),
	"fold_green":Vector3(351,105,237),"fold_pants":Vector3(284,100,230),
	"boots":Vector3(290,171,293),"sneakers":Vector3(276,126,279),
	"wraps":Vector3(271,124,274),"mitts":Vector3(207,63,245),
	"ruck":Vector3(477,504,445),"watchcap":Vector3(215,132,250),
	"GasMask":Vector3(189,373,299)
}
func open_edges(arr):
	var weld={}
	var pairs={}
	var xyz=arr[Mesh.ARRAY_VERTEX]
	var idx=arr[Mesh.ARRAY_INDEX]
	for tri in range(0,idx.size(),3):
		var v=[]
		for j in 3:
			var p=Vector3i((xyz[idx[tri+j]]*1000000.).round())
			if not weld.has(p):weld[p]=weld.size()
			v.append(weld[p])
		for j in 3:
			var a=v[j]
			var b=v[(j+1)%3]
			var key=Vector2i(mini(a,b),maxi(a,b))
			pairs[key]=pairs.get(key,0)+(1 if a<b else -1)
	var loose=0
	for diff in pairs.values():
		loose+=absi(diff)
	return loose

func stock():
	var known={}
	var dyes={}
	for id in g.WORLD:
		var key=SET.artwork(id,g.WORLD[id][1])
		if key not in SET.GOODS or key in known:continue
		known[key]=id
		var obj=g.item(id,g.actor,Vector3.ZERO,g.WORLD[id][3])
		var b=g.zone.bounds(obj)
		var delta=(b.size*1000./SIZE[key]-Vector3.ONE).abs()
		t.check(absf(b.position.y)<.001 and delta.x<.051 and delta.y<.003 and delta.z<.051,"stable placement envelope "+key+" "+str(b.size*1000.))
		var pieces=obj.find_children("*","MeshInstance3D",true,false)
		t.check(pieces.size()==1 and pieces[0].mesh.get_surface_count()=={"GasMask":2,"ruck":4}.get(key,1),"single pickup with separate surface roles "+key)
		var m=pieces[0].mesh
		var cloth=pieces[0].get_active_material(0)
		dyes[cloth]=true
		var a=m.surface_get_arrays(0)
		var points=a[Mesh.ARRAY_VERTEX]
		var coords=a[Mesh.ARRAY_TEX_UV]
		var normals=a[Mesh.ARRAY_NORMAL]
		var ok=points.size()>48 and coords.size()==points.size() and normals.size()==points.size() and a[Mesh.ARRAY_TANGENT].size()==points.size()*4
		for j in points.size():
			if not points[j].is_finite() or not normals[j].is_normalized() or not Rect2(Vector2.ZERO,Vector2.ONE).has_point(coords[j]):ok=false;break
		t.check(ok,"UVs and tangent frame "+key)
		var indices=a[Mesh.ARRAY_INDEX]
		var valid=indices.size()>0 and indices.size()%3==0
		for j in range(0,indices.size(),3):
			var p=points[indices[j]]
			if (points[indices[j+1]]-p).cross(points[indices[j+2]]-p).length_squared()<1e-17:valid=false;break
		t.check(valid,"no zero area facets "+key)
		if key in ["GasMask","mitts","mitt_linen","ruck"]:
			var tables=m.get_meta("lod_triangles")
			for j in m.get_surface_count():
				var count=m.surface_get_array_index_len(j)/3
				t.check(count>32 and tables[j].size()>=2 and tables[j].min()<count*.4,"shared mesh detail "+key+" "+str(j))
		if key=="ruck":
			var filled=g.zone.make_asset("ruck_worn")
			var pack=filled.get_child(0).mesh
			var pieces_seen=[]
			for j in m.get_surface_count():
				var dye=m.surface_get_material(j)
				var a1=m.surface_get_arrays(j)
				var ok1=a1[Mesh.ARRAY_TANGENT].size()==a1[Mesh.ARRAY_VERTEX].size()*4
				for pt in a1[Mesh.ARRAY_VERTEX]:
					if not pt.is_finite():ok1=false
				t.check(ok1 and pack!=m and pack.surface_get_material(j)==dye and dye not in pieces_seen,"two patterns, shared fittings "+dye.resource_name)
				t.check(dye.get_shader_parameter("fiber").get_image().has_mipmaps() and dye.get_shader_parameter("normal_gl").get_image().has_mipmaps(),"fabric and relief "+dye.resource_name)
				pieces_seen.append(dye)
			t.check(g.zone.bounds(filled).size.z<b.size.z-.025,"yoke returns to the back when worn")
			filled.free()
		elif key in ["GasMask","mitts","mitt_linen"]:
			t.check(cloth is ShaderMaterial and cloth.resource_name=={"GasMask":"Seal","mitts":"Suede","mitt_linen":"Linen"}[key],"fitted field material "+key)
			var maps=[]
			for slot in ["colour","detail","response"]:
				var tex=cloth.get_shader_parameter(slot)
				t.check(tex and tex not in maps and tex.get_size()==Vector2(1024,1024) and tex.get_image().has_mipmaps(),"mipped "+slot+" "+key)
				maps.append(tex)
			if key=="GasMask":
				var window=m.surface_get_arrays(1)
				t.check(m.surface_get_material(1).resource_name=="SmokedGlass" and window[Mesh.ARRAY_TANGENT].size()==window[Mesh.ARRAY_VERTEX].size()*4,"separate convex lenses")
		elif key=="watchcap":
			t.check(cloth is ShaderMaterial and cloth.resource_name=="Skagen" and cloth.get_shader_parameter("yarn")!=g.zone.materials.pigments.tailor and cloth.get_shader_parameter("normal_gl")!=cloth.get_shader_parameter("yarn") and cloth.get_shader_parameter("depth").get_image().has_mipmaps(),"dedicated wool, tangent normals and occlusion")
		elif key in ["boots","sneakers"]:
			t.check(open_edges(a)==0 and a[Mesh.ARRAY_COLOR]!=null,"no exposed heel or loose lace ends "+key)
			var expected="OiledNubuck" if key=="boots" else "CourtCanvas"
			t.check(cloth.resource_name==expected and cloth.normal_enabled and cloth.normal_texture==cloth.roughness_texture and cloth.normal_texture!=cloth.albedo_texture and cloth.albedo_texture.get_image().has_mipmaps() and cloth.normal_texture.get_width()>=512 and cloth.roughness_texture_channel==BaseMaterial3D.TEXTURE_CHANNEL_BLUE,"separate upper colour, relief and roughness "+key)
		else:
			t.check(cloth is ShaderMaterial and cloth.resource_name=="Outfit" and cloth.get_shader_parameter("catalogue")==4+preload("res://uniforms.gd").SET.find({"fold_tee":"fold_red","fold_winter":"fold_pants"}.get(key,key)),"individual folded cloth "+key)
			t.check(cloth.get_shader_parameter("cavities").resource_name=="Cabinet_"+key and cloth.get_shader_parameter("dies").get_size()==Vector2(2048,2048) and cloth.get_shader_parameter("honing").get_image().has_mipmaps(),"label, nap and self-shadow "+key)
			var base=m.surface_get_material(0)
			t.check(base.resource_name=="NorthWeave" and base.albedo_texture==g.zone.materials.pigments.tailor and base.normal_texture==g.zone.materials.grain.tailor and base.normal_enabled and base.roughness_texture==base.normal_texture,"fabric fallback "+key)
		var icon=g.ui.icon_for(id)
		t.check(icon==g.ui.tex("item_"+key) and icon.get_size()==Vector2(72,72) and icon.get_image().get_used_rect().size.x>20,"matching photo "+key)
		obj.free()
	t.check(known.size()==14 and SET.GOODS.size()==known.size() and dyes.size()==14,"distinct textile, wool, mask, gloves and pack")
	t.check(g.zone.materials.pigments.tailor.get_image().has_mipmaps() and g.zone.materials.grain.tailor.get_image().has_mipmaps(),"distant stitching filtered")

func shirt():
	return g.skin.get_active_material(IDXS.surface(g.skin,"Shirt"))

func change(part,ids):
	for item in g.kit.home:
		if g.slots[item]==part:g.slots[item]="used"
	if ids:g.slots[ids]=part

func check_pair(sku):
	var gear=g.kit
	var mesh=g.skin
	var key=g.WORLD[sku][1] if sku else ""
	change("feet",sku)
	g.refresh()
	var shown=0
	for pair in SET.PAIR:
		for m in gear.soles_on_rig[pair]:
			if not m.visible:continue
			shown+=1
			var foot=m.get_parent()
			var index=g.rig.find_bone(foot.bone_name)
			var rest=g.rig.get_bone_global_rest(index)
			var center=rest*m.transform
			t.check(pair==key and foot.get_parent()==g.rig and foot.bone_name in ["foot_l","foot_r"] and (foot.bone_name=="foot_l")== (center.origin.x>.0),"sole follows its anatomical side "+key+" "+foot.bone_name)
			var b=center*g.zone.bounds(m)
			t.check(open_edges(m.get_node("Body").mesh.surface_get_arrays(0))==0,"closed shoe lining "+foot.bone_name+" "+key)
			t.check(absf(b.position.y)<.0001 and b.position.z<rest.origin.z and b.end.z>.087,"sole rests on floor, heel behind ankle "+key)
	t.check(shown==(2 if sku else 0),"no extra pair "+key)
	var heel=mesh.get_active_material(IDXS.surface(mesh,"Shoes"))
	t.check((heel.get_shader_parameter("ankle_rib")==true)==(not sku.is_empty()) and heel.get_shader_parameter("uniform_skin")==sku.is_empty(),"exposed ankle and footwear mutually exclusive "+key)
	if key=="wraps":
		var dye=g.drops[sku].find_children("*","MeshInstance3D",true,false)[0].get_active_material(0)
		var layers=gear.wrappings
		t.check(layers.size()==2 and layers[0]!=layers[1] and layers[0].get_shader_parameter("cavities")!=layers[1].get_shader_parameter("cavities"),"independent left and right dressings")
		for h in [100.,42.,16.,0.]:
			gear.wet[sku]=h
			g.refresh()
			for i in layers.size():
				var corner=layers[i].get_shader_parameter("cavities")
				t.check(gear.soles_on_rig.wraps[i].get_node("Body").get_active_material(0)==layers[i] and corner.resource_name=="Cabinet_wraps_"+("L" if gear.soles_on_rig.wraps[i].get_parent().bone_name=="foot_l" else "R"),"own AO follows foot "+str(i))
				t.check(layers[i].get_shader_parameter("wet_stage")==gear.stage(sku) and dye.get_shader_parameter("wet_stage")==0,"worn wrap wicking "+str(h))
	elif sku:
		var dry=gear.upper.albedo_color
		gear.wet[sku]=100.
		g.refresh()
		t.check(gear.upper.albedo_color.r<dry.r and gear.upper.metallic_specular>.5 and gear.upper!=g.drops[sku].find_children("*","MeshInstance3D",true,false)[0].mesh.surface_get_material(0),"damp changes stay on worn pair "+key)
		gear.wet[sku]=0.
		g.refresh()
		t.check(gear.upper.albedo_color==dry,"dries without changing neighbour "+key)

func photo(key,p,q):
	if not photos:return
	g.cam.look_at_from_position(g.pawn.position+p,g.pawn.position+q)
	g.ui.hide()
	for j in 4:await process_frame
	await RenderingServer.frame_post_draw
	t.check(root.get_texture().get_image().save_jpg(album+"/fit_"+key+".jpg",.96)==OK,"fitting "+key)

func run():
	if not OS.get_cmdline_user_args().has("--range") or FileAccess.file_exists("user://tishina_auto.json"):quit(2);return
	photos=not album.is_empty() and DisplayServer.get_name()!="headless"
	change_scene_to_file("res://review.tscn")
	for i in 10:await physics_frame
	g=current_scene;t.g=g
	g.set_physics_process(false)
	g.first=false
	g.active=""
	g.pawn.position=Vector3(.0,.03,1.57);g.yaw=.0;g.pawn.rotation.y=.0
	g.zone.shift.set_time(877.)
	g.ui.hide()
	stock()
	for i in 2:
		var tag=str(i)
		var style=g.identity.choose(i)
		style.height=155 if i==0 else 195
		style.weight=0 if i==0 else 4
		style.chest=4 if i else 0
		g.identity.use_style(style)
		g.identity.fitted=true
		g.actor_change()
		g.camera_tick(.2)
		for part in ["Shoes","Shin","Shorts","Shirt","Forearm"]:
			var arrays=g.skin.mesh.surface_get_arrays(IDXS.surface(g.skin,part))
			var signed=arrays[Mesh.ARRAY_TEX_UV2]
			var valid=signed!=null and signed.size()==arrays[Mesh.ARRAY_VERTEX].size()
			for j in signed.size():
				var v=arrays[Mesh.ARRAY_VERTEX][j]
				if signed[j].distance_to(Vector2(v.x,v.y))>.001:valid=false;break
			t.check(valid,"pattern cut on bind pose "+part+" "+tag)
		for sku in ["boots","shoes","wrap0",""]:
			check_pair(sku)
			await photo("foot"+tag+"_"+sku,Vector3(.381,.324,-.476),Vector3(.0,.148,-.012))
		change("feet","boots")
		change("head","cap")
		change("legs","winter_pants")
		change("pack","ruck")
		g.slots.sling1="back1"
		g.slots.sling2="back2"
		for chart in [["shirt",1],["cloth0",2],["cloth2",3],["cloth1",4],["",5]]:
			change("top",chart[0])
			g.refresh()
			t.check(shirt().get_shader_parameter("cut")==chart[1] and shirt().get_shader_parameter("packed_back") and shirt().get_shader_parameter("atelier")==g.zone.materials.pigments.tailor,"pattern follows garment "+str(chart)+" "+tag)
			t.check(g.kit.back[0].visible and g.kit.back[1].visible and g.kit.back[2].visible and g.kit.bins(2).size()==18,"both slings and pack remain available")
		change("top","cloth1")
		g.refresh()
		await frame()
		var chest=Vector3(.0,1.36+(style.height-179)*.008,.0)
		for row in [["front",Vector3(.126,.082,-.525)],["side",Vector3(-.872,.013,.042)],["back",Vector3(.332,.098,1.082)]]:
			await photo(row[0]+tag,chest+row[1],chest)
		g.slots.sling1="used"
		g.slots.sling2="used"
		g.refresh()
		await photo("bag"+tag,chest+Vector3(-.471,.022,.927),chest-Vector3(.0,.046,-.26))
		change("pack","")
		change("legs","trousers")
		change("top","shirt")
		g.refresh()
		t.check(not shirt().get_shader_parameter("packed_back") and not g.kit.back[0].visible and g.kit.bins(2).is_empty(),"shoulder straps removed with pack")
		for outfit in 6:
			g.identity.style.outfit=outfit
			g.refresh()
			t.check(shirt().get_shader_parameter("outfit")==outfit,"starter variant "+str(outfit))
			for id in ["shirt","trousers"]:
				var kit=g.drops[id].find_children("*","MeshInstance3D",true,false)[0].get_active_material(0)
				t.check(kit.get_shader_parameter("outfit")==outfit and kit.get_shader_parameter("garment")== (1 if id=="shirt" else 2),"starting pattern follows the folded garment "+id+" "+str(outfit))
			await photo("shirt"+tag+"_"+str(outfit),chest+Vector3(.248,.019,-.638),chest-Vector3.UP*.153)
	print("RESULT ",t.count," checks, ",t.errors," failures")
	await t.finish()
