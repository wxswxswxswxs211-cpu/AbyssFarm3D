extends RefCounted
# The two spans run from fixed end pegs to one moving nock. The rest
# mesh is drawn. Drive an absolute offset so repeated equips cannot drift.
const NAMES=["CordL","CordR"]
const NOCK=Vector3(0.,.309,-.069)
static func peg(id,side):
	var span=.322 if id=="ns_recurve" else .391
	var y=.540 if id=="ns_recurve" else .681
	return Vector3(side*span,y-.175*sin(1.47)+.089,-.069)
static func nock_at(id,open):
	return NOCK.lerp(Vector3(0.,peg(id,1.).y-.027,-.069),clampf(open,0.,1.))
static func pose(id,label,open):
	if open<=.00001:return Transform3D.IDENTITY
	var pin=peg(id,-1. if label==NAMES[0] else 1.)
	var before=NOCK-pin
	var after=nock_at(id,open)-pin
	var frame=Basis(Quaternion(Vector3.UP,before.normalized()))
	var turn=Basis(Quaternion(Vector3.UP,after.normalized()))
	var bend=turn*Basis.from_scale(Vector3(1.,after.length()/before.length(),1.))*frame.transposed()
	return Transform3D(bend,pin-bend*pin)
static func release(loaded,mode,t,u):
	if mode=="fire":return smoothstep(.0,.091,t)
	if mode=="reload" and not loaded:return 1.-smoothstep(.084,.402,u)
	return .0 if loaded else 1.
static func display(target,id,loaded):
	for label in NAMES:
		var part=target.find_child(label,true,false)
		if not part:continue
		part.transform=pose(id,label,.0 if loaded else 1.)
		if target.has_meta("pickup_size") and not part.has_meta(&"bounds_vertices"):
			part.set_meta(&"bounds_vertices",part.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX])
