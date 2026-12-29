extends "res://verify_airfield.gd"
const Estate=preload("res://valley_plan.gd")
const BASE=Estate.CENTRE
const SAVE="user://walked_fields.json"
var fence
func landscape():
	for i in 215:
		g.region.tick(g,.016)
		if not g.region.queue:break
		await process_frame
	for season in 4:
		await calendar([4,11,18,25][season],[645,844,933,745][season])
		air.set_weather(g,0,true)
		g.wild.update(.166);g.region.tick(g,.016)
		t.check(air.season==season,"calendar "+str(season))
		t.check(fence.stems.growth.get_shader_parameter("climate").x==float(season),"field climate "+str(season))
		for id in Estate.CROP:
			var fruit=season in [1,2]
			t.check(Estate.hanging(g,id)==fruit and g.drops[id].visible==fruit,"orchard "+id+" "+str(season))
		await show_at("canopy"+str(season),BASE+Vector3(-9.224,1.671,25.247),BASE+Vector3(-23.,2.12,19.578),49.)
		await show_at("flowers"+str(season),BASE+Vector3(52.896,1.289,19.02),BASE+Vector3(63.,.124,32.),47.)
		await show_at("tillers"+str(season),BASE+Vector3(37.115,1.617,-54.273),BASE+Vector3(6.,.383,-61.179),33.)
		if season==1:
			await show_at("apiary",BASE+Vector3(20.565,1.641,22.661),BASE+Vector3(17.17,1.02,31.27),39.)
			await show_at("apple",BASE+Vector3(-12.238,1.47,20.281),BASE+Vector3(-13.41,1.597,21.),51.)
			await show_at("air",BASE+Vector3(96.,92.,131.),BASE+Vector3(0.,2.,-5.),49.)
			await show_at("flowers_near",BASE+Vector3(52.14,.945,19.02),BASE+Vector3(53.,.564,21.),47.)
			await show_at("wheel",BASE+Vector3(3.619,1.657,-56.301),BASE+Vector3(8.,2.122,-63.),45.)
			await show_at("wind",BASE+Vector3(-104.,1.736,-42.),BASE+Vector3(-92.,9.537,-73.),45.)
		if season==2:
			await show_at("grain",BASE+Vector3(61.64,1.124,-88.91),BASE+Vector3(57.6,.784,-84.),43.)
			await calendar(18,1055)
			await show_at("west",BASE+Vector3(28.,1.484,-84.),BASE+Vector3(-81.,4.,-68.),31.)
			await show_at("orchard",BASE+Vector3(-18.136,1.52,15.186),BASE+Vector3(-18.687,2.3,37.),47.)

func harvest():
	await calendar(11,721)
	g.wild.update(.4)
	g.pawn.show();g.cam.fov=74.
	var crop=Estate.CROP
	for id in crop:
		var at=crop[id][1]
		var foot=Vector3(at.x+.56,16.015,at.z-.8)
		var dest=at+U*g.drop_height(id)*.5
		for j in 2:
			g.play.posture(j,true)
			t.head(foot,.0,.0)
			var dir=g.eye().direction_to(dest)
			t.head(foot,atan2(-dir.x,-dir.z),asin(dir.y))
			t.check(g.near(id) and g.focused()==id,"sight "+str(j)+id+" got "+g.focused())
		if g.focused()==id:
			g.prompts=g.action_hint(id);t.press_key(KEY_F);g.timeline(1.3)
		g.play.posture(0,true)
		t.check(g.owns(id) and not g.drops[id].visible,"pick "+id)
	t.check(g.store_game(SAVE),"save harvest")
	var d=JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	if not d is Dictionary:return
	for field in ["ages","clocks"]:
		var bad=d.duplicate(true)
		bad.wild[field].erase("fruit3_mill")
		t.check(not g.street.valid(bad),"reject missing "+field)
		for value in [INF,-.002,"bad",null]:
			bad=d.duplicate(true)
			bad.wild[field]["fruit3_mill"]=value
			t.check(not g.street.valid(bad),"reject "+field+" "+str(value))
	var old=d.duplicate(true)
	old.wayside=1
	for post in preload("res://wayside.gd").POSTS.slice(1):
		for id in post:
			old.items.erase(id);old.scene.drops.erase(id)
			old.opened.erase(id);old.loads.erase(id)
			old.wild.ages.erase(id);old.wild.clocks.erase(id)
			for k in old.quick.size():
				if old.quick[k]==id:old.quick[k]=""
	old.active=""
	t.check(g.street.valid(old) and g.street.valid(old),"P4F27 save load twice")
	g.hp=4;g.restore(SAVE)
	for id in crop:t.check(g.owns(id) and g.hp==d.hp,"restore "+id)
	await calendar(25,846)
	g.wild.update(31.)
	for id in crop:t.check(g.owns(id) and g.wild.ages[id]>.0,"winter storage "+id)
	g.active="fruit0_orchard";g.refresh();g.food=20
	g.use(g.active);g.timeline(4.)
	t.check(g.slots.fruit0_orchard=="used" and g.food>20,"eat from orchard")
	g.wild.update(320.)
	t.check(g.slots.fruit0_orchard=="used","winter dormancy")
	await calendar(8,820)
	g.wild.update(320.)
	t.check(Estate.hanging(g,"fruit0_orchard"),"new fruit")
	g.wild.update(540.)
	t.check(g.wild.ages.fruit0_orchard==.0,"no pantry age on tree")

