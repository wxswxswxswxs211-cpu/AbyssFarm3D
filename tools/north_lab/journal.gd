extends CanvasLayer
const Pixel = preload("res://pixel.gd")
const BONE="eeeae1"
const DIM="c0beb9"
const AMBER="deddd7"
const SEA="c4cbd2"
const INK="17181ad7"
const WIDTH=1366
var game
var bag:Control
var hud:Control
var prompt:Control
var msg:Label
var tips:Label
var title:Label
var ghost:Label
var pause:Control
var pause_msg:Label
var nearby:Control
var pockets_on=false
var pockets_button:Control
var pocket_heading:Control
var pocket_owner:Label
var pocket_count:Label
var worn_heading:Control
var worn_count:Label
var worn_list=[]
var objectives:Control
var near_button:Control
var task_button:Control
var storage_button:Control
var storage_panel:Control
var storage_count:Label
var storage_title:Label
var storage_footer:Control
var storage_hint:Label
var storage_site=-2
var drag_tip=""
var repair_fill:ColorRect
var repair_bed:ColorRect
var drag_site=-2
var storage_icons=[]
var storage_on=false
var task_on=false
var task_note:Label
const SERVICE_RUN=preload("res://service_run.gd")
var blank:Label
var flags=[]
var cells={}
var labels={}
var thumbs={}
var condition_strips={}
var images={}
var overlays={}
var captions=[]
var quick=[]
var active_lines=[]
var counts_text=[]
var condition
var footing
var dial=preload("res://survey_dial.gd").new()
var summary_panel
var plates=[]
var hovering=""
var dragging=""
var drag_fits={}
var start_at:Vector2
var rotating=false
var mannequin:Node3D
var room:SubViewport
var spin=-.15
var turn:TextureRect
var sections=[]
const Steel=preload("res://north_steel.gd")
const Pref=preload("res://north_options.gd")
var settings=preload("res://settings_panel.gd").new()
var dot:ColorRect
var charge:Control
var pause_focus=0
var pause_keys=[]
var pause_codes=[KEY_ESCAPE,KEY_F5,KEY_F9,KEY_Q]
var outfit=""
var clothes=[]
var help:Label
var badge:Label
var can_stack=false
var atlas=preload("res://atlas.gd").new()
var cut_target=""
var buttons={}
var source=""
var health:Label
var almanac:Label
var pack_readout:Label
var pack_timing:Label
var pack_ticks=[]
func rect(parent,x,y,w,h,c):
	var r=ColorRect.new()
	parent.add_child(r);r.position=Vector2(x,y);r.size=Vector2(w,h);r.color=Color(c)
	r.mouse_filter=Control.MOUSE_FILTER_IGNORE
	return r
func txt(parent,s,x,y,w,h,size:=Pixel.BODY,c:=BONE,center:=false):
	var t=Label.new()
	parent.add_child(t);t.position=Vector2(x,y);t.size=Vector2(w,h);t.text=s
	t.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	size=Pixel.size_for(size)
	t.add_theme_font_override("font",Pixel.face(size))
	t.add_theme_font_size_override("font_size",size)
	t.add_theme_color_override("font_color",Color(c))
	t.add_theme_color_override("font_shadow_color",Color("090b0f88"))
	t.add_theme_constant_override("line_spacing",1)
	t.add_theme_constant_override("shadow_offset_y",1)
	t.add_theme_constant_override("shadow_offset_x",0)
	t.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	if center:t.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	t.mouse_filter=Control.MOUSE_FILTER_IGNORE
	return t
func surface(parent):
	var ctrl=Control.new();parent.add_child(ctrl);ctrl.size=Vector2(1366,768);ctrl.mouse_filter=Control.MOUSE_FILTER_IGNORE
	return ctrl
func picture(parent,img,x,y,w,h,stretch=false):
	var r=TextureRect.new();r.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	parent.add_child(r);r.texture=img
	r.position=Vector2(x,y);r.size=Vector2(w,h)
	r.stretch_mode=TextureRect.STRETCH_SCALE if stretch else TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	r.mouse_filter=Control.MOUSE_FILTER_IGNORE
	return r
func tex(name):
	var palette=preload("res://starter_palette.gd")
	if name in palette.CARDS and game and game.identity.fitted:
		return palette.card(name,game.identity.style)
	return original_card(name)

func original_card(name):
	if not images.has(name):
		var file="res://portraits/"+name+".png"
		if name.begins_with("item_"):file="res://finishes/"+name+".png"
		if not FileAccess.file_exists(file):file="res://art/"+name+".png"
		if not FileAccess.file_exists(file):return null
		var plate=Image.load_from_file(ProjectSettings.globalize_path(file))
		# Keep product photos at native resolution on disk, but use the
		# same transparent 72px slot as the hand and world item cards.
		if name=="item_"+preload("res://luggage_rack.gd").KEY and plate.get_width()>72:
			plate.resize(72,72,Image.INTERPOLATE_LANCZOS)
			plate.fix_alpha_edges()
		images[name]=ImageTexture.create_from_image(plate)
	return images[name]
func section(name,region):
	var a=AtlasTexture.new();a.atlas=tex("Skin05-"+name);a.region=region
	return a
func bar(parent,s,x,y,w,bright=true):
	var r=rect(parent,x,y,w,33,"171c21c7")
	var tab=x==59 or x==300
	var header=Steel.control_plate(r,Rect2(0,0,w,33),Steel.SILVER if tab else Steel.STEEL)
	txt(r,s,0 if tab else 26,0,w if tab else w-36,33,Pixel.BODY,BONE,tab)
	if not tab:
		rect(r,0,0,4,33,"c2c5c8" if bright else "6c7177")
		rect(r,12,11,1,11,"abafb5")
		rect(r,15,11,1,11,"82868b")
		header.self_modulate=Color("dde1e4") if bright else Color("989ba0")
	return r
func popup(parent,x,y,w,h):
	var r=rect(parent,x,y,w,h,"12161bd6")
	var im=picture(r,tex("Skin05-Cropped_Text-Block"),0,0,w,h,true);im.modulate.a=.68
	return r
func outline(l):
	l.add_theme_constant_override("outline_size",2);l.add_theme_color_override("font_outline_color",Color("111518b0"))
