extends "res://verify_motor_mix.gd"
# Capture the tyre bus while driving, using the live camera listener.
# The inherited harness supplies an isolated game profile and bus.
func course(id):
	park([5.7,16.,16.,15.,13.,13.][id])
	g.first=false
	var weather=g.zone.shift
	weather.set_day(25 if id==4 else 9);weather.set_time(795.)
	weather.ice=1. if id==4 else 0.;weather.wetness=.9 if id in [3,4] else 0.
	weather.snow_depth=.235 if id==4 else 0.
	weather.set_weather(g,0,true);g.zone.paint_sky();g.region.weather(g)
	if id==5:
		var point=LANE+Vector3(176.,0.,88.)
		point.y=g.region.ground_at(point.x,point.z)+.008
		m.position=point;m.sync_body()
		g.pawn.transform=m.matrix().translated_local(m.SEATS[0])
		g.region.ensure(g)
	g.camera_tick(.1)
	m.ride.weigh(g,m)

func sample_range(index,last):
	var arr=take.slice(index,last).to_float32_array()
	var power=0.
	for f in arr:
		peak=maxf(peak,absf(f))
		power+=f*f
	return sqrt(power/maxi(1,arr.size()))

func mix():
	audio=m.ride.sound
	setup_bus()
	var powers=[]
	for i in audio.FILES.size():
		course(i)
		for n in 5:await physics_frame
		rec.clear_buffer();take.clear();peak=0.
		var seen=0
		var tag=audio.FILES[i]
		for n in 158:
			if i==2:
				m.drive(g,DT,Vector2(-1.,-.88) if n<58 else Vector2.ZERO,false)
				m.tick(DT)
			else:frame_(0.,DT,true)
			if audio.choice==tag:seen+=1
			g.camera_tick(DT)
			await physics_frame
			pull()
			if (i==2 and n>58 and not audio.choice) or m.speed==0.:break
		var end=take.size()
		var rms=sample_range(0,end)
		for n in 27:
			frame_()
			g.camera_tick(DT)
			await physics_frame
			pull()
		var tail=sample_range(end+((take.size()-end)/16)*8,take.size())
		print("TYRE ",tag," ticks ",seen," rms ",rms," peak ",peak," tail ",tail," seconds ",take.size()/8./rate_hz)
		powers.append(rms)
		t.check(seen>=12 and rms>.00032 and peak<.92,tag+" audible and not clipped")
		t.check(tail<.00001 and silent() and rec.get_discarded_frames()==0,tag+" silent release, continuous capture")
		save_wave("tyre_"+tag)
	t.check(powers[0]<powers[1]*.55 and powers[0]<powers[2]*.65,"slow stop quieter than lock or slide")
	for v in m.engine.voices:v.bus="VehicleAudit"
	for inside in [true,false]:
		tune(2)
		g.first=inside
		g.zone.shift.set_day(9);g.zone.shift.ice=0.;g.zone.shift.snow_depth=0.;g.zone.shift.wetness=0.
		g.camera_tick(.15)
		rec.clear_buffer();take.clear();peak=0.
		await gather(76)
		await gather(156,1.)
		var fast=m.speed
		for n in 43:
			m.drive(g,DT,Vector2(-1.,-.72),false);m.tick(DT);g.camera_tick(DT)
			await physics_frame
			pull()
		var skid=audio.choice
		var power=await gather(118,0.,true)
		print("JOINT inside ",inside," m/s ",fast," last ",skid," brake ",power," peak ",peak)
		t.check(fast>12. and skid=="slide" and m.speed==0. and peak<.96 and power>.003 and not rec.get_discarded_frames(),"V8 and tyre mix "+str(inside))
		save_wave("tyre_cabin" if inside else "tyre_follow")
	for v in m.engine.voices:v.bus="Master"
	course(1)
	await gather(19,0.,true)
	t.press_key(KEY_ESCAPE)
	rec.clear_buffer();take.clear()
	for n in 27:
		await physics_frame
		pull()
	t.check(take.size()>0 and sample_range((take.size()/16)*8,take.size())<.00001 and silent(),"paused after slide without residual sound")
	for v in audio.voices:v.bus="Master"
	AudioServer.remove_bus(bus)
