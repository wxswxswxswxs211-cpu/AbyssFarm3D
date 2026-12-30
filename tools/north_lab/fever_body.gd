extends Node3D
# Independent actor, shader overrides and skeleton. Never modify the cached
# survivor meshes: the player can be using the same source in this scene.
const Motion=preload("res://stride.gd")
const COATS=["475957","b8b6a1","bf672c","795963","677597","9d8652"]
const WIDTH=[1.,.993,1.035,1.014,1.024,.978]
const DIRECTION=[1.,-1.,1.,-1.,1.,1.]
var kind=0
var lean_bias=0.
var wrist_bias=.0
var neck_bias=.0
var actor:Node3D
var sk:Skeleton3D
var gait=Motion.new()
var cycle=0.
var clock=0.
var blend=0.
var head_id:int
var at_rest=false
var cuts=0
var low=false
var attack=""
var combat
var fit=preload("res://fever_fit.gd").new()
var pieces=[]
var fold
var span_axis=Vector3.RIGHT
var span_gaze=Vector2(18.,0.)
var cloth=[]
var reveal=1.

# Garments belong to the resident, not the attack class. A quiet hospital
# walker and a runner can both be wearing the same department's colours.
const Duty=preload("res://fever_duty.gd")
const Work=Duty.Work
const OUTFITS={
	"anvil_works":Work.SHOP,"anvil_apron":Work.SHOP,"west_anvil_yard":Work.SHOP,
	"cedar_clinic":Work.CLINICAL,"port_clinic":Work.CLINICAL,"port_ward":Work.CLINICAL,
	"watch_pharmacy":Work.CLINICAL,"watch_surgery":Work.CLINICAL,"watch_beds":Work.WARD,
	"port_duty":Work.PATROL,"port_police":Work.PATROL,"watch_records":Work.PATROL,
	"watch_unit":Work.PATROL,"port_fire":Work.RESCUE,"watch_bay":Work.RESCUE,
	"west_steps":Work.PATROL,"west_registry":Work.PATROL,"west_notice":Work.RESCUE,
	"west_files":Work.CLINICAL,"west_pond":Work.APRON,"west_shade":Work.SHOP,
	"watch_ladder":Work.RESCUE,"watch_lift":Work.SHOP,"watch_racks":Work.SHOP,
	"quay_mechanic":Work.SHOP,"quay_loading":Work.SHOP,"dock_apron":Work.SHOP,
	"watch_tea":Work.APRON,"dock_hall":Work.APRON,"port_grocery":Work.APRON,
	"port_ambulance":Work.TRANSPORT,"port_triage":Work.TRANSPORT
}
const UNIFORMS=["","679f98","344863","4f5047","4c6573","b28a62","8c4a33","9baeb6","555b42","475667","c6c2b1"]
const STREET_COLORS=["7c6348","81795b","67535e","485975","8a8e84","766b54","785049"]
var occupation=Work.STREET
var dye=Color.WHITE

static func tint(id:String,kind_:int,job:int):
	var fashion=preload("res://city_thread.gd")
	var rack=fashion.style(id,kind_,job)
	if rack>=0:return fashion.dye(id,rack)
	var seed_value=id.hash()
	var pigment:Color
	if job!=Work.STREET:
		pigment=Color(UNIFORMS[job])
		if job==Work.TOURIST:pigment=Color(Duty.JACKETS[seed_value%Duty.JACKETS.size()])
		if id=="watch_pharmacy":pigment=Color("bdc9bd")
		if id=="watch_surgery":pigment=Color("426765")
	elif seed_value%3!=0:
		pigment=Color(STREET_COLORS[seed_value%STREET_COLORS.size()])
	else:
		pigment=Color(COATS[kind_])
	pigment=pigment.darkened(.026*float((seed_value>>3)%6))
	return pigment

func outfit(id:String):
	occupation=Duty.job(id,OUTFITS.get(id,Work.STREET))
	var seed_value=id.hash()
	var key=hash("frost/walk/"+id)
	lean_bias=float((key>>2)%151)*.1-7.5
	wrist_bias=float((key>>11)%291)*.1-14.5
	neck_bias=float((key>>19)%207)*.1-10.3
	clock=float(key%679)*.01
	cycle=fposmod(float((key>>4)%607)*.017,1.)
	dye=tint(id,kind,occupation)
	for mat in cloth:
		mat.set_shader_parameter("duty",occupation)
		mat.set_shader_parameter("coat",dye)
		mat.set_shader_parameter("offset",float((seed_value>>4)%9)*.022-.088)
	fit.dress(self,id)

