extends RefCounted
# Small groups of the same season-aware trees as the outer forest. Their
# roots and the obstacles that go with them belong to the streamed block.
const Y=Vector3.UP
var owner
var grove
var origin:Vector3
var cones=[]
var paper=[]
var understory=[]
var stones=[]
var litter=[]
var rand=RandomNumberGenerator.new()
var blocked=[]

func begin(g,node,seed_):
	owner=node;origin=node.global_position;grove=g.region.grove
	rand.seed=seed_

func y_of(at):
	var w=origin+at
	# Use the same interpolated surface as collision even before the
	# neighbouring 250 m tile has finished its background survey.
	var ix=floori(w.x*.1)*10;var iz=floori(w.z*.1)*10
	var u=(w.x-ix)*.1;var v=(w.z-iz)*.1
	var land=preload("res://coast_plan.gd")
	var h=land.height(ix,iz)*(1.-maxf(u,v))+land.height(ix+10,iz+10)*minf(u,v)
	h+=land.height(ix+10,iz)*maxf(.0,u-v)+land.height(ix,iz+10)*maxf(.0,v-u)
	return h-origin.y

func trunk(point,pine=false,tall=.0,clump=3,flat=false):
	var at=point
	if not flat:at.y=y_of(at)
	if tall<=.1:tall=rand.randf_range(10.62,17.6) if pine else rand.randf_range(7.1,12.416)
	grove.add_pose(cones if pine else paper,at-Y*.042*tall,rand.randf()*TAU,tall)
	blocked.append(at)
	for j in clump:
		var rad=rand.randf_range(.471,1.845)
		var diag=Vector3.RIGHT.rotated(Y,j*2.394+rad)*rad
		grass(at+diag,rand.randf_range(.76,1.316))
		if clump>3 and j==1:shrub(at+diag,.864)
	return at

func grass(at,s=.0):
	grove.add_pose(litter,at-Y*.087,rand.randf()*TAU,s if s else rand.randf_range(.877,1.392))

func shrub(at,s=.0):
	grove.add_pose(understory,at-Y*.124,rand.randf()*TAU,s if s else rand.randf_range(.932,2.058))

func rock(at,s=.0):
	if s==0.:s=rand.randf_range(.336,1.206)
	grove.add_pose(stones,at-Y*s*.32,rand.randf()*TAU,s)

func end():
	grove.batch(owner,grove.Kind.SPRUCE,cones,true)
	grove.batch(owner,grove.Kind.BIRCH,paper,true)
	grove.batch(owner,grove.Kind.BARK,paper,true)
	grove.batch(owner,grove.Kind.SCRUB,understory,true)
	grove.batch(owner,grove.Kind.GRASS,litter,true)
	grove.batch(owner,grove.Kind.STONE,stones,true)
	if blocked.is_empty():return
	var body=StaticBody3D.new()
	body.set_meta("surface","wood")
	for at in blocked:
		var id=body.create_shape_owner(body)
		body.shape_owner_add_shape(id,grove.trunk)
		body.shape_owner_set_transform(id,Transform3D(Basis.IDENTITY,at+Y*1.96))
	owner.add_child(body)
