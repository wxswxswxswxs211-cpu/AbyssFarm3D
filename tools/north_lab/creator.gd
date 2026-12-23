extends Control
const Pixel=preload("res://pixel.gd")
const CLASSES=["幸存者","动物","近战","动作"]
const LISTS=[[],["cast_06_00","cast_14_00"],["tool_fire_axe","tool_baseball_bat","tool_katana","tool_machete","tool_police_baton"],["ref_m4","ref_romero"]]
const NAMES=[[],["家鸡","奶牛"],["消防斧","棒球棍","武士刀","砍刀","警棍"],["M4","Romero"]]
const DETAILS=["发型","胡子","肤色","服装","下颌","眉眼","鼻形","胸围","身高"]
const KEYS=["hair","beard","skin","coat","jaw","brow","nose","chest","height"]
const LOCKS=[["原造型","短发","齐肩","束发"],["无","短须","络腮","长须"]]
const GOLD=Color("e8b25e")
const WHITE=Color("edece2")
const MUTED=Color("aeb7b3")
const DARK=Color("151c1e")
const FAINT=Color("3a4749")
var g
var idc
var room:SubViewport
var camera:Camera3D
var display:Node3D
var anim:AnimationPlayer
var stage:Node3D
var category=0
var page=0
var selected=0
var draft={}
var icons={}
var hover=""
var zones={}
var drag=false
var zoom=false
var yaw=-.23
var action=0
var current_action=""
var baking=false
var built=false
var pending=""
func setup(game):
	g=game;idc=g.identity;size=Vector2(1366,768)
	hide()
	mouse_filter=Control.MOUSE_FILTER_STOP
	set_process(false)
func init_stage():
	if built:return
	built=true
	# Restoring a life and loading the range both skip the editor entirely.
	room=SubViewport.new()
	camera=Camera3D.new()
	stage=Node3D.new()
	room.size=Vector2i(478,560);room.own_world_3d=true
	room.transparent_bg=true;room.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	add_child(room);room.add_child(camera);room.add_child(stage)
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.environment=Environment.new()
	camera.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	camera.environment.ambient_light_color=Color("e2eefc")
	camera.environment.ambient_light_energy=.59;camera.near=.012
	for v in [[Vector3(-34,-38,0),"ffe6c9",1.48],[Vector3(-24,132,0),"b5d7ff",1.9],[Vector3(-12,31,0),"eef6ff",.39]]:
		var light=DirectionalLight3D.new();room.add_child(light)
		light.rotation_degrees=v[0];light.light_color=Color(v[1]);light.light_energy=v[2]
func open():
	if idc.locked or visible:return
	init_stage()
	g.ui.hud.hide();g.ui.pause.hide()
	show();set_process(true)
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	room.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	select_person(0)
func select_person(index):
	category=0;page=int(index/12);selected=index;zoom=false
	draft=idc.choose(index)
	refresh_person()
func refresh_person():
	idc.fitted=true;idc.use_style(draft)
	g.actor_change()
	g.actor.hide()
	clear_stage()
	display=g.actor.duplicate(7);stage.add_child(display);display.show()
	display.rotation.y=0.
	anim=display.find_children("*","AnimationPlayer",true,false)[0]
	anim.play("idle",0.);anim.advance(0.);anim.speed_scale=.68
	frame();queue_redraw()
func clear_stage():
	if is_instance_valid(display):display.free()
	anim=null;current_action=""
	stage.rotation=Vector3.ZERO
func frame():
	var y=.898*idc.factor()
	camera.size=2.06*idc.factor()
	if zoom:y=1.542*idc.factor();camera.size=.71*idc.factor()
	if category==1:y=.63;camera.size=2.64
	if category==2:y=.84;camera.size=2.26
	if category!=3:camera.position=Vector3(0,y,4.)
	stage.rotation.y=yaw
func set_category(index):
	zoom=false;page=0;category=index;yaw=-.23
	if not index:
		selected=draft.id;page=int(selected/12);refresh_person()
	else:preview(0)
func preview(index):
	clear_stage();selected=index;action=0
	display=g.zone.make_asset(LISTS[category][selected]);stage.add_child(display)
	if category==1:yaw=-.88
	if category==3:
		anim=display.find_children("*","AnimationPlayer",true,false)[0]
		yaw=-.83
		play_reference(0)
	frame();queue_redraw()