var dashboard=preload("res://motor_dash.gd").new()
func setup(g):
	game=g
	add_child(atlas);atlas.game=g;atlas.size=Vector2(1366,768);atlas.hide();atlas.mouse_filter=Control.MOUSE_FILTER_IGNORE
	hud=surface(self)
	dashboard.setup(self)
	dot=rect(hud,681,382,4,4,BONE)
	charge=Control.new()
	charge.position=Vector2(683,418)
	charge.mouse_filter=Control.MOUSE_FILTER_IGNORE
	charge.draw.connect(draw_force)
	hud.add_child(charge)
	charge.hide()
	atlas.plan.survey(game)
	condition=preload("res://status_band.gd").new()
	hud.add_child(condition)
	hud.add_child(dial)
	condition.setup(game)
	footing=txt(hud,"",235,710,287,25,Pixel.BODY,"e0e4e8")
	outline(footing)
	prompt=preload("res://action_strip.gd").new()
	hud.add_child(prompt)
	msg=txt(hud,"",277,546,812,81,Pixel.BODY,BONE,true);outline(msg)
	msg.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	msg.vertical_alignment=VERTICAL_ALIGNMENT_BOTTOM
	msg.add_theme_constant_override("line_spacing",7)
	help=txt(hud,"Tab  背包      H  视角      Esc  暂停",358,648,650,31,Pixel.BODY,BONE,true);outline(help)
	bag=surface(self);bag.hide()
	var shade=rect(bag,0,0,1366,768,"ffffff")
	var blur=ShaderMaterial.new();blur.shader=Shader.new()
	blur.shader.code="""shader_type canvas_item;
	uniform sampler2D back : hint_screen_texture,filter_linear_mipmap,repeat_disable;
	void fragment(){
		vec2 uv=SCREEN_UV;
		vec3 rgb=textureLod(back,uv,3.5).rgb;
		float lum=dot(rgb,vec3(.26,.61,.13));
		vec2 coord=(uv-vec2(.5,.38))*vec2(4.95,1.86);
		float spill=exp(-dot(coord,coord)*1.35);
		vec3 tone=mix(vec3(lum),rgb,.44);
		tone=(vec3(.035,.045,.054)+tone*.32)*(1.-.54*uv.y);
		COLOR=vec4(mix(tone,vec3(.33,.35,.36),.87*spill),1.);
	}"""
	shade.material=blur
	var ground=surface(bag)
	ground.draw.connect(func():
		# A contact shadow is essential on a transparent inspection stage.
		ground.draw_set_transform(Vector2(683,463),0,Vector2(1,.14))
		for n in 12:ground.draw_circle(Vector2.ZERO,118.-n*7.,Color("04070b15"))
		ground.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
		Steel.line(ground,59,12,360,Steel.LINE)
		Steel.line(ground,925,665,378,Steel.LINE)
		Steel.line(ground,59,606,360,Steel.LINE)
		Steel.line(ground,499,485,66,Steel.LINE)
		Steel.line(ground,801,485,66,Steel.LINE)
	)
	preview_stage()
	rect(bag,59,131,360,344,"0b101548")
	var load_panel=rect(bag,59,45,360,44,"11161ad1")
	almanac=txt(rect(bag,59,12,360,30,"11161ad1"),"",8,0,344,30,Pixel.BODY,BONE,true)
	pack_readout=txt(load_panel,"",13,0,186,30,Pixel.BODY)
	pack_timing=txt(load_panel,"",175,0,170,30,Pixel.BODY,DIM)
	pack_timing.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	for i in 28:pack_ticks.append(rect(load_panel,13+i*12,31,10,4,"5d5c59"))
	pockets_button=bar(bag,"遗 物",59,97,120)
	pockets_button.hide()
	near_button=bar(bag,"附 近",59,97,240)
	task_button=bar(bag,"任 务",300,97,119)
	build_storage()
	nearby=surface(bag);objectives=surface(bag);objectives.hide()
	pocket_heading=rect(nearby,59,131,360,43,"13161bea")
	rect(pocket_heading,0,42,360,1,"928c80b9")
	rect(pocket_heading,12,14,2,16,"c0bdb5")
	pocket_owner=txt(pocket_heading,"",23,0,251,42,Pixel.BODY,BONE)
	pocket_count=txt(pocket_heading,"",265,0,83,42,Pixel.BODY,DIM)
	pocket_count.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	pocket_heading.hide()
	worn_heading=rect(nearby,59,273,360,31,"191d22ee")
	rect(worn_heading,0,30,360,1,"90897bb9")
	txt(worn_heading,"随身装备",14,0,170,30,Pixel.BODY,BONE)
	worn_count=txt(worn_heading,"",188,0,160,30,Pixel.BODY,DIM)
	worn_count.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	worn_heading.hide()
	for i in 6:
		var key="wear"+str(i)
		add_cell(nearby,key,59+i%2*181,306+floori(i/2.)*56,179,54,"")
		cells[key].hide()
		thumbs[key].position=Vector2(5,5);thumbs[key].size=Vector2(44,44)
		labels[key][1].position=Vector2(53,0);labels[key][1].size=Vector2(124,54)
	blank=txt(rect(nearby,59,131,360,44,"11151b4e"),"附近没有可拿取的物品",0,0,360,44,Pixel.BODY,DIM,true)
	for i in 7:add_cell(nearby,"near"+str(i),59,131+i*48,360,47,"")
	rect(objectives,59,131,360,357,"11161bd1")
	for i in 7:flags.append(txt(objectives,"",80,146+i*36,323,36,Pixel.TITLE))
	task_note=txt(objectives,"木柜在店内后墙。找空容器，到店外\n右侧的压水井取水。",80,405,320,66,Pixel.BODY,DIM)
	title=txt(bag,"",490,469,386,36,Pixel.BODY,BONE,true);outline(title)
	bar(bag,"手    持",499,519,368)
	add_cell(bag,"grip",499,553,368,118,"拖入手中")
	bar(bag,"装    备",925,24,378)
	var sockets=["head","face","hands","belt","feet","vest","top","legs","pack","back1","back2"]
	var titles=["头部","面部","手套","照明","鞋子","护甲","上衣","裤子","背包","背枪 1","背枪 2"]
	var symbols=["watchcap","GasMask","mitts","Flashlight","sneakers","ng_plate","fold_red","fold_pants","ruck","sling1","sling2"]
	for j in sockets.size():
		var key=sockets[j]
		var stride=63 if j<6 else 76
		add_cell(bag,key,925+(j if j<6 else j-6)*stride,58 if j<6 else 131,stride-2,72,titles[j])
		var stencil=picture(cells[key],tex("item_"+symbols[j]),(stride-44)*.5,4,42,42)
		stencil.modulate=Color(.72,.72,.72,.47);overlays[key]=stencil
	for i in 3:
		var top=209+136*i
		var section_bar=bar(bag,"",925,top,378,false)
		captions.append(txt(section_bar,"",26,0,223,33,Pixel.BODY,BONE))
		var used_slots=txt(section_bar,"",250,0,76,33,Pixel.BODY,SEA)
		used_slots.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
		counts_text.append(used_slots)
		rect(section_bar,340,8,1,17,"d9dce335")
		var fold=txt(section_bar,"-",339,0,38,33,Pixel.BODY,BONE,true)
		var group=surface(bag);sections.append([section_bar,group,fold])
		for j in (18 if i==2 else 12):add_cell(group,"p"+str(i*12+j),925+(j%6)*63,top+34+floori(j/6.)*49,62,48,"")
	badge=txt(rect(bag,925,665,378,32,"11161ab9"),"",0,0,378,32,Pixel.BODY,DIM,true)
	health=txt(rect(bag,925,698,378,34,"11161ab9"),"",0,0,378,34,Pixel.BODY,BONE,true)
	for data in [["gauze","白色绷带",0],["mitt","布手套",1],["wrap","裹脚布",2],["wring","拧干衣物",0],["crop","剪短发",0],["beard","修短胡须",1],["shave","刮净胡须",2],["tinder","放入短枝",3],["log","加木材",4],["bark","加树皮",5],["light","点燃 / 熄灭",6]]:
		var col=data[2]
		var b=rect(bag,59+((col-3)*91 if col>=3 else col*121),560 if col>=3 else 508,89 if col>=3 else 117,38,"1f252bf2")
		Steel.control_plate(b,Rect2(Vector2.ZERO,b.size),Steel.STEEL)
		txt(b,data[1],0,0,b.size.x,38,Pixel.BODY,BONE,true)
		buttons[data[0]]=b
	tips=txt(bag,"",62,617,402,63,Pixel.BODY,BONE)
	outline(tips)
	# The lower strip remains in exactly the same place in and out of inventory.
	for i in 5:
		var x=538+i*59
		add_cell(bag,"q"+str(i),x,689,57,57,str(i+1))
		var plate=rect(hud,x,689,57,57,"0a0e135c")
		slot_frame(plate,57,57,true)
		var icon=picture(plate,null,5,5,47,47)
		txt(plate,str(i+1),4,2,20,15,Pixel.BODY)
		quick.append(icon);plates.append(plate)
		active_lines.append(rect(plate,0,0,57,2,"eeefea"))
	summary_panel=preload("res://status_band.gd").new()
	bag.add_child(summary_panel)
	summary_panel.setup(game,true)
	# These two flat strips are shared by every valid repair hover.
	repair_fill=rect(bag,0,0,1,3,"e6eaee")
	repair_fill.hide()
	repair_bed=rect(bag,0,0,164,28,"12191ff2")
	repair_bed.hide()
	rect(repair_bed,0,26,164,1,"858d94")
	ghost=txt(bag,"",0,0,164,36,Pixel.BODY,AMBER,true);outline(ghost);ghost.hide()
	pause=surface(self);pause.hide()
	rect(pause,0,0,1366,768,"05080bb0")
	var sheet=surface(pause)
	sheet.position=Vector2(208.,99.)
	sheet.size=Vector2(950.,570.)
	sheet.draw.connect(func():
		Steel.chassis(sheet,Rect2(0,0,950,570))
		Steel.mark(sheet,Vector2(42,36),159.)
		Steel.line(sheet,42,94,867,Steel.LINE)
		Steel.line(sheet,42,508,867,Steel.LINE)
		Steel.line(sheet,340,121,1,Steel.LINE,357)
		Steel.line(sheet,636,167,1,Steel.LINE,296)
		for i in 10:
			for x in [371,664]:
				Steel.line(sheet,x,196+i*30,245,Color("b7bdc821"))
	)
	txt(sheet,"已暂停",230,33,165,40,Pixel.BODY,DIM)
	txt(sheet,"操作指南",372,105,370,52,Pixel.TITLE)
	var hotkeys=txt(sheet,"移动与交互",701,105,206,52,Pixel.BODY,DIM)
	hotkeys.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	var keymap = [
		["移动","WASD"],["冲刺","Shift"],["慢走","Ctrl"],["跳跃 / 攀爬","空格"],["装填","R"],
		["蹲下 / 趴下","C / X"],["探头","Q / E"],["环顾","Alt"],["切换视角","H / V"],["全屏","F11"],
		["交互","F"],["背包","Tab"],["快捷栏","1-5"],["切换手持","滚轮"],["收起武器","Z"],
		["放下 / 投掷","G / 长按 G"],["手电","L"],["纸质地图","M"],["近看","O"],["左右换手","Y"]
	]
	for i in keymap.size():
		var x=372 if i<10 else 664
		var y=167+30*(i%10)
		txt(sheet,keymap[i][0],x,y,116,30,Pixel.BODY,DIM)
		var binding=txt(sheet,keymap[i][1],x+117,y,127,30,Pixel.BODY)
		binding.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	if g.demo_route>=0:
		if g.field_test:pause_codes=[KEY_ESCAPE,KEY_F10,KEY_Q]
		else:pause_codes.insert(3,KEY_F10)
	pause_codes.insert(1,KEY_F8)
	var labels={KEY_ESCAPE:["继续","Esc"],KEY_F8:["设置","F8"],KEY_F5:["保存进度","F5"],KEY_F9:["读取进度","F9"],KEY_F10:["主菜单","F10"],KEY_Q:["退出游戏","Q"]}
	for i in pause_codes.size():
		var code=pause_codes[i]
		var y=127+58*i+int((6-pause_codes.size())*29)
		var key=Control.new()
		key.position=Vector2(42,y)
		key.size=Vector2(269,53)
		key.mouse_filter=Control.MOUSE_FILTER_IGNORE
		sheet.add_child(key)
		key.draw.connect(draw_pause_key.bind(key,i,labels[code]))
		pause_keys.append(key)
	pause_msg=txt(sheet,"",46,518,852,31,Pixel.BODY,BONE)
	add_child(settings)
	status()

