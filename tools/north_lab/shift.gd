extends RefCounted

# One real second per game minute. Advance from the unfrozen world tick only.
const DAY = 1440.
const START = 14. * 60.
const NIGHT = 22. * 60.
const SEASON_DAYS=7
const YEAR=SEASON_DAYS*4
const FIRST_DAY=21
const MAX_SNOW=.36
enum Weather {CLEAR, SCATTERED, OVERCAST, PRECIPITATION, FOG}
# Daily high in the compressed calendar. Opening day is a brief thaw.
const HIGHS=[6.,8.,11.,14.,16.,18.,20., 23.,25.,27.,29.,26.,25.,22., 18.,15.,12.,9.,6.,5.,3., 2.4,2.,-3.,-7.,-10.,-6.,0.]
const COVER=[0.,.43,.88,1.,.62]
const SEASON_WEIGHTS=[
	[17,27,15,29,12], [36,29,11,18,6], [12,20,19,29,20], [18,18,20,31,13]
]
var minute = START
var daylight = 1.
var overcast = 0.
var interior = 0.
var last_paint = -1.
var day:=FIRST_DAY
var season:=3
var air:=2.4
var fog:=0.
var snow_depth:=.125
var ice:=.1
var wetness:=.31
var sunrise:=390.
var sunset:=1050.
var sun_dir:=Vector3.UP
var sky_mode:int=Weather.CLEAR
var forecast_seed:=58231

func _init():
	set_day(FIRST_DAY)

# Seeking a date in a review starts with typical ground conditions. Ordinary
# midnight crossings keep yesterday's water, accumulated snow and black ice.
func set_day(n:int):
	day=posmod(n,YEAR)
	season=floori(float(day)/SEASON_DAYS)
	snow_depth=[maxf(0.,.065-.027*day),0.,0.,[.125,.12,.185,.27,.32,.29,.23][day%7]][season]
	ice=[.02,0.,.025,.1 if day<23 else .57][season]
	wetness=[.37,.04,.29,.31][season]
	fog=0.
	sky_mode=Weather.CLEAR
	overcast=0.
	set_time(minute)
	last_paint=-1.

func skip_to_next(dark:bool):
	var target=NIGHT if dark else START
	if target<=minute:
		day=posmod(day+1,YEAR)
		season=floori(float(day)/SEASON_DAYS)
	set_time(target)

func set_time(value:float):
	minute=fposmod(value,DAY)
	# The same solar arc drives the painted disc, direct light and day length.
	var season_wave=cos((float(day)+minute/DAY-10.5)*TAU/YEAR)
	var half_day=375.+82.*season_wave
	sunrise=720.-half_day
	sunset=720.+half_day
	daylight=smoothstep(sunrise-64.,sunrise+64.,minute)*(1.-smoothstep(sunset-64.,sunset+64.,minute))
	var arc=PI*(minute-sunrise)/(2.*half_day)
	if minute<sunrise or minute>sunset:
		arc=PI+PI*fposmod(minute-sunset,DAY)/(DAY-2.*half_day)
	var peak=deg_to_rad(44.+19.*season_wave)
	sun_dir=Vector3(cos(arc),sin(arc)*sin(peak),sin(arc)*cos(peak))
	var hot=.5+.5*cos(TAU*(minute-START)/DAY)
	# Blend between adjacent highs after the afternoon peak, avoiding a
	# temperature discontinuity at midnight or at the end of a season.
	var index=day if minute>=START else posmod(day-1,YEAR)
	var heat=lerpf(HIGHS[index],HIGHS[(index+1)%YEAR],smoothstep(0.,DAY,fposmod(minute-START,DAY)))
	air=heat-(1.-hot)*(11.+2.*maxf(0.,season_wave))+overcast*lerpf(1.25,-1.3,hot)

func season_name()->String:
	return ["春","夏","秋","冬"][season]

func weather_name(precipitation:bool)->String:
	if precipitation:return "雪" if air<=0. else "雨"
	if fog>.66:return "浓雾"
	if overcast>.74:return "阴天"
	return "多云" if overcast>.21 else "晴"

func _random(limit:int)->int:
	# Local sequence, independent of enemy AI and cosmetic random choices.
	forecast_seed=(forecast_seed*48271)%2147483647
	return forecast_seed%limit

func roll_weather(g):
	var roll=_random(100)
	var next=0
	for weight in SEASON_WEIGHTS[season]:
		if roll<weight:break
		roll-=weight
		next+=1
	# Mist is more likely after rain or around a cold dawn.
	if next==Weather.SCATTERED and wetness>.45 and absf(minute-sunrise)<90.:next=Weather.FOG
	set_weather(g,next)

func set_weather(g,kind:int,instant:=false):
	sky_mode=clampi(kind,0,COVER.size()-1)
	var falling=sky_mode==Weather.PRECIPITATION
	if falling!=g.kit.raining:g.kit.weather(falling)
	g.kit.next_weather=70.+_random(66) if falling else 96.+_random(83)
	if instant:
		overcast=COVER[sky_mode]
		fog=1. if sky_mode==Weather.FOG else 0.
		set_time(minute)
		g.zone.paint_sky()

