extends "res://verify_tide.gd"
const OUT="user://ash_clinic.json"
const FRONT_LANE=Vector3(10.75,.062,45.)
var r

func exposure(foot,dt=.016):
	await relocate(O+foot)
	g.region.coastal_horizon(g,g.pawn.position)
	r.tick(g,plant,dt)
	g.note_time=.0;g.prompts="";g.frames=711
	g.ui.status()

func plate(id,from,to,show=false):
	if DisplayServer.get_name()=="headless":return
	var prior=[g.cam.transform,g.cam.fov,g.ui.visible,g.pawn.visible,g.hand_view.visible]
	g.ui.msg.text=""
	g.ui.visible=show
	g.pawn.hide();g.hand_view.hide()
	g.cam.fov=54.
	g.cam.look_at_from_position(O+from,O+to)
	for i in 4:await process_frame
	await RenderingServer.frame_post_draw
	t.check(root.get_texture().get_image().save_jpg(proof.path_join("dust_"+id+".jpg"),.953)==OK,"frame "+id)
	g.cam.transform=prior[0];g.cam.fov=prior[1]
	g.ui.visible=prior[2];g.pawn.visible=prior[3];g.hand_view.visible=prior[4]
	await physics_frame

func collect():
	await exposure(Vector3(.0,.034,160.))
	t.check(r.warning and r.dose==.0 and not r.sheltered,"warning before southern gate")
	t.check(g.ui.dial.visible and g.ui.dial.strength==0,"approach panel")
	await plate("board",Vector3(-5.36,1.658,151.95),Vector3(-.78,3.25,129.),true)
	await exposure(Vector3(-18.,.051,130.))
	t.check(r.sheltered and r.warning and r.risk==0.,"shelter inside checkpoint")
	await plate("spare",Vector3(-20.142,1.698,130.02),Vector3(-21.589,1.21,128.172))
	var spots={}
	for id in Tide.STOCK:
		var at=Tide.STOCK[id][1]-O
		spots[id]=O+Vector3(at.x,.064,at.z+1.28)
	var goods=await supplies(Tide.STOCK,spots,"response")
	t.check(goods.size()==Tide.STOCK.size(),"station supplies")
	await files(Tide.STOCK,goods)
	# Recollect through actual F interactions after earlier-save migration.
	await exposure(Vector3(-20.,.068,130.))
	for id in ["mask_gate","mask_aid"]:
		var at=Tide.STOCK[id][1]
		await relocate(spots[id])
		look_at_(spots[id],at)
		use(id,at+U*.114)
		t.check(g.owns(id) and g.kit.home[id]=="face" and absf(g.burden.weigh(g,id)-.83)<.01,"equipment alias "+id)
	g.use("mask_gate")
	t.check(g.mask.visible and r.worn(g)=="mask_gate" and not g.looks.beard.visible,"full-face seal")
	t.check(g.ui.item_hint("mask_gate").contains("滤罐"),"condition in rucksack")

