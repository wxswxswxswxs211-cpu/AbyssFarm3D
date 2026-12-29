extends RefCounted
# Only bullets interact with these narrow surfaces. Adding world colliders
# here would block F pickup, vault rays and cabinet handles.
const CAP=48
var items={}
var pieces=[]
var head=0
var last_id=""
var rng=RandomNumberGenerator.new()
var glass_mesh:Mesh
var metal_mesh:Mesh

func setup(g):
	for id in g.drops:
		if g.WORLD[id][1] not in ["glass","tin0","tin3","tin6","soda","soda_pine"]:continue
		var s=g.zone.bounds(g.drops[id]).size
		if s.x>.001 and s.z>.001:items[id]=Vector2(minf(s.x,s.z)*.5,s.y)

# Finite vertical cylinder, returning a fraction along the clipped segment.
static func cylinder(a:Vector3,v:Vector3,r:float,h:float)->float:
	var low=0.
	var high=1.
	if absf(v.y)<.000001:
		if a.y<0. or a.y>h:return INF
	else:
		var y0=-a.y/v.y
		var y1=(h-a.y)/v.y
		low=maxf(0.,minf(y0,y1));high=minf(1.,maxf(y0,y1))
		if low>high:return INF
	var k=v.x*v.x+v.z*v.z
	var dot=a.x*v.x+a.z*v.z
	var c=a.x*a.x+a.z*a.z-r*r
	if k<.00000001:return low if c<=0. else INF
	var disc=dot*dot-k*c
	if disc<0.:return INF
	var delta=sqrt(disc)
	low=maxf(low,(-dot-delta)/k);high=minf(high,(-dot+delta)/k)
	return low if low<=high else INF

func first(g,start:Vector3,end:Vector3):
	var v=end-start
	var broad=AABB(start,Vector3.ZERO).expand(end).grow(.37)
	var best=INF
	var found=""
	for id in items:
		if g.slots.get(id)!="world":continue
		var node=g.drops[id]
		if not node.visible or not broad.has_point(node.position):continue
		if g.region.port.freight.packed(g,id) or not node.is_visible_in_tree():continue
		var inv=node.global_basis.orthonormalized().transposed()
		var point=inv*(start-node.position)
		var motion=inv*v
		var size:Vector2=items[id]
		var time=INF
		if g.WORLD[id][1]=="glass":
			time=minf(cylinder(point,motion,size.x,size.y*.68),cylinder(point-Vector3.UP*size.y*.68,motion,size.x*.43,size.y*.32))
		else:time=cylinder(point,motion,size.x,size.y)
		if time<best:
			best=time;found=id
	return {"item":found,"point":start+v*best} if found else {}

func debris(is_glass):
	var m=StandardMaterial3D.new()
	m.albedo_color=Color("b3d7c7") if is_glass else Color("c0ae7b")
	m.metallic=.18 if is_glass else .54;m.roughness=.24 if is_glass else .5
	if is_glass:
		m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color.a=.84
		m.cull_mode=BaseMaterial3D.CULL_DISABLED
	var mesh=PrismMesh.new()
	mesh.size=Vector3(.032,.057,.007) if is_glass else Vector3(.046,.04,.014)
	mesh.material=m
	return mesh

func burst(g,id:String,hit:Vector3,direction:Vector3):
	if not id in items or g.slots[id]!="world" or not g.drops[id].visible:return
	last_id=id
	var bottle=g.WORLD[id][1]=="glass"
	g.street.dropped.erase(id)
	if id in g.loads:
		g.loads[id]=false
		g.supplies.raw.erase(id)
	if id in g.cooler.CANS:g.cooler.states[id]=2
	if id in g.opened:g.opened[id]=false
	g.consume(id)
	var e=g.encounter
	e.noise.pulse(e,"glass" if bottle else "can",hit,rng.randf_range(.95,1.05))
	if not glass_mesh:
		glass_mesh=debris(true)
		metal_mesh=debris(false)
	for i in (13 if bottle else 7):
		if pieces.size()<CAP:
			var fragment=MeshInstance3D.new()
			fragment.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			e.add_child(fragment)
			pieces.append([fragment,Vector3.ZERO,Vector3.ZERO,0.,false,1.])
		var bit=pieces[head]
		head=(head+1)%CAP
		var node=bit[0]
		node.mesh=glass_mesh if bottle else metal_mesh
		node.position=hit;node.show()
		node.rotation=Vector3(rng.randf()*TAU,rng.randf()*TAU,rng.randf()*TAU)
		bit[1]=Vector3(cos(i*2.4),rng.randf_range(.44,1.81),sin(i*2.4))*rng.randf_range(.36,1.68)+direction*.69
		bit[2]=Vector3(rng.randf(),rng.randf(),rng.randf())*25.
		bit[3]=rng.randf_range(1.5,3.4);bit[4]=false;bit[5]=rng.randf_range(.49,1.1)
		node.scale=Vector3.ONE*bit[5]

func tick(g,dt:float):
	for bit in pieces:
		var node=bit[0]
		if not node.visible:continue
		bit[3]-=dt
		if bit[3]<=0.:
			node.hide()
			continue
		if bit[3]<.44:node.scale=Vector3.ONE*bit[5]*maxf(.02,bit[3]/.44)
		if bit[4]:continue
		bit[1].y-=9.8*dt
		var dest=node.position+bit[1]*dt
		var touch=g.cast(node.position,dest)
		if touch:
			if touch.normal.length_squared()<.95:node.hide();continue
			dest=touch.position+touch.normal*.008
			bit[1]=bit[1].bounce(touch.normal)*.27
			bit[2]*=.38
			if touch.normal.y>.62 and bit[1].length_squared()<.45:
				bit[4]=true
				node.rotation.x=PI*.5
				node.rotation.z=0.
		node.position=dest
		if not bit[4]:node.rotation+=bit[2]*dt
func reset():
	last_id=""
	for bit in pieces:bit[0].hide()