func play_reference(n):
	action=n
	var search=[["|Idle|","|Reload|","|Reload_Empty|"],["2hrAim","2hrReloadJ","2hrAimIS"]][selected][n]
	for clip in anim.get_animation_list():
		if (not selected and clip.begins_with("Armature") and search in clip) or (selected and clip.ends_with(search)):
			current_action=clip
			anim.play(clip,0.);anim.seek(.001,true);anim.speed_scale=.78
			camera.position=Vector3(0,1.32,3) if selected==0 else Vector3(0,-.19,3)
			camera.size=1.32 if selected==0 else 1.34
			break
	queue_redraw()
func edit(i,step):
	var key=KEYS[i]
	var low=155 if key=="height" else 0
	var hi=idc.LIMITS[key]
	if i>=4:draft[key]=clampi(draft[key]+step,low,hi)
	else:draft[key]=wrapi(draft[key]+step,low,hi+1)
	refresh_person()
func confirm():
	if category!=0 or idc.locked or not visible or baking:return
	idc.use_style(draft);idc.locked=true;idc.fitted=true
	clear_stage()
	room.render_target_update_mode=SubViewport.UPDATE_DISABLED
	hide();set_process(false)
	g.actor_change();g.play.posture(0,true)
	var fitting=g.field_test and g.fitting
	if fitting:preload("res://field_test.gd").outfit(g)
	g.camera_tick(.2)
	g.ui.status()
	g.frames=0
	Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
	if fitting:
		g.notify("试穿不读写存档    Tab 换装    K 修剪    F8 测试重生",8.)
		return
	g.notify("沿着门牌 12 进店，找桌上的两罐食物",6)
	g.store_game(g.auto_path())
func _process(_dt):
	if category==3 and anim and current_action and not anim.is_playing():anim.play(current_action)
func line(x,y,w,c=FAINT):
	draw_rect(Rect2(x,y,w,1),c)
func label(t,x,y,width,c=WHITE,sz=12,align=HORIZONTAL_ALIGNMENT_LEFT):
	draw_string(Pixel.face(),Vector2(x,y),str(t),align,width,sz,c)
func hit(k,r):
	zones[k]=r
	return k==hover
func button(k,t,r,on=false):
	var hot=hit(k,r)
	draw_rect(r,GOLD if on else Color("44504d") if hot else Color("283336"))
	label(t,r.position.x,r.position.y+r.size.y*.5+5,r.size.x,DARK if on else GOLD if hot else WHITE,12,HORIZONTAL_ALIGNMENT_CENTER)
func portrait_path(index):
	return "res://art/portrait_scout.png" if index==10 else "res://art/portrait_%02d.png"%index
func icon(index):
	var key=portrait_path(index)
	if not icons.has(key) and FileAccess.file_exists(key):
		var im=Image.load_from_file(ProjectSettings.globalize_path(key))
		if im:icons[key]=ImageTexture.create_from_image(im)
	return icons.get(key)