func draw_pause_key(key,i,words):
	var active=pause_focus==i
	var color=Steel.INK if active else Steel.PAPER
	Steel.rail(key,Rect2(Vector2.ZERO,key.size),active)
	Steel.text(key,words[0],21,35,24,color)
	Steel.shortcut(key,words[1],Rect2(199,14,50,24),active)

func select_pause(index):
	if pause_focus==index:return
	pause_focus=index
	for key in pause_keys:key.queue_redraw()

func pause_input(e):
	if settings.consume(e):return true
	var left=e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT
	if e is InputEventMouseMotion or left:
		for i in pause_keys.size():
			if pause_keys[i].get_global_rect().has_point(e.position):
				select_pause(i)
				if left and e.pressed:game.pause_action(pause_codes[i])
				return true
		select_pause(-1)
	elif e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_UP,KEY_DOWN:select_pause(posmod(maxi(0,pause_focus)+(1 if e.keycode==KEY_DOWN else -1),pause_keys.size()))
			KEY_ENTER,KEY_KP_ENTER:
				if pause_focus>=0:game.pause_action(pause_codes[pause_focus])
			KEY_F11:Pref.fullscreen(game)
			_:
				if e.keycode in pause_codes:game.pause_action(e.keycode)
	return true

func preview_stage():
	room=SubViewport.new();room.size=Vector2i(346,482);room.own_world_3d=true
	room.transparent_bg=true;room.render_target_update_mode=SubViewport.UPDATE_DISABLED
	add_child(room)
	var camera=Camera3D.new();room.add_child(camera)
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL;camera.size=2.023
	camera.look_at_from_position(Vector3(0,1.187,4.),Vector3(0,.913,0))
	preload("res://north_light.gd").studio(room,camera)
	turn=picture(bag,room.get_texture(),510,11,346,482,true)
	bag.get_window().size_changed.connect(resize_preview)
func resize_preview():
	if room!=null and bag.visible:
		room.size=Pixel.preview_resolution(bag.get_window(),Vector2(346,482))
