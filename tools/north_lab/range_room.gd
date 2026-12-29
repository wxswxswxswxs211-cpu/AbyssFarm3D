extends RefCounted

# A field-test scene. No save lookup, world simulation or player profile
# is needed here. Fire, reload, ADS, impacts and poses use the street code.
const Hall=preload("res://gallery_hall.gd")
const Book=preload("res://arsenal_book.gd")
const Line=preload("res://fireline.gd")
const TEMPO=[1.,.4,.12]
var mirror=preload("res://range_mirror.gd").new()
var hall=Hall.new()
var closeup=preload("res://range_orbit.gd").new()
var panel=preload("res://range_desk.gd").new()
var racks=hall.racks
var current=0
var supply=[]
var focus=-1
var wardrobe=1
# Preserve each body’s chosen head while comparing equipment.
var origin_by_body=[0,1]
var rate=0
var paused=false
var clean={}
var ready=false

func open(g):
	g.zone.hide();g.wild.hide();g.ui.hide();g.encounter.hide()
	g.ui.hud.hide()
	# The street journal takes all pause events even when its layer is hidden.
	g.ui.set_process_input(false)
	g.slots.axe="rack"
	for id in g.WORLD:
		if g.guns.is_gun(id) or g.guns.supply.type_of(g,id):g.slots[id]="rack"
	g.quick=["","","","",""]
	g.active=""
	g.identity.fresh()
	g.first=true
	g.zone.shift.set_time(790.)
	g.play.posture(0,true)
	clean=g.slots.duplicate()
	hall.build(g,mirror)
	assert(racks.key.size()==g.guns.GUNS.size()+Line.RIG.size()+Book.GUNS.size())
	equip(g,current,true)
	panel.bind(g)
	closeup.setup(g)
	ready=true
	pose_at(g,-1)
	if g.pref.help:g.notify("滚轮换枪    R 装填    长按 R 卸弹    Esc 操作说明",5.2)
	DisplayServer.window_set_title("TISHINA   /   北岸靶场")
	Input.mouse_mode=Input.MOUSE_MODE_CAPTURED

func survivor(g,sex):
	var data=g.identity.choose(sex,origin_by_body[sex])
	data.coat=5 if sex==0 else 2
	data.outfit=2 if sex==0 else 1
	data.skin=1
	if not sex:data.beard=1
	g.identity.use_style(data)
	equip(g,current,true)

func equip(g,n,rebuild=false):
	current=posmod(n,racks.key.size())
	var id=racks.key[current]
	var f=g.guns
	f.stop()
	g.portrait=false
	g.play.clear()
	g.slots=clean.duplicate()
	if wardrobe:
		g.slots.merge({"cap":"head","glove":"hands","ruck":"pack","shoes":"rack","boots":"feet"},true)
		g.slots.merge({"shirt":"rack","trousers":"rack","cloth1":"top","winter_pants":"legs"},true)
		if wardrobe==2:g.slots.mask="face"
	f.ammo=f.supply.restore({})
	f.spent.clear();f.reset()
	# Reissuing a gun also exchanges its loose cartridges and magazine.
	# It never creates a second magazine in the player's inventory.
	g.active=id
	g.slots[id]="p0"
	supply.clear()
	if id in Book.GUNS:
		if Book.mag(id):supply.append(id+"_clip")
		if id not in Book.MIXED:supply.append(id+"_box")
	elif id in Line.RIG:supply.append_array([Line.MAG[id],Line.CASE[id]])
	elif id=="pistol":supply.append_array(["mag9","ammo9"])
	if id in Book.MIXED or id in ["sling2","double12"]:supply.append_array(["buck12","bird12","slug12"])
	for j in supply.size():g.slots[supply[j]]="p"+str(j+1)
	f.sync()
	var ammo=f.supply.state(g,f.ammo,f.equipped)
	if not ammo.rounds:f.supply.commit(g,f.ammo,f.equipped,false)
	refill(g)
	if rebuild:g.actor_change()
	else:g.refresh()
	g.note_time=0.
	if ready:g.camera_tick(.001)

func refill(g):
	var f=g.guns
	if g.active=="sling1":f.ammo[0].mags=[30,30]
	for j in supply.size():
		var id=supply[j]
		if f.supply.is_clip(g.WORLD[id][1]):continue
		g.slots[id]="p"+str(j+1)
		f.ammo[2].packs.erase(id)

func pose_at(g,n):
	g.street.reset_view()
	g.orbit.reset()
	g.guns.stop()
	g.guns.clearance.reset()
	g.pawn.position=Hall.ORIGIN+(Vector3(0,.018,7.075) if n<0 else Vector3((n-1)*Hall.LANE,.031,Hall.LINE))
	g.pawn.velocity=Vector3.ZERO
	g.kit.previous=g.pawn.position
	g.yaw=PI if n<0 else 0.
	g.pitch=-.188 if n<0 else -.19/Hall.LENGTHS[n]
	g.pawn.rotation.y=g.yaw
	g.portrait=false
	g.camera_tick(.22)

