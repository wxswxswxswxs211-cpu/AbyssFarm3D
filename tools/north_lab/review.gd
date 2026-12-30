extends Node3D
const Pantry=preload("res://pantry.gd")
const District=preload("res://district.gd")
const HUD=preload("res://journal.gd")
const SAVE="user://street_01.json"
const START=Vector3(2.045,.04,9.19)
const GLOVE="glove"
const MASK="mask"
const BINS=["p0","p1","p2","p3","p4","p5","p6","p7","p8","p9","p10","p11","p12","p13","p14","p15","p16","p17","p18","p19","p20","p21","p22","p23"]
var riding=preload("res://riding_kit.gd").new()
var outfitter=preload("res://outfitter.gd").new()
var supplies=preload("res://polar_stock.gd").new()
var cooler=preload("res://cooler.gd").new()
var WATER=["pet","glass","flask","pet_flat","pet_port","pet_cedar","pet_dock","pet_quay"]
const CUP_ITEMS=["opener","flask","cap","flip"]
var wild=preload("res://outdoors.gd").new()
var looks=preload("res://looks.gd").new()
var kit=preload("res://tailor.gd").new()
var life=preload("res://life.gd").new()
var guns=preload("res://firearms.gd").new()
var identity=preload("res://survivor.gd").new()
# Only offline material and pose checks attach a portrait viewport.
var portrait_stage
func studio_active():
	return is_instance_valid(portrait_stage) and portrait_stage.visible
func studio():
	if not is_instance_valid(portrait_stage):
		portrait_stage=preload("res://creator.gd").new()
		ui.add_child(portrait_stage)
		portrait_stage.setup(self)
	if fitting and not portrait_stage.visible:
		identity.locked=false
		portrait_stage.open()
	return portrait_stage
var street=preload("res://street_actions.gd").new()
var play=preload("res://motion.gd").new()
var active=""
var hp=80
var WORLD={
	"kit":["急救包","MedKit_Gdt",Vector3(-1.294,.856,-.717),.148],
	"pills":["药瓶","PillBottle_Gdt",Vector3(-.962,.857,-.748),.115],
	"scissors":["剪刀","scissors",Vector3(-1.729,.856,-.738),.146],
	"lighter":["塑料打火机","lighter",Vector3(2.332,.854,.011),.081],
	"flip":["翻盖打火机","flip",Vector3(.579,.535,-3.325),.081],
	"opener":["开罐器","opener",Vector3(.198,.958,-3.27),.048],
	"pet":["饮料瓶","pet",Vector3(.94,.854,-.428),.267],
	"glass":["玻璃瓶","glass",Vector3(-1.893,.852,-.777),.267],
	"flask":["水壶","flask",Vector3(.596,.958,-3.312),.267],
	"cap":["针织帽","watchcap",Vector3(.284,1.402,-3.331),.132],
	"can_a":["肉罐头","tin0",Vector3(1.61,.85,.01),.094],
	"can_b":["蔬菜罐头","tin3",Vector3(2.104,.85,-.02),.094],
	"can_c":["旅行罐头","tin6",Vector3(-.69,.853,-.879),.094],
	"mask":["防毒面罩","GasMask",Vector3(3.48,.729,-2.681),.373],
	"glove":["防寒手套","mitts",Vector3(.953,.852,.049),.095],
	"torch":["旧手电筒","Flashlight",Vector3(3.507,.734,-2.46),.132]
}
var stockroom=preload("res://district_stock.gd").new()
var zone=District.new()
var pawn=CharacterBody3D.new()
var cam=Camera3D.new()
var ui=HUD.new()
var yaw=0.
var pitch=-.108
var first=false
var portrait=false
var female=false
var focus=false
var actor:Node3D
var anim:AnimationPlayer
var rig:Skeleton3D
var skin:MeshInstance3D
var belt_lamp:Node3D
var hand_prop:Node3D
var pov_prop:Node3D
var left_hand=false
var hand_space=preload("res://hand_space.gd").new()
const MirrorPose=preload("res://handed_pose.gd")
const CarryForm=preload("res://pack_grip.gd")
var held:Node3D
var view_item:Node3D
var view_lid:Node3D
var view_tool:Node3D
var sock:BoneAttachment3D
var hand_view=Node3D.new()
var mask:Node3D
var inspection=false
var note=""
var note_time=0.
var food=54
var nutrition=preload("res://satiety.gd").new()
var energy=100.
var elapsed=0.
var lock=""
var event=""
var carry=""
var jumped=false
var run=false
var gait=preload("res://stride.gd").new()
var foot_step=preload("res://foot_step.gd").new()
var burden=preload("res://burden.gd").new()
var breath=preload("res://exertion.gd").new()
var signs=preload("res://survival_signs.gd").new()
var upkeep=preload("res://upkeep.gd").new()
var encounter=preload("res://encounter.gd").new()
var legs
var orbit=preload("res://shoulder.gd").new()
var slots={}
var quick=["","","","",""]
var drops={}
var placing=preload("res://set_down.gd").new()
var goals=[false,false,false,false,false,false,false]
var cap:Node3D
var tool:Node3D
var opener_frame=Transform3D.IDENTITY
var lid:Node3D
var origin:Vector3
var initial_yaw=0.
var initial_pitch=0.
var hydration=41
var chosen=""
var loads={"pet":false,"glass":false,"flask":false,"pet_flat":false}
var opened={"can_a":false,"can_b":false,"can_c":false}
var motion=JSON.parse_string(FileAccess.get_file_as_string("res://art/motion.json"))
var frames=0
var lit=false
var flash=SpotLight3D.new()
var pocket=preload("res://pocket_light.gd").new()
var frozen=false
var prompts=""
var toss=preload("res://item_throw.gd").new()
var running_tests=false
var field_test=false
var gallery
var gallery_mode=false
var motor=preload("res://motor_pool.gd").new()
const Demo=preload("res://demo_routes.gd")
var demo_route=Demo.index()
var flags=Demo.options()
var leaving=false
var demo_recovered=false
var motor_test=flags.has("--motor")
var ward_test=flags.has("--ward")
var cedar_test=flags.has("--cedar")
var rest_seat=preload("res://rest_seat.gd").new()
var home_test=flags.has("--home06")
var dock_test=flags.has("--dock")
var quay_test=flags.has("--quay")
var port_test=quay_test or dock_test or motor_test or ward_test or cedar_test or home_test or flags.has("--port")
var coast_test=port_test or flags.has("--coast")
var season_test=coast_test or flags.has("--service") or flags.has("--seasons") or flags.has("--return")
var season_spot=0
var night_walk
var fitting=OS.get_cmdline_user_args().has("--fitting")
var lower_view=preload("res://leg_view.gd").new()
var body_shadow=preload("res://body_shadow.gd").new()
var portrait_age=0.
var fixture=OS.get_cmdline_user_args().has("--bag")
var terrain=preload("res://terrain_cycle.gd").new()
var region=preload("res://coast_region.gd").new()
const Pref=preload("res://north_options.gd")
var pref=Pref.factory()
func mouse_turn(delta,is_y=false):
	var factor=clampf(float(guns.lens())/46.,.26,1.) if focus else 1.
	return delta*.0023*factor*float(pref.mouse)*.01*(-1. if is_y and pref.invert else 1.)

func _ready():
	pref=Pref.start(self)
	running_tests=OS.get_cmdline_user_args().has("--check") or OS.get_cmdline_user_args().has("--shots") or OS.get_cmdline_user_args().has("--cast") or OS.get_cmdline_user_args().has("--rifle")
	running_tests=running_tests or OS.get_cmdline_user_args().has("--winter") or OS.get_cmdline_user_args().has("--motion")
	running_tests=running_tests or OS.get_cmdline_user_args().has("--stride")
	running_tests=running_tests or OS.get_cmdline_user_args().has("--field-review")
	gallery_mode=not running_tests and (flags.has("--range-room") or scene_file_path=="res://range_room.tscn")
	field_test=not running_tests and (gallery_mode or season_test or fitting or flags.has("--range") or flags.has("--dusk"))
	var cover=get_tree().get_first_node_in_group(Demo.LOADER) if demo_route>=0 else null
	if cover:
		set_physics_process(false)
		set_process_unhandled_input(false)
		await cover.stage(1)
	Pantry.new().build(zone)
	preload("res://field_kit.gd").new().build(zone)
	preload("res://tailor_mesh.gd").new().build(zone)
	play.Tools.new().build(zone)
	zone.parked_cars=motor.fleet
	add_child(zone);zone.street()
	if cover:await cover.stage(2)
	zone.shop()
	add_child(wild);wild.grow(self);looks.init(self)
	add_child(pawn);pawn.position=START
	var cs=CollisionShape3D.new()
	cs.shape=CapsuleShape3D.new();cs.shape.height=1.795;cs.shape.radius=.286
	pawn.add_child(cs);cs.position=Vector3(0,.899,0)
	pawn.floor_snap_length=.178
	add_child(cam);cam.near=hand_space.NEAR;cam.far=260;cam.current=true
	zone.camera_filter(cam)
	cam.add_child(hand_view);cam.add_child(flash);flash.position=Vector3(.11,-.048,0.)
	flash.spot_angle=26;flash.spot_range=14;flash.light_energy=7.2;flash.shadow_enabled=true;flash.visible=false
	identity.setup(self)
	street.setup(self)
	kit.setup(self)
	if cover:await cover.stage(3)
	add_child(guns);guns.setup(self)
	add_child(life);life.setup(self)
	pocket.setup(self)
	nutrition.setup(self)
	cooler.setup(self)
	kit.cover_roofs()
	zone.loft.stock(self)
	street.add_hall()
	street.add_flat()
	preload("res://south_line.gd").stock(self)
	street.locker.setup(self)
	stockroom.setup(self)
	street.MAINTENANCE.build(self)
	region.stations.setup(self)
	region.port.setup(self)
	region.cedar.setup(self)
	preload("res://kitchen_stock.gd").setup(self)
	preload("res://wayside.gd").setup(self)
	signs.setup(self)
	supplies.setup(self)
	outfitter.setup(self)
	riding.setup(self)
	motor.setup(self)
	encounter.remains.stock(self)
	upkeep.setup(self)
	if cover:await cover.stage(4)
	for id in WORLD:
		var entry=WORLD[id]
		drops[id]=item(id,zone,entry[2],entry[3])
		if not slots.has(id):slots[id]="world"
		if id in CUP_ITEMS or slots[id]!="world" or street.locker.hidden(self,id) or street.aid.hidden(self,id):drops[id].hide()
	for id in wild.ages:wild.color_fruit(id)
	if cover:await cover.stage(5)
	play.setup(self)
	breath.setup(self)
	actor_change()
	Pref.apply(pref,self)
	add_child(ui);ui.setup(self)
	guns.ui_setup()
	add_child(encounter);encounter.setup(self)
	if cover:await cover.stage(6)
	terrain.setup(self)
	region.setup(self)
	if cover:await cover.stage(7)
	if gallery_mode:zone.step_sounds()
	elif not OS.get_cmdline_user_args().has("--shots"):zone.ambience()
	if not running_tests:
		Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
		if cover:
			await cover.stage(8)
			start_life()
			await cover.stage(9)
			cover.finish()
			set_process_unhandled_input(true)
			set_physics_process(true)
		elif fixture:call_deferred("bag_preview")
		else:call_deferred("start_life")
	else:call_deferred("verify")
