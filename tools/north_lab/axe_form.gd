extends RefCounted

# One clock for the blade, hands, torso and the hit event in motion.gd.
const CONTACT=.495

static func swing(t:float):
	var wind=smoothstep(0.,.308,t)
	var fall=smoothstep(CONTACT-.21,CONTACT+.115,t)
	var recover=smoothstep(.635,.99,t)
	return Vector3(wind,fall,recover)

static func pose(t:float,fp:bool,guard:float,attacking:bool,pitch:float):
	var axis=Vector3(.792,.531,.329).normalized()
	var edge=Vector3(.22,-.84,.385)
	var right=Vector3(-.182,1.296 if fp else 1.176,.323)
	var spread=.331
	var sweep=0.
	if attacking:
		var phase=swing(t)
		var wind=phase.x
		var recover=phase.z
		sweep=wind-recover
		# The blade moves from the player's right shoulder to the left hip.
		# Begin the turn just before the arms extend, then draw the hands
		# back in while the head continues past the centre of the screen.
		var yaw=.086+.489*smoothstep(.422,.602,t)
		var travel=Vector3(sin(yaw),0.,cos(yaw))
		var angle=.232+1.714*phase.y
		var shaft=travel*sin(angle)+Vector3.UP*cos(angle)
		var cut=travel*cos(angle)-Vector3.UP*sin(angle)
		axis=axis.slerp(shaft,sweep).normalized()
		edge=edge.lerp(cut.rotated(shaft,.28*phase.y),sweep)
		var cocked=Vector3(-.198,1.409 if fp else 1.518,.338)
		var impact=Vector3(-.124,1.364 if fp else 1.273,.419)
		var trough=Vector3(.035,1.235 if fp else 1.095,.329)
		var drive=smoothstep(.281,CONTACT,t)
		right=right.lerp(cocked,wind).lerp(impact,drive).lerp(trough,smoothstep(.473,.651,t)).lerp(right,recover)
		spread=lerpf(lerpf(.331,.271,wind),.182,smoothstep(.315,CONTACT,t))
		spread=lerpf(spread,.331,smoothstep(.639,.966,t))
		# Align the field model with downward cuts. The view model already
		# inherits camera pitch, so do not apply this rotation to it twice.
		if not fp:
			var incline=clampf(-pitch-clampf(-pitch,-.16,.16),-.47,.93)*sweep
			var pivot=Vector3(0.,1.41,0.)
			right=pivot+(right-pivot).rotated(Vector3.RIGHT,incline)
			axis=axis.rotated(Vector3.RIGHT,incline)
			edge=edge.rotated(Vector3.RIGHT,incline)
	elif guard>0.:
		# Keep the shaft between both forearms, blade outside the left fist.
		var brace=smoothstep(0.,1.,guard)
		axis=axis.slerp(Vector3(.988,.117,.084).normalized(),brace).normalized()
		edge=edge.lerp(Vector3(.02,-.913,.46),brace)
		right=right.lerp(Vector3(-.208,1.482 if fp else 1.404,.405),brace)
		spread=lerpf(spread,.406,brace)
	return [axis,edge,right,spread,sweep]