func avatar():
	resize_preview()
	room.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	var key=str([game.identity.style,game.female,game.slots,game.active,game.left_hand,game.looks.profile(),game.guns.ammo,game.FinishAge.outfit_stamp(game)])
	if mannequin and outfit==key:return
	outfit=key
	var camera=room.get_camera_3d()
	var factor=maxf(1.,game.identity.factor())
	camera.size=2.05*factor
	camera.position.y=1.187+.91*(factor-1.)
	if mannequin:mannequin.free()
	mannequin=game.actor.duplicate(7)
	room.add_child(mannequin);mannequin.show()
	mannequin.rotation.y=spin
	if game.active and is_instance_valid(game.hand_prop):
		var socket=mannequin.get_node(game.actor.get_path_to(game.sock))
		var held_prop=socket.get_child(0)
		var skeleton=mannequin.get_node(game.actor.get_path_to(game.rig))
		for modifier in skeleton.get_children():
			if modifier is SkeletonModifier3D and modifier.name!="Stature":modifier.free()
		var solve=preload("res://grip.gd").new()
		solve.bind(game,skeleton,false)
		solve.preview(game,held_prop)
	var anim=mannequin.find_children("*","AnimationPlayer",true,false)[0]
	anim.speed_scale=.62;anim.play("carry_long" if game.play.long_item() else "present" if game.active else "idle",0.);anim.advance(0.)
func slot_frame(under,w,h,outer=false):
	var border=Control.new()
	border.size=under.size
	border.mouse_filter=Control.MOUSE_FILTER_IGNORE
	under.add_child(border)
	border.draw.connect(func():
		if outer:
			Steel.line(border,0,0,w,Color("d3d9dd54"))
			Steel.line(border,0,h-1,w,Color("090b0e81"))
		else:
			Steel.line(border,0,0,w,Color("b8c4c71c"))
			Steel.line(border,0,1,1,Color("b8c4c716"),h-1)
	)

func add_cell(parent,slot,x,y,w,h,caption):
	var c=rect(parent,x,y,w,h,"20232696")
	slot_frame(c,w,h)
	cells[slot]=c
	c.clip_contents=true
	var near_slot=slot.begins_with("near")
	var equip=slot in game.kit.WORN
	var size_=minf(w,h)-4
	if equip:size_=42
	var icon=picture(c,null,12 if near_slot else w*.5-size_*.5,4,size_,size_)
	thumbs[slot]=icon
	var width=minf(60.,w-14.)
	var track=rect(c,9 if near_slot else 37 if slot=="grip" else (w-width)*.5,h-5,width,3,"090b0dc6")
	var level=rect(track,0,0,width,2,"a0a9ad")
	condition_strips[slot]=[track,level]
	track.hide()
	var prefix=txt(c,caption,0,h-29,w,25,Pixel.BODY,DIM,true)
	if slot.begins_with("q"):
		prefix.position=Vector2(3,0);prefix.size=Vector2(12,17)
	if slot=="grip":
		prefix.position.y=41
		icon.position=Vector2(17,8);icon.size=Vector2(101,101)
	var body=txt(c,"",63,0,w-70 if near_slot else w,h,Pixel.BODY if near_slot or slot.begins_with("wear") else Pixel.TITLE)
	if slot=="grip":body.position=Vector2(125,0);body.size=Vector2(239,h)
	labels[slot]=[prefix,body]
func build_storage():
	storage_button=bar(bag,"车内空间",59,97,120)
	storage_button.hide()
	storage_panel=surface(bag)
	storage_panel.hide()
	var header=rect(storage_panel,59,131,360,42,"17191eec")
	# A vehicle silhouette keeps the selected compartment distinct from
	# the loose items in the nearby tab. The highlighted end faces its lid.
	for style in 7:
		var glyph=Control.new()
		header.add_child(glyph)
		storage_icons.append(glyph)
		draw_silhouette(glyph,style)
	storage_title=txt(header,"旅行车",64,0,155,42,Pixel.TITLE)
	storage_count=txt(header,"",213,0,134,42,Pixel.BODY,SEA)
	storage_count.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	rect(storage_panel,59,173,360,2,"bbc6cd")
	for i in 18:
		var slot="car"+str(i)
		add_cell(storage_panel,slot,59+i%6*60,176+floori(i/6.)*79,59,78,"")
		thumbs[slot].position=Vector2(4,2);thumbs[slot].size=Vector2(51,51)
		labels[slot][0].position.y=51
		labels[slot][0].add_theme_color_override("font_color",Color(BONE))
	storage_footer=rect(storage_panel,59,414,360,56,"17191eda")
	txt(storage_footer,"拖到空格存放，双击取回背包。",12,4,336,23,Pixel.BODY,BONE)
	storage_hint=txt(storage_footer,"",12,27,336,23,Pixel.BODY,SEA)

func draw_silhouette(header,style):
	if style==4:
		for x in [12,40]:
			rect(header,x,23,11,10,DIM)
			rect(header,x+2,25,7,6,"17191e")
		rect(header,17,20,27,5,DIM)
		rect(header,22,16,11,4,DIM)
		rect(header,16,12,4,10,DIM)
		rect(header,39,11,13,9,SEA)
		return
	if style==5:
		rect(header,11,20,42,7,DIM)
		rect(header,16,27,31,3,DIM)
		rect(header,12,17,10,4,SEA)
		rect(header,36,13,5,8,DIM)
		return
	if style==6:
		rect(header,10,15,12,10,DIM)
		rect(header,24,9,30,16,SEA)
		for x in [13,35,45]:rect(header,x,25,7,6,DIM)
		return
	var coupe=style>1
	rect(header,10,19,44,9,SEA)
	rect(header,20,12 if coupe else 11,18 if coupe else 24 if style==1 else 31,9,SEA)
	rect(header,16,15,6,5,SEA)
	if coupe:rect(header,37,15,6,5,SEA)
	rect(header,22,13 if not coupe else 14,10,5,"282b30")
	rect(header,34,13 if not coupe else 14,4 if coupe else 8 if style else 14,5,"282b30")
	rect(header,10,21,5,3,AMBER)
	rect(header,51,20,3,5,"ae7370")
	for x in [16,41]:
		rect(header,x,24,9,8,"111516")
		rect(header,x+2,26,5,4,DIM)
	var edge=9 if style==3 else 51
	var sign_=1 if style==3 else -1
	for i in 6:rect(header,edge+sign_*i,11+i,4,2,AMBER)

func physical_slot(key):
	if key.begins_with("car") and game.motor.storage.is_wagon(key):
		return game.motor.storage.cell(storage_site,int(key.substr(3)))
	return key

func open_storage():
	clear_drag()
	hovering=""
	pockets_on=game.encounter.remains.selected!=""
	storage_on=not pockets_on and game.motor.storage.access(game)
	if pockets_on:task_on=false
	if storage_on:task_on=false
	elif not pockets_on and storage_button.visible:task_on=game.night_walk is SERVICE_RUN
	update_tabs()

func uid(slot):
	if slot.begins_with("wear"):
		var i=int(slot.substr(4))
		return worn_list[i] if pockets_on and i<worn_list.size() else ""
	if slot=="grip":return game.active
	if slot.begins_with("near"):
		if game.motor.seat>=0:return ""
		if pockets_on:
			var pockets=game.encounter.remains
			var found=pockets.remaining(pockets.selected)
			var ix=int(slot.substr(4))
			return found[ix] if ix>=0 and ix<found.size() else ""
		var around=[]
		for id in game.WORLD:
			if game.near(id):around.append(id)
		return around[int(slot.substr(4))] if around.size()>int(slot.substr(4)) else ""
	if slot.begins_with("q"):return game.quick[int(slot.substr(1))]
	if slot.begins_with("car"):
		if not storage_button.visible:return ""
		slot=physical_slot(slot)
		if not slot:return ""
	var r=game.slots.find_key(slot)
	return r if r else ""