func _ground(dt:float,falling:bool):
	# Environmental accumulation continues while the player is under cover.
	if falling:
		if air<=0.:snow_depth=minf(MAX_SNOW,snow_depth+.00135*dt)
		else:wetness=minf(1.,wetness+.022*dt)
	if air>0.:
		var melted=minf(snow_depth,air*dt*(.000078 if falling else .000037))
		var thaw=minf(ice,air*.0019*dt)
		snow_depth-=melted
		ice-=thaw
		wetness=minf(1.,wetness+melted*7.+thaw*.44)
		if not falling:wetness=maxf(0.,wetness-dt*(.0009+air*.00027)*(.4+.6*daylight)*(1.-fog))
	else:
		var frozen=minf(wetness,dt*(.0012-air*.00077))
		wetness-=frozen
		ice=minf(1.,ice+frozen+dt*maxf(0.,fog-.55)*.003)

func clock_text():
	return "%02d:%02d"%[floori(minute/60.),floori(minute)%60]

func tick(g,dt:float):
	var next=minute+dt
	if next>=DAY:
		day=posmod(day+floori(next/DAY),YEAR)
		season=floori(float(day)/SEASON_DAYS)
	var inside=g.inside() or g.life.enclosed()
	var prior=interior
	interior=move_toward(interior,1. if inside else 0.,dt*1.9)
	var sky=overcast
	var haze=fog
	# Preserve the existing direct rain toggle for old saves and tests.
	if g.kit.raining:sky_mode=Weather.PRECIPITATION
	elif sky_mode==Weather.PRECIPITATION:sky_mode=Weather.CLEAR
	overcast=move_toward(overcast,COVER[sky_mode],dt*.16)
	fog=move_toward(fog,1. if sky_mode==Weather.FOG else 0.,dt*.064)
	set_time(next)
	_ground(dt,g.kit.raining)
	# Colour transitions at doorways need to respond faster than the sun.
	if prior!=interior or sky!=overcast or haze!=fog or absf(minute-last_paint)>=.25:
		g.zone.paint_sky()
	if g.zone.wind:
		g.zone.gust(dt,lerpf(-16.+overcast*2.,-35.,interior),overcast)
	if g.zone.score:
		g.zone.score.volume_db=lerpf(-26.,-20.,1.-daylight)-interior*3.

func save(g):
	return [minute,g.identity.hunger_clock,g.identity.thirst_clock,g.identity.damage_clock,g.kit.phase]

func save_climate():
	return {"day":day,"sky":int(sky_mode),"seed":forecast_seed,"cover":overcast,"fog":fog,
		"snow":snow_depth,"ice":ice,"wet":wetness}

static func _valid_climate(c):
	if not c is Dictionary:return false
	var bounds={"day":YEAR-1,"sky":COVER.size()-1,"seed":2147483646,"cover":1.,"fog":1.,"snow":MAX_SNOW,"ice":1.,"wet":1.}
	for key in bounds:
		var v=c.get(key)
		if typeof(v) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(float(v)) or v<0. or v>bounds[key]:return false
		if key in ["day","sky","seed"] and floorf(v)!=v:return false
	return c.seed>=1

static func valid(d):
	if not d.night is bool:return false
	if d.has("climate") and not _valid_climate(d.climate):return false
	if d.get("clothes") is Dictionary:
		var timer=d.clothes.get("weather",0.)
		if typeof(timer) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(float(timer)) or timer<0. or timer>DAY:return false
		if not d.clothes.get("rain",false) is bool:return false
		if d.has("climate") and (d.climate.sky==Weather.PRECIPITATION)!=d.clothes.get("rain",false):return false
	if not d.has("shift"):return true
	if not d.shift is Array or d.shift.size()!=5:return false
	var limits=[DAY,50.,39.,6.,8.]
	for i in limits.size():
		var v=d.shift[i]
		if typeof(v) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(float(v)) or v<0. or v>limits[i]:return false
	return d.shift[0]<DAY

func restore(g,d):
	var v=d.get("shift",[NIGHT if d.night else START,0.,0.,0.,0.])
	if d.has("climate"):
		var c=d.climate
		day=int(c.day)
		season=floori(float(day)/SEASON_DAYS)
		sky_mode=int(c.sky)
		forecast_seed=int(c.seed)
		overcast=c.cover
		fog=c.fog
		snow_depth=c.snow
		ice=c.ice
		wetness=c.wet
	else:
		set_day(FIRST_DAY)
		forecast_seed=58231
		sky_mode=Weather.PRECIPITATION if g.kit.raining else Weather.CLEAR
		overcast=1. if g.kit.raining else 0.
	set_time(v[0])
	g.identity.hunger_clock=v[1]
	g.identity.thirst_clock=v[2]
	g.identity.damage_clock=v[3]
	g.kit.phase=v[4]
	interior=1. if g.inside() or g.life.enclosed() else 0.
	g.zone.paint_sky()
