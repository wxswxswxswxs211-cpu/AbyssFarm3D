extends "res://verify_portraits.gd"
const Fields=preload("res://skin_fields.gd")
const Index=preload("res://skin_checks.gd")
const Visage=preload("res://visage.gd")

func material(body:MeshInstance3D,key):
	var slot=Index.surface(body,key)
	t.check(slot!=-1,key+" visible surface")
	return body.get_active_material(slot)

func shared(mat):
	return mat is ShaderMaterial and mat.get_shader_parameter("cutis")==Fields.master.cutis and mat.get_shader_parameter("cutis_finish")==Fields.master.cutis_finish

func remove(slot):
	for item in g.kit.home:
		if g.slots[item]==slot:g.slots[item]="used"

func sample_layers(sex,origin):
	var stamp=str(sex)+" "+str(origin)
	ui.select_person(sex)
	ui.select_person(ui.selected,origin)
	await process_frame
	remove("hands");remove("feet");remove("top")
	var cloth=null
	var sample=null
	for j in g.identity.SKINS.size():
		ui.draft.skin=j
		ui.draft.eyes=(j+3)%5
		ui.refresh_person()
		g.looks.fix_lids(1. if j==2 else 0.)
		var body=ui.display.get_node(g.actor.get_path_to(g.skin))
		var mat=material(body,"Face")
		var strands=material(body,"Cilia")
		var arm=material(body,"Forearm")
		var hand=material(body,"Gloves")
		var foot=material(body,"Shoes")
		var jacket=material(body,"Shirt")
		var dye=Color(g.identity.SKINS[j])
		var id=stamp+"/"+str(j)
		t.check(mat==g.looks.face_mat and shared(mat) and g.looks.fibre_mat==strands and strands.get_shader_parameter("ciliary")==Fields.master.ciliary,"independent layers "+id)
		t.check(arm.get_shader_parameter("tone")==dye and hand.get_shader_parameter("tone")==dye and mat.get_shader_parameter("complexion")==dye and foot.get_shader_parameter("tone")==dye,"one skin choice across body "+id)
		t.check(shared(arm) and shared(hand) and shared(foot),"shared skin fields "+id)
		var gun_arms=g.guns.arms_palette.materials
		var same=gun_arms.size()==2
		for surface in gun_arms:
			same=same and shared(surface) and surface.get_shader_parameter("tone")==dye and surface.get_shader_parameter("limb_kind")==1 and surface.get_shader_parameter("wrapped_palm")
		t.check(same,"shared first person material "+id)
		var linked=true
		for key in ["close_lids","opening","mira","east","breathe","under_hood","complexion"]:
			linked=linked and strands.get_shader_parameter(key)==mat.get_shader_parameter(key)
		t.check(linked and strands.get_shader_parameter("close_lids")==float(j==2) and strands.get_shader_parameter("opening")==float(ui.draft.eyes-2)*.5,"linked eyelids "+id)
		if j==0:
			cloth=jacket.get_shader_parameter("base")
			sample=jacket.get_shader_parameter("mill")
		t.check(cloth==jacket.get_shader_parameter("base") and sample==jacket.get_shader_parameter("mill") and not jacket.get_shader_parameter("uniform_skin"),"cloth dye unchanged "+id)
	var mesh=g.skin.mesh
	var face=Index.surface(g.skin,"Face")
	var band=Index.surface(g.skin,"Cilia")
	var src=Visage.fetch(sex==1,origin).mesh
	t.check(mesh.surface_get_array_index_len(band)==560*3 and mesh.surface_get_array_len(band)==376 and mesh.surface_get_array_index_len(face)+mesh.surface_get_array_index_len(band)==src.surface_get_array_index_len(0),"all source triangles accounted for "+stamp)
	var array=mesh.surface_get_arrays(band)
	var active=0
	var linked_bones=true
	for i in mesh.surface_get_array_len(band):
		var c=array[Mesh.ARRAY_COLOR][i]
		linked_bones=linked_bones and array[Mesh.ARRAY_WEIGHTS][i*4]>.999 and roundi(c.b*8.) in [2,3]
		if roundi(c.b*8.)==3 and abs(c.r*.025-.02)>.0004:active+=1
	print("BIND ",stamp," mobile lid vertices ",active," near ",mesh.surface_get_array_index_len(face)/3," distant ",mesh.get_meta("face_lods").values()[0].size()/3)
	t.check(linked_bones and active>48,"head bone and mobile lash strip "+stamp)
	g.looks.fix_lids(.0,true)
	g.slots.glove="hands";g.refresh()
	var hands=true
	for surface in g.guns.arms_palette.materials:hands=hands and surface.get_shader_parameter("limb_kind") in [3,4] and surface.get_shader_parameter("wrapped_palm")
	t.check(hands and not material(g.skin,"Gloves").get_shader_parameter("uniform_skin"),"gloves conceal cutis "+stamp)

func run():
	if not OS.get_cmdline_user_args().has("--fitting") or FileAccess.file_exists("user://tishina_auto.json"):quit(2);return
	change_scene_to_file("res://review.tscn")
	await scene_changed
	g=current_scene;t.g=g
	await t.wait_frames(7)
	g.set_physics_process(false)
	ui=g.studio()
	for key in ["cutis","cutis_finish","ciliary"]:
		var size=512 if key=="ciliary" else 2048
		var read=Fields.load_field(key)
		t.check(read==Fields.load_field(key) and read.get_size()==Vector2(size,size),"single definition "+key)
		var data=Image.new()
		var status=data.load_dds_from_buffer(FileAccess.get_file_as_bytes("res://finishes/"+key+".dds"))
		t.check(status==OK and data.get_mipmap_count()==(9 if size==512 else 11) and data.get_format()==(Image.FORMAT_RGBA8 if size==512 else Image.FORMAT_RGTC_RG),"lower levels "+key)
	for sex in 2:
		for origin in 2:await sample_layers(sex,origin)
	var atlas=Fields.freckles()
	t.check(Fields.master.size()==4 and Fields.master.has_all(["ciliary","cutis","cutis_finish","sunmarks"]),"four shared textures for four survivors")
	t.check(atlas==Fields.freckles() and atlas.get_size()==Vector2(2048,1536),"single cached four-face atlas")
	print("RESULT ",t.count," checks, ",t.errors," failures")
	await t.finish()
