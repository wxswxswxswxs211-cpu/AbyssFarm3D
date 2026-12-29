extends RefCounted

# The drum stays empty. Folded clothes are ordinary pickups owned by the flat.
const Props=preload("res://coast_props.gd")
const FACE=Vector3(2.435,.60,-7.03)
const PIVOT=Vector3(2.054,.60,-6.979)
const STEPS=20

static func build(flat)->StaticBody3D:
	var p=flat.p
	var room=flat.room
	# Solid feet, flanks and rear panel leave a clear sightline down the drum.
	p.box(Vector3(2.435,.131,-7.49),Vector3(.99,.182,.90),room.iron,"metal")
	p.box(Vector3(2.435,.185,-7.037),Vector3(.994,.11,.025),room.trim)
	for side in [-1.,1.]:
		p.box(Vector3(2.435+.43*side,.591,-7.49),Vector3(.14,.738,.92),room.trim,"metal")
	p.box(Vector3(2.435,.599,-7.89),Vector3(.72,.753,.12),room.iron,"metal")
	p.box(Vector3(2.435,.229,-7.49),Vector3(.72,.022,.92),room.trim)
	p.box(Vector3(2.435,1.066,-7.49),Vector3(.995,.212,.919),room.trim,"metal")
	p.box(Vector3(2.435,1.194,-7.49),Vector3(1.,.049,.927),room.iron)
	# A square enamel bezel blends into the circular gasket. Behind it is
	# an open cylinder, not a black disc concealing the pickup.
	rim(p,FACE,.36,.329,0.,.0,room.trim,true)
	rim(p,FACE,.329,.299,0.,.013,room.ink)
	rim(p,FACE,.299,.292,.013,-.049,room.iron)
	rim(p,FACE,.292,.319,-.049,-.103,room.ink)
	rim(p,FACE,.319,.319,-.103,-.795,room.iron)
	p.tube(FACE+Vector3.FORWARD*.792,.317,.026,room.ink,false,Vector3.BACK)
	p.box(Vector3(2.435,.413,-7.41),Vector3(.475,.034,.442),room.iron)
	p.box(Vector3(2.435,1.062,-7.017),Vector3(.951,.167,.031),room.fascia)
	p.box(Vector3(2.139,1.062,-6.994),Vector3(.286,.119,.024),room.trim)
	p.box(Vector3(2.139,1.079,-6.975),Vector3(.19,.029,.022),room.ink)
	for j in 3:
		p.box(Vector3(2.352+.057*j,1.054,-6.986),Vector3(.036,.053,.033),room.iron if j else room.rust)
	for x in [2.618,2.817]:
		p.tube(Vector3(x,1.062,-6.987),.063,.049,room.trim,false,Vector3.BACK)
		p.box(Vector3(x,1.09,-6.958),Vector3(.012,.043,.012),room.ink)
	for i in 6:
		p.box(Vector3(2.088+.044*i,.186,-7.021),Vector3(.022,.044,.012),room.ink)
	p.box(PIVOT+Vector3(-.016,0,-.025),Vector3(.087,.166,.069),room.iron)
	var hinge=StaticBody3D.new()
	hinge.name="WasherHatch"
	hinge.position=PIVOT
	hinge.set_meta("surface","metal")
	p.add_child(hinge)
	var hit=CollisionShape3D.new()
	hit.shape=BoxShape3D.new()
	hit.shape.size=Vector3(.722,.722,.085)
	hit.position=Vector3(.381,0,0)
	hinge.add_child(hit)
	var leaf=Props.new()
	hinge.add_child(leaf)
	leaf.setup(flat.z)
	var c=hit.position
	rim(leaf,c,.361,.361,-.038,.029,room.ink)
	rim(leaf,c,.361,.332,.029,.056,room.iron)
	rim(leaf,c,.332,.267,.056,.056,room.trim)
	rim(leaf,c,.267,.244,.056,.032,room.ink)
	rim(leaf,c,.244,.244,.032,-.038,room.iron)
	rim(leaf,c,.244,.361,-.038,-.038,room.ink)
	leaf.tube(c,.244,.022,room.window,false,Vector3.BACK)
	leaf.box(Vector3(.031,0,0),Vector3(.069,.133,.065),room.iron)
	leaf.box(Vector3(.69,0,.069),Vector3(.073,.191,.054),room.ink)
	leaf.box(Vector3(.694,0,.107),Vector3(.036,.182,.032),room.iron)
	leaf.finish()
	leaf.set_process(false)
	return hinge

# Join two circular profiles along the front axis. Segment boundaries at
# 45 degrees make the outermost outline meet all four corners of the frame.
static func rim(parent,center,r0,r1,z0,z1,material,square:=false):
	var surface=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in STEPS:
		var strip=[]
		for k in [i,i+1]:
			var a=TAU*(k+.5)/STEPS
			var axis=Vector3(cos(a),sin(a),0.)
			var outer=r0/maxf(absf(axis.x),absf(axis.y)) if square else r0
			strip.append(axis*outer+Vector3.BACK*z0)
			strip.append(axis*r1+Vector3.BACK*z1)
		var normal=(strip[2]-strip[0]).cross(strip[1]-strip[0]).normalized()
		for index in [0,1,3,0,3,2]:
			surface.set_normal(normal)
			surface.set_uv(Vector2((i+floori(index*.5))*.1,(index%2)*.25))
			surface.add_vertex(strip[index])
	var part=MeshInstance3D.new()
	part.mesh=surface.commit()
	part.material_override=material
	part.position=center
	parent.add_child(part)
