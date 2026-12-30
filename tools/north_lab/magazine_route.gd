extends RefCounted
# Common magazine, latch and hand track. A grip is [Transform3D, pose].
# +Y is towards the muzzle, +Z down and +X towards the support hand.
# Sample in receiver space before world IK and handedness reflection.
const Fit=preload("res://magazine_fit.gd")
const Shapes=preload("res://grasp_shapes.gd")
const REMOVE=.185
const SEAT=.551
const CLAMP=.685
const DRAWN=.747
const CLOSED=.81
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const ROCK=["ns_akm","ns_rpk","ns_akdrum","ns_ak74","ns_aks","ns_aks74","ns_101","ns_vikhr","ns_val","ns_vss","ns_svd","ns_vaiga","ns_m14","ns_fal","ns_falfold"]
const REAR=["ns_ots14","ns_famas","ns_famas_s","ns_aug","ns_aug3","ns_augshort"]
const HEAVY=["ns_pkm","ns_m249","ns_rpk","ns_akdrum","ns_vaiga","barrett"]
var key=""
var active=false
var lift=0.
var part=Transform3D.IDENTITY
var control=Transform3D.IDENTITY
var support=[]
var transfer=0.
var handling=0.
var relax=0.
var right_open=0.
var stage=0.
var rack=0.
var claw=0.
var dry=false
var handgun=false
var draw=false
var fresh=false
var short_stock=false
var prone=false

static func gun(id):
	match id:
		"pistol_duty","pistol_home","pistol_works","pistol_angling":return "pistol"
		"sling2_hut":return "sling2"
		"double12_angling":return "double12"
	return id

static func fitted(a):
	return not a.mag.is_empty() if a.has("mag") else a.get("loaded",false)

# The whole prop and its socket keep positive scales. Reflect travel in
# receiver space so a left-handed swap goes to the opposite pocket.
const FLIP=Basis(Vector3.LEFT,Vector3.UP,Vector3.BACK)
static func reflected(t):
	return Transform3D(FLIP*t.basis*FLIP,FLIP*t.origin)

func carried(left):
	return reflected(part) if left else part

func clear():
	active=false
	part=Transform3D.IDENTITY
	control=Transform3D.IDENTITY
	lift=0.;transfer=0.;handling=0.;claw=0.;relax=0.;rack=0.;right_open=0.

func begin(f,model,shift,u,fp):
	key=gun(f.weapon_id)
	if key not in Fit.LAYOUT:return false
	active=true
	stage=u
	handgun=f.equipped==2
	var a=f.supply.state(f.g,f.ammo,f.equipped)
	draw=fitted(a)
	fresh=f.mode=="reload"
	dry=fresh and a.rounds==0
	short_stock=key in REAR
	var removal=u<.341
	var plate=Fit.get_fit(key,false)
	var heavy=key in HEAVY
	var rock=key in ROCK
	# Hold the empty hand below the belt if there is no old magazine.
	# Unload returns empty too, without a phantom insertion.
	var present=draw if removal else fresh
	var reach=smoothstep(.012,.166,u) if draw else smoothstep(.057,.304,u)
	var finish=smoothstep(.568,.763,u) if fresh else smoothstep(.385,.863,u)
	var tap=dry and (handgun or key=="sling1")
	if tap:finish=smoothstep(.691,.699,u)
	transfer=reach-finish
	var pull=smoothstep(REMOVE,.27,u)-smoothstep(.467,SEAT,u)
	var aside=smoothstep(.215,.33,u)-smoothstep(.358,.508,u)
	if not present:pull=1.;aside=1.
	lift=maxf(pull,aside)
	var pin=Vector3(.0,plate[0].origin.y+(.012 if rock else .0),-.006)
	var swing=-.305*(smoothstep(.172,.226,u)-smoothstep(.518,.564,u)) if rock else .0
	var twist=Basis(X,swing)
	var distance=.137 if handgun else .106 if key in ["sling1","ns_uzi","ns_rak"] or heavy else .072 if key in Fit.PLATE else .087
	var offset=Z*distance
	if handgun:offset-=Y*.022
	if key=="ns_bizon":offset-=Y*.045
	var path=Transform3D(twist,pin-twist*pin+offset*pull)
	# Stow the old magazine at the chest and draw its replacement from
	# the same pouch. Hold the shared anchor before exchanging geometry.
	var side=.147 if not heavy else .174
	var low=1.015 if not fp else 1.04
	var bag=shift+Vector3(side,low,.253 if not fp else .225)
	prone=not fp and f.g.play.stance==2
	if prone:
		# In prone, feed from the side pouch instead of underneath the ground.
		bag=shift+Vector3(.257,1.354,.251)
	var pocket=Basis(Y,-.197)*Basis(X,1.824)*Basis(Y,-.206 if key in Fit.PLATE else .128)
	if handgun:pocket=Basis(Y,.218)*Basis(X,2.112)*Basis(Y,-.145)
	elif short_stock:pocket=Basis(Y,.3)*Basis(X,1.89)*Basis(Y,.128)
	var folded=model.affine_inverse()*Transform3D(pocket,bag-pocket*plate[0].origin)
	part=path.interpolate_with(folded,aside) if aside>.0 else path
	# Clear the well straight before rolling the heel of the hand inward.
	var roll=smoothstep(.16,.85,pull)
	var grip=plate
	if handgun and roll>0.:
		var out=Fit.get_fit(key,true)
		grip=[plate[0].interpolate_with(out[0],roll),Shapes.tween(plate[1],out[1],roll)]
	support=[part*grip[0],grip[1]]
	var spread=.72 if not handgun else .56
	relax=spread*arc(transfer)
	if not draw:relax=maxf(relax,.62*transfer*(1.-smoothstep(.258,.354,u)))
	if not fresh:relax=maxf(relax,.59*transfer*smoothstep(.33,.445,u))
	if draw and fresh:relax+=.095*(smoothstep(.315,.335,u)-smoothstep(.351,.37,u))
	# With an empty chamber the operating hand moves only once the
	# opposite hand can support the gun. A partial change stays closed.
	if dry and key in Fit.ACTION:
		if handgun or key=="sling1":
			latch(f,u)
		else:
			long_action(f,u)
	return true

