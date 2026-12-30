extends RefCounted
# Rig numbers describe hand poses only. Each physical gun owns its own
# chamber, magazine reference, sound and compatible accessory.
const Exchange=preload("res://magazine_route.gd")
const Terrain=preload("res://coast_plan.gd")
const ART=preload("res://hangar_mesh.gd")
const RIG={"eagle":2,"awm":0,"barrett":0}
const TITLES={"eagle":"沙漠之鹰","awm":"AWM","barrett":"巴雷特"}
const MAG={"eagle":"e_mag","awm":"a_mag","barrett":"b_mag"}
const CASE={"eagle":"e_box","awm":"a_box","barrett":"b_box"}
const FIT={"eagle":"quiet_e","awm":"quiet_a","barrett":"quiet_b"}
const SHORT={"eagle":"重手枪弹","awm":"长弹","barrett":"重弹"}
const WEIGHT={"eagle":1.77,"awm":6.28,"barrett":12.12,"e_mag":.135,"a_mag":.232,"b_mag":.391,"e_box":.058,"a_box":.08,"b_box":.115}
const MASS={"e_box":.025,"e_mag":.025,"a_box":.029,"a_mag":.029,"b_box":.10,"b_mag":.10}
const REACH={"eagle":.669,"awm":1.065,"barrett":1.248}
const RATE={"eagle":.427,"awm":1.587,"barrett":.902}
const ANGLE={"eagle":.043,"awm":.038,"barrett":.074}
const PUNCH={"eagle":.093,"awm":.080,"barrett":.142}
const NOISE={"eagle":105.,"awm":142.,"barrett":204.}
const AIM={"awm":18.,"barrett":12.5}
const LOAD={"eagle":2.02,"awm":2.83,"barrett":3.448}
const LENGTH={"eagle":.272,"awm":1.185,"barrett":1.366,"e_mag":.096,"a_mag":.11,"b_mag":.124,"e_box":.094,"a_box":.118,"b_box":.145}
const SOCKET={"eagle":Vector3(0,.266,-.055),"awm":Vector3(0,1.179,-.039),"barrett":Vector3(0,1.36,-.039)}
const GUARD={"eagle":Vector2(2948,732),"awm":Vector2(2954,735),"barrett":Vector2(2945,738)}
const PACKS=["e_box","a_box","b_box"]
const CLIPS=["mag9","e_mag","a_mag","b_mag"]
const SOURCES={"awmS":2,"boltA":3}
const PITCH={"sling1":1.,"sling2":1.,"double12":.88,"pistol":1.04,"eagle":.93,"awm":.92,"barrett":.87}
var sounds={}
var spots={}
var action=AudioStreamPlayer.new()
var step=0
var optic

static func post(key):
	var p=GUARD[key]
	return Vector3(p.x,Terrain.height(p.x,p.y),p.y)
static func loc(key):
	var at=post(key)+Vector3.UP*.803
	return {key:at+Vector3(-.205,.0,.072),MAG[key]:at+Vector3(.65,0.,.187),
		CASE[key]:at+Vector3(.602,0.,-.184),FIT[key]:at+Vector3(.302,0.,-.216)}
static func clear_chambers():
	var out={}
	for id in RIG:out[id]={"rounds":0,"mag":""}
	return out

func setup(g,f):
	for key in RIG:
		spots.merge(loc(key))
		g.kit.add(key,TITLES[key],key,LENGTH[key],"world",spots[key],"" if key=="eagle" else "back1")
		for k in [MAG[key],CASE[key]]:
			g.kit.add(k,TITLES[key]+(" 弹匣" if k==MAG[key] else " "+SHORT[key]),k,LENGTH[k],"world",spots[k])
	for k in SOURCES:
		var streams=[]
		for i in SOURCES[k]:
			streams.append(AudioStreamOggVorbis.load_from_file("res://sfx/report."+k+"."+str(i)+".ogg"))
		sounds[k]=streams
	action.bus=f.sound.bus
	f.add_child(action)

func sync_magazines(g):
	# Dropping a gun must never leave its empty showcase magazine on the
	# ground as a second apparent pickup. Only the seated item is visible.
	for key in RIG:
		var shown=not g.guns.ammo[2].precision[key].mag.is_empty()
		var pair=[g.drops.get(key)]
		var i=g.kit.BACK_ITEMS.find(key)
		if i>=0 and i<g.kit.back.size():pair.append(g.kit.back[i])
		for ob in pair:
			if not is_instance_valid(ob):continue
			var mag=ob.find_child("Mag1",true,false)
			if mag:mag.visible=shown

