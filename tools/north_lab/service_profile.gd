extends "res://outfit_mesh.gd"
# Repair bench dimensions in mm. X is the crank/wheel axis, +Z the face
# of the electrical labels. Lit steel, mouldings and rubber share one pass.
const GREY="747976"
const BRUSH="929896"
const GRAPHITE="2c3031"
const FLAT="202326"
const ZINC="a4a89f"
const RUST="82543b"
const CERAMIC="e6e1cc"
const DARK="3b4143"
const BAKELITE=13
const POT=14
const CHINA=15
const SIDE=28
const FIN=11
const CASTING=2
const PLATING=7
const RUBBER=10
const INK_DIES=[
	[0,0,736,480],[736,0,736,480],[1472,0,576,480],
	[0,512,1200,480],[1216,512,832,224],[1216,760,832,232],
	[0,1024,1024,240],[1024,1024,1024,240],[0,1280,1024,240],[1024,1280,1024,240],
	[0,1536,848,236],[0,1792,848,256],[896,1536,1152,242],[896,1792,1152,242]
]

func metalwork(z):
	prepare(z)
	mount(z,cloth)
	if not z.materials.has_meta(&"shop_dye"):
		var finish_=ShaderMaterial.new()
		finish_.resource_name="MachineShop"
		finish_.shader=preload("res://powercoat.gdshader")
		for slot in ["field","honing"]:finish_.set_shader_parameter(slot,pigment.get_shader_parameter(slot))
		finish_.set_shader_parameter("dies",z.materials.image("garage_plate"))
		z.materials.set_meta(&"shop_dye",finish_)
	pigment=z.materials.get_meta(&"shop_dye")

func file(z,key,bake):
	close_piece("Body")
	var m=node.get_child(0)
	m.mesh.surface_set_material(0,pigment)
	# Engine swaps on the same mount replace only the mesh. Keep the
	# contact map on that mesh, never on a removable scene override.
	if bake and Cast.apply(key,node):
		m.mesh.surface_set_material(0,m.material_override)
		m.material_override=null
	m.mesh.resource_name=key
	m.lod_bias=.93
	save(z,key)

static func area(index):
	var d=INK_DIES[index]
	return Rect2((d[0]+4.)/2048.,(d[1]+4.)/2048.,(d[2]-8.)/2048.,(d[3]-8.)/2048.)

# A flush, closed plate. No independent floating decals or duplicate cap.
func plaque(p,u,v,index,metal=BRUSH,depth=1.6):
	press_plate(p,u,v,area(index),metal,depth)

func press_plate(p,u,v,area_,metal,depth):
	var n=v.cross(u).normalized()
	var a=p-(u+v)*.5
	var face=[a,a+u,a+u+v,a+v]
	quad(a,a+u,a+u+v,a+v,n,metal,LEAFLET,area_.position.x,area_.position.y,area_.end.x,area_.end.y)
	var q=a-n*depth
	quad(q,q+u,q+u+v,q+v,-n,metal,METAL)
	for i in 4:
		var c=face[i-1];var d=face[i]
		quad(c,d,d-n*depth,c-n*depth,n.cross(d-c),metal,METAL)

func pin(p,axis,r,h,tint=ZINC,cell=METAL,sides=6):
	roll(p,axis,[[.0,.0],[.0,r,tint],[h,r,tint],[h,.0,tint]],sides,cell)

func bolt(p,axis,r,tint=ZINC,rim=true):
	if rim:pin(p-axis*r*.17,axis,r*1.196,r*.354,DARK,CASTING,9)
	roll(p,axis,[[-r*.137,.0],[-r*.137,r,tint],[r*.62,r,tint],[r*.794,r*.82,tint,PLATING,.23],[r*.794,.0,tint]],6)

func cuff(p,axis,r,h,tint=BRUSH):
	pin(p-axis*h*.5,axis,r,h,tint,PLATING,12)

func elbow(path,r,tint=FLAT,cell=RUBBER,n=9):
	# Round the bends before sweeping. Keep the ring planes nearly
	# perpendicular to both legs even at the small radiator outlets.
	var curve=[path[0]]
	for i in range(1,path.size()-1):
		var c=path[i]
		var a=path[i-1]-c
		var b=path[i+1]-c
		var f=minf(r*1.62,minf(a.length(),b.length())*.438)
		var s=a.normalized()*f;var t=b.normalized()*f
		curve.append(c+s)
		curve.append(c+(s+t)*.25)
		curve.append(c+t)
	curve.append(path.back())
	tubular(curve,r,tint,cell,n)

func rib(p,q,w,thick,colour,die=PAINT):
	var direction=q-p
	var length=direction.length()
	var before=stamp
	stamp*=Transform3D(Basis(Z,atan2(direction.y,direction.x)),(p+q)*.5)
	round_box(O,Vector3(length,w,thick),w*.477,colour,die,minf(w,thick)*.403,2)
	stamp=before

# Extruded stamp, millimetres in the local XY plane.
func lip_body(path,depth,bevel,paint,die=PAINT):
	sheet(path,-depth,depth,paint,die,bevel)