func update_condition(key,id):
	var strip=condition_strips[key]
	var track=strip[0]
	var level=strip[1]
	var tool=id in game.upkeep.kits.items
	track.visible=tool or game.upkeep.tracked(id)
	if not track.visible:return
	var value=game.upkeep.value(id)*.01
	if tool:value=float(game.upkeep.kits.charges[id])/game.upkeep.kits.capacity[id]
	var ruined=value<=0.
	level.size.x=track.size.x if ruined else maxf(2.,roundf(track.size.x*value))
	level.color=Color("a7b8c0" if tool else game.upkeep.DYE[game.upkeep.grade(id)])
	level.size.y=3. if ruined else 2.
	thumbs[key].modulate=Color("988581") if ruined else Color.WHITE

func icon_for(id):
	if id in game.encounter.remains.wardrobe.catalog:
		var r=game.encounter.remains.wardrobe.catalog[id]
		if r.avenue>=0:return tex(preload("res://street_rack.gd").title(r.avenue,r.slot))
		return original_card("item_issued_"+r.unit if r.unit else "item_"+("fold_winter" if r.slot=="legs" else r.form))
	if id in game.riding.stock:return tex("item_"+game.riding.stock[id])
	if id in game.outfitter.stock:return tex("item_"+game.outfitter.stock[id])
	if id in game.upkeep.kits.items:return tex("item_"+game.upkeep.kits.items[id])
	if id in game.supplies.stock:return tex("item_"+game.supplies.stock[id])
	if id==preload("res://port_layout.gd").DISPATCH:return tex("item_"+id)
	if id:
		var item=game.WORLD[id][1]
		if id.begins_with("ns_") or item in game.guns.GUNS or item in game.guns.Line.ART.STOCK or item in game.guns.quiet.PARTS or item in ["mag9","ammo9","buck12","bird12","slug12"]:
			return tex("item_"+item)
	if id and game.WORLD[id][1] in preload("res://pantry.gd").STOCK:return tex("item_"+game.WORLD[id][1])
	if id and game.WORLD[id][1] in preload("res://tailor_mesh.gd").STOCK:
		return tex("item_"+preload("res://tailor_mesh.gd").artwork(id,game.WORLD[id][1]))
	if id and game.WORLD[id][1] in preload("res://field_kit.gd").STOCK:return tex("item_"+game.WORLD[id][1])
	if id in game.cooler.CANS or id in game.cooler.GLASS or id=="glass":return tex("item_"+game.WORLD[id][1])
	if id and (game.WORLD[id][1] in game.play.Tools.TOOLS or game.WORLD[id][1] in ["utility","tool_fire_axe"]):return tex("item_"+game.WORLD[id][1])
	if game.motor.garage.is_part(id):return tex("item_"+game.WORLD[id][1])
	if id in game.region.stations.litres:return tex("item_"+game.WORLD[id][1])
	return tex("thumb_"+game.WORLD[id][1]) if id else null
func show_tasks(on):
	task_on=on;storage_on=false;pockets_on=false
	update_tabs()

func update_tabs():
	var store=game.motor.storage
	storage_site=store.hold(game)
	var access=storage_site!=store.NONE
	if not access:storage_on=false
	if access:
		var limit=store.capacity(storage_site)
		storage_title.text=store.description(game,storage_site)
		var style=0
		if storage_site>=0:
			var model=game.motor.fleet.live[storage_site].model
			style=["car","quay_renault","quay_bmw","quay_porsche"].find(model)
			if style<0:
				var cat=game.motor.fleet.live[storage_site].layout.category
				style={"bike":4,"boat":5,"lorry":6,"bus":6,"van":6}.get(cat,0)
		for i in storage_icons.size():storage_icons[i].visible=i==style
		for i in store.COUNT:cells["car"+str(i)].visible=i<limit
		storage_footer.position.y=177.+79.*(limit/6)
		var name_={3:"前备箱",4:"摩托尾箱",5:"船头储物舱",6:"货舱"}.get(style,"后备箱")
		storage_hint.text="行驶时物品固定在原位。" if game.motor.seat>=0 else name_+"已打开。关盖后物品留在原处。"
	var pockets=game.encounter.remains
	var has_body=pockets.selected!="" and pockets.selected in pockets.marks
	if not has_body:pockets_on=false
	# Never cover storage or ground tabs when two interactions coincide.
	pockets_button.visible=has_body
	pockets_button.position.x=161 if access else 59
	pockets_button.size.x=69 if access else 120
	for child in pockets_button.get_children():child.size.x=pockets_button.size.x
	storage_button.visible=access
	storage_button.size.x=101 if has_body else 120
	for child in storage_button.get_children():child.size.x=storage_button.size.x
	near_button.position.x=231 if access and has_body else 180 if access or has_body else 59
	near_button.size.x=68 if access and has_body else 119 if access or has_body else 240
	pocket_heading.visible=pockets_on
	worn_heading.visible=pockets_on
	worn_list=pockets.wardrobe.remaining(pockets.selected) if pockets_on else []
	worn_count.text="%d 件"%worn_list.size() if worn_list else "已取空"
	if pockets_on:
		pocket_owner.text=pockets.title(pockets.selected)
		pocket_count.text="%d 件"%pockets.remaining(pockets.selected).size()
	blank.get_parent().position.y=176 if pockets_on else 131
	for i in 7:cells["near"+str(i)].position.y=(176 if pockets_on else 131)+i*48
	for child in near_button.get_children():child.size.x=near_button.size.x
	storage_panel.visible=storage_on
	objectives.visible=task_on
	nearby.visible=not task_on and not storage_on
	var active_tab=pockets_button if pockets_on else storage_button if storage_on else task_button if task_on else near_button
	for tab in [storage_button,near_button,task_button,pockets_button]:
		var selected=tab==active_tab
		tab.color=Color((SEA if tab==storage_button else "bcbabada") if selected else "48484abb")
		tab.get_child(0).self_modulate=Color.WHITE if selected else Color("333a42")
		tab.get_child(1).add_theme_color_override("font_color",Color("131518" if selected else BONE))

