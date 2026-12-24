extends RefCounted
const Clock=preload("res://shift.gd")

func run(t):
	var g=t.g
	var z=g.zone
	var s=z.shift
	var original={"night":z.night,"shift":s.save(g),"climate":s.save_climate()}
	var rain=g.kit.raining
	var until=g.kit.next_weather
	var inside=s.interior
	s.set_day(21)
	s.set_time(Clock.START)
	s.set_weather(g,Clock.Weather.PRECIPITATION,true)
	t.check(s.season==3 and s.air>=1. and s.air<=3. and s.weather_name(true)=="雨","midwinter thaw keeps daytime rain")
	s.set_time(Clock.NIGHT)
	t.check(s.air>=-8. and s.air<=-4. and s.weather_name(true)=="雪","cold night changes rain to snow")
	var depth=s.snow_depth
	s.tick(g,80.)
	t.check(s.snow_depth>depth and s.ice>.1,"snow accumulates and a wet road freezes")
	s.tick(g,200.)
	t.check(is_equal_approx(s.snow_depth,Clock.MAX_SNOW),"thick snow has a depth limit")
	s.set_weather(g,Clock.Weather.FOG,true)
	var road=s.ice
	s.wetness=0.
	s.tick(g,10.)
	t.check(s.weather_name(false)=="浓雾" and s.ice>road and s.wetness==0. and z.env.fog_depth_end<=19.,"freezing fog deposits rime and hides the distant street")
	s.set_time(Clock.START)
	var short_day=s.sunset-s.sunrise
	var ice=s.ice
	s.set_weather(g,Clock.Weather.CLEAR,true)
	s.tick(g,22.)
	t.check(s.ice<ice and s.wetness>0. and s.snow_depth<Clock.MAX_SNOW,"thaw returns water to road")
	for i in 4:
		s.set_day(i*7+3)
		t.check(s.season==i and s.season_name()==["春","夏","秋","冬"][i],"calendar quarter "+str(i))
	s.set_day(10)
	s.set_time(Clock.START)
	s.set_weather(g,Clock.Weather.CLEAR,true)
	t.check(s.air>26. and s.sunset-s.sunrise>short_day+220. and s.snow_depth==0. and s.ice==0.,"summer has a longer hot day")
	s.set_time(s.sunrise+18.)
	z.paint_sky()
	t.check(s.sun_dir.x>.95 and s.sun_dir.y>0. and z.sun.basis.z.dot(s.sun_dir)>.99,"sunrise is east and casts westward shadows")
	s.set_time(s.sunset-18.)
	z.paint_sky()
	t.check(s.sun_dir.x<-.95 and s.sun_dir.y>0. and z.sun.basis.z.dot(s.sun_dir)>.99,"sunset disc and light face west")
	s.set_time(Clock.START)
	s.set_weather(g,Clock.Weather.SCATTERED,true)
	var light=z.sun.light_energy
	t.check(s.weather_name(false)=="多云" and not g.kit.raining,"broken clouds without precipitation")
	s.set_weather(g,Clock.Weather.OVERCAST,true)
	t.check(s.weather_name(false)=="阴天" and z.sun.light_energy<light and not g.kit.raining,"overcast dims the sun without forcing rain")
	s.set_day(27)
	s.set_time(1439.5)
	var leftover=s.snow_depth
	s.tick(g,1.)
	t.check(s.day==0 and s.season==0 and s.snow_depth>=leftover-.001,"year wraps into spring without resetting accumulated snow")
	var data={"night":z.night,"shift":s.save(g),"climate":s.save_climate()}
	var copy=JSON.parse_string(JSON.stringify(data))
	t.check(Clock.valid(copy),"climate save valid after JSON roundtrip")
	s.roll_weather(g)
	var next=[s.sky_mode,g.kit.next_weather]
	s.set_day(10)
	s.restore(g,copy)
	t.check(s.day==0 and is_equal_approx(s.snow_depth,data.climate.snow) and is_equal_approx(s.ice,data.climate.ice),"save restores date, snow and ice")
	s.roll_weather(g)
	t.check([s.sky_mode,g.kit.next_weather]==next and g.kit.next_weather>0.,"reload cannot reroll the forecast")
	for fault in [["day",28],["day",2.5],["sky",5],["seed",0],["cover",1.1],["fog",-1.],["snow",.37],["ice",true],["wet","0"]]:
		var bad=data.duplicate(true)
		bad.climate[fault[0]]=fault[1]
		t.check(not Clock.valid(bad),"reject bad climate value "+str(fault))
	t.check(not Clock.valid({"night":false,"clothes":{"weather":-2.}}),"reject negative weather timer")
	var old={"night":true,"shift":[Clock.NIGHT,0.,0.,0.,0.]}
	s.restore(g,old)
	t.check(Clock.valid(old) and not old.has("climate") and s.day==21 and s.air<0. and s.snow_depth>0.,"legacy winter snapshot remains unmodified")
	g.kit.raining=rain
	g.kit.next_weather=until
	s.restore(g,original)
	s.interior=inside
	z.paint_sky()
