extends RefCounted
# Fictional exposure meter for the North Shore. Keep all dose, heat and
# filter units independent of the weather clock, vehicle and inventory.
const MASKS=["mask","mask_gate","mask_aid"]
const SOURCE=Vector2(51.,-28.)
const METER=preload("res://north_options.gd").AUDIO.air
const CUT=.002
var filters={"mask":100.,"mask_gate":100.,"mask_aid":100.}
var dose=.0
var debt=.0
var risk=.0
var field=.0
var plume=.0
var sheltered=false
var cabin=false
var warning=false
var left=.0
var pulse_db=-80.
var strike=.0
var clicks=0
var voice:AudioStreamPlayer
var sample_bank=[]
var rng=RandomNumberGenerator.new()
var fog_live=false

func record():
	return {"dose":dose,"debt":debt,"filters":filters.duplicate()}

static func amount(v,top=100.):
	return typeof(v) in [TYPE_INT,TYPE_FLOAT] and is_finite(v) and v>=.0 and v<=top

static func valid(d):
	if not d.has("white_dust"):return true
	var r=d.white_dust
	if not r is Dictionary or not amount(r.get("dose")) or not amount(r.get("debt"),1.) or r.debt>=1.:return false
	if not r.get("filters") is Dictionary or r.filters.size()!=MASKS.size():return false
	for id in MASKS:
		if not amount(r.filters.get(id)):return false
	return true

func clear_body():
	dose=.0;debt=.0;warning=false;risk=.0;field=.0;plume=.0
	sheltered=false;cabin=false;left=.0;strike=.0
	hush()

func restore(g,w,d):
	clear_body()
	var state=d.get("white_dust",{})
	dose=state.get("dose",.0);debt=state.get("debt",.0)
	for id in MASKS:filters[id]=state.get("filters",{}).get(id,100.)
	measure(g,w)
	air(g)

func hush():
	if is_instance_valid(voice):
		voice.stop();voice.stream=null;voice.free()
	voice=null;sample_bank.clear()

func build(g,w):
	# Four short, dry detector discharges. No repeating audio bed, no
	# shared random sequence with weather, drops, actors or combat.
	var noise=RandomNumberGenerator.new()
	noise.seed=91
	for i in 4:
		var wav=AudioStreamWAV.new()
		wav.format=AudioStreamWAV.FORMAT_16_BITS
		wav.mix_rate=24000
		var size=387+24*i
		var data=PackedByteArray();data.resize(size*2)
		var previous=.0
		for k in size:
			var s=k/24000.
			var osc=sin(TAU*(1820.+i*216.)*s)*.27+sin(TAU*(4400.-i*301.)*s)*.119
			var impulse=noise.randf_range(-.63,.63)
			previous=lerpf(previous,impulse,.744)
			var envelope=smoothstep(.0,.000113,s)*exp(-s*(680.-i*58.))
			data.encode_s16(k*2,roundi((osc+previous)*envelope*32300.))
		wav.data=data;sample_bank.append(wav)
	voice=AudioStreamPlayer.new()
	voice.bus=METER;voice.name="SurveyMeter"
	w.root.add_child(voice)

func counter(g,w,dt):
	strike=maxf(0.,strike-dt)
	if not w.root or not warning or sheltered:
		left=.0
		return
	left-=dt
	if left>0.:return
	if not is_instance_valid(voice):build(g,w)
	var strength=clampf(maxf(field,plume*.67),0.,1.)
	var rate=.74+12.3*pow(strength,1.16)
	left=.026+minf(2.06,-log(maxf(.0001,rng.randf()))*.865)/rate
	strike=.062
	pulse_db=lerpf(-22.,-13.5,strength)-(4. if cabin else .0)
	voice.stream=sample_bank[rng.randi_range(0,3)]
	voice.pitch_scale=rng.randf_range(.918,1.067)
	voice.volume_db=pulse_db
	voice.play();clicks+=1

func measure(g,w):
	var at:Vector3=g.pawn.position
	var p=w.xz(at)
	var q=p-SOURCE
	field=.0;plume=.0;warning=false;sheltered=false;cabin=false
	if not w.root or q.length_squared()>455.*455.:return
	var distance=q.length()
	var body=1.-smoothstep(18.,173.,distance)
	# The breached unit vents along the eastern service road. The edge
	# follows the same slowly changing direction as the drifting ash.
	var down=Vector2(1.,.338).rotated(.21*sin(g.zone.shift.minute*.018)).normalized()
	var along=q.dot(down)
	var across=absf(q.cross(down))
	var fan=smoothstep(-33.,42.,along)*(1.-smoothstep(131.,401.,along))
	var dust=fan*(1.-smoothstep(12.,62.+maxf(.0,along)*.28,across))
	var vertical=1.-smoothstep(38.,125.,absf(at.y-w.A.y))
	plume=vertical*maxf(dust*.87,1.-smoothstep(41.,164.,distance))
	field=vertical*body
	sheltered=w.inside(at)
	cabin=g.motor.seat>=0
	warning=vertical>CUT and (distance<201. or plume>CUT or sheltered)

func air(g):
	# The weather owns the base horizon. Never compound an earlier tint.
	if not fog_live and plume<=CUT:return
	var env=g.zone.env
	var s=g.zone.shift
	var haze=plume if plume>CUT else .0
	var gold=Color("514c45").lerp(Color("c4b980"),s.daylight)
	env.fog_light_color=g.zone.natural_horizon.lerp(gold,haze*.816)
	env.fog_sky_affect=lerpf(s.fog*.74,.89,haze)
	var weather=g.zone.DayArc.range_for(s,1.)
	if haze>CUT:
		# Mix the optical depth so the first hint of dust does not turn
		# the horizon into a wall, and do not brighten ordinary dense fog.
		env.fog_depth_end=1./(1./maxf(1.,weather)+haze*haze/72.)
	fog_live=haze>CUT

func worn(g):
	var id=g.kit.equipped("face")
	return id if id in filters else ""

func label(id):
	return " · 滤罐 %d%%"%ceili(filters[id])

func apply(g,dt):
	# Filter only the airborne fraction. A moving car can reduce the ash
	# intake but never nullifies the source. A sheltered room buys time.
	var id=worn(g) if warning else ""
	var inhaled=plume*(.28 if cabin else 1.)
	if id and inhaled>CUT and not sheltered:
		var demand=inhaled*.56*dt
		var used=minf(filters[id],demand)
		filters[id]-=used
		if demand>.0:inhaled*=1.-.915*(used/demand)
		if used>.0 and filters[id]<=.0:g.notify("滤罐已耗尽    ·    离开尘区",3.1)
	var direct=field*field*(.78 if cabin else 1.)
	risk=.0 if sheltered else .765*direct+1.513*inhaled
	if risk>CUT:
		dose=minf(100.,dose+dt*risk)
		debt+=dt*(.37*smoothstep(25.,54.,dose)+1.54*smoothstep(54.,96.,dose))
		var loss=floori(debt)
		if loss>0:
			debt-=loss
			g.hp=maxi(0,g.hp-loss)
	else:
		dose=maxf(.0,dose-dt*(1.28 if sheltered else .875))
		if dose==.0:debt=.0

func tick(g,w,dt):
	if not w.root and not warning and dose<=.0 and not fog_live:return
	measure(g,w)
	air(g)
	counter(g,w,dt)
	apply(g,dt)
