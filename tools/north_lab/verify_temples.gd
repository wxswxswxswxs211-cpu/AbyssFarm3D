extends "res://verify_groom_cards.gd"

const Locks=preload("res://hair_styles.gd")

func profile():
	Locks.prepare()
	var families={}
	for cut in Locks.NAMES.size():
		for who in 4:
			var title=str(cut)+"/"+str(who)
			var sheet=Locks.shadow_for(cut,bool(who%2),who/2)
			t.check(sheet.get_size()==Vector2(160,80) and sheet==Locks.shadow_for(cut,bool(who%2),who/2),"persistent field "+title)
			var im=sheet.get_image()
			t.check(im!=null and im.get_format()==Image.FORMAT_RG8 and im.has_mipmaps(),"mipped head field "+title)
			var data=im.get_data().slice(0,160*80*2)
			t.check(not families.has(hash(data)),"distinct guide "+title)
			families[hash(data)]=true
			var min_=255
			var max_=0
			var moved=0
			var empty=0
			for i in range(0,data.size(),2):
				min_=mini(min_,data[i]);max_=maxi(max_,data[i])
				if abs(data[i]-data[i+1])>=3:moved+=1
				if data[i]<17:empty+=1
			t.check(min_==0 and max_>=160 and empty>270 and moved>96,"both growth endpoints "+title)
	t.check(families.size()==40 and Locks.masks.size()==40,"ten cuts on four original faces")

func sample_locks(label,part,on):
	var amount=1. if on else 0.
	g.looks.face_mat.set_shader_parameter("shade_detail",amount)
	for crop in [part,g.looks.under,g.looks.hem]:
		if is_instance_valid(crop) and crop.visible:Locks.apply_to(crop,"comb_detail",amount)
	await t.wait_frames(4)
	await RenderingServer.frame_post_draw
	var im=ui.room.get_texture().get_image()
	t.check(im.get_size()==RES and im.save_png(proof_path(label))==OK,"proof "+label)
	return im

func compare_pair(label,a,b):
	# Same light and atlas, down to the same pose. No artist render.
	var affected=0
	var high=0
	var light=.0
	var reference=.0
	var total=0.
	for v in range(10,a.get_height()-1,4):
		for u in range(16,a.get_width()-1,4):
			var x=a.get_pixel(u,v).get_luminance()
			var y=b.get_pixel(u,v).get_luminance()
			total+=absf(y-x)
			reference+=x;light+=y
			if absf(x-y)>.014:affected+=1
			if absf(x-y)>.244:high+=1
	print("ROOT ",label," changed ",affected," hard ",high," mean difference ",total/maxf(reference,.01)," level ",light/maxf(reference,.01))
	t.check(affected>290 and high<34,"local filtered variation "+label)
	t.check(light>reference*.828 and light<reference*1.118,"controlled exposure "+label)

func run():
	if DisplayServer.get_name()=="headless":
		# Headless renderers may discard texture data. Read the baked fields
		# without loading the player when running the separate data audit.
		var pkg=JSON.parse_string(FileAccess.get_file_as_string("res://hair_penumbra.json"))
		t.check(pkg.sources.size()==10 and pkg.fields.size()==40,"geometry table size")
		var roots=FileAccess.get_file_as_string("res://hair_contact.json").replace("\r\n","\n")
		t.check(pkg.contact==roots.sha256_text().left(16),"shadow uses current signed head fit")
		for i in 10:
			var model="res://art/visage_cut%d.glb"%i
			t.check(FileAccess.get_sha256(model).left(16)==pkg.sources[i],"same guide for "+model)
			for j in 4:
				var raw=Marshalls.base64_to_raw(pkg.fields[4*i+j]).decompress(25600,FileAccess.COMPRESSION_DEFLATE)
				t.check(raw.size()==25600 and raw.has(0) and raw.has(200),"working coverage "+str(i)+"/"+str(j))
		print("RESULT ",t.count," checks, ",t.errors," failures")
		quit(int(t.errors!=0));return
	if not OS.get_cmdline_user_args().has("--fitting"):quit(2);return
	profile()
	change_scene_to_file("res://review.tscn")
	await scene_changed
	g=current_scene;t.g=g
	await t.wait_frames(10)
	g.set_physics_process(false)
	ui=g.studio();ui.room.size=RES;prefix="temple_"
	var names=[["ilya","chuan"],["mira","lan"]]
	for sex in 2:
		ui.select_person(sex)
		for origin in 2:
			var id=names[sex][origin]
			g.slots.cap="used"
			ui.select_person(sex)
			ui.select_person(ui.selected,origin)
			await process_frame
			var default_cut=ui.draft.hair
			var variants=[default_cut]
			if not OS.get_cmdline_user_args().has("--quick"):variants.append_array([[5,0],[4,3],[8,1],[6,7]][origin+sex*2])
			for cut in variants:
				var label=id+"_"+str(cut)
				await shot(label+"_ref",-.08 if cut==default_cut else .893,{"hair":cut,"beard":0,"skin":0},.245,.049)
				var part=g.looks.hair.get_child(cut)
				var no=await sample_locks(label+"_former",part,false)
				var yes=await sample_locks(label+"_present",part,true)
				compare_pair(label,no,yes)
				var paint=g.looks.face_mat
				t.check(paint.get_shader_parameter("forelock")==Locks.shadow_for(cut,bool(sex),origin),"bound head "+label)
				t.check(not paint.get_shader_parameter("visor"),"clear forehead "+label)
				t.check(visible_copy(part)!=null,"same wearer "+label)
			g.slots.cap="head"
			await shot(id+"_wool",.797,{"hair":default_cut},.316,.031)
			t.check(g.looks.face_mat.get_shader_parameter("visor") and not g.looks.hair.visible,"cap replaces fringe "+id)
	print("RESULT ",t.count," checks, ",t.errors," failures")
	quit(int(t.errors!=0))