func distance_reveal():
	reveal=0.
	for mat in cloth:mat.set_shader_parameter("coverage",0.)

func approach(dt):
	reveal=minf(1.,reveal+dt*1.74)
	for mat in cloth:mat.set_shader_parameter("coverage",reveal)

func setup(g):
	dye=Color(COATS[kind])
	actor=Node3D.new()
	actor.name="Carrier"
	add_child(actor)
	actor.rotation.y=PI
	actor.scale=Vector3(WIDTH[kind],1.,.984 if kind==1 else 1.036 if kind==2 else 1.)
	fit.install(self,g)

func _exit_tree():
	# Detach the shared array before releasing this rig's surface overrides.
	# Otherwise a disappearing mesh can expose a just-freed shader handle.
	if is_instance_valid(actor):
		for part in actor.find_children("*","MeshInstance3D",true,false):
			part.mesh=null

func set_cuts(mask:int,crawl:bool,action:String):
	cuts=mask;low=crawl;attack=action
	for mat in cloth:mat.set_shader_parameter("cuts",cuts)

func joint(bone:String)->Vector3:
	return sk.to_global(gait.pose(bone).origin)

const Fragment=preload("res://fever_fragment.gd")

func shed(mask:int,g):
	for bit in [1,2,4,8]:
		if mask&bit and not cuts&bit:pieces.append(Fragment.release(self,bit,g))

func fall_pieces(dt:float):
	Fragment.advance(self,dt)

func head_point()->Vector3:
	# Offset from the base of the skull in rest space, advancing with
	# every lurch, flinch and head turn.
	var at:Transform3D=sk.get_bone_global_pose(head_id)
	var offset=Vector3(0.,1.66,-.036)-gait.rest.head.origin
	return sk.to_global(at.origin+at.basis*gait.rest.head.basis.inverse()*offset)

func pose(state:String,phase:float,speed:float,dt:float):
	if at_rest and state=="dead" and phase>=1.:return
	sk.reset_bone_poses()
	var p=clampf(phase,0.,1.)
	support_pose(state,p,speed,dt)
	preload("res://fever_hands.gd").pose(self,state,p)

