extends SceneTree
const DT=1./60.
const S="user://only_fragile.json"
var t=preload("res://checks.gd").new()
var g
var e
var f
var s

func _initialize():call_deferred("run")

func aim(point:Vector3):
	var dir=g.eye().direction_to(point)
	t.head(g.pawn.position,atan2(-dir.x,-dir.z),asin(dir.y))
	g.guns.prepare_view(1.)
func trigger(point:Vector3):
	aim(point)
	var count=g.guns.ammo[0].rounds
	t.mouse_press(MOUSE_BUTTON_LEFT)
	var release=InputEventMouseButton.new()
	release.button_index=MOUSE_BUTTON_LEFT;release.pressed=false
	g.route_input(release)
	t.check(g.guns.live.size()==1 and g.guns.ammo[0].rounds==count-1,"bullet actually fired")
	for i in 4:g.guns.flight(DT)
	g.guns.tick(.25)

func round_at(point:Vector3):
	return {"p":point+Vector3.BACK,"v":Vector3.FORWARD*157.,"life":1.2,"power":1,"damage":11}

func visible_pieces():
	return f.pieces.filter(func(b):return b[0].visible).size()

func detail(key,pt):
	if DisplayServer.get_name()=="headless" or not OS.get_environment("NORTH_QA_PROOF"):return
	var old=g.cam.global_transform
	var show=g.ui.visible
	var view=g.hand_view.visible
	var visible=g.pawn.visible
	g.ui.hide();g.pawn.hide();g.hand_view.hide()
	var fov=g.cam.fov
	g.cam.fov=42.
	g.cam.look_at_from_position(pt+Vector3(.195,.27,.875),pt)
	for i in 4:await process_frame
	await RenderingServer.frame_post_draw
	var path=OS.get_environment("NORTH_QA_PROOF").path_join("impact_"+key+".jpg")
	t.check(root.get_texture().get_image().save_jpg(path,.96)==OK,"capture "+key)
	g.cam.fov=fov;g.cam.global_transform=old
	g.ui.visible=show;g.hand_view.visible=view;g.pawn.visible=visible

func counter():
	var base=Vector3(-1.893,.012,1.32)
	g.region.ensure(g)
	g.first=true;g.active="sling1";g.slots.sling1="back1";g.quick[0]="sling1"
	g.refresh();g.guns.tick(.9)
	g.guns.ammo[0].rounds=22
	var glass=g.drops.glass
	var pt=glass.position+Vector3.UP*.114
	g.loads.glass=true
	g.zone.shift.set_time(780.)
	g.zone.shift.set_weather(g,0,true)
	g.zone.paint_sky()
	t.head(base,0.,-.131)
	g.region.ensure(g)
	await t.wait_frames(4)
	t.check("glass" in f.items and "can_a" in f.items and "pet" not in f.items,"glass and metal, not plastic")
	print("GOODS ",f.items.size()," glass radius height=",f.items.glass," tin radius height=",f.items.can_a)
	t.check(g.slots.glass=="world" and glass.visible and g.cast(g.eye(),pt).is_empty(),"real shop counter accessible to bullet")
	t.check(f.first(g,pt+Vector3.UP,pt-Vector3.UP).get("item")=="glass","vertical shot through neck")
	var neck=glass.position+Vector3(f.items.glass.x*.75,.24,0.)
	t.check(f.first(g,neck+Vector3.BACK,neck-Vector3.BACK).get("item")!="glass","narrow neck does not block a miss")
	t.check(f.first(g,pt-Vector3.UP*.45,pt-Vector3.UP*.17).is_empty(),"miss below bottle")
	await detail("bottle",pt)
	var wall=g.zone.collide(g.zone,pt+Vector3.BACK*.59,Vector3(1.3,1.43,.09))
	await t.wait_frames(2)
	trigger(pt)
	t.check(g.slots.glass=="world" and visible_pieces()==0 and is_instance_valid(g.guns.impacts.latest) and g.guns.impacts.latest.get_parent()==wall,"first impact on solid wall protects table")
	g.guns.impacts.clear();wall.free()
	await t.wait_frames(2)
	trigger(pt)
	t.check(g.slots.glass=="used" and not glass.visible and not g.loads.glass and not g.near("glass"),"full bottle shatters and cannot be drunk")
	t.check(s.latest=="glass" and s.centre.distance_to(pt)<.1 and visible_pieces()==13,"one sound and glass pieces at the hit")
	if not visible_pieces():print("AIM ",g.eye()," ",pt," ",g.note," ",g.guns.live.size())
	t.check(f.first(g,pt+Vector3.BACK,pt-Vector3.BACK).is_empty(),"empty space after break")
	for i in 6:f.tick(g,DT)
	await detail("glass",pt)
	var count=s.count
	g.guns.live.append(round_at(pt))
	g.guns.flight(DT)
	g.guns.live.clear()
	t.check(count==s.count,"no repeating impact at same location")
	for i in 260:f.tick(g,DT)
	t.check(visible_pieces()==0,"settled debris fades")
	g.guns.sound.stop()