func redraw_bag():
	var gear=game.burden
	gear.update(game)
	pack_readout.text="%s   /   %.1f kg"%[gear.caption(),gear.mass]
	pack_timing.text="满体力冲刺  %.1f 秒"%gear.budget()
	for i in pack_ticks.size():
		var tint=SEA if i<12 else AMBER if i<24 else "df8580"
		pack_ticks[i].color=Color(tint if gear.mass>i else "494847")
	update_tabs()
	var counts=[0,0,0]
	var visible_items=0
	var stored=0
	for key in cells:
		var id=uid(key)
		var label=game.label(id) if id else ""
		var nearby_cell=key.begins_with("near")
		if nearby_cell and pockets_on and id:
			var n=game.encounter.remains.rounds(id)
			if n>0:label=game.WORLD[id][0]+"  ·  "+str(n)+" 发"
		var filled=id!=""
		if key.begins_with("p") and key!="pack" and filled:counts[mini(2,int(key.substr(1))/12)]+=1
		if nearby_cell:
			cells[key].visible=filled
			if filled:visible_items+=1
		if key=="grip":labels[key][0].visible=not filled
		if key in overlays:overlays[key].visible=not filled
		thumbs[key].texture=icon_for(id)
		thumbs[key].modulate=Color.WHITE
		update_condition(key,id)
		labels[key][1].text=label if nearby_cell or key=="grip" else ""
		cells[key].color=Color("343940aa" if filled or key=="grip" or key in overlays else "0c1015b3")
		if key.begins_with("wear"):
			cells[key].visible=pockets_on and filled
			if filled:
				var wardrobe=game.encounter.remains.wardrobe
				var row=wardrobe.catalog[id]
				var n=wardrobe.condition(row)
				labels[key][1].text=row.name+("\n耐久  "+str(n)+"%" if n>=0 else "")
				labels[key][1].add_theme_color_override("font_color",Color("dca798" if n>=0 and n<25 else BONE))
		if key.begins_with("car"):
			if filled:stored+=1
			var short_name=game.WORLD[id][0] if filled else ""
			labels[key][0].text=short_name if short_name.length()<=4 else short_name.left(3)+"…"
			cells[key].color=Color("383f46de" if filled else "10151acd")
	var capacity=game.motor.storage.capacity(storage_site)
	storage_count.text="已用  %d / %d  格"%[stored,capacity]
	storage_count.add_theme_color_override("font_color",Color(AMBER if stored==capacity else SEA))
	blank.text="衣袋已空" if pockets_on else "下车后可拾取附近物品" if game.motor.seat>=0 else "附近没有可拿取的物品"
	blank.get_parent().visible=visible_items==0
	var yard_trip=game.night_walk is SERVICE_RUN
	var done=game.night_walk.flags if yard_trip else game.goals
	var names=game.night_walk.OBJECTIVES if yard_trip else ["进入商店","取一份补给","戴上防寒手套","打开一罐食物","吃一份食物","到井边取水","喝水"]
	task_note.text=game.night_walk.hint() if yard_trip else "木柜在店内后墙。找空容器，到店外\n右侧的压水井取水。"
	if game.port_test:
		var port=game.region.port
		names=port.CHECKLIST
		done=port.supplies(game)
		task_note.text=port.directions(done)
	if game.motor_test:
		names=game.motor.CHECKLIST
		done=game.motor.goals()
		task_note.text=game.motor.guide(game)
	if game.ward_test:
		var route=game.region.port.dispatch
		names=route.TASKS;done=route.goals(game)
		task_note.text=route.guide(game)
	if game.cedar_test:
		var post=game.region.cedar
		names=post.TASKS;done=post.goals(game)
		task_note.text=post.guide(game)
	if game.home_test:
		var flat=game.region.cedar.home
		names=flat.TASKS;done=flat.goals(game)
		task_note.text=flat.guide(game)
	if game.dock_test:
		var dock=game.region.port.dock
		names=dock.TASKS;done=dock.goals(game)
		task_note.text=dock.guide(game)
	if game.quay_test:
		var shop=game.region.port.QUAY.Shop
		names=shop.TASKS;done=shop.goals(game)
		task_note.text=shop.guide(game)
	for i in 7:
		flags[i].text=("●   " if done[i] else "○   ")+names[i]
		flags[i].add_theme_color_override("font_color",Color(SEA if done[i] else BONE))
	title.text=(game.identity.display_name(game.identity.style.id) if game.identity.fitted else "米拉" if game.female else "伊利亚")+"   /   拖动人物旋转"
	badge.text="长树枝   "+str(game.wild.long_wood)+"      短枝   "+str(game.wild.twigs)+"      树皮   "+str(game.wild.bark)
	for i in 3:
		var id=game.kit.equipped(game.kit.GROUPS[i])
		sections[i][0].visible=id!=""
		sections[i][1].visible=id!="" and sections[i][2].text=="-"
		if id:
			captions[i].text=game.label(id)
			counts_text[i].text="%d  /  %d"%[counts[i],game.kit.bins(i).size()]
	badge.text+="      木材   "+str(game.kit.count("log"))
	var shoe=game.kit.equipped("feet")
	var state=game.signs.caption()
	if state:
		health.text="%.1f ℃  %s  %s"%[game.signs.reading(),state,game.kit.STATES[game.kit.wettest()]]
	else:health.text="体温 %.1f ℃     %s     鞋子 %s"%[game.signs.reading(),game.kit.STATES[game.kit.wettest()],str(int(game.kit.soles[shoe]))+"%" if shoe else "无"]
	var protection="车内" if game.motor.sheltered_cabin() else "火边" if game.life.warm() else "屋内" if game.inside() or game.life.enclosed() else "遮蔽" if game.kit.shelter else "雪中" if game.kit.snowing() else "雨中" if game.kit.raining else "室外"
	if game.Sea.submerged(game)>.05:protection="车厢进水" if game.motor.seat>=0 else "河水中" if game.pawn.position.x<0. else "海水中"
	var clock=game.zone.shift
	var inside=game.motor.sheltered_cabin() or game.inside() or game.life.enclosed()
	var road="结冰" if clock.ice>=.15 else "路湿" if clock.wetness>.42 else "路干"
	if clock.snow_depth>.01:road+="  雪深 %d cm"%roundi(clock.snow_depth*100.)
	almanac.text="%s %d 日   %s   %s  %d ℃   %s"%[clock.season_name(),clock.day%7+1,clock.clock_text(),clock.weather_name(game.kit.raining),roundi(game.region.local_air(game)),road]
	health.text=protection+(" %d ℃"%roundi(game.kit.ambient(true)) if inside else "")+"    "+health.text
	health.add_theme_color_override("font_color",Color("cebfaa" if state or game.kit.temperature<35. or game.kit.temperature>37.7 else BONE))
	if cut_target!=game.active or game.motor.seat>=0 or in_car(cut_target):cut_target=""
	var stove=game.life.nearby()
	var camp=game.wild.near_camp()
	can_stack=stove<0 and game.wild.fuel<=0. and game.wild.twigs>=2 and not inside and not cut_target
	if can_stack:badge.text="长枝 %d    短枝 %d · 双击堆放    树皮 %d    木材 %d"%[game.wild.long_wood,game.wild.twigs,game.wild.bark,game.kit.count("log")]
	badge.add_theme_color_override("font_color",Color(AMBER if can_stack else DIM))
	for k in buttons:
		if game.motor.seat>=0 or in_car(game.active):buttons[k].visible=false
		elif k in ["gauze","mitt","wrap"]:buttons[k].visible=cut_target!=""
		elif k in ["crop","beard","shave"]:buttons[k].visible=cut_target=="" and game.active in game.looks.GROOM_TOOLS and game.owns(game.active)
		elif k=="wring":buttons[k].visible=cut_target=="" and game.active in game.kit.wet and game.kit.stage(game.active)>0
		else:buttons[k].visible=stove>=0 or camp
	tips.text="拖放收纳    双击使用    右键查看    双击长木棍折枝\n1–5 选物   Y 换手   P 摆放   G 放下 / 长按投掷   F 交互"
	if can_stack:tips.text="双击右下角的短枝，在身前搭建火堆。\n选平坦空地，和墙壁留出一步距离。"
	if camp:tips.text=("火堆燃烧中" if game.wild.burning else "火堆未点燃")+"    剩余 %d 秒\n放入短枝、木材或树皮可以延长燃烧。"%ceili(game.wild.fuel)
	if stove>=0:
		var s=game.life.hearth(stove)
		tips.text=("炉火燃烧中    剩余 %d 秒"%ceili(s.f) if s.on else "点燃炉子    放入短枝 → 加木材或树皮 → 点燃")
		tips.text+="\n引火枝  %s    燃料  %s    火源  %s"%["已放入" if s.kind else "未放入","已放入" if s.loaded else "未放入","就绪" if game.life.has_lighter() or (game.wild.twigs>0 and game.wild.bark>0) else "缺少"]
	if cut_target:tips.text="选择一件制品，制作将消耗手持衣物"
	if game.motor.seat>=0:tips.text="车内可以整理背包和随车物品。\n使用或查看物品前，请先下车。"
	elif pockets_on:tips.text="双击收起，拖到空装备栏可直接穿戴。\n未拿走的物品会留在原处。"
	elif storage_on:tips.text="存放背包或衣物前，请先清空里面的物品。\n切换到「附近」可拾取地上的物品。"
	if game.inspection:avatar()
