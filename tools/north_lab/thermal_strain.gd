extends RefCounted
# Gameplay clock, in active seconds. The thermal simulation still controls
# hypothermia/heatstroke. Illness has its own onset and recovery thresholds.
enum { WELL, COLD, FEVER }
const NAMES=["","感冒","发烧"]
const LIMIT=186.
const COUGH_AT=60.
const FEVER_AT=143.
var strain=0.
var phase=WELL
var sweat=0.
var flush=0.
var cough_in=0.
var groan_in=0.
var wipe_in=0.
var quiet=0.
var rng=RandomNumberGenerator.new()

func update(dt,core,wet,air,hearth,sheltered,resting,nourished,heat):
	var before=phase
	var damp=smoothstep(5.,81.,wet)
	var chill=1.-smoothstep(34.9,36.55,core)
	var cold_wind=1.-smoothstep(1.,14.,air)
	var risk=chill*(.55+.54*damp+.28*cold_wind)+cold_wind*damp*.54
	# A dry coat in freezing air or a moment in the rain isn't an illness.
	if risk>.095 and not hearth:
		strain+=dt*risk*(.93 if nourished else 1.1)
	else:
		var m=.14+.13*float(sheltered)+.27*float(hearth)+.19*float(resting)+.18*float(nourished)
		strain-=dt*m*(1.-.59*damp)
	strain=clampf(strain,0.,LIMIT)
	if strain>=FEVER_AT:phase=FEVER
	elif phase==FEVER and strain<95.:phase=COLD
	elif phase==WELL and strain>=COUGH_AT:phase=COLD
	if strain<=15. and phase!=WELL:phase=WELL
	if phase==WELL and strain<.001:strain=0.
	elif before==WELL and phase!=WELL:cough_in=1.8
	if before!=FEVER and phase==FEVER:
		groan_in=1.1
		cough_in=maxf(cough_in,5.5)
	flush=move_toward(flush,float(phase==FEVER),dt*.074)
	var goal=smoothstep(37.02,37.98,core)
	if heat and core>36.85:goal=maxf(.18,goal)
	sweat=move_toward(sweat,goal,dt*(.19 if goal>sweat else .075))
	if phase!=WELL:cough_in=maxf(0.,cough_in-dt)
	if phase==FEVER:groan_in=maxf(0.,groan_in-dt)
	if sweat>=.51:wipe_in=maxf(0.,wipe_in-dt)
	elif sweat<.2:wipe_in=1.
	quiet=maxf(0.,quiet-dt)

func next_event(free_hand:bool)->String:
	if quiet>0.:return ""
	if phase==FEVER and groan_in<=0.:
		groan_in=rng.randf_range(17.,34.)
		quiet=4.6
		return "feverish"
	if phase!=WELL and cough_in<=0.:
		cough_in=rng.randf_range(12.,24.)*(.84 if phase==FEVER else 1.)
		quiet=4.1
		return "cold"
	if free_hand and sweat>=.51 and wipe_in<=0.:
		wipe_in=rng.randf_range(17.,30.)
		quiet=3.7
		return "wipe"
	return ""

func record():
	return {"strain":strain,"phase":phase,"sweat":sweat,"flush":flush,
		"cough":cough_in,"groan":groan_in,"wipe":wipe_in,"quiet":quiet}

static func value(d,key,cap):
	var v=d.get(key,0.)
	if typeof(v) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(float(v)):return 0.
	return clampf(float(v),0.,cap)

func restore(d):
	if not d is Dictionary:d={}
	strain=value(d,"strain",LIMIT)
	phase=int(value(d,"phase",FEVER))
	if strain<=15.:phase=WELL
	elif strain>=FEVER_AT:phase=FEVER
	elif phase==FEVER and strain<95.:phase=COLD
	elif phase==WELL and strain>=COUGH_AT:phase=COLD
	sweat=value(d,"sweat",1.)
	flush=value(d,"flush",1.)
	cough_in=value(d,"cough",24.)
	groan_in=value(d,"groan",34.)
	wipe_in=value(d,"wipe",30.)
	quiet=value(d,"quiet",4.6)
