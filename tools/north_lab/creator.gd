extends Control
const Pixel=preload("res://pixel.gd")
const HairStyles=preload("res://hair_styles.gd")
const FaceParts=preload("res://face_parts.gd")
const CLASSES=["幸存者","动物","近战","动作"]
const LISTS=[[],["cast_06_00","cast_14_00"],["tool_fire_axe","tool_baseball_bat","tool_katana","tool_machete","tool_police_baton"],["ref_m4","ref_romero"]]
const NAMES=[[],["家鸡","奶牛"],["消防斧","棒球棍","武士刀","砍刀","警棍"],["M4","Romero"]]
const KEYS=["hair","beard","skin","coat","jaw","brow","nose","chest","height","eyes","ears","weight","tattoo","outfit"]
const OPTIONS={
	"hair":HairStyles.NAMES, "beard":["无","短须","络腮","长须"],
	"jaw":["窄削","偏窄","自然","偏宽","方阔"],
	"brow":["平浅","较浅","自然","较深","深邃"],
	"nose":["低平","偏低","自然","偏高","高挺"],
	"eyes":FaceParts.EYES, "ears":FaceParts.EARS, "tattoo":FaceParts.TATTOOS,
	"weight":["清瘦","偏瘦","适中","偏胖","丰满"],
	"chest":["小","偏小","适中","偏大","大"],
	"outfit":["素色短袖","海魂衫","旧校队","撞色插肩","巡线工","林地迷彩"]
}
const HEAD_KEYS=["jaw","brow","nose","eyes","ears","hair","beard"]
const STUDIO=Rect2(444,88,478,560)
const FULL_SIZE=2.16
const FULL_CENTER=1.0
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
var selected=0
var draft={}
var drafts={}
var history=[]
var hover=""
var zones={}
var drag=false
var drag_recorded=false
var auto_focus=true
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
	room.size=Vector2i(STUDIO.size);room.own_world_3d=true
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
	drafts.clear();history.clear()
	select_person(0)
func select_person(index):
	category=0;selected=clampi(index,0,1);zoom=false
	draft=idc.choose(selected)
	refresh_person()
func swap_person(index):
	if selected==index:return
	drafts[selected]=draft.duplicate()
	selected=index
	draft=drafts.get(index,idc.choose(index)).duplicate()
	refresh_person()
func refresh_person():
	# Keep the same idle pose through edits so small changes can be compared.
	var phase=anim.current_animation_position if anim and anim.current_animation=="idle" else 0.
	var reuse=idc.fitted and idc.style.id==draft.id and g.rig.has_node("Stature")
	idc.fitted=true;idc.use_style(draft)
	if reuse:
		# Keep the skinned mesh and the two animation rigs during slider
		# drags. Only the studio copy and surface overrides need refreshing.
		g.rig.get_node("Stature").centimetres=draft.height
		g.looks.dress()
		g.refresh()
	else:g.actor_change()
	g.actor.hide()
	clear_stage()
	display=g.actor.duplicate(7);stage.add_child(display);display.show()
	display.rotation.y=0.
	anim=display.find_children("*","AnimationPlayer",true,false)[0]
	anim.play("idle",0.);anim.seek(phase,true);anim.speed_scale=.68
	frame();queue_redraw()
func clear_stage():
	if is_instance_valid(display):display.free()
	anim=null;current_action=""
	stage.rotation=Vector3.ZERO
func frame():
	# Orthographic framing stays constant. Only track the head's elevation.
	var y=FULL_CENTER
	camera.size=FULL_SIZE
	if zoom:
		y=1.603+(draft.height-175)*.01
		camera.size=.565
	if category==1:y=.63;camera.size=2.64
	if category==2:y=.84;camera.size=2.26
	if category!=3:camera.position=Vector3(0,y,4.)
	stage.rotation.y=yaw
	queue_redraw()
func set_category(index):
	zoom=false;category=index;yaw=-.23
	if not index:
		selected=draft.id;refresh_person()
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
	var next=draft[key]+step
	if key in ["hair","beard","skin","coat","outfit","tattoo","eyes","ears"]:
		next=wrapi(next,low,hi+1)
	change(key,clampi(next,low,hi))
func remember():
	history.append(draft.duplicate())
	if history.size()>32:history.pop_front()
func change(key,value,record=true):
	if auto_focus:zoom=key=="skin" or key in HEAD_KEYS
	if draft[key]==value:
		frame()
		return
	if record:remember()
	draft[key]=value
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
func section(x,y,num,title):
	draw_rect(Rect2(x,y-17,26,20),Color("3a3b31"))
	label("%02d"%num,x,y-2,26,GOLD,12,HORIZONTAL_ALIGNMENT_CENTER)
	label(title,x+39,y,130,WHITE,24)
	line(x+39+title.length()*24+15,y-7,322-title.length()*24)
