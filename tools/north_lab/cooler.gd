extends RefCounted
# Replace five single-piece "Bottles" decorations. The flat coordinates are
# local to its entrance. The other three buildings author directly in world.
const Art=preload("res://drink_art.gd")
const HOUSE=preload("res://housing_block.gd").ENTRY
const GLASS={
	"glass_flat":HOUSE+Vector3(-9.678,.918,-5.422),
	"glass_upper":HOUSE+Vector3(3.041,4.021,-11.265),
	"glass_watch":Vector3(-.691,3.474,-3.35),
	"glass_checkpoint":Vector3(-9.533,1.125,54.042),
	"glass_freight":Vector3(24.203,1.52,158.385)
}
const CANS={
	"soda_flat":[0,HOUSE+Vector3(-9.509,.918,-5.264)],
	"soda_flat2":[1,HOUSE+Vector3(-9.375,.918,-5.463)],
	"soda_upper":[1,HOUSE+Vector3(3.238,4.021,-11.106)],
	"soda_watch":[0,Vector3(-.489,3.474,-3.107)],
	"soda_checkpoint":[1,Vector3(-9.276,1.125,53.887)],
	"soda_freight":[0,Vector3(23.991,1.52,158.286)],
	"soda_freight2":[1,Vector3(24.115,1.52,158.591)]
}
const LABELS=["北灯橘汽","冷杉汽水"]
const STOCK=["未开","已开","空罐"]
var states={}
var pull:AudioStreamOggVorbis
var swallow:AudioStreamOggVorbis
var voice=AudioStreamPlayer.new()
var consumer=""
var sounded=false

func setup(g):
	Art.new().build(g.zone)
	g.life.add_child(voice)
	voice.name="Drinks"
	pull=AudioStreamOggVorbis.load_from_file("res://sfx/drink.soda.ogg")
	swallow=AudioStreamOggVorbis.load_from_file("res://sfx/drink.sip.ogg")
	for id in GLASS:
		g.kit.add(id,"玻璃瓶","glass",.267,"world",GLASS[id])
		g.WATER.append(id)
		g.loads[id]=true
	for id in CANS:
		var row=CANS[id]
		g.kit.add(id,LABELS[row[0]],Art.COLORS[row[0]],Art.HEIGHT,"world",row[1])
		states[id]=0

func ready(id):
	return id in CANS and states[id]<2

func mass(id):
	if id in GLASS:return .38
	return .016 if states[id]==2 else .346

# A per-instance uniform keeps an empty and a full bottle on the
# same shelf independent even when they share glass and cavity data.
func water(ob,filled):
	if not is_instance_valid(ob):return
	var body=ob.find_child("Body",true,false)
	if not body:return
	var paint=body.get_active_material(0)
	if paint is ShaderMaterial and paint.get_shader_parameter("product") in [25.,26.]:
		body.set_instance_shader_parameter(&"water_fill",1. if filled else .0)

func pour(g,id):
	var filled=g.loads[id]
	water(g.drops.get(id),filled)
	if id==g.active:
		water(g.hand_prop,filled)
		water(g.pov_prop,filled)
	if id==g.carry:
		water(g.held,filled)
		water(g.view_item,filled)

func style(ob,id):
	if not id in CANS or not is_instance_valid(ob):return
	var open=states[id]>0
	if ob.get_meta("ring_open",false)==open:return
	var tab=ob.find_child("Tab",true,false)
	if not tab:return
	ob.set_meta("ring_open",open)
	tab.rotation.x=.62 if open else 0.
	ob.find_child("Mouth",true,false).visible=open

func refresh(g,id):
	style(g.drops[id],id)
	if id==g.active:
		style(g.hand_prop,id)
		style(g.pov_prop,id)
	if id==g.carry:
		style(g.held,id)
		style(g.view_item,id)

func stop():
	voice.stop();voice.stream=null
	consumer="";sounded=false

func begin(id):
	stop()
	consumer=id

func sound(sample,vol,pitch):
	voice.stream=sample;voice.volume_db=vol;voice.pitch_scale=pitch;voice.play()

func animate(g):
	var id=consumer
	if not id or g.event!=id or not g.owns(id) or g.motor.seat>=0:return
	# Tab opening and drinking are separate events. Cancelling between
	# them leaves an open, full can that won't pop a second time.
	if id in CANS and states[id]==0 and g.elapsed>=.355:
		states[id]=1;refresh(g,id)
		sound(pull,-5.,1.04 if CANS[id][0]==1 else .97)
		if g.encounter.active:g.encounter.service_noise(g.pawn.position,3.6,"ring")
	if g.elapsed>=1.04 and not sounded:
		var key=g.WORLD[id][1]
		sounded=true
		sound(swallow,-9.,{"flask":.86,"pet":1.12,"glass":.935,"soda":1.03,"soda_pine":.985}.get(key,1.))

func finish(g,id):
	if id not in CANS:return false
	if not ready(id):return true
	states[id]=2;refresh(g,id)
	var citrus=CANS[id][0]==0
	g.hydration=mini(100,g.hydration+(23 if citrus else 26))
	g.nutrition.meal(g,5 if citrus else 3,12.)
	g.goals[6]=true
	g.notify("喝完了 "+LABELS[CANS[id][0]]+"   /   已留下空罐")
	return true

func adapt(d):
	if d.version==3:
		d.cooler={}
		for id in CANS:d.cooler[id]=0
		for id in GLASS:d.loads[id]=true
		return true
	if not d.get("scene") is Dictionary or not d.scene.get("drops") is Dictionary:return false
	var drops=d.scene.drops
	if not d.has("cooler"):
		for id in GLASS.keys()+CANS.keys():
			if id in drops or id in d.items or id in d.loads:return false
		d.cooler={}
		for id in GLASS.keys()+CANS.keys():
			d.items[id]="world"
			var p=GLASS[id] if id in GLASS else CANS[id][1]
			drops[id]=[p.x,p.y,p.z]
			if id in GLASS:d.loads[id]=true
			else:d.cooler[id]=0
	if not d.cooler is Dictionary or d.cooler.size()!=CANS.size():return false
	for id in GLASS.keys()+CANS.keys():
		if not d.items.get(id) is String or (d.items[id]=="world")!=drops.has(id):return false
		var gone=d.items[id]=="used"
		if id in GLASS:
			if not d.loads.get(id) is bool or (gone and d.loads[id]):return false
		else:
			var n=d.cooler.get(id)
			if id in d.loads or typeof(n) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(n) or n<0 or n>2 or floorf(n)!=n or (gone and n!=2):return false
	return true

func restore(g,d):
	stop()
	for id in g.WATER:water(g.drops.get(id),g.loads[id])
	for id in CANS:
		states[id]=int(d.cooler[id]);style(g.drops[id],id)
