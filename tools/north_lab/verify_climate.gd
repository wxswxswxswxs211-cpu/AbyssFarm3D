extends SceneTree
func _initialize():call_deferred("run")
func run():
	if not OS.get_cmdline_user_args().has("--seasons") or DisplayServer.get_name()!="headless":
		push_error("Use --headless --script res://verify_climate.gd -- --seasons with an empty test profile")
		quit(2);return
	var g=load("res://review.tscn").instantiate()
	if FileAccess.file_exists(g.auto_path()) or FileAccess.file_exists(g.path_save()):
		g.free();push_error("Use an empty test profile");quit(2);return
	root.add_child(g)
	for i in 6:await physics_frame
	var t=load("res://checks.gd").new();t.g=g
	var s=g.zone.shift
	t.check(g.season_test and g.field_test and g.identity.locked and g.portrait_stage==null and g.owns("paper"),"tour starts in isolation")
	t.check(s.season==3 and g.kit.snowing() and g.season_spot==0,"tour opens in snow")
	for i in 4:
		t.press_key(KEY_F1);await physics_frame
		t.check(s.season==i and g.kit.raining,"F1 "+str(i))
	for i in 5:
		t.press_key(KEY_F2);await physics_frame
		t.check(s.sky_mode==(4+i)%5,"F2 "+str(i))
	for i in 4:
		t.press_key(KEY_F3);await physics_frame
		t.check(absf(s.minute-[s.sunset-25.,1320.,s.sunrise+25.,840.][i])<3.,"F3 "+str(s.minute))
	var tour=load("res://field_test.gd").STOPS
	var stops=tour.size()
	var visited=[]
	for i in stops:
		t.press_key(KEY_F4)
		for m in 8:await physics_frame
		var pos=tour[g.season_spot][1]
		var label=tour[g.season_spot][0]
		visited.append(label)
		t.check(g.season_spot==(i+1)%stops and g.pawn.is_on_floor() and pos.distance_to(g.pawn.position)<.1,"F4 "+str(i)+" "+str(g.pawn.position))
		if label=="二楼火炉":t.check(g.life.nearby()==9 and g.kit.shelter,"tour second floor stove in range")
		if label=="04 检修院":t.check(g.first and g.focused()=="home:13","tour faces the yard entrance")
		if label=="北路雾灯":t.check(g.first and g.focused()=="feeder","tour faces the fog light switch")
	t.check("04 检修院" in visited and "二楼火炉" in visited and "北路雾灯" in visited,"all interactive stops present")
	t.press_key(KEY_F5);t.press_key(KEY_F9)
	t.check(not FileAccess.file_exists(g.auto_path()) and not FileAccess.file_exists(g.path_save()),"tour leaves both save slots untouched")
	g.set_physics_process(false)
	var k=g.kit
	s.forecast_seed=58231
	s.set_day(21);s.set_time(0.);s.set_weather(g,0,true)
	g.pawn.position=g.START
	var hist={}
	var days={}
	var ok=true
	var peak_snow=0.;var peak_ice=0.
	var low=100.;var high=-100.
	var delta=0.;var old=s.air
	for i in 40320:
		s.tick(g,1.)
		k.next_weather-=1.
		if k.next_weather<=0.:s.roll_weather(g)
		var kind=s.weather_name(k.raining)
		hist[kind]=hist.get(kind,0)+1
		days[s.day]=true
		peak_snow=maxf(peak_snow,s.snow_depth);peak_ice=maxf(peak_ice,s.ice)
		low=minf(low,s.air);high=maxf(high,s.air)
		delta=maxf(delta,absf(s.air-old));old=s.air
		if i%7==0:
			ok=ok and s.valid({"climate":s.save_climate(),"night":g.zone.night,"shift":s.save(g),"clothes":k.data()})
		if i%1440==1439:
			print("Day ",s.day," snow ",snappedf(s.snow_depth,.001)," ice ",snappedf(s.ice,.01)," air ",snappedf(s.air,.01))
	print("minutes ",hist," snow ", peak_snow," ice ",peak_ice," C ",low," to ",high," max delta ",delta)
	t.check(days.size()==28 and s.day==21 and s.minute==0.,"year loops all 28 days in order")
	t.check(hist.has_all(["雨","雪","晴","阴天","浓雾","多云"]),"all weather naturally occurs")
	t.check(low< -10. and high>25. and delta<.5,"continuous seasonal air temperature")
	t.check(peak_snow>.21 and peak_ice>.5 and ok,"natural deep snow and ice and valid climate throughout")
	print("RESULT ",t.count," checks, ",t.errors," failures")
	await t.finish()
