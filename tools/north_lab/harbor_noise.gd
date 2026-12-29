extends RefCounted

# One short sound is one world event, regardless of whether its samples are
# mixed, the receiver is out of earshot or the process is running headless.
const FX={
	"horn":[68.,-8.,4.3],
	"glass":[19.,-3.,2.6],
	"can":[11.,-6.,2.1],
	"crash":[57.,-7.,4.4],
	"bump":[28.,-6.,3.7],
	"release":[9.,-10.,2.38],
	"latch":[18.,-8.,2.91],
	"woodhit":[17.,-4.5,3.36],
	"woodcrack":[17.,-3.,3.08],
	"breaker":[14.,-5.,2.4],
	"fabric":[3.2,-7.,1.55],
	"jar":[7.6,-5.,1.82],
	"tin":[6.7,-6.,1.78],
	"tool":[10.,-4.,2.05]
}
const SHOT=[1.28,1.36,.92,1.4]
var voices=[]
var samples={}
var cursor=0
var horn_delay=0.
var crash_delay=0.
var latest=""
var centre=Vector3.ZERO
var recipients=0
var contact_range=0.
var count=0

func install(parent):
	for name in FX:
		var sample=AudioStreamOggVorbis.load_from_file("res://sfx/signal."+name+".ogg")
		if sample:samples[name]=sample
	for i in 8:
		var p=AudioStreamPlayer3D.new()
		p.name="StreetSignal"+str(i)
		p.doppler_tracking=AudioStreamPlayer3D.DOPPLER_TRACKING_DISABLED
		p.max_db=0.
		p.bus=preload("res://north_options.gd").AUDIO.air
		parent.add_child(p)
		voices.append(p)

func stop():
	for v in voices:
		v.stop()
		v.stream=null

func reset():
	stop()
	latest="";recipients=0;count=0;cursor=0;contact_range=0.
	horn_delay=0.;crash_delay=0.;centre=Vector3.ZERO

func tick(dt):
	horn_delay=maxf(0.,horn_delay-dt)
	crash_delay=maxf(0.,crash_delay-dt)

func play(id:String,at:Vector3,step:=1.,level:=0.):
	if not id in samples:return
	var voice=voices[cursor]
	cursor=(cursor+1)%voices.size()
	voice.stop()
	voice.position=at
	voice.unit_size=FX[id][2]
	voice.max_distance=FX[id][0]*1.32
	voice.volume_db=FX[id][1]+level
	voice.pitch_scale=step
	voice.stream=samples[id]
	voice.play()

func mark(id,origin,number):
	latest=id;centre=origin;recipients=number;count+=1

func pulse(e,id:String,at:Vector3,pitch:=1.):
	play(id,at,pitch)
	e.service_noise(at,FX[id][0],id)

static func item_sound(g,id):
	var model=g.WORLD[id][1]
	if model=="glass":return "jar"
	if model.begins_with("tin") or model in ["soda","soda_pine","flask","pet","lighter","flip","pills","scissors","mag9","opener","Flashlight","PillBottle_Gdt"]:return "tin"
	if g.street.weapon(id) or g.motor.garage.is_part(id) or id=="motor_block" or id==g.region.port.MAP.DISPATCH or id.begins_with("log"):return "tool"
	return "fabric"

func contact(g,id,point,gentle,impact:=1.):
	var kind=item_sound(g,id)
	var weight=clampf(log(1.+g.burden.weigh(g,id))*.28,0.,1.)
	var pitch=lerpf(1.09,.77,weight)
	var surface=g.cast(point+Vector3.UP*.03,point-Vector3.UP*.108)
	var soft=surface and surface.collider.get_meta("surface","") in ["snow","grass","cloth","gravel","dirt"]
	contact_range=FX[kind][0]*impact*(.34 if gentle else 1.)*(.67 if soft else 1.)*(.91+weight*.58)
	play(kind,point,pitch,(-7. if gentle else 0.)+(-4. if soft else 0.)+weight*1.4)
	g.encounter.service_noise(point,contact_range,kind)

func horn(e,m):
	if m.seat!=0 or horn_delay>0. or e.g.frozen or e.g.inspection or e.g.play.atlas:return false
	horn_delay=.58
	var at=m.matrix()*Vector3(.025,.78,-1.88)
	if e.active:e.breathing_room=0.
	pulse(e,"horn",at)
	return true

func crash(e,m,v):
	if absf(v)<4.15 or crash_delay>0.:return
	crash_delay=.86
	var at=m.matrix()*Vector3(0.,.61,-2.16*signf(v))
	pulse(e,"crash",at,lerpf(1.08,.87,clampf(absf(v)/17.8,0.,1.)))
