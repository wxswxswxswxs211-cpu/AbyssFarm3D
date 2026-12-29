extends RefCounted

# The actor owns one conjugate gaze. No movement/control, AI or illness RNG.
# Distances are in the bind-space millimetres used by portrait.gdshader.
const DEFAULT=Vector4(0.,0.,2.421,-1.)
var last=DEFAULT
var skin=Vector2.ZERO
var eye=Vector2.ZERO
var radius=2.421
var light=-1.
var nipped=0.
var lid=.0
var blink_at=0.
var twice=false
var next_fix=.0
var mark=Vector2.ZERO
var settle=Vector2.ZERO
var rng=RandomNumberGenerator.new()
var subject=-1
var dirty=true

func reset(id:int):
	subject=id
	rng.seed=8631321+id*277
	light=-1.;radius=DEFAULT.z;nipped=0.
	lid=.0;twice=false
	blink_at=rng.randf_range(1.4,3.76)
	next_fix=rng.randf_range(.28,.92)
	eye=Vector2.ZERO;mark=Vector2.ZERO;settle=Vector2.ZERO
	dirty=true

func flush(looks,data:Vector4,tint:Vector2):
	if dirty or last.distance_squared_to(data)>.000004 or last!=data and data.x==0. and last.x!=0.:
		last=data
		looks.expression("optics",last)
	if dirty or skin.distance_squared_to(tint)>.000004 or (skin!=tint and (tint.x==0. or tint.y==0.)):
		skin=tint
		looks.expression("eyelife",skin)
	dirty=false

func suspend(looks):
	# Portraits and inventory have an independent blink. Do not freeze
	# the player's eyelids shut or keep a solitary sideward glance.
	flush(looks,DEFAULT,Vector2(0.,nipped))

func irradiance(day,altitude,sunward,cloud,haze,snow,room,cabin,shade,warm,lamp):
	var sky=day*(.41+.41*smoothstep(-.12,.68,altitude))*(1.-cloud*.46)*(1.-.31*haze)
	var beam=smoothstep(.34,.955,sunward)*(1.-cloud)*(1.-haze)*(.046 if shade else .24)
	var bounce=smoothstep(.012,.164,snow)*.27
	var outside=sky*(1.+beam+bounce)
	var filtered=outside*(1.-.75*room)*(.73 if cabin else 1.)
	# Torch points away from the face, walls reflect more than open air.
	return clampf(.028+filtered+(.21 if warm else .0)+(.04+.13*room if lamp else .0),.0,1.)

func adapt(dt,flux,air,sheltered,warm,covered):
	if light<0.:
		light=flux
		radius=3.43-1.91*sqrt(light)
	# Separate kinetics for ambient adaptation and skin. A doorway or
	# a fire flickering by the cheek mustn't flip a discrete face texture.
	light=lerpf(light,flux,1.-exp(-dt*5.3))
	var target=3.43-1.91*sqrt(light)
	radius=lerpf(radius,target,1.-exp(-dt*(4.15 if target<radius else 1.34)))
	var exposed=(1.-smoothstep(-15.,6.,air))*(.64 if sheltered else 1.)*(.24 if covered else 1.)
	if warm:exposed=0.
	nipped=lerpf(nipped,exposed,1.-exp(-dt*(.194 if warm else .065 if exposed>nipped else .092)))
	if nipped<.001 and exposed==0.:nipped=0.

func blink(dt,aiming:bool):
	lid=0.
	blink_at-=dt
	if blink_at>0.:return
	var elapsed=-blink_at
	if elapsed<.213:
		lid=smoothstep(0.,.068,elapsed)*(1.-smoothstep(.094,.213,elapsed))
		return
	twice=not (twice or aiming) and rng.randf()<.134
	blink_at=(rng.randf_range(.084,.172) if twice else rng.randf_range(2.35,5.82)+(.8 if aiming else .0))

func follow(dt,phase,span,side,idle,focus,dip):
	# Eyes set the bearing before the neck begins to rotate and compensate
	# for the head moving under the line of sight. Inverse lead on return.
	var lead=.0
	var active=.0
	var compensation=.0
	if span>0. and phase>=-.156 and phase<span:
		var back=span*.654
		active=smoothstep(-.156,-.041,phase)*(1.-smoothstep(back-.15,back-.026,phase))
		var head=smoothstep(.0,.66,phase)*(1.-smoothstep(back,span,phase))
		compensation=maxf(head,active)
		lead=(active*2.479-head*2.141)*side
	next_fix-=dt
	if next_fix<=0.:
		next_fix=rng.randf_range(.68,2.42)
		mark=Vector2(rng.randf_range(-.495,.495),rng.randf_range(-.344,.294))
	settle=settle.lerp(mark,1.-exp(-dt*36.))
	var weight=idle*(1.-smoothstep(.09,.61,dip))
	var target=Vector2(lead,-.29*active)*weight+settle*(1.-compensation)*(.21+.79*idle)
	target.y-=dip*.882
	if focus:target=Vector2.ZERO
	eye=eye.lerp(target,1.-exp(-dt*(42. if focus else 32.)))
	if focus and eye.length_squared()<.000004:eye=Vector2.ZERO

func update(g,s,dt):
	var id=int(g.female)+2*g.identity.portrait_key()
	if id!=subject:reset(id)
	var sky=g.zone.shift
	var cabin=g.motor.sheltered_cabin()
	var warm=g.kit.hearth_close
	var forward=g.rig.global_basis.z.normalized()
	var flux=irradiance(sky.daylight,sky.sun_dir.y,forward.dot(sky.sun_dir),sky.overcast,sky.fog,
		sky.snow_depth,sky.interior,cabin,g.cap.visible or g.mask.visible,warm,g.lit)
	adapt(dt,flux,g.kit.air_here,g.kit.indoors_now or cabin,warm,g.mask.visible)
	var aim=g.guns.ads or g.focus
	blink(dt,aim)
	var dip=clampf(s.cough+.67*s.ache+.77*s.reach,.0,1.)*s.body_mix
	follow(dt,s.scan_span-s.scan_at,s.scan_span,s.scan_target,s.idle,aim or s.glance_only,dip)
	var glare=.107*smoothstep(.798,.984,light)
	var heavy=clampf(glare+.062*s.illness.flush,.0,.17)
	flush(g.looks,Vector4(eye.x,eye.y,radius,light),Vector2(lerpf(heavy,1.,lid),nipped))
