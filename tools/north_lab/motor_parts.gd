extends RefCounted

# Shared local meshes for engine, radiator and steel wheel. The assembly,
# inventory and drop code all use the same centre and physical dimensions.
const STOCK=preload("res://service_stock.gd")
const BLACK="242529"
const STEEL="999a94"
const ALLOY="d6d2c0"
const CAST="555653"
const RUST="9e6448"
const COPPER="bd8b55"
const PAINT="598683"
const Y=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK

var surface:SurfaceTool
var mesh=ArrayMesh.new()

static func model(zone,index:int)->Node3D:
	var kind=mini(index,2)
	var key=["motor_block","motor_rad","motor_wheel"][kind]
	var visual=STOCK.unit(zone,key)
	visual.name=["Motor","Radiator","Wheel"][kind]
	if index>=2 and index%2==0:visual.rotation.y=PI
	return visual

func begin():
	surface=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)

func finish(zone,tile,roughness):
	# Map wear in part space, so rust stays on the panel as the car moves.
	var mat:StandardMaterial3D=zone.coating("ffffff","enamel").duplicate() if tile=="steel" else zone.surf("ffffff",tile).duplicate()
	mat.uv1_world_triplanar=false
	mat.uv1_scale=Vector3.ONE*(.81 if tile=="steel" else 1.61)
	mat.metallic=.32 if tile=="steel" else 0.
	mat.vertex_color_use_as_albedo=true
	mat.vertex_color_is_srgb=true
	mat.roughness=roughness
	surface.set_material(mat)
	surface.index()
	surface.commit(mesh)

func quad(a,b,c,d,tint):
	var n=(c-a).cross(b-d).normalized()
	surface.set_normal(n)
	surface.set_color(Color(tint))
	if a!=b and b!=c:
		surface.add_vertex(a);surface.add_vertex(b);surface.add_vertex(c)
	if a!=d and d!=c:
		surface.add_vertex(a);surface.add_vertex(c);surface.add_vertex(d)

func block(p,size,tint,axis:=Basis.IDENTITY):
	var spans=[axis.x*size.x*.5,axis.y*size.y*.5,axis.z*size.z*.5]
	for i in 3:
		var a=spans[i]
		var b=spans[(i+1)%3]
		var c=spans[(i+2)%3]
		quad(p+a-b-c,p+a-b+c,p+a+b+c,p+a+b-c,tint)
		quad(p-a-b-c,p-a+b-c,p-a+b+c,p-a-b+c,tint)

# The profile is a sequence of [radius, axial offset] pairs. Walking from
# negative to positive offsets gives an outside wall; reversing forms a lip.
func turn(p,axis,profile,colors,steps=12):
	var u=axis.cross(Y if absf(axis.y)<.9 else Z).normalized()
	var v=axis.cross(u)
	var rays=[]
	for j in steps:rays.append(u*cos(TAU*j/steps)+v*sin(TAU*j/steps))
	var last=[]
	for i in profile.size():
		var ring=[]
		var centre=p+axis*profile[i][1]
		for r in rays:ring.append(centre+r*profile[i][0])
		if i>0:
			for j in steps:
				quad(last[j-1],ring[j-1],ring[j],last[j],colors[i-1])
		last=ring

func can(p,axis,r,depth,tint,steps=10):
	var half=depth*.5
	turn(p,axis,[[0,-half],[r,-half],[r,half],[0,half]],[tint,tint,tint],steps)

func pipe(points,r,tint):
	for i in range(1,points.size()):
		var a=points[i-1]
		var b=points[i]
		can((a+b)*.5,(b-a).normalized(),r,a.distance_to(b)+r*.42,tint,6)
