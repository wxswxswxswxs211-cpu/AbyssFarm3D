extends "res://verify_treeline.gd"
# The same paths and field rows over the complete year.
func compare():
	stamp="furrows_"
	root.size=Vector2i(1920,1080)
	await t.wait_frames(8)
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)
	await step_to(Farm.CENTRE.x+9.,Farm.CENTRE.z+15.)
	time_at(10,13.54,1)
	await still("paddy",Farm.CENTRE,Vector3(9.02,1.58,-20.3),Vector3(22.,1.27,-27.27),53.)
	await still("poppies",Farm.CENTRE,Vector3(21.81,1.65,17.69),Vector3(25.12,.86,18.2),49.)
	await step_to(Farm.CENTRE.x+52.,Farm.CENTRE.z+19.)
	for date in [[1,"start"],[4,"spring"],[10,"leaves"],[12,"summer"],[17,"autumn"],[20,"straw"],[25,"winter"]]:
		time_at(date[0],13.54,1)
		g.zone.shift.wetness=.21 if date[0]<6 else 0.
		g.zone.shift.snow_depth=.232 if date[0]>=21 else .0
		g.zone.paint_sky();g.region.weather(g);g.region.tick(g,.04)
		if date[0] in [1,4,12,17,25]:
			await still("posy_"+date[1],Farm.CENTRE,Vector3(52.14,.945,19.02),Vector3(53.,.564,21.),47.)
		if date[0]==12:
			await still("bowl",Farm.CENTRE,Vector3(52.74,.947,20.96),Vector3(52.88,.606,21.46),38.)
			await still("h_flats",Farm.CENTRE,Vector3(52.896,1.289,19.02),Vector3(63.,.124,32.),47.)
		await still("grain_"+date[1],Farm.CENTRE,Vector3(61.64,1.124,-88.91),Vector3(57.6,.784,-84.),43.)
		if date[0]==12 or date[0]==17:
			await still("spikes_"+date[1],Farm.CENTRE,Vector3(59.6,1.238,-87.63),Vector3(60.53,.82,-87.05),32.)
		if date[0]==17:
			await still("k_west",Farm.CENTRE,Vector3(37.115,1.617,-54.273),Vector3(6.,.383,-61.179),33.)
			time_at(date[0],17.11)
			await still("glint",Farm.CENTRE,Vector3(28.,1.484,-84.),Vector3(-81.,4.,-68.),31.)
	time_at(11,14.3,1)
	g.zone.shift.snow_depth=.0
	g.zone.paint_sky();g.region.weather(g);g.region.tick(g,.04)
	await still("air",Farm.CENTRE,Vector3(96.,92.,131.),Vector3(0.,2.,-5.),49.)
	await still("milltop",Farm.CENTRE,Vector3(17.58,14.693,-1.48),Vector3(61.45,.76,-28.),66.)
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),false)