func _draw():
	if not built or draft.is_empty():return
	zones.clear()
	draw_rect(Rect2(0,0,1366,768),Color("111719"))
	draw_rect(Rect2(438,0,490,768),Color("1c2628"))
	for i in range(45):
		var pad=i*5
		draw_rect(Rect2(440+pad,83+pad,486-2*pad,571-2*pad),Color(0.45,0.55,0.55,.012))
	for x in range(459,914,28):
		draw_rect(Rect2(x,85,1,563),Color("a3c4bd09"))
	for y in range(93,650,28):line(441,y,485,Color("a3c4bd0b"))
	for y in range(3,764,4):line(0,y,1366,Color("04080b12"))
	label("TISHINA",42,50,220,WHITE,24)
	draw_rect(Rect2(229,29,2,24),GOLD)
	label("北岸   /   人员档案",252,47,200,MUTED)
	label("NORTH DISTRICT    /    12",1000,48,314,MUTED,12,HORIZONTAL_ALIGNMENT_RIGHT)
	line(40,76,1286)
	for i in 4:button("tab"+str(i),CLASSES[i],Rect2(42+i*93,105,88,36),category==i)
	var total=38 if not category else LISTS[category].size()
	var pages=ceili(total/12.)
	for j in range(12):
		var i=page*12+j
		if i>=total:break
		var x=42+(j%3)*124
		var y=160+int(j/3)*117
		var r=Rect2(x,y,116,109)
		var hot=hit("slot"+str(i),r)
		var on=i==selected
		draw_rect(r,Color("48483e") if on else Color("354140") if hot else Color("222c2e"))
		if not category:
			var pic=icon(i)
			if pic:draw_texture_rect(pic,Rect2(x+17,y,82,82),false)
		else:label("%02d"%(i+1),x,y+52,115,GOLD if on else MUTED,24,HORIZONTAL_ALIGNMENT_CENTER)
		draw_rect(Rect2(x,y+82,116,27),GOLD if on else Color("2e383b"))
		label(idc.display_name(i) if category==0 else NAMES[category][i],x,y+100,116,DARK if on else WHITE,12,HORIZONTAL_ALIGNMENT_CENTER)
		if on or hot:draw_rect(r,GOLD if on else MUTED,false,2)
	if not category:
		button("previous","<  上页",Rect2(42,637,98,32))
		button("next","下页  >",Rect2(306,637,100,32))
		label("%02d  /  %02d"%[page+1,pages],148,659,153,MUTED,12,HORIZONTAL_ALIGNMENT_CENTER)
	var person=category==0
	label("NO. %02d    /    %02d"%[selected+1,total],462,111,180,GOLD)
	if person:label("女" if g.female else "男",830,111,71,MUTED,12,HORIZONTAL_ALIGNMENT_RIGHT)
	if person and not zoom:
		for n in [1.,.76,.46]:
			draw_set_transform(Vector2(682,609),0.,Vector2(n,.16*n))
			draw_circle(Vector2.ZERO,117,Color("060a0c42"))
			draw_set_transform(Vector2.ZERO,0.,Vector2.ONE)
	draw_texture_rect(room.get_texture(),Rect2(444,91,478,560),false)
	hit("turn",Rect2(445,115,475,503))
	label(idc.display_name(selected) if person else NAMES[category][selected],449,656,465,WHITE,24,HORIZONTAL_ALIGNMENT_CENTER)
	if person:
		button("zoom","全身" if zoom else "看脸",Rect2(838,607,65,32))
		label("自定义",964,128,258,WHITE,24)
		button("reset","重置",Rect2(1244,101,75,34))
		line(965,154,354)
		for i in 9:
			var y=181+i*47
			var v=draft[KEYS[i]]
			label(DETAILS[i],966,y+5,100,MUTED)
			button("dec"+str(i),"<",Rect2(1060,y-15,32,30))
			button("inc"+str(i),">",Rect2(1286,y-15,32,30))
			if i<2:label(LOCKS[i][v],1099,y+5,180,WHITE,12,HORIZONTAL_ALIGNMENT_CENTER)
			elif i<4:
				var list=idc.SKINS if i==2 else idc.DYES
				for k in list.size():
					var swatch=Rect2(1106+k*28,y-9,20,18)
					var hot=hit("pick%d.%d"%[i,k],swatch.grow(3))
					draw_rect(swatch,Color(list[k]))
					if v==k or hot:draw_rect(swatch.grow(3),GOLD if v==k else WHITE,false,2)
			else:
				var width=116 if i==8 else 158
				var part=(v-155)/40. if i==8 else v/4.
				hit("slider"+str(i),Rect2(1110,y-13,width,28))
				draw_rect(Rect2(1110,y-2,width,4),FAINT)
				draw_rect(Rect2(1110,y-2,width*part,4),GOLD)
				draw_rect(Rect2(1107+round(width*part),y-8,6,16),WHITE)
				if i==8:label(str(v)+" cm",1233,y+5,50,WHITE)
		line(966,593,353)
		label("进入后外观锁定。死亡后随机生成新角色。",966,624,360,MUTED)
		button("random","随机外观",Rect2(965,644,354,34))
	else:
		label("动作参考" if category==3 else "模型预览",966,128,340,WHITE,24)
		line(966,154,350)
		label("仅供查看，不能作为幸存者进入街区。",966,193,350,MUTED)
		if category==3:
			for i in 3:
				button("anim"+str(i),[["持枪","换弹","空仓换弹"],["持枪","换弹","瞄准"]][selected][i],Rect2(965,231+i*52,340,42),action==i)
		button("return","返回人物选择",Rect2(965,616,354,42))
	line(40,694,1286)
	label("拖动旋转    /    滚轮缩放",451,738,460,MUTED,12,HORIZONTAL_ALIGNMENT_CENTER)
	label("A / D    切换模型",42,738,310,MUTED)
	if person:
		var hot=hit("confirm",Rect2(965,709,354,46))
		draw_rect(zones.confirm,Color("f7ce89") if hot else GOLD)
		label("试穿   /   不存档    >" if g.field_test and g.fitting else "进入街区    >",965,742,354,DARK,24,HORIZONTAL_ALIGNMENT_CENTER)
