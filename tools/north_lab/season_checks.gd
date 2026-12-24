extends RefCounted
const ENTRY=preload("res://housing_block.gd").ENTRY
const DT=1./60.

func run(t):
	var g=t.g
	var k=g.kit
	var s=g.zone.shift
	g.field_test=false;g.cancel();g.play.clear();g.play.posture(0,true)
	g.slots=g.play.defaults.items.duplicate()
	g.active="";g.quick=["","","","",""];g.run=false
	g.street.restore({});g.guns.restore({});g.refresh()
	k.weather(false);k.temperature=36.8
	for id in k.wet:k.wet[id]=0.
	t.press_key(KEY_F5)
	var before=JSON.parse_string(FileAccess.get_file_as_string(g.path_save()))
	s.set_day(24);s.set_time(840.);s.set_weather(g,3,true)
	var room=ENTRY+Vector3(5.31,3.21,-3.76)
	await t.floor_start(room)
	k.clock=0.;k.previous=g.pawn.position;k.tick(.2)
	t.check(k.shelter and not k.outdoors and k.snowing() and k.flakes.visible and k.covered_pixel(room) and not k.covered_pixel(ENTRY+Vector3(5.,0.,3.)),"roof clips flakes inside but not beyond the windows")
	var baseline=k.ambient(true)
	t.check(baseline>s.air and k.cooling(0,true,false)<0. and k.temperature<36.8,"cold in an unheated apartment with summer gear")
	g.slots.merge({"shirt":"p0","cloth1":"top","cap":"head","glove":"hands","shoes":"p1","boots":"feet"},true)
	g.refresh()
	var fabrics=g.guns.arms_palette.materials
	var shape=g.skin.find_blend_shape_by_name("Summer")
	t.check(not fabrics.is_empty() and fabrics.all(func(m):return m.get_shader_parameter("long_sleeve")) and is_zero_approx(g.skin.get_blend_shape_value(shape)),"coat covers full body forearms and gun rigs")
	t.check(k.cooling(0,true,false)>0. and k.cooling(0,false,false)>0.,"dry coat and boots let the survivor warm up")
	for id in ["cloth1","boots","cap","glove"]:k.wet[id]=100.
	t.check(k.cooling(3,true,false)<0.,"soaked clothes lose their insulation indoors")
	var stove=g.life.stoves[9]
	stove.on=true;stove.f=60.;stove.loaded=true;stove.kind=true;g.life.sync_stove(stove)
	g.life.tick(29.)
	t.check(g.life.room_heat()>15. and k.ambient(true)>baseline+15.,"stove warms the east sewing room")
	k.temperature=35.5;k.tick(1.)
	t.check(k.temperature>35.6 and k.wet.boots<95.,"standing at the stove dries boots and restores body heat")
	await t.floor_start(room-Vector3.UP*3.2)
	t.check(g.life.room_heat()==0.,"floor slab blocks stove heat")
	await t.floor_start(room)
	g.life.tick(43.)
	t.check(not stove.on and g.life.room_heat()>12.,"room holds heat after the fire burns out")
	var left=g.life.residual[9]
	t.press_key(KEY_F5)
	var data=JSON.parse_string(FileAccess.get_file_as_string(g.path_save()))
	g.life.tick(110.);s.set_day(10);k.weather(false)
	t.check(g.life.room_heat()==0.,"cold stove eventually loses all heat")
	t.press_key(KEY_F9)
	t.check(s.day==24 and k.snowing() and is_equal_approx(g.life.residual[9],left) and is_equal_approx(s.ice,data.climate.ice),"restore winter and stove warmth together")
	var conflict=data.duplicate(true)
	conflict.clothes.rain=false
	t.check(not s.valid(conflict),"reject contradictory precipitation flags")
	for x in [null,-.1,1.01,"1",false]:
		var bad=data.duplicate(true);bad.scene.warmth[9]=x
		t.check(not g.play.load_state(bad),"reject corrupted heat "+str(x))
	s.set_day(10);s.set_time(840.);s.set_weather(g,0,true)
	await t.floor_start(Vector3(6.5,.003,-80.))
	k.clock=0.;k.previous=g.pawn.position;k.temperature=36.8
	for id in k.wet:k.wet[id]=0.
	k.tick(55.)
	t.check(k.heat_stress and k.temperature>37.7,"layering in high summer overheats")
	k.tick(2.)
	t.check(k.wet.cloth1>0.,"perspiration wets the outer garment")
	g.slots=g.play.defaults.items.duplicate()
	g.refresh()
	t.check(fabrics.all(func(m):return not m.get_shader_parameter("long_sleeve")) and g.skin.get_blend_shape_value(shape)==1.,"short sleeves restore both rigs")
	var temp=k.temperature;k.tick(1.)
	t.check(not k.heat_stress and k.temperature<temp,"switching to summer clothes cools the player")
	s.set_day(24);s.set_weather(g,3,true)
	k.clock=0.;k.tick(.25)
	t.check(k.outdoors and k.flakes.visible and not k.rain.visible,"outdoor snowfall on the north road")
	var origin=g.pawn.position
	var forward=Vector3.FORWARD*2.85
	g.pawn.velocity=forward
	s.ice=1.
	var slide=g.ground_velocity(Vector3.ZERO,DT).length()
	g.slots.shoes="p1";g.slots.boots="feet"
	t.check(slide>2.6 and g.ground_velocity(Vector3.ZERO,DT).length()<slide,"leather boots shorten braking on black ice")
	g.travel(DT,Vector2.ZERO,false,false)
	t.check(g.pawn.position.z<origin.z-.03,"releasing forward on ice carries momentum")
	for i in 40:g.travel(DT,Vector2.ZERO,false,false)
	t.check(absf(g.pawn.velocity.z)<.001 and g.pawn.position.distance_to(origin)<1.,"ice slide stops")
	s.ice=0.;g.pawn.velocity=forward
	t.check(g.ground_velocity(Vector3.ZERO,DT)==Vector3.ZERO,"dry asphalt stops without sliding")
	await t.floor_start(Vector3(10.95,.003,-100.))
	s.snow_depth=.36;g.run=true;var energy=g.energy
	var slow=g.ground_velocity(forward,.1)
	t.check(slow.length()<2.2 and g.energy<energy,"verge drifts resist sprint and cost stamina")
	var dry=k.wet.boots
	k.weather(false);k.previous=g.pawn.position+Vector3.RIGHT*.5;k.tick(.2)
	t.check(k.wet.boots>dry,"walking through old snow wets boots after snowfall ends")
	g.run=false
	var state=g.slots.fruit00
	var age=g.wild.ages.fruit00
	var clock=g.wild.clocks.fruit00
	g.slots.fruit00="used";g.wild.clocks.fruit00=0.
	g.wild.update(155.)
	t.check(g.slots.fruit00=="used","orchard is scarce in winter")
	s.set_day(16);g.wild.update(85.)
	t.check(g.slots.fruit00=="world","autumn harvest uses accumulated winter growth")
	s.set_day(27);s.set_time(1320.);g.zone.paint_sky()
	var untouched=s.snow_depth
	t.press_key(KEY_N)
	t.check(s.day==0 and s.minute==840. and s.snow_depth==untouched,"night skip advances date and keeps existing snow")
	for key in ["temp","walk","wet","soles"]:
		var invalid=data.duplicate(true)
		if key in ["temp","walk"]:invalid.clothes[key]=null
		else:invalid.clothes[key]["shoes"]="oops"
		t.check(not g.play.load_state(invalid),"reject corrupted clothing "+key)
	g.slots.fruit00=state;g.wild.ages.fruit00=age;g.wild.clocks.fruit00=clock
	t.write_fixture(before);g.restore()
