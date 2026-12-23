extends RefCounted

var radius=SphereShape3D.new()
var reach=0.
var height_delta=0.
var previous=0
var _tread=0.

func tread(rise):
	_tread=clampf(_tread-rise,-.24,.24)

func reset():
	reach=0.;height_delta=0.;previous=-1
	_tread=0.
	radius.radius=.117

func height(g,eye,dt):
	var stance=g.play.stance
	if previous!=stance:
		if previous>=0:
			height_delta+=([0.,.47,1.21][stance]-[0.,.47,1.21][previous])*g.identity.factor()
		previous=stance
	height_delta=lerpf(height_delta,0.,minf(1.,dt*14.))
	var landing=g.play.landing_time
	_tread*=exp(-dt*16.)
	var offset=height_delta+_tread-.065*sin(PI*landing/.215)
	if absf(offset)<.001:return eye
	var to=eye+Vector3.UP*offset
	if offset>0.:
		var roof=g.cast(eye,to+Vector3.UP*.10)
		if roof:return eye+Vector3.UP*maxf(0.,roof.position.y-eye.y-.10)
	return to

func shoulder(g,eye,dt):
	var h=g.identity.factor()
	var span=1.78 if g.play.stance==0 else 1.67 if g.play.stance==1 else 1.55
	var basis=g.cam.global_basis
	var ray=(basis.z*span+basis.x*.363+Vector3.UP*(.104 if g.play.stance!=2 else .153))*h
	var query=PhysicsShapeQueryParameters3D.new()
	query.shape=radius
	query.exclude=[g.pawn.get_rid()]
	query.transform=Transform3D(Basis.IDENTITY,eye)
	query.motion=ray
	var result=g.get_world_3d().direct_space_state.cast_motion(query)
	var distance=ray.length()
	if result.size()>0 and result[0]<1.:distance=maxf(0.,distance*result[0]-.025)
	# Casts can begin inside a wall after leaning; the centre ray covers it.
	var hit=g.cast(eye,eye+ray)
	if hit:distance=minf(distance,maxf(0.,eye.distance_to(hit.position)-.14))
	if reach<.001 or distance<=reach:reach=distance
	else:reach=lerpf(reach,distance,minf(1.,dt*10.))
	return eye+ray.normalized()*reach
