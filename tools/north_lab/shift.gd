extends RefCounted

# One real second per game minute. Advance from the unfrozen world tick only.
const DAY = 1440.
const START = 14. * 60.
const NIGHT = 22. * 60.
var minute = START
var daylight = 1.
var overcast = 0.
var interior = 0.
var last_paint = -1.

func set_time(value:float):
	minute=fposmod(value,DAY)
	daylight=smoothstep(5.25,7.75,minute/60.)*(1.-smoothstep(16.25,18.75,minute/60.))

func clock_text():
	return "%02d:%02d"%[floori(minute/60.),floori(minute)%60]

func tick(g,dt:float):
	set_time(minute+dt)
	var inside=g.inside() or g.life.enclosed()
	var prior=interior
	interior=move_toward(interior,1. if inside else 0.,dt*1.9)
	var sky=overcast
	overcast=move_toward(overcast,1. if g.kit.raining else 0.,dt*.16)
	# Colour transitions at doorways need to respond faster than the sun.
	if prior!=interior or sky!=overcast or absf(minute-last_paint)>=.25:
		g.zone.paint_sky()
	if g.zone.wind:
		g.zone.wind.volume_db=lerpf(-16.+overcast*2.,-35.,interior)
	if g.zone.score:
		g.zone.score.volume_db=lerpf(-26.,-20.,1.-daylight)-interior*3.

func save(g):
	return [minute,g.identity.hunger_clock,g.identity.thirst_clock,g.identity.damage_clock,g.kit.phase]

static func valid(d):
	if not d.night is bool:return false
	if not d.has("shift"):return true
	if not d.shift is Array or d.shift.size()!=5:return false
	var limits=[DAY,50.,39.,6.,8.]
	for i in limits.size():
		var v=d.shift[i]
		if typeof(v) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(float(v)) or v<0. or v>limits[i]:return false
	return d.shift[0]<DAY

func restore(g,d):
	var v=d.get("shift",[NIGHT if d.night else START,0.,0.,0.,0.])
	set_time(v[0])
	g.identity.hunger_clock=v[1]
	g.identity.thirst_clock=v[2]
	g.identity.damage_clock=v[3]
	g.kit.phase=v[4]
	interior=1. if g.inside() or g.life.enclosed() else 0.
	overcast=1. if g.kit.raining else 0.
	g.zone.paint_sky()
