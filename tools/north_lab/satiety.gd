extends RefCounted
# Food stays a single 0..100 resource. A recently eaten meal retains water-
# independent satiety for a while. Stacking food at 100 never extends it.
const LIMIT=420.
const LABELS=["挨饿","饥饿","空腹","饱腹","饱足"]
const RATES=[.54,.69,.87,1.,1.08]
var digestion=0.
var rumble:AudioStreamPlayer

func setup(g):
	rumble=AudioStreamPlayer.new()
	rumble.stream=AudioStreamOggVorbis.load_from_file("res://sfx/pocket.empty.ogg")
	rumble.name="EmptyStomach"
	rumble.bus=preload("res://north_options.gd").AUDIO.steps
	rumble.volume_db=-21.
	g.add_child(rumble)

static func stage(food):
	return 0 if food<=0 else 1 if food<=15 else 2 if food<=35 else 3 if food<75 else 4

static func name_of(food):
	return LABELS[stage(food)]

static func valid(d):
	var food=d.get("food")
	if typeof(food) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(food) or food<0. or food>100. or int(food)!=food:return false
	var v=d.get("digestion",0.)
	return typeof(v) in [TYPE_FLOAT,TYPE_INT] and is_finite(v) and v>=0. and v<=LIMIT

func restore(d):
	digestion=d.get("digestion",0.) if d.food>0 else 0.

func meal(g,points:int,seconds:float):
	var available=mini(100-g.food,points)
	if available<=0:return
	g.food+=available
	digestion=minf(LIMIT,digestion+seconds*float(available)/float(points))

func recovery(g):
	return RATES[stage(g.food)]

func advance(g,dt):
	var a=g.identity
	var old=g.food
	var fed=minf(digestion,dt)
	digestion=maxf(0.,digestion-dt)
	var effort=1.75 if g.run else 1.
	var cold=clampf((35.9-g.kit.temperature)*.78,0.,1.)
	# In the cold, eating hot cooked meat buys time, not extra life points.
	var exposure=cold*.75*(.68 if g.run else 1.)
	a.hunger_clock+=(dt-.46*fed)*(effort+exposure)
	if a.hunger_clock>=50.:
		g.food=maxi(0,g.food-int(a.hunger_clock/50.))
		a.hunger_clock=fmod(a.hunger_clock,50.)
	if not g.food:digestion=0.
	if stage(g.food)>=stage(old) or g.food>35:return
	if is_instance_valid(rumble):rumble.play()
	match stage(g.food):
		0:g.notify("饥肠辘辘，生命正在流失",3.)
		1:g.notify("饥饿，体力恢复变慢",2.6)
		2:g.notify("有点饿了",1.6)