func at(pos):
	for key in zones:
		if zones[key].has_point(pos):return key
	return ""
func activate(key,pos):
	if key=="confirm":confirm();return
	if key=="reset":select_person(selected)
	elif key=="zoom":zoom=not zoom;frame()
	elif key=="random":
		draft=idc.roll();selected=draft.id;page=int(selected/12);refresh_person()
	elif key=="previous" or key=="next":page=posmod(page+(1 if key=="next" else -1),4)
	elif key=="return":set_category(0)
	elif key.begins_with("tab"):set_category(int(key[-1]))
	elif key.begins_with("slot"):
		if category==0:select_person(int(key.substr(4)))
		else:preview(int(key.substr(4)))
	elif key.begins_with("dec") or key.begins_with("inc"):edit(int(key[-1]),1 if key.begins_with("inc") else -1)
	elif key.begins_with("pick"):draft[KEYS[int(key[4])]]=int(key[-1]);refresh_person()
	elif key.begins_with("anim"):play_reference(int(key[-1]))
	elif key.begins_with("slider"):
		var i=int(key[-1]);var rect=zones[key]
		var p=clampf((pos.x-rect.position.x)/rect.size.x,0.,1.)
		draft[KEYS[i]]=roundi(155+40*p) if i==8 else roundi(p*4.)
		refresh_person()
	queue_redraw()
func _input(e):
	if not visible or baking:return
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode in [KEY_A,KEY_D,KEY_LEFT,KEY_RIGHT]:
			var delta=1 if e.keycode in [KEY_D,KEY_RIGHT] else -1
			if category==0:select_person(posmod(selected+delta,38))
			else:preview(posmod(selected+delta,LISTS[category].size()))
		elif e.keycode==KEY_ENTER:confirm()
	elif e is InputEventMouseMotion:
		if drag:
			yaw+=e.relative.x*.012;stage.rotation.y=yaw
		elif pending:activate(pending,e.position)
		else:
			var key=at(e.position)
			if key!=hover:hover=key;queue_redraw()
	elif e is InputEventMouseButton:
		if e.button_index==MOUSE_BUTTON_LEFT:
			var key=at(e.position)
			drag=e.pressed and key=="turn"
			pending=key if e.pressed and key.begins_with("slider") else ""
			if e.pressed:activate(key,e.position)
		elif e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			if category==0:zoom=e.button_index==MOUSE_BUTTON_WHEEL_UP;frame()
			else:camera.size=clampf(camera.size*(.88 if e.button_index==MOUSE_BUTTON_WHEEL_UP else 1.14),.15,6.)
	get_viewport().set_input_as_handled()
func bake():
	baking=true;open()
	for index in 38:
		select_person(index);zoom=true;frame()
		camera.size=(.735 if index==10 else .68)*idc.factor()
		camera.position.y=(1.555 if index==10 else 1.493)*idc.factor()
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var img=room.get_texture().get_image().get_region(Rect2i(0,38,478,478))
		img.resize(132,132,Image.INTERPOLATE_LANCZOS)
		img.save_png(ProjectSettings.globalize_path(portrait_path(index)))
	icons.clear();baking=false
func photos():
	if OS.get_cmdline_user_args().has("--bake"):await bake()
	else:open()
	for idx in [3,6,17,37,-1,-2,-3,-4]:
		if idx>=0:select_person(idx)
		else:
			set_category(mini(3,-idx))
			if idx==-4:preview(1)
			if category==3:
				print("REF ",anim.get_animation_list()," / ",current_action)
				play_reference(1);anim.seek(.72,true);anim.pause()
		for i in 4:await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(ProjectSettings.globalize_path("res://proof/create"+str(idx)+".jpg"),.93)
		print("PORTRAIT ",idx)
	g.zone.stop_sounds()
	get_tree().quit()