func support_pose(state,p,speed,dt):
	fit.expression(self,state,p)
	fit.gear.compress(smoothstep(.628,.838,p) if state=="dead" and not (low or kind==5) else .0)
	if state in ["cling","rasp","leap"]:
		combat.Span.pose(self,state,p,speed,dt)
		return
	if combat and combat.bridging() and (cuts&12)!=12:
		combat.Bridge.pose(self,state,p,speed,dt)
		at_rest=state=="dead" and p>=1.
		return
	if low or kind==5:
		ground_gait(state,p,speed,dt)
		if fold and fold.bend(self,dt):fold=null
		at_rest=state=="dead" and p>=1.
		return
	if state=="dead":
		collapse(p)
		at_rest=p>=1.
		return
	at_rest=false
	clock+=dt
	var running=kind==1 and speed>1.9
	var steps=Motion.JOG if running else Motion.WALK
	blend=move_toward(blend,1. if state=="chase" and speed>.1 else 0.,dt*6.)
	var cadence=clampf(speed/(2.06 if running else 1.27),.44,2.03)
	cycle=fposmod(cycle+dt*blend*cadence,1.)
	var stride=cycle+.038*sin(cycle*TAU) if kind==0 else cycle
	var sway=sin(stride*TAU)*blend
	var breath=sin(clock*(2.42+kind*.45))
	var hunch=[10.,15.,7.,18.][kind]+breath*1.7+blend*2.5+lean_bias*(.83-.37*blend)
	var bank=([4.,-2.,1.,-7.][kind]+sway*3.)*DIRECTION[kind]+.59*neck_bias
	var twist=cos(stride*TAU)*blend*7.
	var recoil=sin(PI*pow(p,.57)) if state=="stagger" else 0.
	var wind=0.
	var strike=0.
	# The second hand starts to load before the first one returns. Each
	# contact peak matches the damage window in fever_combat.gd.
	var load_b=.0
	var follow=.0
	var cry=.0
	var laughter=.0
	var giggle=state=="howl" and combat and combat.laughing()
	var brace=.0
	var drive=.0
	var begin=.0
	var lead=combat.hand if combat else -DIRECTION[kind]
	var attacking=state=="strike"
	var down=attack in ["俯抓","下砸"]
	var double=attack=="连挠"
	var shove=attack=="推撞"
	var club=attack in ["重击","下砸"]
	var chomp=attack=="撕咬"
	var arc=attack in ["横挠","侧抡"]
	if attacking:
		wind=smoothstep(.015,.35,p)*(1.-smoothstep(.37,.59,p))
		strike=smoothstep(.36,.60,p)*(1.-smoothstep(.62,.797 if double else 1.,p))
		if double:
			load_b=smoothstep(.42,.627,p)*(1.-smoothstep(.684,.851,p))
			follow=smoothstep(.66,.881,p)*(1.-smoothstep(.883,1.,p))
	if giggle:
		var score=combat.Mirth
		begin=score.breath(kind,p)
		cry=score.hold(kind,p)
		laughter=score.beat(kind,p)
	elif state=="howl":
		begin=smoothstep(.005,.204,p)*(1.-smoothstep(.22,.43,p))
		cry=smoothstep(.18,.36,p)*(1.-smoothstep(.74,1.,p))
	if state=="batter":
		brace=smoothstep(.01,.4,p)*(1.-smoothstep(.43,.58,p))
		drive=smoothstep(.34,.61,p)*(1.-smoothstep(.63,.91,p))
	var giant=combat and combat.anvil() and not cuts&2
	var heavy=giant and attacking and combat.Anvil.heavy(attack)
	if heavy:
		down=attack==combat.Anvil.DROP
		wind=combat.Anvil.wind(p);strike=combat.Anvil.force(p)
	var force=maxf(strike,follow)
	hunch+=-13.*wind+(39. if down else 24. if not shove else 14.)*force-23.*recoil
	if chomp:hunch+=15.*force
	hunch+=17.*begin-19.*cry-9.*brace+19.*drive
	bank+=lead*(4.*wind-6.*(strike-follow))+8.*recoil+drive*8.-brace*4.
	twist+=lead*((10. if chomp or shove or club else 29.)*wind-(10. if chomp or shove or club else 29.)*(strike-follow)-12.*load_b)
	twist+=-23.*brace+36.*drive
	if giggle:
		# Let the breath catch first, with short contractions on each
		# syllable and a lateral stagger while the rib cage releases.
		hunch+=laughter*10.+cry*(3. if kind else -1.4)
		bank+=sin(p*9.3)*13.*cry+lead*laughter*3.2
		twist+=lead*(cry*19.*cos(p*8.13)+begin*11.)
	if giant:
		bank+=3.2+2.14*sway
		twist-=5.+sway*4.
		if heavy:
			bank+=4.26*wind-7.6*strike
			twist+=-43.*wind+51.*strike
			hunch+=3.*wind+(17. if down else 3.)*strike
	gait.body(.916,hunch,twist,bank)
	if attacking or state=="batter":
		var hip=gait.pose("pelvis")
		hip.origin.z+=force*.101-.094*wind+.193*drive-.104*brace
		sk.set_bone_global_pose(gait.bones.pelvis,hip)
	var twitch=sin(clock*11.3)*pow(maxf(0.,cos(clock*1.88)),8.)
	var tilt=deg_to_rad(hunch*.42+neck_bias*.7+5.*twitch+7.*breath-14.*recoil-33.*cry+12.*begin+17.*drive+(19. if down else 7.)*force)
	if giggle:tilt+=deg_to_rad(16.*laughter+8.*cry+9.*cos(p*14.)*cry)
	gait.place("head",Basis(Vector3.BACK,deg_to_rad(-bank-5.+neck_bias*.95+6.*twitch))*Basis(Vector3.RIGHT,tilt))
	for s in ["_r","_l"]:
		var side=1. if s=="_l" else -1.
		var t=stride+(.5 if side>0. else 0.)
		var limp=.65 if kind==0 and side>0. else 1.
		var thigh=lerpf(6.+side*8.,gait.sample(steps.thigh,t)*limp,blend)
		var knee=lerpf(12.,gait.sample(steps.knee,t)*limp,blend)
		var foot=gait.sample(steps.shoe,t)*blend*limp
		var bend=wind*12.+force*(23. if down else 10.)+recoil*10.+drive*16.+brace*11.+begin*9.
		if giggle:bend+=laughter*4.+cry*1.76
		var step=side*lead*force*8.+side*(brace*6.+drive*15.)-force*5.-drive*9.
		gait.limb(s,thigh+bend+step,knee+2.*bend,foot,0.,0.,-.065 if kind==2 else -.018)
		var front=side*DIRECTION[kind]<0. if not cuts&3 else side>0. if cuts&1 else side<0.
		var reach=([37.,6.,17.,46.][kind] if front else [3.,24.,10.,7.][kind])+breath*4.
		reach+=blend*cos(t*TAU)*(-31. if running else -15.)
		reach+=wrist_bias*(1. if front else -.5)*(1.-.65*blend)*(1.-force)
		var elbow=[27.,61.,18.,35.][kind]+twitch*5.
		var flare=[.21,.17,.34,.22][kind]+recoil*.57
		var across=.24
		if occupation in [Work.SOLDIER,Work.PATROL]:
			flare+=.082
			across-=.042
		if attacking:
			var cock=wind if side==lead or club or shove else load_b
			var hit=strike if side==lead or club or shove else follow
			if chomp:
				reach+=11.*wind+27.*force
				elbow+=22.*wind-14.*force
				flare+=.22*wind
			elif cock>0. or hit>0.:
				reach=lerpf(reach,143. if club else 26. if shove else 58. if arc else -17.,cock)
				reach=lerpf(reach,30. if down else 76. if shove else 88.,hit)
				elbow=lerpf(lerpf(elbow,71. if shove else 49.,cock),8. if not down else -12.,hit)
				flare=lerpf(flare,.4 if club or shove else 1.52 if arc else 1.1,cock)
				flare=lerpf(flare,-.29 if arc else .13,hit)
				across+=.32*hit if arc else .08*cock
			else:
				reach+=18.*wind-19.*force
		reach+=18.*begin-26.*cry-18.*recoil
		if giggle:
			var mask_hand=(side>0. if kind else side<0.)
			var act=maxf(cry,begin)
			var lift=cry*(8.7*laughter+9.*sin(p*19.))
			reach=lerpf(reach,29. if mask_hand else -9.,act)+lift
			elbow=lerpf(elbow,83. if mask_hand else 44.,act)-laughter*6.
			flare=lerpf(flare,.29 if mask_hand else .84,act)
			across=lerpf(across,.737 if mask_hand else -.467,act)
		else:flare+=.67*cry
		if state=="batter":
			reach=lerpf(reach,49. if side<0. else -22.,brace)
			reach=lerpf(reach,4. if side>0. else 52.,drive)
			elbow=lerpf(elbow,69. if side>0. else 22.,maxf(drive,brace))
			across+=.45*drive
		gait.point("upperarm"+s,"lowerarm"+s,gait.axis(reach,side*flare))
		gait.point("lowerarm"+s,"hand"+s,gait.axis(reach+elbow,-side*across))
		gait.point("hand"+s,"ring_01"+s,gait.axis(reach+elbow-22.+breath*6.,-side*.17))
	if giant:combat.Anvil.arm(self,state,p)
	if fit.avenue>=0 and not fit.gear.taken&fit.gear.LEGS:preload("res://city_thread.gd").clear_wrists(sk,fit.avenue)
	gait.adjust_sole(.004)