const FinishAge=preload("res://wear_marks.gd")

func item(id,parent,p,h):
	var prop=item_body(id,parent,p,h)
	FinishAge.mark(self,id,prop)
	return prop

func item_body(id,parent,p,h):
	var closet=encounter.remains.wardrobe
	if id in closet.catalog and (closet.catalog[id].unit or closet.catalog[id].avenue>=0):return closet.object(id,parent,p,h)
	if id in riding.stock:return riding.model(self,id,parent,p,h)
	if id in outfitter.stock:return outfitter.model(self,id,parent,p,h)
	if id in upkeep.kits.items:return upkeep.kits.model(self,id,parent,p,h)
	if id in supplies.stock:return supplies.model(self,id,parent,p,h)
	if parent==zone and (guns.is_gun(id) or guns.supply.is_clip(WORLD[id][1]) or id in guns.quiet.MODELS or WORLD[id][1]=="carton_quarrel"):
		return guns.ground(id,WORLD[id][1],p,h)
	if parent==zone and WORLD[id][1] in play.Tools.TOOLS:
		return play.Tools.ground(zone,parent,WORLD[id][1],p,h)
	if id=="pole_cedar" and parent==zone:
		var rest=Node3D.new()
		parent.add_child(rest);rest.position=p
		var branch=zone.fit("pole",rest,Vector3(-h*.5,.033,0),h)
		branch.rotation.z=-PI*.5
		branch.scale=Vector3(1.55,1.,1.55)
		return rest
	if id in ["lighter_cedar","lighter_dock","lighter_quay"] and parent==zone:return zone.fit("flip",parent,p,h*1.27)
	if id==region.port.MAP.DISPATCH:return region.port.dispatch.parcel(self,parent,p,parent==zone)
	if motor.garage.is_part(id):return motor.garage.item(self,id,parent,p,h)
	if id in region.stations.litres:return region.stations.model(self,id,parent,p,h)
	if id in wild.ages and parent!=zone:
		var fruit=zone.fit(WORLD[id][1],parent,p,h)
		wild.tint_fruit(fruit,id)
		return fruit
	if id in guns.Book.GUNS:
		var fitted=zone.fit(id,parent,p,h)
		# Native grips are referenced to the receiver, not the AABB centre.
		fitted.get_child(0).position=Vector3.ZERO
		return fitted
	if id in WATER:
		var bottle=zone.fit(WORLD[id][1],parent,p,h)
		cooler.water(bottle,loads[id])
		return bottle
	var key=preload("res://tailor_mesh.gd").artwork(id,WORLD[id][1])
	var prop=zone.fit(key,parent,p,h*(.063/.095) if WORLD[id][1]=="mitts" else h)
	if id=="shoes":
		var palette=preload("res://starter_palette.gd")
		palette.stock(zone.materials,prop.get_child(0).get_node("Body"))
		palette.dye_canvas(zone.materials.get_meta(palette.ORIGINAL),palette.shoe_id(identity.style) if identity.fitted else 0)
	return prop
func actor_change():
	lower_view.reset()
	if actor:
		pawn.remove_child(actor);actor.free()
	actor=zone.make_asset("mira" if female else "ilya")
	pawn.add_child(actor)
	actor.scale=Vector3.ONE
	actor.rotation.y=PI
	flash.position.x=-.11 if left_hand else .11
	if guns.flash:guns.flash.position.x=-.15 if left_hand else .15
	skin=actor.find_children("*","MeshInstance3D",true,false)[0]
	anim=actor.find_children("*","AnimationPlayer",true,false)[0]
	rig=actor.find_children("*","Skeleton3D",true,false)[0]
	preload("res://field_apparel.gd").bind_actor(skin,rig,female)
	gait.install(rig,anim)
	orbit.reset()
	for a in ["idle","walk","run","present","low","prone","duck","crawl","guard","brace","carry_long"]:anim.get_animation(a).loop_mode=Animation.LOOP_LINEAR
	anim.play("idle");anim.advance(0.)
	if identity.fitted:
		var body_length=preload("res://stature.gd").new()
		body_length.name="Stature"
		rig.add_child(body_length)
	signs.install(preload("res://grip.gd").new(),rig,false)
	legs=preload("res://leg_turn.gd").new()
	rig.add_child(legs)
	sock=BoneAttachment3D.new();sock.name="RightHandProp"
	rig.add_child(sock);sock.bone_name="hand_l" if left_hand else "hand_r"
	var belt=BoneAttachment3D.new();rig.add_child(belt);belt.bone_name="pelvis"
	var low=rig.get_bone_global_rest(rig.find_bone("pelvis")).basis.inverse()
	belt_lamp=zone.fit("Flashlight",belt,low*Vector3(.188,-.095,.011),.17)
	belt_lamp.basis=low
	var head=BoneAttachment3D.new();rig.add_child(head);head.bone_name="head"
	cap=Node3D.new()
	cap.name="prop_watchcap"
	head.add_child(cap)
	cap.add_child(zone.make_asset("watchcap_f" if female else "watchcap_m"))
	mask=preload("res://stores.gd").hood(self,head)
	# Apply coverage before measuring the resting cap fit.
	# New sockets are visible by default, including an unequipped hood.
	cap.visible=slots.cap=="head"
	mask.visible=not kit.equipped("face").is_empty()
	for part in hand_view.get_children():part.free()
	var hands=zone.make_asset("mira" if female else "ilya")
	hand_view.add_child(hands)
	signs.install(preload("res://grip.gd").new(),hands.find_children("*","Skeleton3D",true,false)[0],true)
	var hs=hands.find_children("*","MeshInstance3D",true,false)[0]
	var invisible=StandardMaterial3D.new()
	invisible.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	invisible.albedo_color=Color(0,0,0,0)
	for i in hs.mesh.get_surface_count():
		if hs.mesh.surface_get_material(i).resource_name not in ["Gloves","Sleeve"]:hs.set_surface_override_material(i,invisible)
	hs.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hands.rotation.y=PI
	hands.position=Vector3(-.06,-1.645,-.119)
	looks.attach(head);kit.attach()
	identity.install()
	refresh()
func plate_food(id):
	if drops.has(id):Pantry.state(drops[id],opened[id])
	if active==id and is_instance_valid(hand_prop) and is_instance_valid(pov_prop):
		Pantry.state(hand_prop,opened[id])
		Pantry.state(pov_prop,opened[id])
func refresh():
	pocket.swap(self)
	guns.sync()
	looks.shape_hands()
	if is_instance_valid(hand_prop):hand_prop.free()
	if is_instance_valid(pov_prop):pov_prop.free()
	if active:
		var h=WORLD[active][3]
		anim.play("carry_long" if play.long_item() else "present",0.);anim.advance(0.)
		var q=rig.get_bone_global_pose(rig.find_bone(sock.bone_name)).affine_inverse()
		var grip=Vector3(-.115,1.275-.46*h,.323)
		var rotation=Basis.IDENTITY
		if play.long_item():
			grip=Vector3(-.218,1.247,.361)
			rotation=Basis(Vector3.FORWARD,PI*.499)
			grip.x-=.16*h
		elif h>.73:
			rotation=Basis(Vector3.RIGHT,1.31)
			grip=Vector3(-.122,1.226,.203)
		hand_prop=item(active,sock,q*grip,h)
		hand_prop.basis=q.basis*rotation
		var arms=hand_view.get_child(0)
		pov_prop=item(active,arms,grip,h);pov_prop.basis=rotation
		CarryForm.mark(self,hand_prop,hand_prop)
		pov_prop.set_meta("hand_box",hand_prop.get_meta("hand_box"))
		if active in WATER:chosen=active
		if active in cooler.CANS:cooler.refresh(self,active)
		pov_prop.visible=first and lock==""
	for id in opened:plate_food(id)
	if active!="torch" and slots.torch!="belt":lit=false;flash.visible=false
	belt_lamp.visible=slots.torch=="belt"
	cap.visible=slots.cap=="head"
	mask.visible=not kit.equipped("face").is_empty()
	kit.garments();looks.cover()
	guns.quiet.refresh(self)
	guns.line.sync_magazines(self)
	guns.rack.sync(self)
	guns.sync_shells()
	identity.update()
	encounter.remains.wardrobe.dress()
	body_shadow.invalidate()
	for id in WORLD:drops[id].visible=slots[id]=="world" and (not id in CUP_ITEMS or id in street.dropped or zone.shutter>.94)
	street.locker.refresh(self)
	street.aid.refresh(self)
	region.cedar.home.cabinets.refresh(self)
	region.port.freight.refresh(self)
	region.port.arcade.refresh(self)
	for flying in toss.flights:
		if slots[flying.id]=="air":flying.paint(self)
	if ui.is_inside_tree() and inspection:ui.redraw_bag()
