extends RefCounted

# Trail knife after District.fit(.233). The +X edge is sharpened. The
# tang runs from y=0 to .103, with a slight curve towards the spine.
const HANDLE=Vector3(-.003,.052,0.)
const TIP=Vector3(-.010,.233,0.)
const CONTACT=.232 # Seconds into the 0.60 s punch clip.

static func phases(seconds:float):
	return Vector3(smoothstep(0.,.115,seconds),smoothstep(.123,.29,seconds),smoothstep(.326,.586,seconds))

static func pose(fp:bool,stance:int,pitch:float,guard:float,attack:bool,seconds:float,inspect:float,empty:bool):
	# Coordinates are relative to the midpoint of the shoulders. +Z is
	# forwards, +X is the character's left. A low guard leaves the eyes clear.
	var prone=not fp and stance==2
	var right=Vector3(-.253,-.118 if fp or prone else -.218,.35)
	var left=Vector3(.242,-.198 if fp or prone else -.239,.317)
	var axis=Vector3(.5,.731,.46).normalized()
	var edge=Vector3(.74,-.79,.48)
	if attack:
		var phase=phases(seconds)
		var wind=phase.x
		var recover=phase.z
		var drive=smoothstep(.104,CONTACT,seconds)
		var sweep=smoothstep(CONTACT,.327,seconds)
		var loaded=Vector3(-.364,.016,.253)
		var hit=Vector3(-.015 if empty else -.101,.098 if empty else .046,.356 if fp else .474)
		var end=Vector3(.005 if empty else .094,-.069 if prone else -.103,.329)
		right=right.lerp(loaded,wind).lerp(hit,drive).lerp(end,sweep).lerp(right,recover)
		left=left.lerp(Vector3(.272,-.071,.203),wind-recover)
		var arc=Vector3(-.199,.968,.157).normalized().slerp(Vector3(.86,.116,.494).normalized(),phase.y)
		axis=axis.slerp(arc,wind-recover)
		edge=edge.lerp(Vector3(.79,-.52,.326),wind-recover)
		if not fp:
			var tilt=clampf(-pitch,-.78,.29 if prone else .99)*(wind-recover)
			right=right.rotated(Vector3.RIGHT,tilt)
			axis=axis.rotated(Vector3.RIGHT,tilt)
			edge=edge.rotated(Vector3.RIGHT,tilt)
	elif inspect>0.:
		var lift=smoothstep(0.,.29,inspect)-smoothstep(.728,1.,inspect)
		right=right.lerp(Vector3(-.101,-.019,.348),lift)
		axis=axis.slerp(Vector3(.81,.57,.121).normalized(),lift)
		edge=edge.rotated(axis,(.235-1.068*smoothstep(.321,.694,inspect))*lift)
	elif guard>0.:
		var brace=smoothstep(0.,1.,guard)
		right=right.lerp(Vector3(-.148,.018,.366),brace)
		left=left.lerp(Vector3(.203,.049,.319),brace)
		axis=axis.slerp(Vector3(.898,.381,.218).normalized(),brace)
		edge=edge.lerp(Vector3(.22,-.87,.503),brace)
	if empty:
		axis=Vector3.UP
		edge=Vector3.BACK
	return [right,axis,edge.slide(axis).normalized(),left]