func draw_profiles():
	section(36,112,1,"角色")
	for i in 2:
		var x=36+i*192
		var r=Rect2(x,136,184,62)
		var hot=hit("slot"+str(i),r)
		var on=selected==i
		draw_rect(r,Color("403e32") if on else Color("394745") if hot else Color("222e31"))
		if on:
			draw_rect(r,GOLD,false,2)
			draw_rect(Rect2(x,136,6,62),GOLD)
		label(idc.display_name(i),x+22,176,110,GOLD if on else WHITE,24)
		label("男" if i==0 else "女",x+138,172,28,MUTED,12,HORIZONTAL_ALIGNMENT_CENTER)
	section(36,244,2,"体型")
	for i in 3:
		var key=["height","weight","chest"][i]
		var v=draft[key]
		var y=273+63*i
		var value="%d cm"%v if i==0 else OPTIONS[key][v]
		label(["身高","胖瘦","胸围"][i],36,y+8,90,WHITE)
		label(value,302,y+8,110,GOLD,12,HORIZONTAL_ALIGNMENT_RIGHT)
		button("dec"+str(KEYS.find(key)),"-",Rect2(36,y+14,34,30))
		button("inc"+str(KEYS.find(key)),"+",Rect2(378,y+14,34,30))
		var active=hit("slider"+str(KEYS.find(key)),Rect2(87,y+14,274,30))
		var p=(v-155)/40. if i==0 else v*.25
		var thumb=roundi(274*p)
		draw_rect(Rect2(87,y+27,274,4),FAINT)
		draw_rect(Rect2(87,y+27,thumb,4),GOLD)
		for j in 5:
			draw_rect(Rect2(86+roundi(j*68.5),y+24,2,10),GOLD if j<=4*p else MUTED)
		draw_rect(Rect2(83+thumb,y+20,8,18),GOLD if active else WHITE)
	section(36,488,3,"初始服装")
	for i in OPTIONS.outfit.size():
		button("pick.outfit."+str(i),OPTIONS.outfit[i],Rect2(36+i%2*192,511+int(i/2)*42,184,36),draft.outfit==i)
	swatches(36,662,"染色","coat",idc.DYES)
func swatches(x,y,title,key,colors):
	label(title,x,y+5,70,WHITE)
	var w=int(292/colors.size())
	for i in colors.size():
		var r=Rect2(x+87+i*w,y-13,w-9,26)
		var hot=hit("pick.%s.%d"%[key,i],r.grow(4))
		# Skin values tint the face texture. Show the resulting complexion.
		var tone=Color(colors[i])
		if key=="skin":tone*=Color("efbb97")
		draw_rect(r,tone)
		if key=="coat" and i==0:label("原色",r.position.x,y+5,r.size.x-4,DARK,12,HORIZONTAL_ALIGNMENT_CENTER)
		if draft[key]==i or hot:
			draw_rect(r.grow(4),GOLD if draft[key]==i else WHITE,false,2)
		if draft[key]==i:
			draw_rect(Rect2(r.position.x+r.size.x-10,y+3,8,8),DARK)
			draw_rect(Rect2(r.position.x+r.size.x-8,y+5,4,4),GOLD)
func selector(y,title,key):
	var value=draft[key]
	var items=OPTIONS[key]
	var idx=str(KEYS.find(key))
	label(title,954,y+4,70,WHITE)
	button("dec"+idx,"<",Rect2(1034,y-20,36,40))
	button("inc"+idx,">",Rect2(1294,y-20,36,40))
	label(items[value],1082,y,148,WHITE)
	label("%02d / %02d"%[value+1,items.size()],1210,y,72,MUTED,12,HORIZONTAL_ALIGNMENT_RIGHT)
	# Each notch is a direct target as well as a position indicator.
	for j in items.size():
		var x=1082+floori(203.*j/items.size())
		var w=1082+floori(203.*(j+1)/items.size())-x
		var hot=hit("pick.%s.%d"%[key,j],Rect2(x,y+2,w,21))
		draw_rect(Rect2(x,y+10,w-3,5),GOLD if j==value else WHITE if hot else FAINT)
func draw_features():
	section(954,112,4,"面部")
	swatches(954,164,"肤色","skin",idc.SKINS)
	for i in 5:
		selector(220+i*53,["眼睛","眉骨","鼻形","耳朵","下颌"][i],["eyes","brow","nose","ears","jaw"][i])
	section(954,488,5,"毛发与纹身")
	selector(532,"发型","hair")
	selector(591,"胡须","beard")
	selector(650,"纹身","tattoo")