func notify(text_,duration=2.45):
	note=text_;note_time=duration
	if demo_route>=0:
		note=note.replace("审核存档","生存存档").replace("审核进度","生存进度").replace("试用模式不读写存档","自由体验不会读取或保存进度")
func inside():
	var p=pawn.position
	return abs(p.x)<4.08 and abs(p.z)<4.
func eye():
	var crouch=.415*clampf(minf(elapsed,3.3-elapsed)*1.4,0.,1.) if lock=="fill" else 0.
	return pawn.position+Vector3.UP*((1.634-[0.,.47,1.21][play.stance])*identity.factor()-crouch)
func cast(a,b,ignore=[],mask=1):
	# Locomotion bodies are on layer 2. Only geometry may obstruct a
	# barrel or cover a target; precise combat uses the animated hit zones.
	var query=PhysicsRayQueryParameters3D.create(a,b,mask)
	var exclude:Array[RID]=[pawn.get_rid()]
	for ob in ignore:exclude.append(ob.get_rid())
	query.exclude=exclude
	query.hit_from_inside=true
	return get_world_3d().direct_space_state.intersect_ray(query)
func near(id):
	if motor.seat>=0:return false
	if slots[id]!="world":return false
	if region.port.freight.packed(self,id):return region.port.freight.available(self,id)
	# The freight crate above and shop cabinet below are reached by their
	# handles. All other pickups require a short reach to the actual item.
	# Cull distant streets before querying cupboards, pose or line of sight.
	if id not in CUP_ITEMS:
		var gap:Vector3=drops[id].position-pawn.position
		if absf(gap.x)>2.5 or absf(gap.z)>2.5:return false
	if region.port.concealed(self,id):return false
	if region.cedar.home.cabinets.hidden(self,id):return false
	if street.locker.hidden(self,id) or street.aid.hidden(self,id):return false
	if id in CUP_ITEMS and id not in street.dropped:return zone.cabinet_open and zone.shutter>.94 and eye().distance_to(zone.CUP)<1.88 and cast(eye(),zone.CUP).is_empty()
	var dest=placing.placed.center(self,id) if id in placing.placed.poses else drops[id].position+Vector3.UP*drop_height(id)*.66
	var reach=2.23 if id in wild.ages else 1.935
	if drops[id].has_meta("pickup_height") and dest.y<pawn.position.y+.19:
		reach=maxf(reach,Vector2(.949,eye().y-pawn.position.y).length())
	if id in street.locker.HIDDEN and id not in street.dropped:reach=2.16
	return eye().distance_to(dest)<reach and cast(eye(),dest).is_empty()
func drop_height(id):
	if id in drops and drops[id].has_meta("pickup_height"):return drops[id].get_meta("pickup_height")
	if WORLD[id][1] in play.Tools.TOOLS:return play.Tools.height(WORLD[id][1])
	if id=="pole_cedar":return .071
	return WORLD[id][3]*1.27 if id in ["lighter_cedar","lighter_dock","lighter_quay"] else WORLD[id][3]
func focused():
	if rest_seat.sitting:return "resting"
	if motor.seat>=0:return ""
	if region.port.freight.carrying:
		var gate=region.port.freight_gate(self)
		if gate:return gate
		return "motor:1" if motor.focus(self)=="motor:1" else ""
	var pump=zone.nearby_pump(pawn.position)
	if pump and -cam.global_basis.z.dot(cam.position.direction_to(pump.point+Vector3.UP))>.5:return "well"
	var best=""
	var limit=.0
	for id in WORLD:
		if not near(id):continue
		var pt=placing.placed.center(self,id) if id in placing.placed.poses else drops[id].position+Vector3.UP*drop_height(id)*.5
		var score=-cam.global_basis.z.dot(cam.position.direction_to(pt))
		if score>(.816 if first else .943) and score>limit:limit=score;best=id
	if region.port.freight.aimed(self) and (not best or limit<.94):return region.port.freight.KEY
	var car=motor.focus(self)
	if car and (not best or limit<.965):return car
	var station=region.stations.focus(self)
	if station!="" and (not best or limit<.965):return station
	if zone.beacons.targeted(self,limit):return "feeder"
	if street.aid.focused(self,limit):return "aid"
	if street.locker.handle_focused(self,limit):return "locker"
	var body=encounter.remains.focus()
	if body and (not best or limit<.988):return body
	if best!="":
		# A real ray hit on the drawer front takes precedence over the
		# forgiving pickup cone when the player is aiming to shut it.
		var tray=region.port.arcade.drawer_target(self,best)
		return tray if tray else best
	if region.cedar.focused(self):return "cedar"
	var flat=region.cedar.home.focus(self)
	if flat:return flat
	if rest_seat.target(self):return "bench"
	var shop=region.port.focused(self)
	if shop:return shop
	if street.locker.targeted(self):return "locker"
	if eye().distance_to(zone.CUP)<1.88 and -cam.global_basis.z.dot(cam.position.direction_to(zone.CUP))>.54 and cast(eye(),zone.CUP).is_empty():return "cabinet"
	var center=zone.hinge.to_global(Vector3(.68,1,0))
	if minf(eye().distance_to(zone.FRONT),eye().distance_to(center))<2.44 and -cam.global_basis.z.dot(cam.position.direction_to(center))>.25 and cast(eye(),center,[zone.hinge]).is_empty():return "door"
	if zone.loft.targeted(self):return "loft"
	var cabin=street.door_target()
	if cabin:return cabin
	return wild.nearest()
func bag_slot():
	return kit.space()
func fits(id,to):
	if upkeep.dead(id) and (to in kit.WORN or to=="grip" or to.begins_with("q")):return false
	if motor.storage.is_bin(slots.get(id)) or motor.storage.is_bin(to):return motor.storage.permits(self,id,to)
	if motor.seat>=0 and not (motor.storage.pocket(slots.get(id,"")) and motor.storage.pocket(to)):return false
	return to=="grip" or kit.allowed(id,to)
func move_item(id,to):
	if not slots.has(id) or slots[id] in ["used","rack","cargo","air"] or lock!="":return false
	if (to in kit.WORN or to=="grip" or to.begins_with("q")) and upkeep.refused(id):return false
	var old=slots[id]
	if motor.storage.is_bin(old) or motor.storage.is_bin(to):return motor.storage.move(self,id,to)
	if motor.seat>=0 and not fits(id,to):return false
	if old=="world" and not near(id):return false
	if to.begins_with("q"):
		if old=="world":return false
		var index=int(to.substr(1))
		if index>=quick.size() or index<0:return false
		var j=quick.find(id)
		if j!=-1:quick[j]=quick[index]
		quick[index]=id;refresh();return true
	if not fits(id,to):return false
	if old=="world" and id=="bark_hut":
		# Loose bark shares the same pouch as bark scraped from a tree.
		wild.bark+=1;slots[id]="used";goals[1]=true
		street.dropped.erase(id);refresh()
		notify("收集树皮  × "+str(wild.bark))
		return true
	if to=="grip":
		if old=="world" and not take(id):return false
		return kit.select(id)
	if not kit.relocate(id,to):return false
	if old=="world":
		placing.placed.reset(self,id)
		street.dropped.erase(id)
		wild.long_wood=kit.count("pole")
		goals[1]=true
		notify("收起了 "+WORLD[id][0])
		if (id.begins_with("can") or id in WATER or id in cooler.CANS or guns.is_gun(id)) and not upkeep.dead(id) and "" in quick:quick[quick.find("")]=id
	if to=="hands":goals[2]=true
	if slots["torch"]!="belt" and active!="torch":flash.visible=false;lit=false
	refresh();return true
func label(id):
	if id in encounter.remains.wardrobe.catalog:return encounter.remains.wardrobe.label(id)
	if id in outfitter.stock:return outfitter.label(self,id)
	if id in upkeep.kits.items:return "%s · %d/%d"%[WORLD[id][0],upkeep.kits.charges[id],upkeep.kits.capacity[id]]
	if upkeep.dead(id):return WORLD[id][0]+" · 损毁"
	if id in wild.ages:return wild.fruit_name(id)
	if id in supplies.stock or id in supplies.raw:return supplies.label(self,id)
	var caption=WORLD[id][0]+guns.quiet.label(id)
	if id in region.works.dust.filters:return caption+region.works.dust.label(id)
	if id in region.stations.litres:return caption+" · "+region.stations.volume(region.stations.litres[id])
	var rounds=guns.stock(id)
	if rounds>=0:return caption+" · "+str(rounds)
	if id==pocket.active and id!="":return caption+" · 已点亮"
	if id in cooler.CANS:return caption+" · "+cooler.STOCK[cooler.states[id]]
	if id in WATER:return caption+(" · 满" if loads[id] else " · 空")
	if id.begins_with("can") and opened[id]:return caption+" · 开"
	return caption
func owns(id):
	return id in slots and slots[id] not in ["world","used","rack","cargo","air"] and not motor.storage.is_bin(slots[id])
func take(id):
	if id=="bark_hut" and slots.get(id)=="world":return move_item(id,"grip")
	var free=bag_slot()
	if free=="" and id in upkeep.fabric and not upkeep.dead(id):
		# A lost shirt and trousers must not strand the player with no way
		# to pick up a replacement garment.
		var part=upkeep.fabric[id]
		if not kit.equipped(part):free=part
	if free=="" or not near(id):return false
	return move_item(id,free)