func unfocus(g):
	if not ready:return
	g.guns.trigger_held=false
	g.guns.r_time=-1.
	g.guns.clearance.held=false
	g.guns.ads=false;g.focus=false

func menu(g,which):
	unfocus(g)
	panel.page=which
	panel.highlight=current
	panel.over=-1
	panel.queue_redraw()
	g.frozen=which!=""
	g.anim.speed_scale=0. if g.frozen or paused else TEMPO[rate]
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE if g.frozen else Input.MOUSE_MODE_CAPTURED

func leave(g):
	menu(g,"")
	if g.demo_route>=0:
		g.return_to_menu()
	else:
		g.leaving=true
		g.silence_for_exit()
		g.get_tree().quit()

func route(g,e):
	if not ready:return true
	if g.frozen:
		panel.consume(g,e)
		return true
	if closeup.handle(g,e):return true
	if e is InputEventMouseButton:
		if e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			if e.pressed:equip(g,current+(-1 if e.button_index==MOUSE_BUTTON_WHEEL_UP else 1))
			return true
		if e.button_index==MOUSE_BUTTON_MIDDLE:return false
		if not paused:g.guns.input(e)
		return true
	if e is InputEventMouseMotion:return false
	if not e is InputEventKey:return true
	if e.keycode in [KEY_R,KEY_B,KEY_J]:
		if not paused:g.guns.input(e)
		return true
	if not e.pressed or e.echo:return true
	match e.keycode:
		KEY_TAB:menu(g,"list")
		KEY_ESCAPE:menu(g,"help")
		KEY_F10:leave(g)
		KEY_F3:
			wardrobe=(wardrobe+1)%3
			equip(g,current)
			g.notify(["日常衣着","背包、帽子、手套","防毒面罩"][wardrobe],1.17)
		KEY_F4:rate=(rate+1)%TEMPO.size()
		KEY_F8:panel.clear_view=not panel.clear_view
		KEY_BACKSPACE:
			g.guns.live.clear();g.guns.impacts.clear()
			hall.clear()
			g.notify("已换靶纸",.79)
		KEY_1,KEY_2,KEY_3:pose_at(g,e.keycode-KEY_1)
		KEY_HOME,KEY_4:pose_at(g,-1)
		KEY_LEFT:equip(g,current-1)
		KEY_RIGHT:equip(g,current+1)
		KEY_F,KEY_I:
			var near=racks.aimed(g) if e.keycode==KEY_F and not closeup.enabled else -1
			if near>=0:equip(g,near)
			elif not g.portrait and not paused:g.guns.inspect_weapon()
		KEY_P:
			paused=not paused
			g.anim.speed_scale=0. if paused else TEMPO[rate]
			unfocus(g)
		KEY_H,KEY_V,KEY_C,KEY_X,KEY_Y,KEY_O,KEY_F11:return false
	return true

func step(g,dt):
	if not ready or g.leaving:return
	g.zone.steps.space.tick(dt)
	if g.frozen:return
	g.note_time-=dt
	var delta=0. if paused else dt*TEMPO[rate]
	g.anim.speed_scale=0. if paused else TEMPO[rate]
	if not paused:
		var input=Vector2(float(Input.is_key_pressed(KEY_D))-float(Input.is_key_pressed(KEY_A)),float(Input.is_key_pressed(KEY_S))-float(Input.is_key_pressed(KEY_W))).normalized()
		if input.length_squared()>.01:g.portrait=false
		g.play.advance(delta)
		g.guns.tick(delta)
		# Only top up external supplies. Chamber / magazine exchanges
		# remain bound to the genuine end of the animation.
		for id in supply:
			if g.slots[id]=="used" and not g.guns.supply.is_clip(g.WORLD[id][1]):
				refill(g)
				break
		if g.active=="sling1":
			var mags=g.guns.ammo[0].mags
			if mags.is_empty() or mags.max()==0:refill(g)
		g.street.view(delta)
		g.travel(delta,input,Input.is_key_pressed(KEY_CTRL),Input.is_key_pressed(KEY_SHIFT))
		g.timeline(delta)
		g.breath.tick(delta,g.energy,g.run,g.burden.factor,false)
		if g.pawn.position.y<Hall.ORIGIN.y-.5:pose_at(g,-1)
	g.camera_tick(delta)
	closeup.update(g)
	focus=-1 if closeup.enabled else racks.aimed(g)
	panel.queue_redraw()