func listen():
	var garden=fence.nature
	var calls=g.region.fauna.calls
	await calendar(10,817)
	for cue in ["nectar","straw","sluice","sail"]:
		var targets={"nectar":Vector3(17.892,1.696,29.598),"straw":Vector3(30.,1.4,-25.),"sluice":Vector3(6.,1.72,-58.),"sail":Vector3(-92.,1.72,-60.)}
		calls.stop();calls.hush=.0
		var at=BASE+targets[cue]
		g.cam.position=at
		calls.update(g,21.28)
		fence.tick(g,26.)
		t.check(garden.emitted.has(cue) and calls.samples[cue][0].get_length()>.25,"sounds "+cue)
		t.check(garden.body.visible==(cue=="nectar"),"flight range "+cue)
		if cue=="nectar":
			await show_at("bees",at,BASE+Vector3(17.,.81,28.39),51.)
			air.set_weather(g,3,true);fence.tick(g,.021)
			t.check(not garden.body.visible,"hives in rain")
			air.set_weather(g,0,true)
	await calendar(27,810)
	g.cam.position=BASE+Vector3(17.892,1.696,29.598)
	var turn=fence.wheel.rotation.z
	fence.tick(g,20.)
	t.check(not garden.body.visible and fence.wheel.rotation.z==turn,"frozen wheel and dormant hives")
	calls.stop()

func run():
	await start("valley","farm")
	g.running_tests=true
	await calendar(11,761)
	await warp(BASE+Vector3(13.62,.059,-23.94))
	fence=g.region.valley
	t.check(is_instance_valid(fence.p) and fence.trunks.size()==108,"rows of orchard")
	t.check(fence.grain_count>=18000 and fence.bloom_count>15000,"plants "+str(fence.grain_count)+" "+str(fence.bloom_count))
	var axis=fence.wheel.rotation.z
	var angle=fence.blade.rotation.z
	g.region.tick(g,.05)
	t.check(fence.wheel.rotation.z!=axis and fence.blade.rotation.z!=angle,"water and wind")
	await landscape()
	await listen()
	await harvest()
	await calendar(5,710)
	await physics_frame
	arrive(BASE+Vector3(3.,.023,-44.3))
	walk_to(BASE+Vector3(15.,.03,-44.3),"across bridge",.28)
	walk_to(BASE+Vector3(64.,.04,-44.3),"paddy",.161)
	arrive(BASE+Vector3(-18.,.023,12.8))
	walk_to(BASE+Vector3(-18.,.04,92.),"between trees")
	t.check(not g.region.fauna.bases.is_empty(),"birds near tree trunks")
	await warp(g.START)
	t.check(not fence.p and not fence.trunks,"leave valley")
	await warp(BASE+Vector3(10.,.056,12.))
	t.check(is_instance_valid(fence.p) and fence.trunks.size()==108,"return valley")
	end()