func sequence(kind,arg=""):
	if lock!="":return false
	if kind!="present":portrait=false
	lock=kind;event=arg;elapsed=0.
	anim.play(play.body_clip(kind),0.);anim.advance(0.)
	anim.pause()
	return true
func show_prop(id):
	carry=id
	if id!=active:
		looks.shape_hands()
		identity.dress_limbs()
	held=Node3D.new()
	actor.add_child(held)
	var h=WORLD[id][3]
	var model=item(id,held,Vector3.ZERO,h)
	CarryForm.mark(self,held,model)
	if id in cooler.CANS:cooler.style(model,id)
	if id.begins_with("can"):
		lid=model.find_child("Seal",true,false)
		Pantry.state(model,opened[id],lock=="open_can")
		lid.rotation.x=-2.84 if opened[id] else 0.
		if lock=="open_can":
			tool=zone.make_asset("opener");held.add_child(tool)
			orient_opener(.0,.0)
	# Never reparent a moving food item between the actor and camera.
	# Each instance follows its own rig. They share one inventory record.
	view_item=held.duplicate(7)
	hand_view.get_child(0).add_child(view_item)
	if lid:view_lid=view_item.find_child("Seal",true,false)
	if tool:view_tool=view_item.get_child(tool.get_index())
	body_shadow.invalidate()
# The solver always consumes the same natural grip. Mirroring is a final
# presentation step on both arms and the two copies of the tool.
func orient_opener(seconds,swing):
	opener_frame=CarryForm.handle(seconds,swing)
	tool.transform=MirrorPose.opening(opener_frame) if left_hand else opener_frame

func pose(dt):
	if lock=="":return
	anim.seek(elapsed,true)
	var arms=hand_view.get_child(0)
	var ap=arms.find_children("*","AnimationPlayer",true,false)[0]
	if ap.assigned_animation!=lock:
		ap.play(lock,0.)
		ap.pause()
	ap.seek(elapsed,true)
	var frame=motion[lock]
	var down=0.
	if held and frame.size()>0:
		var sample=clampf(elapsed*30.,0.,frame.size()-1.)
		var i=int(sample)
		var row=frame[i].duplicate()
		for j in row.size():row[j]=lerpf(row[j],frame[mini(i+1,frame.size()-1)][j],sample-i)
		if tool:
			orient_opener(elapsed,row[4])
			tool.visible=row[6]>.45 and elapsed<1.96
			view_tool.transform=tool.transform
			view_tool.visible=tool.visible
		if lid:
			lid.rotation.x=-2.84 if opened[carry] else smoothstep(1.31,1.75,elapsed)*-2.84
			view_lid.rotation.x=lid.rotation.x
		if lock=="fill":
			down=row[6]
			zone.handle.rotation.x=-row[5]
			zone.water.visible=down>.94 and elapsed<2.67
			zone.water.scale.y=.89+.12*sin(elapsed*43.)
	arms.position=Vector3(.0,-1.425+.48*down,-.165)
func has_opener():
	for key in slots:
		if key.begins_with("opener") and owns(key):return true
	return false
func eat(id):
	if lock!="" or not id.begins_with("can") or not owns(id):return
	if not opened[id] and not has_opener():
		var hint="罐头还没开，找找货场库房的办公桌" if pawn.position.z>80. else "罐头还没开，去后墙的木柜找开罐器"
		var stop=region.stations.store.interior(self,pawn.position)
		if stop>=0:
			var key=region.stations.store.benches[stop]
			hint="罐头还没开，后场木台上有开罐器" if key.begins_with("opener") and slots[key]=="world" and drops[key].position.is_equal_approx(WORLD[key][2]) else "罐头还没开，留意商店后场和住宅厨房"
		elif region.port.market.room(pawn.position)==0 and slots.opener_tea=="world" and drops.opener_tea.position.is_equal_approx(WORLD.opener_tea[2]):hint="罐头还没开，看看咖啡馆吧台上的开罐器"
		elif region.port.market.room(pawn.position)==2 and slots.opener_family=="world" and drops.opener_family.position.is_equal_approx(WORLD.opener_family[2]):hint="厨房水槽旁有开罐器"
		elif preload("res://quay_court.gd").unit(pawn.position)==0 and slots.opener_court=="world" and drops.opener_court.position.is_equal_approx(WORLD.opener_court[2]):hint="厨房灶台旁有开罐器"
		elif region.port.MAP.indoor(pawn.position)==region.port.MAP.FLAT:hint="罐头还没开，看看厨房水槽上方的吊柜"
		elif pawn.position.distance_to(region.port.dock.DOOR)<290.:hint="罐头还没开，船厂食堂入口左侧有开罐器"
		elif region.port.root:hint="罐头还没开，港区食品店右侧柜台有开罐器"
		elif region.cedar.root:hint="罐头还没开，06 号楼食品柜右边有开罐器"
		elif pawn.position.z< -25.:hint="罐头还没开，找找 14 号楼的客厅茶几"
		if inspection:ui.tips.text=hint
		notify(hint)
		return
	if inspection:toggle_bag()
	sequence("eat" if opened[id] else "open_can",id)
	show_prop(id)
func use(id):
	if motor.seat>=0 or motor.storage.is_bin(slots.get(id)):return
	if id==null or id=="" or lock!="" or slots.get(id,"used") in ["used","cargo","rack"]:return
	if slots[id]=="world":take(id)
	elif upkeep.refused(id) or upkeep.use_case(id):return
	elif supplies.begin(self,id):return
	elif guns.quiet.use(self,id):return
	elif id==region.port.MAP.DISPATCH:kit.select(id)
	elif id.begins_with("pole"):
		wild.split(id)
		if inspection:ui.redraw_bag()
	elif id.begins_with("supper"):
		if inspection:toggle_bag()
		sequence("snack",id);show_prop(id)
	elif id in wild.ages:
		if wild.state(id)==2:
			if inspection:ui.tips.text="已经腐烂。按住 Shift 双击可丢弃这份果实。"
			if Input.is_key_pressed(KEY_SHIFT):consume(id)
			else:notify("果实已腐烂")
			return
		if inspection:toggle_bag()
		sequence("snack",id);show_prop(id)
	elif WORLD[id][1] in ["MedKit_Gdt","PillBottle_Gdt"]:
		if hp>=100:
			if inspection:ui.tips.text="当前生命已满。"
			return
		if inspection:toggle_bag()
		sequence("present",id);show_prop(id)
	elif id in looks.GROOM_TOOLS:
		looks.groom_menu(id)
	elif id in life.LIGHTERS:
		if inspection:toggle_bag()
		if life.nearby()>=0 or wild.near_camp():life.fire_action("light")
		elif active==id or kit.select(id):pocket.toggle(self)
	elif id.begins_with("can"):eat(id)
	elif id in WATER or id in cooler.CANS:
		if loads.get(id,false) or cooler.ready(id):
			if inspection:toggle_bag()
			if sequence("drink",id):
				cooler.begin(id);show_prop(id)
		elif id in cooler.CANS:kit.info("易拉罐已空，按 G 可以放下")
		else:
			chosen=id
			notify("已选 "+label(id)+("，到 14 号楼对面压水井按 F" if pawn.position.z< -97. else "，到商店外右侧压水井按 F"))
			if inspection:ui.tips.text=note
	elif WORLD[id][1]=="opener":preview(id)
	elif id=="torch" and slots[id]=="belt":
		flash.visible=not flash.visible;lit=flash.visible
	elif id.begins_with("gauze"):
		if hp<100:hp=mini(100,hp+15);consume(id)
	elif id.begins_with("spit"):
		if not life.warm():kit.info("靠近已点燃的火源进行烤制");return
		if inspection:toggle_bag()
		kit.select(id);life.roast_id=id;life.cooking=0.
	elif id in kit.home:
		var key=kit.home[id]
		if slots[id] in kit.WORN:key=kit.space(slots[id])
		elif key=="back1" and kit.equipped("back1") and not kit.equipped("back2"):key="back2"
		elif key=="back2" and kit.equipped("back2") and not kit.equipped("back1"):key="back1"
		if not key or not move_item(id,key):kit.info("剩余容量不足，无法更换装备");return
		if id=="torch" and slots[id]=="belt":flash.visible=true;lit=true
	else:kit.select(id)
func preview(id):
	if motor.seat>=0 or upkeep.refused(id):return
	if not owns(id) or lock!="":return
	if inspection:toggle_bag()
	if guns.is_gun(id):
		kit.select(id);guns.inspect_weapon();return
	sequence("present")
	if id!=active or (not play.long_item() and not play.blade()):show_prop(id)
	notify(label(id),1.17)
func refill():
	var vessel=""
	for id in [chosen]+WATER:
		if id in WATER and owns(id) and not loads[id]:vessel=id;break
	if vessel=="":
		notify("需要一个空容器，找找 14 号楼餐桌" if pawn.position.z< -97. else "需要一个空容器，去商店找瓶子或水壶")
		return false
	var pump=zone.nearby_pump(pawn.position)
	if not pump or not cast(eye(),pump.spot+Vector3.UP).is_empty():
		notify("站在压杆前的空地上取水")
		return false
	if not sequence("fill",vessel):return false
	zone.select_pump(pump)
	origin=pawn.position;initial_yaw=yaw;initial_pitch=pitch
	show_prop(vessel)
	return true
func interact(half=false):
	if portrait:portrait=false;return
	if lock!="":return
	var id=focused()
	if id.begins_with("pump:"):region.stations.begin(region.stations.chosen(self),half)
	elif id=="motor:fuel":region.stations.begin(motor.jug(self),half)
	elif id.begins_with(motor.fleet.road.service.PREFIX) and id.ends_with(":fuel"):
		region.stations.begin(motor.jug(self,motor.fleet.road.status(int(id.get_slice(":",2))).fuel),half)
	if id=="bench":rest_seat.enter(self);return
	if id.begins_with("flat06:"):sequence("reach",id);return
	if id in ["door","cabinet","loft","locker","feeder","aid","cedar"] or id.begins_with("home:") or id.begins_with("port:") or id.begins_with("motor:") or id.begins_with("pump:"):sequence("reach",id)
	elif id=="well":refill()
	elif id!="":sequence("take",id)
	elif life.nearby()>=0:
		var stove=life.hearth(life.nearby())
		if stove.on or (stove.kind and stove.loaded):life.fire_action("light")
		else:toggle_bag()
	elif wild.near_camp():life.fire_action("light")
	elif street.weapon(active):preview(active)
	elif active and not play.consumable():use(active)
