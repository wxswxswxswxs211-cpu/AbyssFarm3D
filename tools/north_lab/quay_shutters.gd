extends RefCounted
# Three independently powered shutters. Store the direction and the actual
# gap so that the thermal model, collision and guards see the same opening.
const Map=preload("res://port_layout.gd")
const Props=preload("res://coast_props.gd")
const GAPS=[Vector3(422.5,0.,-31.66),Vector3(433.5,0.,-31.66),Vector3(433.5,0.,-58.34)]
const LABEL=["维修间","车道入口","后场"]
const DOOR=Map.ORIGIN+GAPS[1]
const RISE=4.67
const TOP=4.87
const RATE=1.72
const WIDTH=7.21
const FACE="port:roll"
var raised=[true,true,true]
var lift=[RISE,RISE,RISE]
var panels=[]
var faces=[]
var blockers=[]
var ribs=[]
var hems=[]
var motors=[]
var catches=[]
var rolling:AudioStreamWAV

# Match slat impacts to the moving folds (1.72 m/s at 19 cm pitch).
# Only the switch can start the sound, never loading a district.
static func roller_sample():
	var clip=AudioStreamWAV.new()
	clip.mix_rate=16000
	clip.format=AudioStreamWAV.FORMAT_16_BITS
	clip.loop_mode=AudioStreamWAV.LOOP_FORWARD
	clip.loop_end=clip.mix_rate
	var pcm=PackedByteArray()
	pcm.resize(clip.mix_rate*2)
	var rng=RandomNumberGenerator.new()
	rng.seed=433501
	var low=0.
	var grit=0.
	for n in clip.mix_rate:
		var at=float(n)/clip.mix_rate
		var grain=rng.randf_range(-1.,1.)
		low=lerpf(low,grain,.05)
		grit=lerpf(grit,grain,.36)
		var bump=exp(-fposmod(at*9.,1.)*14.)
		var v=low*.86+(grit-low)*(.14+.56*bump)+.19*bump*sin(TAU*183.*at)
		pcm.encode_s16(n*2,int(clampf(v,-1.,1.)*minf(1.,minf(n,15999-n)/67.)*31600.))
	clip.data=pcm
	return clip

func sound_at(parent):
	var player=AudioStreamPlayer3D.new()
	parent.add_child(player)
	player.unit_size=3.5;player.max_distance=26.;player.volume_db=-7.
	return player

static func control(i:int,side:float)->Vector3:
	return GAPS[i]+Vector3(3.94 if i==1 else -3.94,1.29,side*.33)

func attach(g,shop):
	detach()
	var metal=g.zone.surf("4f6867","steel")
	var iron=g.zone.surf("273638","steel")
	var ochre=g.zone.surf("dca544","steel")
	var lamp=g.zone.surf("ffb947","",true)
	var stop=g.zone.surf("9a372d","steel")
	for i in GAPS.size():
		# Both sides of each pillar carry a switch above the bumper stripe.
		for side in [-1.,1.]:
			var at=control(i,side)
			shop.box(at,Vector3(.277,.54,.183),iron)
			shop.box(at+Vector3(.0,.0,side*.097),Vector3(.228,.482,.034),ochre)
			for j in 2:
				shop.box(at+Vector3(.0,.092-j*.18,side*.131),Vector3(.134,.116,.042),lamp if j==0 else stop)
			shop.box(at+Vector3(.0,.32,side*.086),Vector3(.364,.057,.314),iron)
		var body=g.zone.collide(shop,GAPS[i],Vector3(WIDTH,TOP,.128))
		body.name="Roller%d"%i
		body.set_meta("surface","metal")
		panels.append(body)
		blockers.append(body.get_child(0).shape)
		motors.append(sound_at(body));catches.append(sound_at(body))
		var face=MeshInstance3D.new()
		face.mesh=BoxMesh.new()
		face.material_override=metal
		body.add_child(face)
		faces.append(face)
		# Fixed pitch folds disappear into the lintel instead of stretching.
		var rail=Props.new()
		shop.add_child(rail);rail.setup(g.zone)
		rail.position=GAPS[i]
		rail.box(Vector3.UP*.104,Vector3(WIDTH,.208,.196),iron)
		for j in 18:
			rail.box(Vector3(-3.4+j*.4,.104,.0),Vector3(.226,.15,.214),ochre)
		for side in [-1.,1.]:
			rail.box(Vector3(.0,.113,side*.143),Vector3(.79,.092,.098),iron)
		rail.finish();rail.set_process(false)
		hems.append(rail)
		var folds=MultiMeshInstance3D.new()
		var mm=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		var bar=BoxMesh.new()
		bar.size=Vector3(WIDTH,.039,.176)
		mm.mesh=bar
		mm.instance_count=25
		for j in 25:mm.set_instance_transform(j,Transform3D(Basis.IDENTITY,Vector3.UP*(.24+j*.19)))
		folds.multimesh=mm;folds.material_override=iron
		rail.add_child(folds)
		ribs.append(mm)
		pose(i)

func detach():
	panels.clear();faces.clear();blockers.clear();ribs.clear();hems.clear();motors.clear();catches.clear()