func ui(g):
	optic=preload("res://sight_glass.gd").new()
	g.ui.hud.add_child(optic)
	optic.position=Vector2.ZERO
	optic.size=Vector2(1366,768)
	optic.mouse_filter=Control.MOUSE_FILTER_IGNORE
	optic.hide()

func adapt(d):
	if d.version==3:return true
	if not d.get("scene") is Dictionary or not d.scene.get("drops") is Dictionary:return false
	for key in RIG:
		for k in [key,MAG[key],CASE[key]]:
			if not d.has("fireline"):
				if k in d.items or k in d.scene.drops:return false
				d.items[k]="world"
				var p=spots[k]
				d.scene.drops[k]=[p.x,p.y,p.z]
			if not d.items.get(k) is String or ((d.items[k]=="world")!=d.scene.drops.has(k)):return false
			if k not in PACKS and d.items[k]=="used" and k==key:return false
	return true

func latch(k,i,db,pitch,lead=.0):
	action.stream=sounds[k][i]
	action.volume_db=db
	action.pitch_scale=pitch
	action.play(lead)

# The mechanical recordings have differently sized lead-ins. Start near
# the metal stroke; keep the transient on the same beat as the moving part.
func magazine(f,u,speed):
	var state=f.supply.state(f.g,f.ammo,f.equipped)
	var present=Exchange.fitted(state)
	var loading=f.mode=="reload"
	if step==0 and u>=Exchange.REMOVE-.012:
		if present:latch("boltA",1,-16.5,speed*1.15,.094)
		step=1
	if not loading:return
	var latch_rate=speed*1.12
	if step==1 and u>=Exchange.SEAT-.079/(latch_rate*f.duration):
		latch("boltA",2,-15.,latch_rate,.489)
		step=2
	# The live chamber stays closed on a tactical change.
	if step!=2 or state.rounds>0:return
	var key=Exchange.gun(f.weapon_id)
	if key not in Exchange.Fit.ACTION:return
	if f.equipped==2 or key=="sling1":
		var release=.725 if key=="sling1" else Exchange.DRAWN if present else Exchange.CLOSED
		if u<release-.05/(speed*f.duration):return
		latch("awmS",1,-15.5,speed*1.13)
	elif u>=.746:
		latch("boltA",1,-16.,clampf(.194/(f.duration*.09),.72,1.36),.105)
	else:return
	step=3

func animate(f):
	var key=f.weapon_id
	var catalog=key in f.Book.GUNS
	var speed=clampf(1.29-f.Book.GUNS[key][f.Book.KG]*.104,.83,1.29) if catalog else PITCH.get(Exchange.gun(key),1.)
	if f.mode in ["reload","unload"] and Exchange.gun(key) in Exchange.Fit.LAYOUT:
		magazine(f,f.load_phase(),speed)
		return
	if key not in RIG and not catalog:return
	if f.mode in ["reload","unload"]:
		var u=f.load_phase()
		if step==0 and u>.18:
			if f.supply.state(f.g,f.ammo,f.equipped).mag:latch("boltA",1,-17.,1.19*speed)
			step=1
		if step==1 and u>.46:
			if f.mode=="reload":latch("boltA",2,-16.,speed*1.12)
			step=2
		if step==2 and u>.645:
			if f.mode=="reload":latch("awmS",1,-16.,speed*1.24)
			step=3
	elif f.mode=="fire" and (key=="awm" or catalog and f.Book.action(key) in ["pump","bolt","lever","bow"]) and f.progress()>.17 and step==0:
		latch("boltA",0,-15.,1.388,1.057)
		step=1
	elif f.mode=="fire" and key=="barrett" and f.progress()>.08 and step==0:
		latch("boltA",1,-16.,.89)
		step=1

# Demo-only reset. No changes to story supplies, health or saved games.
static func drill(g):
	g.slots.merge({"sling1":"p10","sling2":"p11","awm":"back1","barrett":"back2","eagle":"p2",
		"e_mag":"p3","e_box":"p4","a_mag":"p5","a_box":"p6","b_mag":"p7","b_box":"p8",
		"quiet_e":"p9","quiet_a":"p12","quiet_b":"p13"},true)
	g.quick=["eagle","awm","barrett","sling1","knife"]
	g.street.select("eagle");g.guns.stop()