# Solve in rig space so morphology and actor scale never shear a limb.
# The contact plane is measured from the bottom of the folded fingers
# or the shoe last, rather than the centre of the wrist or ankle.
func two_bones(first,second,last,target:Vector3,pole:Vector3):
	var start=gait.pose(first).origin
	var upper=gait.rest[first].origin.distance_to(gait.rest[second].origin)
	var lower=gait.rest[second].origin.distance_to(gait.rest[last].origin)
	var dir=start.direction_to(target)
	var span=clampf(start.distance_to(target),absf(upper-lower)+.009,upper+lower-.002)
	var along=(upper*upper+span*span-lower*lower)/(2.*span)
	var away=sqrt(maxf(.0,upper*upper-along*along))
	var axis=(pole-dir*dir.dot(pole)).normalized()
	gait.point(first,second,dir*along+axis*away)
	gait.point(second,last,start+dir*span-gait.pose(second).origin)

func palm(s,side,bend,yaw):
	var f=Vector3(side*.835,-.508,.211).normalized()
	var up=Vector3(side*.520,.854,-.002).normalized()
	var rest_basis=Basis(up.cross(f),up,f).orthonormalized()
	gait.place("hand"+s,Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,bend)*rest_basis.transposed())

func ground_gait(state:String,p:float,speed:float,dt:float):
	clock+=dt
	blend=move_toward(blend,1. if speed>.06 else 0.,dt*7.)
	cycle=fposmod(cycle+dt*speed/(.95 if low else 1.68),1.)
	var pulse=sin(cycle*TAU)*blend
	var bounce=cos(cycle*TAU*2.)*blend
	var bite=smoothstep(.29,.6,p)*(1.-smoothstep(.62,1.,p)) if state=="strike" else 0.
	var grab=bite if attack=="攫踝" else .0
	var launch=bite if attack=="腾扑" else .0
	var prep=smoothstep(.0,.28,p)*(1.-smoothstep(.28,.56,p)) if state=="strike" else .0
	var recoil=sin(PI*p) if state=="stagger" else 0.
	var drop=smoothstep(.04,.76,p) if state=="dead" else 0.
	var y=.163+.007*bounce if low else .418+.017*bounce+.087*bite+.147*launch-.073*prep
	var lean=65. if low else 86.
	y=lerpf(y,.166,drop)
	var pack=fit.gear.has_equipment(fit.gear.PACK)
	var cap=fit.gear.has_equipment(fit.gear.HEAD)
	if pack:y+=.032*drop
	var pose_angle=lerpf(lean+1.51*sin(clock*4.)-8.*recoil-6.*bite,92.,drop)
	gait.body(y,pose_angle,pulse*8.,3.1*pulse)
	var pelvis=gait.pose("pelvis")
	pelvis.origin.z+=-.28+.22*bite-.12*recoil-.087*prep
	pelvis.origin.y-=.009*absf(pulse)
	if drop>0.:
		pelvis.basis=Basis(Vector3.RIGHT,1.52*drop)*pelvis.basis
	sk.set_bone_global_pose(gait.bones.pelvis,pelvis)
	if drop>0.:
		for part in ["spine_01","spine_02","spine_03"]:
			gait.place(part,Basis(Vector3.RIGHT,deg_to_rad(pose_angle)))
		gait.place("neck_01",Basis(Vector3.RIGHT,deg_to_rad(lerpf(pose_angle*.43,102. if cap and pack else 83. if cap else 125.,drop))))
	gait.place("head",Basis(Vector3.RIGHT,deg_to_rad(lerpf(22.+bite*22.,102.,drop)))*Basis(Vector3.UP,1.08*drop))
	for s in ["_r","_l"]:
		var side=1. if s=="_l" else -1.
		var swing=side*pulse
		var lift=blend*maxf(0.,side*cos(cycle*TAU))
		var hip=gait.pose("thigh"+s).origin
		# Alternating support. In the bound both legs tuck up under
		# the pelvis; when dragging, surviving boots trail on their sides.
		var trail=1. if low else drop
		var toe=lerpf(.717+.18*lift,1.445,trail)
		var ankle=lerpf(.201+.057*lift,.072,trail)
		var turn=Basis(Vector3.FORWARD,-1.54*side*trail)*Basis(Vector3.RIGHT,toe)
		var stride=lerpf(-.332+.143*swing-.108*launch,-.782+.055*swing,trail)
		var foot=Vector3(side*(.198+.035*trail),ankle+.044*lift+.085*launch,stride+hip.z)
		two_bones("thigh"+s,"calf"+s,"foot"+s,foot,Vector3(side*lerpf(.58,1.,trail),lerpf(.06,.31,trail),1.-trail))
		gait.place("foot"+s,turn)
		gait.place("ball"+s,turn)
		var shoulder=gait.pose("upperarm"+s).origin
		var rake=grab if combat and combat.hand==side else .0
		var lead=(.134 if low else .044)-(.148 if low else .129)*swing
		var support=preload("res://fever_hands.gd").support(self,side)
		var wrist=Vector3(side*.237,support+.11*lift,shoulder.z+lead)
		wrist+=Vector3(-side*.137*rake,.074*rake+(.0 if low else .118*bite)+.197*launch,.262*rake+.126*launch+.045*bite)
		wrist=wrist.lerp(Vector3(side*.394,support,shoulder.z-.064+side*.119),drop)
		var pole=Vector3(side*(.62+.25*rake+.2*drop),-.183,-.94+.45*drop)
		two_bones("upperarm"+s,"lowerarm"+s,"hand"+s,wrist,pole)
		palm(s,side,.23*lift+.31*launch-.18*rake,side*(.061+.16*swing+.62*drop))

