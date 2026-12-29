extends "res://verify_north_light.gd"
# Examine the actual GLB cache, including the meshes derived from held props.
const Finish=preload("res://shore_materials.gd")
const Index=preload("res://skin_checks.gd")
const Wagon=preload("res://wagon_body.gd")
const FILTER=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
var book={}

func tray(id):
	var n=g.zone.make_asset(id)
	var known={}
	var largest=0
	var count=0
	var reused=0
	var ok=true
	var chain=true
	for mesh in n.find_children("*","MeshInstance3D",true,false):
		for j in mesh.mesh.get_surface_count():
			var mat=mesh.get_active_material(j)
			if id in ["sling1","sling2","double12"]:
				if not mat is ShaderMaterial or mat.shader!=preload("res://burnished.gdshader"):
					ok=false
					continue
				var cavity=mat.get_shader_parameter("cavities")
				ok=ok and cavity!=null and cavity.resource_name=="Cabinet_"+id and mesh.mesh.has_meta(&"counts")
				if known.has(mat):
					reused+=1
					continue
				known[mat]=true
				book[id+"/coating"]=mat
				for param in ["cavities","field","honing"]:
					var layer=mat.get_shader_parameter(param)
					chain=chain and layer!=null and layer.get_image().has_mipmaps()
				count+=1
				continue
			if not mat is BaseMaterial3D or not mat.albedo_texture:continue
			var key=mat.resource_name
			var tex=mat.albedo_texture
			if known.has(mat):
				reused+=1
				continue
			known[mat]=true
			book[id+"/"+key]=mat
			chain=chain and mat.texture_filter==FILTER and tex.get_image().has_mipmaps()
			largest=maxi(largest,maxi(tex.get_width(),tex.get_height()))
			chain=chain and tex.get_size()==mat.get_meta("source_size",Vector2.ZERO)
			count+=1
			if id.begins_with("quay_") or id=="car":
				var rubber="tire" in key.to_lower()
				ok=ok and mat.roughness>.38 and mat.roughness<.88 and (mat.roughness>.8 if rubber else mat.metallic>.12)
			elif "Bullet" in key or key=="M4_D" or "Receiver" in key:
				ok=ok and mat.roughness<.62 and mat.metallic>.17
			elif "Stock" in key:
				ok=ok and mat.roughness>.66 and mat.metallic==0.
	n.free()
	t.check(count>0 and chain,"filtered field print "+id)
	t.check(ok,"substrate "+id)
	print("SHEETS ",id," distinct ",count," repeated references ",reused," native edge ",largest)
	return reused

func same_dye():
	var photo=Image.create_empty(2048,1024,false,Image.FORMAT_RGBA8)
	var source=ImageTexture.create_from_image(photo)
	var ready=Finish.field_copy(source)
	t.check(source.get_size()==ready.get_size() and ready.get_image().has_mipmaps() and Finish.field_copy(ready)==ready,"retain all 2048 atlas columns and reuse mip chain")
	var actor=g.identity
	g.slots.merge({"cloth1":"top","shirt":"p2","glove":"hands"},true)
	var hands=g.hand_view.get_child(0).find_children("*","MeshInstance3D",true,false)[0]
	var fabrics={}
	for swatch in actor.DYES.size():
		var seen=[]
		for skin in [0,4]:
			actor.style.coat=swatch;actor.style.skin=skin;actor.use_style(actor.style)
			g.refresh()
			var cloth=g.skin.get_active_material(Index.surface(g.skin,"Shirt")).get_shader_parameter("base")
			var sleeve=g.skin.get_active_material(Index.surface(g.skin,"Forearm")).get_shader_parameter("base")
			var wrist=hands.get_active_material(Index.surface(hands,"Forearm")).get_shader_parameter("base")
			var matches=cloth==sleeve and sleeve==wrist
			for material in g.guns.arms_palette.sleeves:
				matches=matches and material.get_shader_parameter("base")==wrist
			t.check(matches,"three sleeves and jacket "+str(swatch)+" skin "+str(skin))
			seen.append(cloth)
		t.check(seen[0]==seen[1] and seen[0].get_luminance()>.186,"dye and complexion independent "+str(swatch))
		fabrics[seen[0]]=true
	t.check(fabrics.size()==actor.DYES.size(),"six separate cloth pigments")
	var wet=g.kit.coat_color().darkened(.375)
	t.check(actor.cloth_tint(wet).get_luminance()<actor.cloth_tint(g.kit.coat_color()).get_luminance()*.74,"soaked jacket retains darkening")

func trip():
	if not OS.get_cmdline_user_args().has("--motor") or FileAccess.file_exists("user://tishina_auto.json"):quit(2);return
	proof=OS.get_environment("NORTH_QA_PROOF")
	if not proof:quit(2);return
	change_scene_to_file("res://review.tscn");await scene_changed
	for i in 9:await physics_frame
	g=current_scene;t.g=g;g.set_physics_process(false);g.running_tests=true;g.field_test=false
	m=g.motor;m.release(g)
	var repeated=0
	for id in ["ref_m4","ref_romero","sling1","sling2","double12","quay_estate","quay_bmw","quay_porsche","quay_renault","car","desk_phone","computer_monitor","computer_keyboard","crt","Animal_Rat"]:
		repeated+=tray(id)
	t.check(repeated>5,"shared GLB surfaces exercised")
	var cached=g.zone.make_asset("sling1")
	var was_active=g.active
	g.active="sling1";g.refresh()
	var in_hand=g.pov_prop.find_child("Main",true,false)
	var on_table=cached.get_node("Main")
	t.check(book.has("ref_m4/M4_D") and in_hand.mesh==on_table.mesh and in_hand.get_active_material(0)==on_table.get_active_material(0) and book["sling1/coating"]==on_table.get_active_material(0),"one carbine mesh and coating on table and in hand")
	g.active=was_active;g.refresh()
	cached.free()
	for wreck in [false,true]:
		var coach=Wagon.new();coach.wreck=wreck;coach.materials(g.zone)
		var sheet=coach.paints[3]
		t.check(sheet.albedo_texture==book["car/cartexture"].albedo_texture and sheet.texture_filter==FILTER and (sheet.metallic<.05 if wreck else sheet.metallic>.12),"burnt and intact bodies "+str(wreck))
	var tuft=g.terrain.verge
	var arrays=tuft.multimesh.mesh.surface_get_arrays(0)
	t.check(tuft.material_override.vertex_color_use_as_albedo and arrays[Mesh.ARRAY_COLOR].size()>=50 and arrays[Mesh.ARRAY_INDEX].size()==90 and tuft.multimesh.instance_count>1000,"coloured blades in one batch")
	await dress(1,2)
	same_dye()
	print("RESULT %d checks, %d failures"%[t.count,t.errors])
	await t.finish()