static func arc(ratio):
	return 4.*ratio*(1.-ratio)

static func sweep(t):
	# Constant speed between a short acceleration and deceleration.
	var ramp=.194
	var x=clampf(t,.0,1.)
	var edge=minf(x,1.-x)
	var s=(.5*edge*edge/ramp if edge<ramp else edge-ramp*.5)/(1.-ramp)
	return s if x<.5 else 1.-s

func latch(f,u):
	if handgun:
		# Sliding over the top keeps the hand off the sight line as it
		# releases a locked slide, and gives it room for a closed draw.
		var finish=(DRAWN if draw else CLOSED)+.01
		# Keep the wrist turning at a steady speed between the two brief
		# changes of direction, then release after the slide has seated.
		handling=sweep((u-SEAT)/(CLAMP-SEAT))-smoothstep(finish,.986,u)
		control.origin.y=-.031*f.slide_phase(u)
	else:
		handling=smoothstep(.563,.666,u)-smoothstep(.718,.888,u)
		rack=(1. if draw else smoothstep(.592,.665,u))-smoothstep(.675,.724,u)
		control.origin.x=-.0038*(smoothstep(.653,.689,u)-smoothstep(.689,.721,u))

func long_action(f,u):
	claw=smoothstep(.654,.746,u)-smoothstep(.873,.971,u)
	right_open=.68*arc(claw)
	rack=smoothstep(.76,.814,u)-smoothstep(.828,.878,u)
	var spin=smoothstep(.711,.769,u)-smoothstep(.87,.906,u)
	control=racking(rack,spin if f.Book.bolt(key) or key=="awm" else .0)

static func racking(distance,angle):
	var axis=Vector3(0.,.353,-.043)
	var turn=Basis(Y,-.56*angle)
	return Transform3D(turn,axis-turn*axis-Y*(.093*distance))

func take_action(f):
	key=gun(f.weapon_id)
	if key not in Fit.ACTION or not (key=="awm" or f.Book.bolt(key)):return
	var t=f.progress()
	claw=smoothstep(.078,.211,t)-smoothstep(.846,.982,t)
	right_open=.65*arc(claw)
	control=racking(f.bolt_phase(t),f.bolt_lift(t))

func drive_right(model,at,basis,pose):
	var op=Fit.action(key)
	var frame=model*control*op[0]
	var skip=arc(claw)
	var point=at.lerp(frame.origin,claw)-model.basis.x*.083*skip
	var shape=Shapes.tween(pose,op[1],claw)
	if claw>0. and claw<1. and pose.size()>=12:
		# Keep the moving index on the same path as the trigger pose
		# until the palm has actually lifted clear of the grip.
		shape[8].y=lerpf(pose[8].y,op[1][7].x,claw)
		shape[8].z=lerpf(pose[8].z,op[1][7].x,claw)
		shape.append(Vector3.ZERO) # wrist basis already interpolated
		shape.append(pose[10].lerp(op[1][3],claw))
		shape.append(pose[11].lerp(op[1][3],claw))
	return [point,basis.slerp(frame.basis,claw),shape]

func drive_left(model,at,basis,pose):
	var axis=model.basis
	var frame=model*support[0]
	var bend=arc(transfer)
	var avoid=.084 if handgun else .161 if short_stock else .123
	var under=.046 if handgun else .128 if short_stock else .079
	if prone:under*=.13
	var offset=(axis.x*avoid+axis.z*under)*bend
	var point=at.lerp(frame.origin,transfer)+offset
	var grip=Shapes.tween(pose,support[1],transfer)
	var aim=basis.slerp(frame.basis,transfer)
	if handling>0.:
		var action_pose=Fit.action(key)
		var surface=model*control*action_pose[0]
		var skip=arc(handling)
		point=point.lerp(surface.origin,handling)+axis.x*(.084 if handgun else .065)*skip
		aim=aim.slerp(surface.basis,handling)
		grip=Shapes.tween(grip,action_pose[1],handling)
		relax=lerpf(relax,.0,handling)+skip*.53
	return [point,aim,grip]