func cancel(completed=false):
	supplies.pending=""
	region.stations.end()
	if lock=="drink" and not completed:cooler.stop()
	if lock=="climb":pawn.position=play.target if completed else play.base;pawn.velocity=Vector3.ZERO
	if held:held.free()
	if is_instance_valid(view_item):view_item.free()
	view_item=null;view_lid=null;view_tool=null
	var restore=carry and carry!=active
	held=null;tool=null;lid=null;carry=""
	if restore:
		looks.shape_hands()
		identity.dress_limbs()
	zone.finish_fill()
	event="";lock="";elapsed=0.
	anim.play(play.clip(false) if play.stance else "idle",.11)
func consume(id):
	placing.placed.reset(self,id)
	if active==id:active=""
	slots[id]="used"
	for i in quick.size():
		if quick[i]==id:quick[i]=""
	refresh()
func timeline(dt):
	if lock=="":return
	# The shared attack clip, wrist solver and one-shot hit marker
	# advance on one clock, including a slow frame spanning contact.
	elapsed+=dt*(play.Tools.Sword.RATE if lock=="punch" and play.sword() else 1.)
	play.timed()
	if lock=="drink":cooler.animate(self)
	if lock=="fill":
		var alpha=smoothstep(0.,.54,elapsed)
		pawn.position=origin.lerp(zone.fill_spot,alpha);yaw=lerp_angle(initial_yaw,0.,alpha)
		pitch=lerpf(initial_pitch,-.245,alpha);pawn.rotation.y=yaw
	if event!="" and elapsed>=({"reach":.21,"take":.412,"eat":1.233,"open_can":1.74,"fill":2.67,"drink":1.31,"present":.93,"snack":.95}[lock]):
		var id=event;event=""
		match lock:
			"reach":
				if id.begins_with("home:"):street.turn_door(id)
				elif id.begins_with("port:"):region.port.operate(self,id)
				elif id=="cedar":region.cedar.toggle(self)
				elif id.begins_with("flat06:"):region.cedar.home.operate(self,id)
				elif id.begins_with("motor:"):motor.operate(self,id)
				elif id.begins_with("pump:"):region.stations.fill(self,id)
				elif id=="locker":street.locker.toggle(self)
				elif id=="aid":street.aid.toggle(self)
				elif id=="feeder":zone.beacons.use(self)
				elif id=="loft":
					if zone.loft.targeted(self):zone.loft.opened=not zone.loft.opened
				elif id=="cabinet":zone.cabinet_open=not zone.cabinet_open
				else:zone.door_goal=not zone.door_goal
			"take":
				if id.begins_with(encounter.remains.PREFIX):
					cancel(true)
					if encounter.remains.open(id):toggle_bag()
					else:notify("离得太远或有遮挡")
					return
				lock=""
				if id=="bark":life.gather_tree()
				elif id.begins_with("bush"):wild.gather(id)
				elif not take(id):notify("物品已超出范围，或背包已满")
				lock="take"
			"open_can":
				opened[id]=true;goals[3]=true
				plate_food(id)
				notify("已开罐，再次使用即可进食")
			"fill":
				supplies.raw.erase(id)
				loads[id]=true;goals[5]=true
				cooler.pour(self,id)
				notify("装满了 "+WORLD[id][0])
			"drink":
				if not owns(id) or motor.seat>=0 or not (loads.get(id,false) or cooler.ready(id)):
					cancel();return
				if not cooler.finish(self,id) and not supplies.drink(self,id):
					loads[id]=false;hydration=mini(100,hydration+32);goals[6]=true
					cooler.pour(self,id)
					notify("喝完了水，空容器可以再次使用")
			"snack":
				goals[4]=true;life.sound(id)
				if id.begins_with("supper"):
					nutrition.meal(self,40,315.)
					if not kit.replace_one(id,kit.free_of("spear")):consume(id)
					refresh()
				else:nutrition.meal(self,18 if wild.state(id)==1 else 11,62.);consume(id)
				notify("已吃掉 "+WORLD[id][0])
			"present":
				if not supplies.complete(self,id) and id!=region.port.MAP.DISPATCH and WORLD[id][1] in ["MedKit_Gdt","PillBottle_Gdt"]:
					hp=mini(100,hp+(35 if WORLD[id][1]=="MedKit_Gdt" else 12));consume(id);notify("生命 "+str(hp))
			"eat":
				life.sound(id);nutrition.meal(self,26,185.);goals[4]=true
				consume(id)
				notify("已食用 "+WORLD[id][0]+"   /   饱腹 "+str(food)+"%")
	if elapsed>=anim.get_animation(lock).length-.015:cancel(true)
func climb():
	play.mount()
func toggle_bag():
	if lock!="":return
	play.clear();street.reset_view();ui.cut_target=""
	if inspection:encounter.remains.selected=""
	elif not encounter.remains.selected:encounter.remains.open(encounter.remains.focus())
	inspection=not inspection
	focus=false
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE if inspection else Input.MOUSE_MODE_CAPTURED
	ui.bag.visible=inspection
	if inspection:
		if is_instance_valid(hand_prop):hand_prop.show()
		actor.hide();hand_view.hide()
		if is_instance_valid(pov_prop):pov_prop.hide()
		ui.open_storage()
		ui.redraw_bag()
	else:
		ui.clear_drag();ui.room.render_target_update_mode=SubViewport.UPDATE_DISABLED
		camera_tick(0.)
func save_before_exit():
	if field_test or not identity.locked:return true
	if store_game(auto_path()):return true
	notify("自动保存失败，仍在当前场景。请检查磁盘空间和写入权限。",7.)
	ui.status()
	return false
func return_to_menu():
	if leaving or demo_route<0 or not save_before_exit():return
	leaving=true
	silence_for_exit()
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	get_tree().change_scene_to_file.call_deferred(Demo.MENU)

func pause_action(code):
	if leaving:return
	if code==KEY_F8 and frozen:
		ui.settings.open(self)
		return
	if code==KEY_F10 and demo_route>=0:
		return_to_menu()
		return
	match code:
		KEY_ESCAPE:
			frozen=false;Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
		KEY_Q:
			if demo_route>=0:
				if not save_before_exit():return
			elif identity.locked:store_game(auto_path())
			silence_for_exit();get_tree().quit()
		KEY_F5:store_game()
		KEY_F9:restore()
	ui.status()
func _unhandled_input(e):
	if not running_tests and not studio_active():route_input(e)
const Sea=preload("res://sea_crossing.gd")
func change_hand():
	if motor.seat>=0 or rest_seat.sitting or placing.pending() or region.port.freight.carrying:return
	if lock or play.guarding or play.holding or guns.ads or guns.mode or guns.trigger_held or guns.clearance.held:
		notify("动作结束后再换手",.9)
		return
	left_hand=not left_hand
	sock.bone_name="hand_l" if left_hand else "hand_r"
	flash.position.x=-.11 if left_hand else .11
	guns.flash.position.x=-.15 if left_hand else .15
	body_shadow.invalidate()
	notify("左手持物" if left_hand else "右手持物",.88)
	camera_tick(0.)