func ruler_y(cm):
	return roundi(STUDIO.get_center().y+(FULL_CENTER-cm*.01)*STUDIO.size.y/FULL_SIZE)
func draw_studio():
	draw_rect(Rect2(436,76,494,618),Color("1b2528"))
	for i in 42:
		var pad=i*5
		draw_rect(STUDIO.grow(-pad),Color(.45,.55,.55,.011))
	for x in range(459,914,28):
		draw_rect(Rect2(x,88,1,560),Color("a3c4bd0a"))
	for y in range(90,645,28):line(444,y,478,Color("a3c4bd0c"))
	if category==0 and not zoom:
		for cm in range(0,201,5):
			var y=ruler_y(cm)
			var major=cm%20==0
			if major:
				line(508,y,387,Color("b2cdc823"))
				label(str(cm),450,y+4,31,MUTED,12,HORIZONTAL_ALIGNMENT_RIGHT)
			line(489,y,19 if major else 7,Color("768885"))
		var y=ruler_y(draft.height)
		line(489,y,76,GOLD)
		line(824,y,76,GOLD)
		label("%d cm"%draft.height,833,y-7,68,GOLD,12,HORIZONTAL_ALIGNMENT_RIGHT)
		for n in [1.,.76,.46]:
			draw_set_transform(Vector2(683,ruler_y(0)),0.,Vector2(n,.14*n))
			draw_circle(Vector2.ZERO,117,Color("060a0c42"))
			draw_set_transform(Vector2.ZERO,0.,Vector2.ONE)
	draw_texture_rect(room.get_texture(),STUDIO,false)
	hit("turn",STUDIO)
	if category==0:
		button("full","全身",Rect2(446,652,68,34),not zoom)
		button("face","面部",Rect2(518,652,68,34),zoom)
		var opt=Rect2(590,652,86,34)
		var hot=hit("auto",opt)
		draw_rect(opt,Color("44504d") if hot else Color("283336"))
		draw_rect(Rect2(600,663,12,12),GOLD if auto_focus else MUTED,false,1)
		if auto_focus:draw_rect(Rect2(603,666,6,6),GOLD)
		label("自动取景",619,674,55,GOLD if auto_focus else WHITE)
		for i in 3:
			button("angle"+str(i),["正面","侧面","背面"][i],Rect2(692+i*78,652,74,34))
	else:
		label(NAMES[category][selected],450,679,466,WHITE,24,HORIZONTAL_ALIGNMENT_CENTER)
func draw_gallery():
	section(36,112,1,CLASSES[category])
	for i in LISTS[category].size():
		var name_="%02d     %s"%[i+1,NAMES[category][i]]
		button("slot"+str(i),name_,Rect2(36,144+i*56,376,46),selected==i)
	label("动作参考" if category==3 else "模型预览",966,128,340,WHITE,24)
	line(966,154,350)
	label("仅供查看，不能作为幸存者进入街区。",966,193,350,MUTED)
	if category==3:
		for i in 3:
			button("anim"+str(i),[["持枪","换弹","空仓换弹"],["持枪","换弹","瞄准"]][selected][i],Rect2(965,231+i*52,340,42),action==i)
	button("return","返回人物选择",Rect2(965,616,354,42))
func _draw():
	if not built or draft.is_empty():return
	zones.clear()
	draw_rect(Rect2(0,0,1366,768),Color("111719"))
	for y in range(3,764,4):line(0,y,1366,Color("04080b12"))
	label("TISHINA",36,47,158,WHITE,24)
	draw_rect(Rect2(153,25,2,24),GOLD)
	label("北岸   /   人员档案",177,43,200,MUTED)
	label("创建幸存者" if category==0 else "模型图鉴",440,47,486,GOLD,24,HORIZONTAL_ALIGNMENT_CENTER)
	for i in 4:
		button("tab"+str(i),CLASSES[i],Rect2(954+i*95,20,91,36),category==i)
	line(36,75,1294)
	draw_studio()
	line(36,694,1294)
	label("拖动旋转    /    滚轮缩放    /    A D 切换",436,729,494,MUTED,12,HORIZONTAL_ALIGNMENT_CENTER)
	if category!=0:
		draw_gallery()
		return
	draw_profiles()
	draw_features()
	button("random","随机外观",Rect2(36,708,140,43))
	if undo_index()>=0:button("undo","撤销",Rect2(184,708,110,43))
	else:label("撤销",184,735,110,Color("637273"),12,HORIZONTAL_ALIGNMENT_CENTER)
	button("reset","恢复默认",Rect2(302,708,110,43))
	label("进入后体型和五官锁定，死亡后随机生成新角色。",436,749,494,MUTED,12,HORIZONTAL_ALIGNMENT_CENTER)
	var hot=hit("confirm",Rect2(954,705,376,50))
	draw_rect(zones.confirm,Color("f7ce89") if hot else GOLD)
	label("试穿   /   不存档    >" if g.field_test and g.fitting else "进入街区    >",954,739,376,DARK,24,HORIZONTAL_ALIGNMENT_CENTER)