func draw_force():
	var f=game.toss.force_ratio()
	charge.draw_rect(Rect2(-45,-4,90,8),Color("15171bcc"))
	for i in 12:
		var ink=Color("e6e5dd") if float(i)/12.<=f else Color("565860")
		charge.draw_rect(Rect2(-41+i*7,-2,5,4),ink)
	charge.draw_line(Vector2(44,-3),Vector2(44,3),Color("a58d7b"),1.)

func status():
	hud.visible=not game.play.atlas and not game.inspection and not game.frozen
	if game.frozen and not pause.visible:select_pause(0)
	pause.visible=game.frozen
	dot.visible=game.pref.reticle>0 and game.motor.seat<0 and not game.portrait
	charge.visible=game.toss.bearing() and game.toss.strike<0.
	if charge.visible:charge.queue_redraw()
	pause_msg.text=game.note if game.note_time>0 else "12 号商店    /    站前街"
	if game.demo_route>=0 and (game.field_test or game.note_time<=0.):
		pause_msg.text=game.Demo.PLACES[game.demo_route]+("    /    自由体验不存档" if game.field_test else "    /    返回主菜单时自动保存")
	help.visible=game.pref.help>0 and game.frames<440 and not game.portrait
	condition.visible=not game.portrait
	dial.sync(game)
	footing.text=game.terrain.trail.prompt if condition.visible and game.motor.seat<0 else ""
	if hud.visible:condition.refresh()
	if condition.visible and game.motor.seat<0 and not footing.text and game.encounter.is_inside_tree() and game.pawn.is_on_floor() and game.pawn.velocity.slide(Vector3.UP).length()>.17:
		footing.text="脚步   %.1f m"%game.encounter.foot_radius()
	if game.inspection:summary_panel.refresh()
	var show_quick=game.quick.count("")<5 and not game.portrait
	for i in 5:
		plates[i].visible=show_quick
		quick[i].texture=icon_for(game.quick[i])
		var selected=game.active!="" and game.quick[i]==game.active
		active_lines[i].visible=selected
		plates[i].color=Color("b5bec46f" if selected else "0b0e1388")
	msg.text=game.note if game.note_time>0 else ""
	var teaching=game.prompts.begins_with("左键 开火")
	prompt.text=game.prompts if not teaching or (help.visible and not msg.text) else ""
	dashboard.tick(self)
func at(point):
	for key in cells:
		if cells[key].is_visible_in_tree() and cells[key].get_global_rect().has_point(point):return key
	return ""
func clear_drag():
	dragging="";rotating=false;drag_site=-2;drag_tip=""
	drag_fits.clear()
	ghost.hide()
	repair_bed.hide();repair_fill.hide()

func predicted_drop(point:Vector2,hover):
	# Never let the cursor hint run beyond the equipment column or
	# leave a marker behind after moving to a different slot.
	repair_bed.hide();repair_fill.hide()
	var dest=uid(hover) if hover else ""
	var care=game.upkeep
	var prediction=""
	if dest and game.motor.seat<0 and not in_car(dragging) and not in_car(dest) and not (pockets_on and game.encounter.remains.contains(dragging)):
		prediction=care.preview(dragging,dest)
	tips.text=prediction if prediction!="" else drag_tip
	var offset=Vector2(12 if point.x+ghost.size.x+16<bag.size.x else -ghost.size.x-12,-44 if point.y>50. else 14.)
	ghost.position=(point+offset).clamp(Vector2.ZERO,bag.size-ghost.size)
	ghost.text=game.label(dragging)
	ghost.show()
	if not prediction:return
	var direct=dragging in care.kits.items
	var tool=dragging if direct else dest
	var item=dest if direct else dragging
	var slot=hover if direct else source
	if not care.pair(tool,item):return
	var after=care.restored(item)
	var strip=condition_strips[slot]
	var rail=strip[0]
	ghost.text="修补   %d%%  →  %d%%"%[maxi(1,floori(care.value(item))),int(after)]
	repair_bed.position=ghost.position+Vector2(0,4)
	repair_bed.show()
	if not rail.is_visible_in_tree():return
	var since=strip[1].size.x
	repair_fill.position=bag.get_global_transform().affine_inverse()*rail.global_position+Vector2(since,0)
	repair_fill.size.x=maxf(0.,roundf(rail.size.x*after*.01)-since)
	repair_fill.visible=repair_fill.size.x>0.

func in_car(id):
	return id in game.slots and game.motor.storage.is_bin(game.slots[id])

func can_transfer(id,to):
	# The authoritative inventory checks fit, capacity and worn containers.
	# Quick slots and the hand are aliases, never storage destinations.
	if in_car(id) or game.motor.storage.is_bin(to):
		return storage_button.visible and to!="grip" and not to.begins_with("q") and not to.begins_with("near")
	return game.motor.seat<0 or (game.motor.storage.pocket(source) and game.motor.storage.pocket(to))

func item_hint(id):
	var hint=game.label(id)+("   "+game.kit.STATES[game.kit.stage(id)] if id in game.kit.wet else "")+"    %.2f kg"%game.burden.weigh(game,id)
	if game.upkeep.tracked(id) and not game.upkeep.dead(id):hint+="   "+game.upkeep.caption(id)
	if pockets_on and game.encounter.remains.contains(id):
		if id in game.encounter.remains.wardrobe.catalog:return hint+"\n双击收起，拖到空装备栏可直接穿戴。"
		return hint+"\n双击收起，或拖入空格。"
	if in_car(id):return hint+"\n车格间可拖动交换，双击取回背包。"
	if game.motor.seat>=0:return hint+"\n拖动整理物品。下车后可使用或查看。"
	if storage_on:return hint+"\n拖到左侧空格即可存入车内。"
	if id in game.riding.stock:return hint+"\n"+game.riding.hint(id)
	if id in game.outfitter.stock or id in game.encounter.remains.wardrobe.shells:return hint+"\n"+game.outfitter.hint(game,id)
	if game.upkeep.tracked(id) or id in game.upkeep.kits.items:
		return hint+"\n"+game.upkeep.hint(id)
	if id in game.supplies.stock or id in game.WATER:return hint+"\n"+game.supplies.hint(game,id)
	if id in game.region.works.dust.filters:return hint+"\n双击佩戴或取下。滤罐能减少吸入，靠近机组仍会受伤。"
	var service=game.motor.garage.info(id)
	if service:return hint+"\n"+service
	if id in game.cooler.CANS:return hint+("\n拿在手中长按左键饮用，或双击直接饮用。" if game.cooler.ready(id) else "\n已经喝空。拿在手中按 G 放下。")
	var quiet=game.guns.quiet.hint(id)
	if quiet:return hint+"\n"+quiet
	return hint+"\n拖动分配  ·  双击使用  ·  右键查看"