func pose(i:int):
	var h=TOP-lift[i]
	var panel=panels[i]
	panel.position=GAPS[i]+Vector3.UP*(lift[i]+.5*h)
	blockers[i].size=Vector3(WIDTH,h,.128)
	faces[i].scale=blockers[i].size
	panel.force_update_transform()
	hems[i].position.y=lift[i]
	ribs[i].visible_instance_count=clampi(ceili((h-.24)/.19),0,25)

func focused(g)->String:
	if panels.is_empty() or g.eye().distance_squared_to(DOOR)>39.*39.:return ""
	var eye=g.eye()
	for i in GAPS.size():
		var gap=Map.ORIGIN+GAPS[i]
		var rel=eye-gap
		if absf(rel.x)>6.36 or absf(rel.z)>2.96:continue
		var side=1. if rel.z>=0. else -1.
		var targets=[Map.ORIGIN+control(i,side)]
		if lift[i]<1.91:
			targets.append(gap+Vector3(clampf(rel.x,-3.51,3.51),maxf(lift[i]+.15,rel.y),side*.07))
		for target in targets:
			if eye.distance_squared_to(target)>2.52*2.52:continue
			if -g.cam.global_basis.z.dot(g.cam.position.direction_to(target))<.78:continue
			if g.cast(eye,target.move_toward(eye,.055),[panels[i]]).is_empty():return FACE+str(i)
	return ""

func hint(i:int):
	return "F    "+("降下" if raised[i] else "升起")+"卷门    "+LABEL[i]

func play_catch(g,i):
	var clip=g.zone.audio.get("Metal2.ogg" if raised[i] else "Metal4.ogg")
	if not clip:return
	catches[i].stream=clip
	catches[i].pitch_scale=.68 if raised[i] else .54
	catches[i].play()

func operate(g,i:int):
	raised[i]=not raised[i]
	# Only a real switch press makes sound, never streaming or loading.
	var origin=Map.ORIGIN+GAPS[i]
	origin.z+=.58*signf(g.pawn.position.z-origin.z)
	g.encounter.service_noise(origin,26.)
	if g.running_tests:return
	if not rolling:rolling=roller_sample()
	motors[i].stream=rolling
	motors[i].pitch_scale=.95 if raised[i] else 1.06
	motors[i].play()
	play_catch(g,i)

func occupied(g,i:int,restoring:=false)->bool:
	var center=Map.ORIGIN+GAPS[i]
	var p=g.pawn.position-center
	if g.motor.seat<0 and absf(p.x)<4.03 and absf(p.z)<.56 and absf(p.y)<2.4:return true
	for actor in ([] if restoring else g.encounter.mob):
		if actor.hp<=0:continue
		p=actor.position-center
		if absf(p.x)<4.03 and absf(p.z)<.56 and absf(p.y)<2.4:return true
	var crate=g.region.port.freight
	if crate.hp and not crate.loaded and not crate.carrying:
		p=crate.at-center
		if absf(p.x)<4.11 and absf(p.z)<.61 and absf(p.y)<1.:return true
	# The bumper crosses well before the midpoint, especially on a turn.
	p=g.motor.position-center
	if absf(p.y)>2.5:return false
	var c=absf(cos(g.motor.heading))
	var s=absf(sin(g.motor.heading))
	return absf(p.z)<.29+2.38*c+1.04*s and absf(p.x)<3.73+2.38*s+1.04*c

func tick(g,dt):
	for i in panels.size():
		var goal=RISE if raised[i] else 0.
		if is_equal_approx(lift[i],goal):
			if motors[i].playing:
				motors[i].stop()
				play_catch(g,i)
			continue
		if not raised[i] and occupied(g,i):
			raised[i]=true
			motors[i].pitch_scale=.95
			if g.pawn.position.distance_to(Map.ORIGIN+GAPS[i])<14.:g.notify("门下有障碍，卷门回升",1.65)
			continue
		lift[i]=move_toward(lift[i],goal,dt*RATE)
		pose(i)

func protection()->float:
	# A through draft cools the warehouse more than a single side opening.
	var front=maxf(lift[0],lift[1])/RISE
	var back=lift[2]/RISE
	return .78-.28*maxf(front,back)-.27*minf(front,back)-.07*minf(lift[0],lift[1])/RISE

func passages()->int:
	var mask=0
	for i in lift.size():
		if raised[i] and lift[i]>2.08:mask|=1<<i
	return mask

func record():
	var data=[]
	for i in GAPS.size():data.append([raised[i],lift[i]])
	return data

func valid(rows)->bool:
	if not rows is Array or rows.size()!=GAPS.size():return false
	for row in rows:
		if not row is Array or row.size()!=2 or not row[0] is bool:return false
		if typeof(row[1]) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(row[1]) or row[1]<0. or row[1]>RISE:return false
	return true

func restore(g,data):
	# Pre-shutter saves and P3Y through traffic start with all bays lifted.
	for i in GAPS.size():
		raised[i]=true;lift[i]=RISE
		if data.has("shutters"):
			raised[i]=data.shutters[i][0]
			lift[i]=data.shutters[i][1]
			if lift[i]<2.35 and occupied(g,i,true):
				raised[i]=true;lift[i]=RISE
		if not panels.is_empty():
			motors[i].stop();catches[i].stop()
			pose(i)