func containers():
	g.guns.live.clear()
	var origin=g.pawn.position+Vector3(0.,1.,-1.18)
	var tin=g.drops.can_b
	tin.position=origin
	g.street.dropped.can_b=[origin.x,origin.y,origin.z]
	g.slots.can_b="world";tin.show()
	var pt=origin+Vector3.UP*.048
	var previous=s.count
	for i in 10:g.guns.live.append(round_at(pt))
	g.guns.flight(DT)
	t.check(s.count==previous+1 and s.latest=="can" and g.guns.live.is_empty() and visible_pieces()==7,"ten simultaneous pellets resolve one tin")
	t.check(g.slots.can_b=="used" and not tin.visible and not g.street.dropped.has("can_b"),"broken loose tin removes its saved position")
	for slot in ["p0","used","cargo","rack","trunk2"]:
		g.slots.can_b=slot
		tin.show()
		t.check(f.first(g,pt+Vector3.BACK,pt-Vector3.BACK).is_empty(),"do not hit invisible inventory "+slot)
	g.slots.can_b="used";tin.hide()
	var original=g.drops.can_a.position
	g.drops.can_a.position=origin;g.drops.can_a.hide()
	t.check(f.first(g,pt+Vector3.BACK,pt-Vector3.BACK).is_empty(),"sealed stock protected")
	g.drops.can_a.position=original;g.drops.can_a.show()
	var crate=g.region.port.freight
	var loose=g.drops.can_freight
	var old=loose.position;loose.position=origin;loose.show()
	t.check(crate.packed(g,"can_freight") and f.first(g,pt+Vector3.BACK,pt-Vector3.BACK).is_empty(),"packed can cannot be picked off through crate")
	loose.position=old;crate.refresh(g)
	g.active="";g.refresh()
	g.store_game(S)
	var before=FileAccess.get_file_as_bytes(S)
	g.slots.glass="world";g.slots.can_b="world";g.loads.glass=true;g.refresh()
	g.restore(S)
	t.check(before.size()>1000 and FileAccess.get_file_as_bytes(S)==before and g.slots.glass=="used" and g.slots.can_b=="used" and not g.loads.glass and not g.drops.glass.visible,"restore consumed state without rewriting original")
	t.check(visible_pieces()==0 and s.count==0 and not g.street.dropped.has("can_b"),"reload does not replay sound or debris")
	e.reset();e.active=true
	var watcher=e.spawn(0,origin+Vector3.RIGHT*14.-Vector3.UP)
	var poses=[Vector3.BACK*.034,Vector3.RIGHT*.025,Vector3.FORWARD*.071]
	for i in 12:
		var goods="can_a" if i%2==0 else "glass"
		var p=origin+poses[i%3]
		g.slots[goods]="world";g.drops[goods].position=p;g.drops[goods].show()
		watcher.enter("idle")
		g.guns.live.append(round_at(p+Vector3.UP*.05))
		g.guns.flight(DT)
		t.check((watcher.memory>0.)==(goods=="glass") and not watcher.tracking and g.slots[goods]=="used","glass travels farther than tin "+str(i))
	t.check(s.voices.size()==8 and f.pieces.size()==f.CAP and visible_pieces()==f.CAP,"bounded resources through repeated impacts")
	for i in 240:e.fragile.tick(g,DT)
	t.check(visible_pieces()==0,"all effects released")

func run():
	if not OS.get_cmdline_user_args().has("--quay") or FileAccess.file_exists(S) or FileAccess.file_exists("user://tishina_auto.json"):
		printerr("use --quay with a fresh profile");quit(2);return
	change_scene_to_file("res://review.tscn")
	await scene_changed
	g=current_scene;e=g.encounter;f=e.fragile;s=e.noise;t.g=g
	await t.wait_frames(8)
	g.set_physics_process(false)
	t.press_key(KEY_F)
	g.running_tests=true;g.field_test=false
	e.reset()
	await counter()
	await containers()
	print("RESULT %d checks, %d failures"%[t.count,t.errors])
	await t.finish()
