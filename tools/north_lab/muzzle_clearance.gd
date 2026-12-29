extends RefCounted

# Shoulder-to-muzzle distances in firearms.GUNS order. A short buffer
# beyond each barrel starts the motion before the hard stop. Never probe
# from the third-person camera, which can look around a corner.
const REACH=[.80,.68,.60,.89]
const RELEASE=.064
var tuck=0.
var view_depth=1.
var blocked=false
var held=false
var tip=SphereShape3D.new()
var sweep=PhysicsShapeQueryParameters3D.new()

func _init():
	tip.radius=.041
	sweep.shape=tip
	sweep.collision_mask=1

func reset():
	tuck=0.
	view_depth=1.
	blocked=false
	held=false

func probe(g,index,direction,dt):
	var eye=g.street.leaning_eye()
	var limit=g.guns.Line.REACH.get(g.guns.weapon_id,REACH[index])+g.guns.quiet.extension(g.guns.weapon_id)
	if g.guns.weapon_id in g.guns.Book.GUNS:limit=g.guns.Book.reach(g.guns.weapon_id)+g.guns.quiet.extension(g.guns.weapon_id)
	var span=limit+.16
	var reach=span
	sweep.transform=Transform3D(Basis.IDENTITY,eye)
	sweep.motion=direction*span
	sweep.exclude=[g.pawn.get_rid()]
	var space=g.get_world_3d().direct_space_state
	var travel=space.cast_motion(sweep)
	if travel.size()>0:reach=span*travel[0]
	# A shape sweep ignores overlap at the origin. Also check from inside,
	# e.g. if a door swings against a leaning player.
	var hit=g.cast(eye,eye+sweep.motion)
	if hit:reach=minf(reach,eye.distance_to(hit.position))
	view_depth=clampf(reach/span,.13,1.)
	blocked=reach<limit+(RELEASE if blocked else 0.)
	var target=1.-smoothstep(.29,span,reach)
	if blocked:target=maxf(.32,target)
	# Retract immediately enough to clear solid objects even on a hitch.
	# On leaving cover the pose returns over a short, continuous interval.
	tuck=maxf(target,move_toward(tuck,0.,dt*5.6))

func ready():
	return not blocked and tuck<.23

func lower(view):
	if tuck<=0.:return
	# Rotate the complete authored rig around the same pivot, preserving
	# the magazine and two-hand contacts throughout the reload cycle.
	var pivot=Vector3(.095,-.165,-.33)
	var angle=Basis(Vector3.UP,.225*tuck)*Basis(Vector3.RIGHT,-.212*tuck)*Basis(Vector3.FORWARD,-.19*tuck)
	var pos=pivot+angle*(view.position-pivot)+Vector3(.121,-.006,.056)*tuck
	# Fit the entire camera-only rig between the near plane and the wall.
	# A uniform projection about the lens leaves the screen silhouette
	# unchanged. The physical weapon, shadow and impact ray keep world scale.
	view.position=pos*view_depth
	view.basis=(angle*view.basis).scaled(Vector3.ONE*view_depth)
