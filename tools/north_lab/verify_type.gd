extends "res://verify_north_light.gd"
# Disposable Forward+ --motor capture. Deliberately resize the same window
# while both character previews are open, and exercise world building signs.
const Type=preload("res://pixel.gd")
const SIZES=[Vector2i(1280,720),Vector2i(1920,1080),Vector2i(2560,1440),Vector2i(3840,2160),Vector2i(1366,768)]

func check_view(room:SubViewport,logical:Vector2,size:Vector2i):
	var scale=maxf(1.,minf(size.x/1366.,size.y/768.))
	var expected=logical*scale
	t.check(absf(room.size.x-expected.x)<1. and absf(room.size.y-expected.y)<1.,"physical sampling "+str(room.size)+" within "+str(size))
	t.check(room.msaa_3d==Viewport.MSAA_4X and room.get_texture().get_size()==Vector2(room.size),"resolve to live viewport "+str(size))

func labels():
	var n=0
	var problems=[]
	for label in g.ui.find_children("*","Label",true,false):
		if not label.is_visible_in_tree() or label.text.strip_edges().is_empty():continue
		n+=1
		var f=label.get_theme_font("font")
		var px=label.get_theme_font_size("font_size")
		var w=0.
		for row in label.text.split("\n"):
			w=maxf(w,f.get_string_size(row,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x)
		if label.texture_filter!=CanvasItem.TEXTURE_FILTER_LINEAR or f!=Type.face(px) or w>label.size.x+1.:
			problems.append([label.text,label.size.x,w])
	t.check(n>=18 and problems.is_empty(),"overlay "+str(n)+" labels fit "+str(problems))

func resize_view(w):
	root.size=w
	for i in 4:await process_frame
	await RenderingServer.frame_post_draw
	t.check(root.size==w,"real window "+str(w))

func compare():
	stamp="typeset_"
	var f=Type.face()
	var title=Type.face(Type.TITLE)
	var paint=Type.face(Type.FIELD,true)
	t.check(f!=title and title!=paint and f==Type.face() and f.base_font==title.base_font,"reuse text caches across the interface")
	t.check(f.get_font_name().contains("Roboto") and f.fallbacks[0].get_font_name().contains("Noto"),"embedded alphabet and Chinese")
	t.check(paint.base_font.generate_mipmaps and not f.base_font.generate_mipmaps,"mips only on physical signs")
	var home=M.ORIGIN+M.DOORS[M.HOSPITAL]
	await relocate(home+Vector3(0,.032,1.6))
	time_at(11,13.65)
	port.opened[M.HOSPITAL]=true;port.angles[M.HOSPITAL]=1.58;port.leaves[M.HOSPITAL].rotation.y=1.58
	var count=0
	var failed=[]
	for lab in g.find_children("*","Label3D",true,false):
		count+=1
		if lab.font!=paint or lab.font_size!=Type.FIELD or lab.texture_filter!=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC:
			failed.append(lab.text)
		for c in lab.text:
			if not paint.has_char(c.unicode_at(0)) and not c in ["\n"," "]:failed.append(c)
	t.check(count>8 and failed.is_empty(),"paint "+str(count)+" labels + glyphs "+str(failed.slice(0,12)))
	await dress(0,0)
	g.first=false;g.active="";g.refresh();g.ui.show()
	g.toggle_bag();g.ui.status()
	for sz in SIZES:
		await resize_view(sz)
		check_view(g.ui.room,Vector2(346,482),sz)
		labels()
		if sz.x in [1280,2560]:await picture("bag"+str(sz.x))
	g.toggle_bag()
	t.check(g.ui.room.render_target_update_mode==SubViewport.UPDATE_DISABLED,"close clothing preview")
	g.identity.locked=false;g.studio().open()
	g.studio().select_person(1);g.studio().yaw=-.36;g.studio().toggle_focus(true)
	for sz in SIZES:
		await resize_view(sz)
		check_view(g.studio().room,g.studio().STUDIO.size,sz)
		if sz.x in [1280,2560]:await picture("face"+str(sz.x))