func route_input(e):
	if studio_active() or leaving:return
	if gallery_mode and (not gallery or gallery.route(self,e)):return
	if toss.intercept(self,e):return
	if frozen:
		ui.pause_input(e)
		return
	if placing.intercept(self,e):return
	if rest_seat.sitting and rest_seat.handle(self,e):return
	if motor.seat>=0:
		if motor.handle(self,e):return
	elif Sea.swimming(self) and not frozen and not inspection and not play.atlas:
		# Keep the swimming input lock. A swimmer may still grasp the
		# nearby boat's rim and re-board after a deep-water dismount.
		if e is InputEventKey and e.keycode==KEY_F and e.pressed and not e.echo and not lock:
			var craft=focused()
			if motor.fleet.afloat(craft):motor.operate(self,craft)
			return
		if e is InputEventMouseButton:return
		if e is InputEventKey and e.keycode not in [KEY_ESCAPE,KEY_H,KEY_V,KEY_M,KEY_F5,KEY_F9,KEY_F11]:return
	elif region.port.freight.carrying:
		if e is InputEventMouseButton:return
		if e is InputEventKey and e.pressed and not e.echo and not frozen:
			if e.keycode==KEY_F and not focused():return
			if e.keycode not in [KEY_ESCAPE,KEY_H,KEY_V,KEY_G,KEY_F,KEY_O,KEY_F5,KEY_F9,KEY_F11]:return
	elif guns.input(e):return
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode==KEY_F11:
			Pref.fullscreen(self)
			return
		if e.keycode==KEY_M or play.atlas:
			if e.keycode in [KEY_M,KEY_ESCAPE]:play.map_toggle()
			elif play.atlas:ui.atlas.page_input(e.keycode)
			return
		if e.keycode==KEY_ESCAPE:
			play.clear();street.reset_view()
			if inspection:toggle_bag()
			elif lock!="":cancel()
			else:
				frozen=not frozen;focus=false
				if frozen:region.falls.hush();region.railway.patrol.hush();encounter.hush_voices();encounter.noise.stop();cooler.stop();motor.engine.hush();motor.ride.sound.hush()
				Input.mouse_mode=Input.MOUSE_MODE_VISIBLE if frozen else Input.MOUSE_MODE_CAPTURED
			return
		if frozen:
			pause_action(e.keycode)
			return
		if e.keycode==KEY_TAB:toggle_bag();return
		if inspection:return
		if field_test and coast_test and not port_test and e.keycode==KEY_F6:
			if lock=="":
				if e.shift_pressed:region.rural_tour(self)
				else:region.air_tour(self)
			return
		if field_test and coast_test and not port_test and e.keycode==KEY_F7:
			if e.shift_pressed:region.city_tour(self)
			else:region.nature.advance(self)
			return
		if night_walk and e.keycode==KEY_F7:
			# Reload the trial from fresh scene data, even after a death.
			if get_tree().reload_current_scene()!=OK:notify("重试失败，请重新进入夜归巡览")
			return
		if field_test and season_test and e.keycode in [KEY_F1,KEY_F2,KEY_F3,KEY_F4]:
			if lock=="":preload("res://field_test.gd").seek(self,e.keycode)
			return
		if field_test and port_test and e.keycode==KEY_F6:
			if lock=="":encounter.toggle_port_trial()
			return
		if encounter.practice and e.keycode==KEY_6 and flags.has("--arsenal"):
			encounter.long_range=not encounter.long_range
			encounter.drill(encounter.course)
			return
		if encounter.practice and e.keycode in [KEY_F6,KEY_F7]:
			encounter.drill((encounter.course+1)%encounter.ROUTES.size() if e.keycode==KEY_F6 else encounter.course)
			return
		if e.keycode in [KEY_H,KEY_V]:
			first=not first;portrait=false;street.reset_view()
			return
		if lock!="":return
		match e.keycode:
			KEY_Y:change_hand()
			KEY_C:play.posture(1)
			KEY_X:play.posture(2)
			KEY_Z:street.stow()
			KEY_G:
				if not region.port.freight.grab(self):toss.start(self)
			KEY_F:interact(e.ctrl_pressed)
			KEY_K:looks.groom_menu()
			KEY_I:outfitter.toggle(self)
			KEY_F8:
				if fitting and field_test and identity.locked:
					identity.last_death="试穿重生";identity.respawn()
			KEY_O:first=false;portrait=not portrait;street.reset_view()
			KEY_N:
				zone.shift.skip_to_next(not zone.night)
				zone.paint_sky();terrain.tick(self)
			KEY_SPACE:play.jump_or_climb()
			KEY_F5:store_game()
			KEY_F9:restore()
			KEY_L:
				if pocket.toggle(self):return
				if slots.torch=="belt" or active=="torch":
					lit=not lit;flash.visible=lit
				else:notify("先拿出手电，或装到照明栏")
			KEY_1,KEY_2,KEY_3,KEY_4,KEY_5:street.select(quick[e.keycode-KEY_1])
	elif not inspection and not frozen and not play.atlas:
		if e is InputEventMouseMotion and lock!="fill":
			if Input.is_key_pressed(KEY_ALT) and not portrait and lock=="":
				street.glance=clampf(street.glance-mouse_turn(e.relative.x),-1.52,1.52)
				street.tilt=clampf(street.tilt-mouse_turn(e.relative.y,true),-.82,.82)
			else:
				yaw-=mouse_turn(e.relative.x)
				pitch=clampf(pitch-mouse_turn(e.relative.y,true),-1.47 if first else -1.21,1.025)
		if e is InputEventMouseButton:
			if e.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]:
				play.click(e.button_index==MOUSE_BUTTON_LEFT,e.pressed)
			elif e.pressed:
				match e.button_index:
					MOUSE_BUTTON_MIDDLE:first=not first;portrait=false;street.reset_view()
					MOUSE_BUTTON_WHEEL_UP:street.wheel(-1)
					MOUSE_BUTTON_WHEEL_DOWN:street.wheel(1)
func camera_tick(dt):
	if rest_seat.sitting or motor.seat>=0:lower_view.quiet();pocket.snuff()
	var freight=region.port.freight
	if not freight.carrying:freight.carry.tick(self,freight.box,false)
	if rest_seat.sitting:
		hand_space.clear(self)
		rest_seat.view(self)
		return
	if motor.seat>=0:
		hand_space.clear(self)
		motor.camera(self)
		Sea.camera(self)
		return
	play.guard_tick(dt)
	cam.rotation=Vector3(clampf(pitch+street.tilt,-1.47 if first else -1.21,1.025),yaw+street.glance,-.096*street.lean)
	if guns.mode=="bash" and not portrait:cam.rotation+=guns.bash.camera(guns.progress(),left_hand)
	guns.prepare_view(dt)
	cam.fov=lerpf(cam.fov,42 if portrait else guns.lens() if focus else pref.fov,minf(dt*14,1))
	var a=street.leaning_eye()
	a=orbit.height(self,a,dt)
	a=lower_view.eyes(self,a)
	if portrait:
		portrait_age+=dt
		var h=identity.factor()
		var point=pawn.position+Vector3.UP*(1.264-[0.,.44,.95][play.stance])*h
		var arc=.26+.19*sin(portrait_age*.67)
		var dest=point+Vector3(sin(arc),.099,-cos(arc)).rotated(Vector3.UP,yaw)*1.63*h
		var wall=cast(point,dest)
		if wall:
			var safe=wall.position+wall.position.direction_to(point)*.13
			if safe.distance_to(point)>.61:dest=safe
			else:portrait=false;cam.position=a
		if portrait:cam.look_at_from_position(dest,point)
	if not portrait:portrait_age=0.
	if not portrait and (first or guns.ads):cam.position=a
	elif not portrait:
		cam.position=orbit.shoulder(self,a,dt)
	actor.visible=not first and cam.position.distance_to(a)>.51
	var held_view=lock in ["","swing","punch"] or (lock=="present" and not held)
	if is_instance_valid(pov_prop):pov_prop.visible=first and held_view
	if is_instance_valid(hand_prop):hand_prop.visible=held_view
	hand_view.visible=first and (lock!="" or play.guarding or is_instance_valid(pov_prop) or toss.returning(self))
	if hand_view.visible and lock=="":
		var arms=hand_view.get_child(0)
		var ap=arms.find_children("*","AnimationPlayer",true,false)[0]
		var which=("brace" if play.long_item() else "guard") if play.guarding else ("carry_long" if play.long_item() else "present")
		if ap.assigned_animation!=which:
			ap.play(which,0.);ap.seek(.45,true);ap.pause()
		arms.position=Vector3(.027,-1.569 if play.guarding else -1.466,-.107)
	pose(dt)
	if CarryForm.in_use(self) or toss.returning(self):
		hand_view.get_child(0).position=Vector3(0.,-1.544,-.181)+(gait.sway if lock=="" else Vector3.ZERO)
	if play.long_item() and lock in ["","swing","present"] and not held:
		hand_view.get_child(0).position=Vector3(0,-1.546,-.248)
	play.weapon_view()
	guns.view()
	Sea.camera(self)
	if placing.pending():
		hand_view.hide()
		if is_instance_valid(hand_prop):hand_prop.hide()
	body_shadow.sync(self)
	lower_view.sync(self)
	if freight.carrying:freight.carry.tick(self,freight.box,true)
	hand_space.fit(self,dt)
	pocket.sync(self,dt)
func _physics_process(dt):
	frames+=1
	if running_tests:return
	if gallery_mode:
		if gallery:gallery.step(self,dt)
		return
	zone.steps.space.tick(dt)
	region.works.incident.pause(studio_active() or inspection or frozen or play.atlas)
	if studio_active():
		signs.hold(true)
		breath.tick(dt,energy,false,0.,true)
		return
	note_time-=dt
	anim.speed_scale=0 if (inspection or frozen or play.atlas) else 1
	if inspection or frozen or play.atlas:
		region.tide.stop();region.fauna.stop();region.railway.patrol.hush();motor.engine.hush();motor.ride.sound.hush()
		signs.hold(true)
		breath.tick(dt,energy,false,burden.factor,true)
		ui.status();return
	if rest_seat.sitting:
		rest_seat.tick(self,dt)
		breath.tick(dt,energy,false,burden.factor,false)
		update_street(dt)
		return
	var input=Vector2(float(Input.is_key_pressed(KEY_D))-float(Input.is_key_pressed(KEY_A)),float(Input.is_key_pressed(KEY_S))-float(Input.is_key_pressed(KEY_W))).normalized()
	var moving=input.length()>.1
	if moving:portrait=false
	if lock=="climb" and (input.y>0 or (input.y==0 and input.x!=0)):cancel();notify("攀爬已中断")
	if motor.seat>=0:
		motor.drive(self,dt,input,Input.is_key_pressed(KEY_SPACE))
		breath.tick(dt,energy,false,burden.factor,false)
		update_street(dt)
		return
	play.advance(dt);guns.tick(dt)
	street.view(dt)
	travel(dt,input,Input.is_key_pressed(KEY_CTRL),Input.is_key_pressed(KEY_SHIFT))
	breath.tick(dt,energy,run,burden.factor,false)
	update_street(dt)

func ground_velocity(desired:Vector3,dt:float)->Vector3:
	if not pawn.is_on_floor() or jumped or lock!="":return desired
	var depth=region.powder(self)
	if depth>.015:
		var drag=clampf(depth/.36,0.,1.)
		if run:energy=maxf(0.,energy-dt*drag*2.2)
		return desired*(1.-drag*.48)
	var ice=region.wet_road(self)
	if ice<.15:return desired
	# Slew the horizontal velocity, not position. Walls and kerbs still
	# resolve through the same collision path as on dry asphalt.
	var shoe=kit.equipped("feet")
	var grip=1.42 if shoe and WORLD[shoe][1]=="boots" else 1.
	if play.slow or play.stance!=0:grip*=1.45
	var traction=lerpf(44.,5.,sqrt(ice))*grip
	return pawn.velocity.slide(Vector3.UP).move_toward(desired,dt*traction)
