extends RefCounted

const X=Vector3.RIGHT
const Z=Vector3.BACK
const MODEL="hengdao"
const GRIP=Vector3(0.,.142,.0)
const LENGTH=.992
const TIP=Vector3(-.014,LENGTH,.0)
const RATE=1.4625
const TOOL=["唐横刀",LENGTH,1.097,1.865,84,GRIP,.053]

# Positive Z runs forward in the rig. Anchor the wrist at the grip and
# rotate the edge across the cut, never swing the blade about its centre.
static func frame(axis:Vector3,edge:Vector3)->Basis:
	var e=edge.slide(axis).normalized()
	return Basis(e,axis,e.cross(axis))

# Maintain tip velocity through contact. These two spans share a tangent at
# the strike and have zero angular/linear speed at the wind-up and follow-through.
static func through(a:Vector3,b:Vector3,c:Vector3,t:float)->Vector3:
	var w=(c-a)*.751
	if t<=1.:return a.lerp(b,smoothstep(.0,1.,t))+w*t*t*(t-1.)
	t-=1.
	return b.lerp(c,smoothstep(.0,1.,t))+w*t*(1.-t)*(1.-t)

static func pose(fp,stance,pitch,guard,attack,seconds,inspect,reverse):
	var prone=not fp and stance==2
	var hand=Vector3(-.241,-.158 if fp or prone else -.247,.344)
	var free=Vector3(.239,-.214 if fp or prone else -.296,.227)
	var axis=Vector3(-.163,.56,.812).normalized()
	var edge=Vector3(.44,-.815,.471)
	var ready=frame(axis,edge)
	var carry=hand
	var start_free=free
	if attack:
		var wind=smoothstep(.0,.113,seconds)
		var cut=clampf((seconds-.113)/.119,.0,2.)
		var recovery=smoothstep(.351,.582,seconds)
		var amount=wind-recovery
		var prep=Vector3(.079,.025,.316) if reverse else Vector3(-.364,.071,.225)
		var end=Vector3(-.345,-.141,.24) if reverse else Vector3(.087,-.16,.314)
		var contact=Vector3(-.069,.02,.394 if fp else .493)
		var outward=Vector3(.84,.316,.567).normalized() if reverse else Vector3(-.68,.732,.26).normalized()
		var exit=Vector3(-.79,-.185,.621).normalized() if reverse else Vector3(.88,-.27,.395).normalized()
		var arc=through(outward,Vector3.BACK,exit,cut).normalized()
		var slice=Vector3(-.92 if reverse else .86,-.467,.611*(1.-cut))
		var bearing=ready.slerp(frame(arc,slice),amount)
		hand=carry.lerp(through(prep,contact,end,cut),amount)
		axis=bearing.y
		edge=bearing.x
		free=start_free.lerp(Vector3(.281,-.169,.104),amount)
		if not fp:
			var angle=clampf(-pitch,-.751,.28 if prone else .872)*amount
			hand=hand.rotated(X,angle)
			axis=axis.rotated(X,angle)
			edge=edge.rotated(X,angle)
	elif inspect>0.:
		var lift=smoothstep(0.,.279,inspect)-smoothstep(.71,1.,inspect)
		hand=hand.lerp(Vector3(-.32,-.083,.371),lift)
		var bearing=ready.slerp(frame(Vector3(.91,.268,.37).normalized(),Vector3(.067,-.931,.191)),lift)
		axis=bearing.y
		edge=bearing.x.rotated(axis,(.495-1.189*smoothstep(.29,.71,inspect))*lift)
		free=free.lerp(Vector3(.302,-.245,.18),lift)
	elif guard>0.:
		var up=smoothstep(0.,1.,guard)
		hand=hand.lerp(Vector3(-.292,-.026,.368),up)
		var bearing=ready.slerp(frame(Vector3(.848,.5,.218).normalized(),Vector3(-.151,.534,.91)),up)
		axis=bearing.y
		edge=bearing.x
		free=free.lerp(Vector3(.163,.038,.255),up)
	if prone and axis.y<.015:axis=Vector3(axis.x,.015,axis.z).normalized()
	edge=edge.slide(axis)
	if edge.length_squared()<.001:edge=X.slide(axis)
	return [hand,axis,edge.normalized(),free]