func plume():
	await exposure(Vector3(38.4,.061,83.04))
	t.check(r.sheltered and r.field>.01 and r.risk==0.,"aid post blocks intake")
	await exposure(FRONT_LANE)
	t.check(r.warning and not r.sheltered and r.risk>.0 and r.risk<.71,"mask limits dust without cancelling field")
	t.check(is_instance_valid(r.voice) and r.voice.bus=="NorthAir" and r.sample_bank.size()==4,"local detector")
	var haze=g.zone.env.fog_depth_end
	var colour=g.zone.env.fog_light_color
	t.check(haze<271. and haze>48. and colour!=g.zone.natural_horizon,"reduced visibility and warm dust")
	var start_clicks=r.clicks
	for i in 120:
		g.region.coastal_horizon(g,g.pawn.position)
		r.tick(g,plant,.05)
	t.check(absf(g.zone.env.fog_depth_end-haze)<.01 and g.zone.env.fog_light_color==colour,"stable tint under repeated ticks")
	t.check(r.clicks>start_clicks+3 and r.clicks<start_clicks+110,"irregular bursts")
	var safe_rate=r.risk
	t.check(r.filters.mask_gate<99.5 and r.filters.mask_aid==100. and r.filters.mask==100.,"independent cartridges")
	g.ui.status()
	await plate("road",FRONT_LANE+U*1.56,Vector3(45.,14.7,-19.),true)
	g.use("mask_gate")
	r.tick(g,plant,.06)
	t.check(r.worn(g)=="" and not g.mask.visible and r.risk>safe_rate*2.4,"removing mask increases exposure")
	var bare=r.risk
	var seat=m.seat
	m.seat=1
	r.tick(g,plant,.05)
	t.check(r.cabin and r.risk>0. and r.risk<bare*.72,"enclosed car has partial attenuation")
	m.seat=seat
	g.use("mask_gate")
	r.filters.mask_gate=.002
	r.tick(g,plant,.5)
	t.check(r.filters.mask_gate==0. and r.risk>bare*.95,"depleted filter no longer works")
	g.use("mask_aid")
	t.check(r.worn(g)=="mask_aid" and g.slots.mask_gate!="face","swap worn mask")
	await exposure(Vector3(32.7,.044,24.83))
	g.zone.shift.set_weather(g,4,true)
	g.region.coastal_horizon(g,g.pawn.position)
	r.tick(g,plant,.25)
	t.check(g.zone.env.fog_depth_end<=18.1,"storm fog remains dominant")
	g.zone.shift.set_weather(g,0,true)
	g.region.coastal_horizon(g,g.pawn.position)
	r.tick(g,plant,.25)
	await plate("arc",Vector3(31.4,1.794,25.29),Vector3(48.,19.,-12.),true)
	var nose=Vector2.RIGHT.rotated(atan2(.338,1.)+.21*sin(g.zone.shift.minute*.018))
	await exposure(Vector3(51.+nose.x*258.,.0,-28.+nose.y*258.))
	t.check(r.plume>.28 and r.field<.01 and r.warning,"drifting arm of the plume")
	await exposure(Vector3(51.-nose.x*258.,.0,-28.-nose.y*258.))
	t.check(not r.warning and r.field==.0 and r.plume==.0 and g.zone.env.fog_light_color==g.zone.natural_horizon,"clean upwind")

func saves():
	await exposure(FRONT_LANE)
	g.use("mask_aid")
	var hp=g.hp
	for i in 400:r.tick(g,plant,.1)
	t.check(r.dose>30. and g.hp<hp,"sustained exposure causes harm")
	var before=r.record()
	g.ui.status()
	await plate("danger",FRONT_LANE+U*1.61,Vector3(-23.,13.1,-42.),true)
	t.check(g.store_game(OUT)==true,"write field and filters")
	var d=JSON.parse_string(FileAccess.get_file_as_string(OUT))
	for malformed in [null,"zone",1,{},{"dose":.26,"debt":.34},{"dose":true,"debt":.4,"filters":r.filters},{"dose":.2,"debt":1.,"filters":r.filters},{"dose":INF,"debt":.8,"filters":r.filters}]:
		var bad=d.duplicate(true);bad.white_dust=malformed
		t.check(not g.street.valid(bad),"reject invalid exposure")
	for value in [false,"1",-.1,NAN,INF,110.]:
		var bad=d.duplicate(true);bad.white_dust.filters.mask_aid=value
		t.check(not g.street.valid(bad),"reject malformed cartridge")
	r.clear_body()
	g.restore(OUT)
	t.check(absf(r.dose-before.dose)<.001 and absf(r.debt-before.debt)<.001 and r.warning and r.filters.mask_gate==0. and absf(r.filters.mask_aid-before.filters.mask_aid)<.001,"restore in plume")
	t.check(g.zone.env.fog_depth_end<271.,"immediate dust after load")
	d.erase("white_dust")
	t.check(g.street.valid(d),"older record accepted")
	var prior=g.hp
	await exposure(Vector3(-17.,.061,131.),12.)
	t.check(g.hp==prior and r.dose<before.dose-10. and r.debt<1.,"recover indoors")
	var remaining=r.dose
	await relocate(g.START)
	g.region.tick(g,.1)
	t.check(not plant.root and not is_instance_valid(r.voice) and r.sample_bank.is_empty(),"free with streamed site")
	t.check(r.dose<remaining and not r.warning and g.zone.env.fog_light_color==g.zone.natural_horizon,"recovery continues outside site")
	g.identity.locked=true
	g.identity.respawn()
	t.check(r.dose==0. and r.debt==0. and r.filters.mask_gate==0.,"new survivor clean, gear stays worn")
	r.restore(g,plant,d)
	t.check(r.dose==0. and r.filters.mask_gate==100.,"earlier save gets fresh filters")
	g.ui.status()
	t.check(not g.ui.dial.visible,"conceal meter off-site")

func examine():
	r=plant.dust
	plant.incident.age=plant.incident.SPAN;plant.incident.heard=true
	await relocate(O+Vector3(.0,.0,313.))
	sky(13.1)
	await collect()
	await plume()
	await saves()