func travel(dt,input,walking,sprint):
	if Sea.swimming(self):
		Sea.transit(self,dt,input)
		return
	var previous=pawn.position
	var moving=input.length()>.1
	var old_energy=energy
	if region.port.freight.carrying:walking=true;sprint=false
	var depth=Sea.depth(self)
	if depth>.22:sprint=false
	var speed=play.pace(moving,sprint,dt,walking)*(1.-.63*smoothstep(.06,1.,depth))
	var velocity=Basis(Vector3.UP,yaw)*Vector3(input.x,0,input.y)*speed
	var ground=pawn.is_on_floor()
	if ground:velocity=ground_velocity(velocity,dt)
	if not ground and jumped:
		# A released movement key should not cancel an airborne stride.
		var drift=Vector2(pawn.velocity.x,pawn.velocity.z).move_toward(Vector2(velocity.x,velocity.z),dt*4.4)
		velocity.x=drift.x;velocity.z=drift.y
	pawn.velocity.x=velocity.x;pawn.velocity.z=velocity.z
	pawn.rotation.y=yaw
	pawn.velocity.y-=play.GRAVITY*dt
	var fall=pawn.velocity.y
	if lock!="climb":foot_step.move(self,dt)
	var actual=pawn.get_real_velocity().slide(Vector3.UP)
	var advancing=moving and actual.length()>.16
	var landed=pawn.is_on_floor() and not ground and fall < -3. and lock=="" and play.stance==0
	if pawn.is_on_floor() and fall<=0.:jumped=false
	terrain.trail.stride(self,previous,moving,landed,dt)
	if run and not advancing and pawn.is_on_floor():energy=old_energy;run=false
	play.landing_time=.215 if landed and not advancing else move_toward(play.landing_time,0.,dt)
	if advancing:play.landing_time=0.
	if lock=="":
		gait.drive(self,play.clip(advancing),actual,speed,advancing,landed,dt)
	else:
		legs.angle=0.
		gait.last_beat=-1
	gait.carry_motion(self,dt)

func update_street(dt):
	toss.tick(self,dt)
	zone.beacons.post.advance(dt)
	zone.shift.tick(self,dt)
	region.tick(self,dt)
	motor.tick(dt)
	region.port.freight.tick(self,dt)
	terrain.tick(self)
	timeline(dt)
	supplies.tick(self,dt)
	outfitter.tick(self,dt)
	zone.life(dt,pawn.position);wild.update(dt);looks.grow(dt);life.tick(dt);kit.tick(dt)
	signs.tick(dt)
	encounter.tick(dt)
	stockroom.tick(self,dt)
	terrain.trail.tick(self,dt)
	for id in CUP_ITEMS:drops[id].visible=slots[id]=="air" or (slots[id]=="world" and (id in street.dropped or zone.shutter>.94))
	if not zone.slide(dt,pawn.position):notify("门被挡住了，后退一步",.35)
	if inside():goals[0]=true
	camera_tick(dt)
	signs.show(dt)
	prompts=action_hint(focused())
	if play.holding:prompts="按住左键"+play.use_label()+"   "+str(int(100.*play.hold/play.HOLD_TIME))+" %"
	if life.roast_id:prompts="烤制中    "+str(ceili(6.-life.cooking))+" 秒"
	if portrait:prompts="O    返回街道"
	if lock!="":prompts={"climb":"","punch":"","swing":"","snack":"进食中","fill":"取水中","drink":"饮水中    ·    Esc 中断","present":"查看物品","open_can":"开罐中    ·    Esc 中断","take":"拾取中","reach":"开关门","eat":"进食中    ·    Esc 中断"}[lock]
	if lock=="present" and event and (event in supplies.stock or event in WATER):prompts=supplies.command(self,event)
	if lock=="take" and event.begins_with(encounter.remains.PREFIX):prompts="搜查遗物"
	if lock=="reach" and (event==region.port.freight.KEY or (not event and region.port.freight.aimed(self))):prompts="木箱"
	if lock=="reach" and (event.begins_with("pump:") or (not event and region.stations.focus(self)!="")):prompts="加注汽油"
	if lock=="reach" and (event=="feeder" or (not event and zone.beacons.targeted(self))):prompts="扳动开关"
	if lock=="reach" and (event.begins_with("motor:") or motor.seat>=0):prompts="检修与乘坐"
	identity.tick(dt)
	if placing.pending():
		placing.update(self)
		prompts=""
	if toss.bearing():prompts="松开 G 投掷    ·    右键取消" if toss.strike<0. else ""
	if night_walk:night_walk.advance(self,dt)
	ui.status()
func action_hint(target):
	if Sea.swimming(self) and not motor.fleet.afloat(target):return "游泳    WASD 向浅水区移动"
	var freight=region.port.freight
	var prompt=freight.hint(self,target)
	if prompt:return prompt
	if motor.seat<0 and motor.storage.access(self):
		var hint_car=motor.hint(self,target) if target.begins_with("motor:") else ""
		var unload="G 取出木箱    " if freight.loaded and freight.by_hatch(self) else ""
		if hint_car or not target or unload:return unload+"Tab 车内空间"+("    "+hint_car if hint_car else "")
	if motor.seat>=0 or target.begins_with("motor:"):return motor.hint(self,target)
	if target.begins_with(encounter.remains.PREFIX):
		var id=target.trim_prefix(encounter.remains.PREFIX)
		return "F    搜查  ·  "+encounter.remains.title(id)+("    已空" if encounter.remains.empty(id) else "")
	match target:
		"bench":return "F    坐下休息"
		"resting":return "F    起身      体力 %d%%"%roundi(energy)
		"feeder":return "F    拉闸 · 关闭北路雾灯" if zone.beacons.powered else "F    合闸 · 点亮北路雾灯"
		"loft":return "F    关门" if zone.loft.opened else "F    开门"
		"door":return "F    关门" if zone.door_goal else "F    开门"
		"cabinet":return "F    关上木柜" if zone.cabinet_open else "F    打开木柜"
		"aid":return "F    关上急救柜" if street.aid.opened else "F    拉开急救柜"
		"cedar":return "F    "+("关门" if region.cedar.opened else "开门")+"    雪松镇诊所"
		"locker":return "F    关上铁柜" if street.locker.opened else "F    拉开铁柜"
		"well":return "F    压井取水"
		"bark":return "F    砍取木材" if play.fire_axe() else "F    收集树皮"
	if target.begins_with("port:"):return region.port.hint(target)
	if target.begins_with("flat06:"):return region.cedar.home.hint(target)
	if target.begins_with("pump:"):return region.stations.hint(self,target)
	if target.begins_with("home:"):
		return "F    关门" if street.panel_for(int(target.get_slice(":",1))).open else "F    开门"
	if target!="":return "F    取长树枝" if target.begins_with("bush") else "F    拿取   "+label(target)
	var index=life.nearby()
	if index>=0:
		var stove=life.hearth(index)
		if not stove.kind or not stove.loaded:return "F    查看炉子，添加燃料"
		return "F    熄灭炉火" if stove.on else "F    点燃炉火"
	if wild.near_camp():return "F    点火 / 熄灭     Tab    添柴      "+str(ceili(wild.fuel))+" 秒"
	if guns.is_gun(active):return "左键 开火    右键 瞄准    R 装填    长按 R 卸弹    F 检查    J 近战"
	if street.weapon(active):return "F    检查   "+label(active)
	if motor.garage.is_part(active):return motor.garage.info(active)
	if pocket.available(self):return "左键    熄灭打火机" if pocket.active else "左键    点亮打火机"
	var carried=supplies.prompt(self)
	if carried:return carried
	if play.consumable():return "长按左键    "+play.use_label()
	if active in cooler.CANS:return "空罐    G    放下"
	if active in WATER:return "F    选作取水容器"
	if active:return "F    "+("折成两段" if active.begins_with("pole") else "使用   "+label(active))
	return ""
func auto_path():
	return "user://automated_auto.json" if running_tests else "user://tishina_auto.json"
func start_life():
	if gallery_mode:
		gallery=preload("res://range_room.gd").new()
		gallery.open(self)
		return
	if field_test and season_test:
		preload("res://field_test.gd").seasons(self)
		if demo_route>=0:Demo.arrive(self)
		return
	if field_test and fitting:spawn_survivor();return
	if field_test and flags.has("--outbreak"):
		encounter.drill(0);return
	if field_test and flags.has("--patrol"):
		preload("res://field_test.gd").patrol(self);return
	if field_test and flags.has("--dusk"):
		preload("res://field_test.gd").dusk(self);return
	if field_test:preload("res://field_test.gd").start(self);return
	var auto=auto_path()
	var previous=auto+".previous"
	# Do not let a missing or torn primary overwrite a complete life.
	for file in [auto,previous,path_save()]:
		if not FileAccess.file_exists(file):continue
		if restore(file):
			identity.locked=true
			if file!=auto:
				notify("最近一次自动保存异常，已回到上一次存档。" if file==previous else "已恢复手动存档。",9.)
			return
		demo_recovered=true
	spawn_survivor()

func spawn_survivor():
	identity.fresh()
	actor_change()
	play.posture(0,true)
	if field_test and fitting:preload("res://field_test.gd").outfit(self)
	camera_tick(.2)
	ui.status()
	frames=0
	Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
	if field_test:
		notify("试穿不读写存档    Tab 换装    K 修剪    F8 测试重生",8.)
		return
	if demo_recovered:
		notify("旧存档无法读取，已启用随机幸存者。",8.)
	elif store_game(auto_path()):
		notify(identity.display_name(identity.style.id)+"    /    站前街",3.8)

func _exit_tree():
	region.close_surveys()

func silence_for_exit():
	upkeep.bench.stop()
	signs.hold(true)
	region.ash.hush()
	region.works.hush()
	region.falls.hush()
	region.railway.patrol.hush()
	motor.engine.hush();motor.ride.sound.hush()
	region.tide.stop()
	cooler.stop()
	set_physics_process(false)
	region.close_surveys()
	zone.steps.space.release()
	zone.stop_sounds(self)