func retrieve(id,to=""):
	if not game.encounter.remains.take(id,to):
		tips.text="请留出空格并靠近遗体，物品仍在原处。"
	else:tips.text=game.note

func place_item(id,to):
	if pockets_on and game.encounter.remains.contains(id):
		if to:retrieve(id,to)
		else:tips.text="物品仍在原处。"
		return
	if to=="":tips.text="请拖到物品格内。物品仍在原处。";return
	to=physical_slot(to)
	if not to or not can_transfer(id,to):
		tips.text="请先双击取回背包，再在车外使用或查看。" if in_car(id) else "请拖到背包或车内空间的空格。"
		return
	var transfer=in_car(id) or game.motor.storage.is_bin(to)
	if not transfer and game.motor.seat<0 and game.kit.combine(id,uid(to)):return
	if not game.move_item(id,to):
		if game.motor.storage.is_bin(to):
			tips.text="请选择车内的空格。\n存放衣物或背包前，请先清空其中的物品。"
		elif in_car(id):tips.text="请先腾出一个背包格，或拖到对应的空装备栏。"
		else:tips.text="容量不足或位置不合适，物品保留在原处。"
	elif source=="grip" and to!="grip" and not to.begins_with("q") and not transfer:
		game.active="";game.refresh()

func _input(e):
	if not game or game.studio_active():return
	var left=e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT
	if game.frozen:
		# Own a settings click before it can unpause, fire or advance the world.
		pause_input(e)
		get_viewport().set_input_as_handled()
		return
	if not game.inspection:return
	if e is InputEventKey and e.pressed and not e.echo and e.keycode in [KEY_U,KEY_G] and hovering!="" and not dragging:
		var hovered=uid(hovering)
		var handled=game.upkeep.salvage(hovered) if e.keycode==KEY_U else game.upkeep.discard(hovered)
		if handled:
			if e.keycode==KEY_G:hovering=""
			get_viewport().set_input_as_handled()
			return
	if e is InputEventMouseMotion:
		if rotating and not dragging:
			spin+=e.relative.x*.012;mannequin.rotation.y=spin;return
		var hover=at(e.position)
		if dragging:
			predicted_drop(e.position,hover)
			for key in cells:
				if not cells[key].is_visible_in_tree():continue
				# Freeze highlights for this drag. The actual drop rechecks access.
				if not drag_fits.has(key):
					var target=physical_slot(key)
					var to=uid(key)
					var service=game.upkeep.pair(dragging,to) or game.upkeep.pair(to,dragging)
					drag_fits[key]=target!="" and can_transfer(dragging,target) and (service or game.fits(dragging,target) or (key.begins_with("q") and not game.upkeep.dead(dragging) and game.slots.get(dragging)!="world"))
				if pockets_on and game.encounter.remains.contains(dragging):drag_fits[key]=game.encounter.remains.accepts(dragging,key)
				var valid=drag_fits[key]
				cells[key].color=Color(("9299a0" if valid else "8f5150") if key==hover else ("6d747e99" if valid else "202025aa"))
		elif hover!=hovering:
			hovering=hover;redraw_bag()
			if hover!="":
				cells[hover].color=Color("747e89c5")
				var id=uid(hover)
				if id:tips.text=item_hint(id)
	if e is InputEventKey and e.keycode==KEY_ESCAPE and dragging:
		clear_drag();redraw_bag();get_viewport().set_input_as_handled()
	if not e is InputEventMouseButton:return
	if e.button_index==MOUSE_BUTTON_RIGHT:
		if not e.pressed:return
		var key=at(e.position)
		var id=uid(key) if key and not dragging else ""
		clear_drag();redraw_bag()
		if id:
			if pockets_on and game.encounter.remains.contains(id):tips.text="先收进背包，再查看物品。"
			elif in_car(id):tips.text="请先双击取回背包，再在车外右键查看。"
			elif game.motor.seat>=0:tips.text="请先下车，再右键查看物品。"
			else:game.preview(id)
		return
	if not left:return
	var to=at(e.position)
	if e.pressed:
		if game.motor.seat<0 and can_stack and not dragging and e.double_click and badge.get_global_rect().has_point(e.position):
			game.wild.stack();redraw_bag();tips.text=game.note
			return
		for k in buttons:
			if game.motor.seat<0 and buttons[k].visible and buttons[k].get_global_rect().has_point(e.position):
				if k=="wring":game.kit.wring()
				elif k in ["gauze","mitt","wrap"]:game.kit.cut(cut_target,k)
				elif k in ["crop","beard","shave"]:
					game.looks.groom(k);redraw_bag();tips.text=game.note
				else:
					game.life.fire_action(k);redraw_bag();tips.text=game.note
				return
		for tab in [storage_button,near_button,task_button,pockets_button]:
			if tab.visible and tab.get_global_rect().has_point(e.position):
				clear_drag();hovering=""
				storage_on=tab==storage_button;task_on=tab==task_button;pockets_on=tab==pockets_button
				redraw_bag();return
		for group in sections:
			if group[0].get_global_rect().has_point(e.position):
				group[1].visible=not group[1].visible;group[2].text="-" if group[1].visible else "+";return
		if turn.get_global_rect().has_point(e.position):rotating=true;return
		if to=="" or uid(to)=="":return
		if e.double_click:
			clear_drag()
			var id=uid(to)
			if pockets_on and game.encounter.remains.contains(id):retrieve(id)
			elif in_car(id):
				if not game.motor.storage.take(game,id):tips.text="请先在背包里腾出一格，再双击取回物品。"
			elif game.motor.seat>=0:tips.text="请先下车，再双击使用物品。"
			else:game.use(id)
			return
		if game.motor.seat>=0 and (to=="grip" or to.begins_with("q")):
			tips.text="请从背包或装备栏拖动物品，下车后可切换手持。";return
		source=to;drag_site=storage_site;drag_tip=tips.text;dragging=uid(to);ghost.text=game.label(dragging);start_at=e.position
	else:
		rotating=false
		if dragging:
			var id=dragging;var was_site=drag_site
			clear_drag();redraw_bag()
			if e.position.distance_to(start_at)<=5:return
			if was_site!=storage_site and (in_car(id) or to.begins_with("car")):
				tips.text="已离开原车，物品留在原处。"
				return
			place_item(id,to)