func at(pos):
	for key in zones:
		if zones[key].has_point(pos):return key
	return ""
func toggle_focus(close_up):
	zoom=close_up
	auto_focus=false
	frame()
func undo_index():
	for i in range(history.size()-1,-1,-1):
		if history[i].id==selected:return i
	return -1
func shuffle_style():
	remember()
	for key in KEYS:
		if key=="height":draft.height=randi_range(155,195)
		elif key=="beard" and selected==1:draft.beard=0
		else:draft[key]=randi_range(0,idc.LIMITS[key])
	refresh_person()
func activate(key,pos):
	if key=="confirm":confirm();return
	if key=="reset":
		remember()
		draft=idc.choose(selected)
		refresh_person()
	elif key=="undo":
		var index=undo_index()
		if index>=0:
			draft=history.pop_at(index)
			refresh_person()
	elif key=="zoom":toggle_focus(not zoom)
	elif key=="face" or key=="full":toggle_focus(key=="face")
	elif key=="auto":auto_focus=not auto_focus
	elif key.begins_with("angle"):
		yaw=int(key[-1])*PI*.5
		frame()
	elif key=="random":shuffle_style()
	elif key=="return":set_category(0)
	elif key.begins_with("tab"):set_category(int(key[-1]))
	elif key.begins_with("slot"):
		if category==0:swap_person(int(key.substr(4)))
		else:preview(int(key.substr(4)))
	elif key.begins_with("dec") or key.begins_with("inc"):
		edit(int(key.substr(3)),1 if key.begins_with("inc") else -1)
	elif key.begins_with("pick."):
		var parts=key.split(".")
		change(parts[1],int(parts[2]))
	elif key.begins_with("anim"):play_reference(int(key[-1]))
	elif key.begins_with("slider"):
		var prop=KEYS[int(key.substr(6))]
		var rect=zones[key]
		var p=clampf((pos.x-rect.position.x)/rect.size.x,0.,1.)
		var value=roundi(155+40*p) if prop=="height" else roundi(p*4.)
		if draft[prop]!=value:
			# A complete slider drag should take just one undo.
			change(prop,value,not drag_recorded)
			drag_recorded=true
	queue_redraw()
func _input(e):
	if not visible or baking:return
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode in [KEY_A,KEY_D,KEY_LEFT,KEY_RIGHT]:
			var delta=1 if e.keycode in [KEY_D,KEY_RIGHT] else -1
			if category==0:swap_person(1-selected)
			else:preview(posmod(selected+delta,LISTS[category].size()))
		elif e.keycode==KEY_ENTER:confirm()
		elif e.keycode==KEY_Z and e.ctrl_pressed and category==0:activate("undo",Vector2.ZERO)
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
			drag_recorded=false
			if e.pressed:activate(key,e.position)
		elif e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			if category==0:toggle_focus(e.button_index==MOUSE_BUTTON_WHEEL_UP)
			else:camera.size=clampf(camera.size*(.88 if e.button_index==MOUSE_BUTTON_WHEEL_UP else 1.14),.15,6.)
	get_viewport().set_input_as_handled()
func bake():
	baking=true;open()
	for index in 2:
		select_person(index);zoom=true;frame()
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var img=room.get_texture().get_image().get_region(Rect2i(0,38,478,478))
		img.resize(132,132,Image.INTERPOLATE_LANCZOS)
		img.save_png(ProjectSettings.globalize_path("res://art/portrait_%02d.png"%index))
	baking=false
func photos():
	if OS.get_cmdline_user_args().has("--bake"):await bake()
	else:open()
	for idx in [0,1,2,3,4,5,-1,-2,-3,-4]:
		if idx>=0:
			select_person(idx%2)
			yaw=-.23
			if idx in [2,3]:
				zoom=true
				draft.merge({"eyes":4,"ears":3,"hair":4 if idx==2 else 7,"nose":3,"jaw":1},true)
			elif idx in [4,5]:
				var k=0 if idx==4 else 4
				draft.merge({"height":155 if k==0 else 195,"weight":k,"chest":k,"hair":8,"outfit":idx,"tattoo":idx,"coat":2},true)
				yaw=-.65
			refresh_person()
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