func _notification(what):
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and toss:
		toss.cancel()
		if gallery:gallery.unfocus(self)
	if what!=NOTIFICATION_WM_CLOSE_REQUEST:return
	if identity and identity.locked and not running_tests:
		if lock!="":cancel()
		store_game(auto_path())
	silence_for_exit()

func path_save():
	return "user://automated.json" if running_tests else "user://backpack.json" if fixture else SAVE
func store_game(file_path=""):
	if field_test:
		if file_path=="":notify("试用模式不读写存档")
		return
	if lock!="":return
	toss.settle(self)
	var d={"version":4,"guns":guns.ammo,"survivor":identity.standard(identity.style) if identity.fitted else identity.choose(1 if female else 0),"street":street.save_data(),"stance":play.stance,"clothes":kit.data(),"scene":life.data(),"active":active,"hp":hp,"wild":wild.save_data(),"looks":looks.save_data(),"loads":loads,"opened":opened,"hydration":hydration,"cup":zone.cabinet_open,"filter":zone.post.visible,"p":Array([pawn.position.x,pawn.position.y,pawn.position.z]),"yaw":yaw,"pitch":pitch,"first":first,"left_hand":left_hand,"female":female,"items":slots,"quick":quick,"goals":goals,"food":food,"energy":energy,"night":zone.night,"door":zone.door_goal,"angle":zone.angle,"light":lit}
	if not identity.fitted:d.survivor.hair=int(looks.profile().hair)+1
	d.shift=zone.shift.save(self)
	d.herds=region.fauna.herd.record()
	d.relief_runs=region.railway.patrol.record()
	d.river_valley=true
	d.town_stage=preload("res://town_clearance.gd").STAGE
	d.ridge_path=true
	d.ridge_watch=true
	d.watch_fire=region.ranger.state()
	d.shafts=true
	d.fireline=true
	d.unit_three=region.works.incident.record()
	d.white_dust=region.works.dust.record()
	d.digestion=nutrition.digestion
	d.pocket=pocket.active if active==pocket.active and owns(active) else ""
	d.climate=zone.shift.save_climate()
	d.scene.warmth=life.residual.duplicate()
	d.stockroom=stockroom.save_data()
	d.shelves=1
	d.pantry=1
	d.polar=supplies.record()
	d.guard=outfitter.record()
	d.symptoms=signs.illness.record()
	d.roadwear=1
	d.upkeep=upkeep.record()
	d.wayside=preload("res://wayside.gd").POSTS.size()
	d.quiet=guns.quiet.record()
	d.cooler=cooler.states.duplicate()
	d.service=street.MAINTENANCE.state(street)
	d.fuel=region.stations.record()
	d.forecourts=1
	d.market=region.port.market.record()
	d.port=region.port.state()
	d.port.dispatch=region.port.dispatch.location(self)
	d.cedar=region.cedar.state()
	d.home06=region.cedar.home.state()
	d.dock=[region.port.dock.opened,region.port.dock.angle]
	d.quay=true
	d.freight=region.port.freight.record()
	d.arcade=region.port.arcade.record()
	d.motor=motor.record()
	d.motor.storage=motor.storage.record(slots)
	d.pockets=encounter.remains.EDITION
	encounter.save_into(d)
	if file_path=="":file_path=path_save()
	if demo_route==Demo.SURVIVAL or (not running_tests and file_path==auto_path()):
		if not Demo.write_progress(file_path,JSON.stringify(d),file_path==auto_path() and demo_recovered):
			notify("存档失败，请检查磁盘空间和写入权限。")
			return false
		if file_path==auto_path():demo_recovered=false
	else:
		var f=FileAccess.open(file_path,FileAccess.WRITE)
		if not f:notify("存档失败");return
		f.store_string(JSON.stringify(d));f.close()
	if file_path!=auto_path():
		if identity.locked and not store_game(auto_path()):
			notify("手动存档已保存，自动存档未更新。")
			return true
		notify("已保存当前进度")
	return true
func restore(file_path=""):
	if field_test:
		if file_path=="":notify("试用模式不读写存档")
		return false
	if file_path=="":file_path=path_save()
	if not FileAccess.file_exists(file_path):notify("尚无审核存档");return false
	var d=JSON.parse_string(FileAccess.get_file_as_string(file_path))
	if not d is Dictionary or not d.has("night") or not preload("res://town_clearance.gd").valid(d) or (d.has("shafts") and not is_same(d.shafts,true)) or not region.ranger.valid(d) or (d.has("ridge_path") and not is_same(d.ridge_path,true)) or (d.has("river_valley") and not is_same(d.river_valley,true)) or not zone.shift.valid(d) or not region.fauna.herd.valid(d) or not region.railway.patrol.valid(d) or not nutrition.valid(d) or not d.get("pocket","") is String or not encounter.valid(d):
		notify("审核存档不完整");return false
	if d.get("p") is Array:
		for n in d.p:
			if typeof(n) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(n):
				notify("审核存档不完整");return false
	if d.get("pocket","")!="" and (d.pocket not in life.LIGHTERS or d.pocket!=d.get("active")):
		notify("打火机记录无效");return false
	var old_stores=not d.has("forecourts")
	var old_market=not d.has("market")
	if typeof(d)!=TYPE_DICTIONARY or not d.get("left_hand",false) is bool or (d.get("version")!=3 and d.get("version")!=4) or not d.has_all(["wild","hp","looks","loads","opened","hydration","cup","filter","p","yaw","pitch","first","female","items","quick","goals","food","energy","night","door","angle","light"]) or not d.items is Dictionary or not d.quick is Array or not d.goals is Array or not d.p is Array or d.quick.size()!=5 or d.goals.size()!=7 or d.p.size()!=3 or not guns.valid(d) or not identity.checked(d) or not street.valid(d) or not play.load_state(d):
		notify("审核存档不完整");return false
	preload("res://town_clearance.gd").adjust(self,d)
	toss.discard(self)
	rest_seat.leave(self)
	motor.release(self)
	region.tide.stop()
	cancel()
	encounter.remains.wardrobe.sync_items(d.items)
	pawn.position=Vector3(d.p[0],d.p[1],d.p[2]);pawn.velocity=Vector3.ZERO;jumped=false
	left_hand=d.get("left_hand",false)
	portrait=false;yaw=d.yaw;pitch=d.pitch;first=d.first;female=d.female;slots=d.items;quick=d.quick;goals=d.goals
	placing.cancel()
	active=d.active;play.exhausted=false;kit.restore(d.clothes);upkeep.restore(d);life.restore(d.scene);street.restore(d)
	play.clear()
	wild.restore(d.wild);wild.long_wood=kit.count("pole");looks.restore(d.looks);identity.restore(d);guns.restore(d);play.posture(int(d.stance),true);hp=int(d.hp)
	loads=d.loads;opened=d.opened;hydration=int(d.hydration);zone.cabinet_open=d.cup
	supplies.restore(self,d)
	outfitter.restore(self,d)
	cooler.restore(self,d)
	zone.shutter=1. if d.cup else 0.;zone.life(0.,pawn.position);zone.post.visible=d.filter
	food=int(d.food);energy=d.energy;zone.shift.restore(self,d)
	nutrition.restore(d)
	terrain.trail.clear()
	terrain.tick(self)
	zone.door_goal=d.door;zone.angle=d.angle;zone.hinge.rotation.y=zone.angle
	region.stations.restore(d)
	motor.restore(self,d)
	region.railway.patrol.restore(d,self)
	region.ensure(self)
	region.works.incident.restore(self,d,region.works)
	preload("res://river_restore.gd").rebase(self,d)
	region.port.restore(self,d)
	region.cedar.restore(self,d)
	region.ranger.restore(self,d)
	if old_stores:region.stations.store.refit(self)
	if old_market:region.port.refit(self,true)
	stockroom.restore(self,d)
	placing.placed.restore(self,d)
	encounter.restore(d)
	region.fauna.herd.restore(d)
	pocket.snuff();pocket.active=d.get("pocket","")
	lit=d.light;flash.visible=lit
	pawn.rotation.y=yaw;actor_change();signs.restore(d.get("symptoms",{}));camera_tick(.1)
	region.coastal_horizon(self,pawn.position)
	region.works.dust.restore(self,region.works,d)
	notify("已读取旧审核存档，原文件未改" if play.restored_legacy_stoves else "已恢复审核进度")
	return true
func bag_preview():
	await get_tree().physics_frame
	pawn.position=Vector3(1.7,0,1.351);first=true;pitch=-.35;yaw=0.
	female=true;actor_change()
	zone.door_goal=true;zone.slide(1.,pawn.position)
	camera_tick(1.)
	slots.merge({"can_a":"p0","glove":"hands","opener":"p1","scissors":"p3","kit":"p4","glass":"p2","ruck":"pack","sling1":"back1","sling2":"back2","boots":"p24","cloth1":"p25","axe":"p28","knife":"p16","paper":"p26","pet":"p13","flask":"p14","cap":"head","torch":"belt"},true)
	active="glass";quick=["can_a","knife","pet","kit","axe"]
	goals=[true,true,true,false,false,false,false]
	refresh();toggle_bag();ui.status()
func verify():
	if OS.get_cmdline_user_args().has("--field-review"):
		await preload("res://field_review.gd").new().run(self);return
	if OS.get_cmdline_user_args().has("--stride"):
		await preload("res://stride_review.gd").new().run(self);return
	if OS.get_cmdline_user_args().has("--motion"):
		await preload("res://motion_review.gd").new().run(self);return
	if OS.get_cmdline_user_args().has("--rifle"):
		await guns.photos();return
	if OS.get_cmdline_user_args().has("--cast"):
		await studio().photos();return
	var script=load("res://checks.gd").new()
	await script.run(self)