func collapse(p):
	# Knees fold before the hips drop. The back and head settle onto the
	# ground at different times; a late heel slide leaves the legs uneven.
	var fall=smoothstep(.09,.83,p)
	var knee=sin(PI*smoothstep(0.,.86,p))
	var bounce=sin(PI*smoothstep(.76,.95,p))
	var side=DIRECTION[kind]
	var angle=lerpf(10.,-94.2,smoothstep(.04,.83,p))+bounce*5.
	var lift=.17 if fit.suit=="work" else .093 if fit.suit=="outer" else .026 if fit.female else .058
	var pack=fit.gear.has_equipment(fit.gear.PACK)
	var plated=fit.gear.has_equipment(fit.gear.PLATE)
	var cap=fit.gear.has_equipment(fit.gear.HEAD)
	# The head rests on the rim of a helmet, and the back rides up on the
	# rear plate or the compressed day pack. The heels still plant below.
	var support=.042 if pack else (.04 if fit.female else .065) if plated else .018 if occupation==Work.CHEF else .0
	var rise=.43 if pack else (.11 if fit.female else .038) if plated else .071 if occupation==Work.CHEF else .0
	var chin=-rise*1.24
	if cap:
		if occupation==Work.TOURIST:chin+=.19 if pack else .648 if fit.female else .714
		elif occupation==Work.CHEF:chin+=.136
		elif plated:chin-=.147 if fit.female else .317
		else:chin+=.351 if occupation==Work.PATROL else .26
	elif pack:chin-=.194
	elif plated:chin-=.441 if fit.female else .659
	var y=lerpf(.927,.155+support,fall)-.078*knee
	gait.place("pelvis",Basis(Vector3.RIGHT,-PI*.5*fall),Vector3(0,y-gait.rest.pelvis.origin.y,-.38*fall))
	for part in ["spine_01","spine_02","spine_03"]:
		var arc=lift*fall*(1. if part!="spine_03" else -.61)
		arc+=rise*fall*(1. if part=="spine_01" else .497 if part=="spine_02" else -.54)
		gait.place(part,Basis(Vector3.RIGHT,deg_to_rad(angle)+arc)*Basis(Vector3.BACK,deg_to_rad(knee*side*11.)))
	gait.place("neck_01",Basis(Vector3.RIGHT,deg_to_rad(angle)-fall*(lift*1.62+(.055 if fit.female else -.031)-chin)))
	gait.place("head",Basis(Vector3.RIGHT,deg_to_rad(angle+7.8*fall))*Basis(Vector3.UP,.6*side*fall))
	for s in ["_r","_l"]:
		var sign_side=1. if s=="_l" else -1.
		var bend=19. if side==sign_side else 5.
		var thigh=lerpf(9.,90.+bend,fall)+knee*33.
		gait.limb(s,thigh,lerpf(17.,bend*2.,fall)+knee*62.,0.,0.,0.,-.16)
		# Keep the heel supported as the shoe rolls from sole to rear edge.
		# Pivot the folded leg at the hip without stretching the shin.
		var hip=gait.pose("thigh"+s)
		var leg=gait.pose("foot"+s).origin-hip.origin
		var length=Vector2(leg.y,leg.z).length()
		var ankle=.086*cos(1.54*fall)+(.051 if fit.female else .074)*sin(1.54*fall)
		var target=asin(clampf((ankle-hip.origin.y)/length,-1.,1.))
		var correction=atan2(leg.y,leg.z)-target
		hip.basis=Basis(Vector3.RIGHT,correction*smoothstep(.03,.4,fall))*hip.basis
		sk.set_bone_global_pose(gait.bones["thigh"+s],hip)
		gait.place("foot"+s,Basis(Vector3.RIGHT,-1.54*fall))
		gait.place("ball"+s,Basis(Vector3.RIGHT,-1.54*fall))
		var sink=(lift*.459+(.008 if fit.female else .0)+rise*.445+support*1.29+(.04 if plated else .0))*fall
		var cuff=(.064 if kind==2 else .031 if fit.suit=="outer" else .0)*fall
		var spread=sign_side*(.23+.52*fall+knee*.41)
		gait.point("upperarm"+s,"lowerarm"+s,gait.axis(11.+(75. if fit.female else 76.)*fall+knee*25.-rad_to_deg(sink-cuff),spread))
		gait.point("lowerarm"+s,"hand"+s,gait.axis(39.+(41. if fit.female else 42.)*fall+knee*39.-rad_to_deg(sink+cuff*1.09),spread*.38))
		gait.point("hand"+s,"ring_01"+s,gait.axis(22.+63.*fall,spread*.46))
